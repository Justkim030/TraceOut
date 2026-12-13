from rest_framework import viewsets, permissions
from asgiref.sync import async_to_sync
from channels.layers import get_channel_layer
from rest_framework.decorators import action
from rest_framework.response import Response
from django.core.cache import cache
from .models import (
    Booking,
    BookingAudit,
    County,
    DimensionCategory,
    DimensionLocation,
    FactHouse,
    FavoriteHouse,
    Message,
    Notification,
)
from django.db.models import Q
from django.db import transaction
from django.core.exceptions import ObjectDoesNotExist
from .serializers import (
    FactHouseSerializer, CountySerializer, DimensionCategorySerializer, DimensionLocationSerializer,
    BookingSerializer, FavoriteHouseSerializer, NotificationSerializer
)
from .serializers import MessageSerializer
from django.contrib.auth import get_user_model
from config.email import queue_email
from django.conf import settings
from django.utils import timezone
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework.exceptions import ValidationError
from datetime import date, timedelta
import math
import json
import logging
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import urlopen
from rest_framework.filters import SearchFilter, OrderingFilter
from rest_framework.pagination import PageNumberPagination
from .geo import bounding_box, distance_km
from .services.bookings import BookingTransitionError, transition_booking


def _broadcast_house_update(house_id):
    channel_layer = get_channel_layer()
    if channel_layer is None:
        logger.warning('No Channels layer is configured; skipped house update for %s', house_id)
        return
    try:
        async_to_sync(channel_layer.group_send)(
            'houses',
            {'type': 'house_update', 'house_id': house_id},
        )
    except Exception:
        logger.exception('Could not broadcast house update for house %s', house_id)


def _broadcast_message_update(message):
    channel_layer = get_channel_layer()
    if channel_layer is None:
        logger.warning('No Channels layer is configured; skipped message update for %s', message.pk)
        return
    low_id, high_id = sorted((message.sender_id, message.recipient_id))
    try:
        async_to_sync(channel_layer.group_send)(
            f'messages_{low_id}_{high_id}',
            {'type': 'message_update', 'message_id': message.pk},
        )
    except Exception:
        logger.exception('Could not broadcast message update for message %s', message.pk)

logger = logging.getLogger(__name__)


def _places_proxy_request(endpoint, params):
    if not settings.GOOGLE_MAPS_API_KEY:
        return Response({'detail': 'Google Places API is not configured.'}, status=503)
    query = urlencode({**params, 'key': settings.GOOGLE_MAPS_API_KEY})
    url = f'https://maps.googleapis.com/maps/api/place/{endpoint}/json?{query}'
    try:
        with urlopen(url, timeout=10) as response:
            return Response(json.loads(response.read().decode('utf-8')))
    except (HTTPError, URLError, TimeoutError, OSError, ValueError) as exc:
        logger.warning('Google Places proxy request failed: %s', exc)
        return Response({'detail': 'Google Places API request failed.'}, status=502)


# StandardResultsSetPagination defined at the top to ensure availability
class StandardResultsSetPagination(PageNumberPagination):
    page_size = int(getattr(settings, 'DRF_PAGE_SIZE', 20))
    page_size_query_param = 'page_size'
    max_page_size = 100


class IsAdminOrReadOnly(permissions.BasePermission):
    """Allow read for everyone; writes only for admin/staff."""

    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return request.user.is_authenticated and _user_role(request.user) == 'admin'


class IsPlatformAdmin(permissions.BasePermission):
    def has_permission(self, request, view):
        return request.user.is_authenticated and _user_role(request.user) == 'admin'


def _user_role(user):
    if not user.is_authenticated:
        return 'renter'
    if user.is_staff or user.is_superuser:
        return 'admin'
    try:
        return user.profile.role
    except ObjectDoesNotExist:
        return 'renter'


class ListingPermission(permissions.BasePermission):
    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return request.user.is_authenticated and _user_role(request.user) in ('landlord', 'admin')

    def has_object_permission(self, request, view, obj):
        if request.method in permissions.SAFE_METHODS:
            return True
        return _user_role(request.user) == 'admin' or obj.owner_id == request.user.id


class FactHouseViewSet(viewsets.ModelViewSet):
    queryset = FactHouse.objects.select_related(
        'category', 'location__county'
    ).all()
    serializer_class = FactHouseSerializer
    permission_classes = [ListingPermission]
    pagination_class = StandardResultsSetPagination

    def get_queryset(self):
        user = self.request.user
        queryset = FactHouse.objects.select_related('category', 'location__county').prefetch_related('images')
        if _user_role(user) == 'admin':
            return queryset.all()
        published = Q(status=FactHouse.STATUS_PUBLISHED, is_verified=True)
        if _user_role(user) == 'landlord':
            return queryset.filter(published | Q(owner=user)).distinct()
        return queryset.filter(published)

    def get_serializer_context(self):
        context = super().get_serializer_context()
        if hasattr(self, '_distance_center'):
            context['distance_center'] = self._distance_center
        return context

    def list(self, request, *args, **kwargs):
        query_names = ('lat', 'lng', 'radius_km')
        supplied = [name in request.query_params for name in query_names]
        if not any(supplied):
            return super().list(request, *args, **kwargs)
        if not all(supplied):
            raise ValidationError({'detail': 'lat, lng, and radius_km must be provided together.'})
        try:
            latitude = float(request.query_params['lat'])
            longitude = float(request.query_params['lng'])
            radius = float(request.query_params['radius_km'])
        except (TypeError, ValueError):
            raise ValidationError({'detail': 'lat, lng, and radius_km must be numbers.'})
        if not (
            math.isfinite(latitude) and math.isfinite(longitude) and math.isfinite(radius)
            and -90 <= latitude <= 90 and -180 <= longitude <= 180 and 0 < radius <= 500
        ):
            raise ValidationError({'detail': 'Coordinates must be valid and radius_km must be between 0 and 500.'})

        self._distance_center = (latitude, longitude)
        min_lat, max_lat, min_lon, max_lon = bounding_box(latitude, longitude, radius)
        queryset = self.filter_queryset(self.get_queryset()).filter(
            location__latitude__gte=min_lat,
            location__latitude__lte=max_lat,
            location__longitude__gte=min_lon,
            location__longitude__lte=max_lon,
        )
        houses = [
            house for house in queryset
            if distance_km(latitude, longitude, house.location.latitude, house.location.longitude) <= radius
        ]
        houses.sort(key=lambda house: distance_km(latitude, longitude, house.location.latitude, house.location.longitude))
        page = self.paginate_queryset(houses)
        if page is not None:
            serializer = self.get_serializer(page, many=True)
            return self.get_paginated_response(serializer.data)
        return Response(self.get_serializer(houses, many=True).data)

    def perform_create(self, serializer):
        user = self.request.user
        with transaction.atomic():
            house = serializer.save(owner=user if _user_role(user) == 'landlord' else None)
            BookingAudit.objects.create(
                action='house_created',
                performed_by=user,
                details=f"House {house.id}: {house.name}"
            )
            transaction.on_commit(lambda: cache.delete('catalog_v1'))

    def perform_update(self, serializer):
        with transaction.atomic():
            house = serializer.save()
            BookingAudit.objects.create(
                action='house_updated',
                performed_by=self.request.user,
                details=f"House {house.id}: {house.name}"
            )
            transaction.on_commit(lambda: cache.delete('catalog_v1'))

    def perform_destroy(self, instance):
        with transaction.atomic():
            BookingAudit.objects.create(
                action='house_deleted',
                performed_by=self.request.user,
                details=f"House {instance.id}: {instance.name}"
            )
            instance.delete()
            transaction.on_commit(lambda: cache.delete('catalog_v1'))

    @action(detail=True, methods=['post'], permission_classes=[IsPlatformAdmin])
    def publish(self, request, pk=None):
        house = self.get_object()
        if request.data.get('consent_confirmed') is not True:
            raise ValidationError({'consent_confirmed': 'Confirm the listing owner has permission to advertise this property.'})
        house.consent_confirmed = True
        house.is_verified = True
        house.status = FactHouse.STATUS_PUBLISHED
        house.verified_at = timezone.now()
        house.save(update_fields=['consent_confirmed', 'is_verified', 'status', 'verified_at', 'updated_at'])
        transaction.on_commit(lambda: cache.delete('catalog_v1'))
        return Response(self.get_serializer(house).data)

    filter_backends = [DjangoFilterBackend, SearchFilter, OrderingFilter]
    filterset_fields = {
        'category__name': ['exact'],
        'has_gas': ['exact'],
        'has_water': ['exact'],
        'has_electricity': ['exact'],
        'available_units': ['exact', 'gt', 'gte', 'lt', 'lte'],
        'price': ['exact', 'gte', 'lte', 'gt', 'lt'],
    }
    search_fields = ['category__name', 'location__address', 'location__county__name', 'description']
    ordering_fields = ['price', 'available_units', 'created_at']
    ordering = ['-created_at']

    @action(detail=False, methods=['get'])
    def catalog(self, request):
        """
        Returns a structured catalog of houses grouped by County and Category.
        This helps the frontend display the hierarchy: County -> Category -> Houses.
        """
        cache_key = f'catalog_v1'
        cached = cache.get(cache_key)
        if cached:
            return Response(cached)
        
        counties = County.objects.all().order_by('name')
        all_houses = self.get_queryset().filter(
            status=FactHouse.STATUS_PUBLISHED,
            is_verified=True,
        )
        catalog_map = {}
        
        for house in all_houses:
            county = house.location.county
            category = house.category
            if not county or not category:
                continue
            if county.id not in catalog_map:
                catalog_map[county.id] = {
                    'county_id': county.id,
                    'county_name': county.name,
                    'categories': {}
                }
            if category.id not in catalog_map[county.id]['categories']:
                catalog_map[county.id]['categories'][category.id] = {
                    'category_id': category.id,
                    'category_name': category.name,
                    'houses': []
                }
            house_data = self.get_serializer(house).data
            catalog_map[county.id]['categories'][category.id]['houses'].append(house_data)
        
        final_data = []
        for c_id in sorted(catalog_map.keys()):
            county_data = catalog_map[c_id]
            county_data['categories'] = sorted(
                county_data['categories'].values(), 
                key=lambda x: x['category_name']
            )
            final_data.append(county_data)
        
        cache.set(cache_key, final_data, timeout=300)  # Cache for 5 minutes
        return Response(final_data)

    @action(detail=False, methods=['get'], permission_classes=[IsPlatformAdmin])
    def dashboard_stats(self, request):
        """
        Returns aggregate statistics for the Admin Overview tab.
        """
        from django.db.models import Sum
        total_listings = FactHouse.objects.count()
        pending_bookings = Booking.objects.filter(status=Booking.STATUS_PENDING).count()
        confirmed_bookings = Booking.objects.filter(status=Booking.STATUS_CONFIRMED)
        active_tenants = confirmed_bookings.values('user').distinct().count()
        # Sum of price for all confirmed bookings
        revenue = confirmed_bookings.aggregate(total=Sum('house__price'))['total'] or 0
        
        return Response({
            'total_listings': total_listings,
            'revenue': float(revenue),
            'active_tenants': active_tenants,
            'pending_requests': pending_bookings
        })

    @action(detail=False, methods=['get'], url_path='proxy/places/autocomplete')
    def places_autocomplete(self, request):
        """Proxy for Google Places Autocomplete to keep API key secure."""
        input_str = request.query_params.get('input')
        if not input_str:
            return Response({'status': 'INVALID_REQUEST'}, status=400)
        return _places_proxy_request('autocomplete', {'input': input_str})

    @action(detail=False, methods=['get'], url_path='proxy/places/details')
    def places_details(self, request):
        """Proxy for Google Place Details."""
        place_id = request.query_params.get('place_id')
        if not place_id:
            return Response({'status': 'INVALID_REQUEST'}, status=400)
        return _places_proxy_request('details', {'place_id': place_id, 'fields': 'geometry'})

    @action(detail=False, methods=['get'], url_path='proxy/places/nearby')
    def places_nearby(self, request):
        location = request.query_params.get('location', '')
        radius = request.query_params.get('radius', '')
        place_type = request.query_params.get('type', 'lodging')
        try:
            latitude, longitude = (float(value) for value in location.split(',', 1))
            radius_m = int(radius)
        except (ValueError, TypeError):
            return Response({'status': 'INVALID_REQUEST'}, status=400)
        if (
            not (-90 <= latitude <= 90 and -180 <= longitude <= 180)
            or not (1 <= radius_m <= 50000)
        ):
            return Response({'status': 'INVALID_REQUEST'}, status=400)
        return _places_proxy_request(
            'nearbysearch',
            {'location': f'{latitude},{longitude}', 'radius': str(radius_m), 'type': place_type},
        )

    @action(detail=False, methods=['get'])
    def featured(self, request):
        """Returns a subset of houses for a 'Featured' or 'Hero' section."""
        # Logic: Get the 5 most recently added available houses
        featured_houses = self.get_queryset().filter(
            status=FactHouse.STATUS_PUBLISHED, is_verified=True, available_units__gt=0
        )[:5]
        serializer = self.get_serializer(featured_houses, many=True)
        return Response(serializer.data)

    @action(detail=False, methods=['get'])
    def home(self, request):
        """Compact, lightweight list for home/tab consumption."""
        houses = self.get_queryset().filter(
            status=FactHouse.STATUS_PUBLISHED, is_verified=True, available_units__gt=0
        ).order_by('-created_at')[:10]
        from .serializers import LightHouseSerializer
        return Response(LightHouseSerializer(houses, many=True).data)

    @action(detail=False, methods=['get'])
    def available(self, request):
        available_houses = self.get_queryset().filter(
            status=FactHouse.STATUS_PUBLISHED, is_verified=True, available_units__gt=0
        )
        serializer = self.get_serializer(available_houses, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=['post'], permission_classes=[permissions.IsAuthenticated])
    def request_rent(self, request, pk=None):
        house = self.get_object()
        
        data = request.data.copy()
        data['house'] = house.id
        if 'start_date' not in data:
            data['start_date'] = date.today().isoformat()
        if 'end_date' not in data:
            data['end_date'] = (date.today() + timedelta(days=30)).isoformat()

        if 'num_occupants' not in data:
            data['num_occupants'] = 1

        serializer = BookingSerializer(data=data, context={'request': request})
        serializer.is_valid(raise_exception=True)

        booking = serializer.save(
            user=request.user if request.user.is_authenticated else None
        )
        
        # Create a notification for the user about the new booking request
        Notification.objects.create(
            user=request.user, # This notification is for the user who made the request
            title=f"Booking Request for {house.name}",
            message=f"Your booking request for {house.name} from {booking.start_date} to {booking.end_date} has been submitted and is awaiting admin approval."
        )

        return Response({
            'status': 'Booking request submitted successfully',
            'booking_id': booking.id
        })

class CountyViewSet(viewsets.ModelViewSet):
    queryset = County.objects.all().order_by('name')
    serializer_class = CountySerializer
    permission_classes = [IsAdminOrReadOnly]


class DimensionLocationViewSet(viewsets.ModelViewSet):
    queryset = DimensionLocation.objects.all()
    serializer_class = DimensionLocationSerializer
    permission_classes = [IsAdminOrReadOnly]


class DimensionCategoryViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = DimensionCategory.objects.all().order_by('name')
    serializer_class = DimensionCategorySerializer
    permission_classes = [permissions.AllowAny] # Categories are generally public for listing


class BookingViewSet(viewsets.ModelViewSet):
    queryset = Booking.objects.all().order_by('-created_at')
    serializer_class = BookingSerializer
    pagination_class = StandardResultsSetPagination

    def get_permissions(self):
        if self.action in ['cancel']:
            return [permissions.IsAuthenticated()]
        if self.action == 'create':
            return [permissions.IsAuthenticated()]
        return [permissions.IsAuthenticated()]

    def get_queryset(self):
        user = self.request.user
        if _user_role(user) == 'admin':
            return Booking.objects.all().order_by('-created_at')
        if user.is_authenticated:
            return Booking.objects.filter(user=user).order_by('-created_at')
        return Booking.objects.none()

    def perform_create(self, serializer):
        if _user_role(self.request.user) == 'admin':
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied('Staff users cannot create bookings via API')

        with transaction.atomic():
            booking = serializer.save(user=self.request.user)
            BookingAudit.objects.create(booking=booking, action='created', performed_by=self.request.user, details=str(booking))

        queue_email(
            f'New booking #{booking.id} for house {booking.house_id}',
            f'Booking requested: {booking}\nStart: {booking.start_date}\nEnd: {booking.end_date}\nUser: {booking.user}',
            [email for _, email in settings.ADMINS],
        )
        transaction.on_commit(lambda: _broadcast_house_update(booking.house_id))

    @action(detail=True, methods=['post'], permission_classes=[IsPlatformAdmin])
    def confirm(self, request, pk=None):
        booking = self.get_object()
        if booking.status == Booking.STATUS_CONFIRMED:
            return Response({'status': 'already_confirmed'})
        try:
            booking = transition_booking(booking.pk, Booking.STATUS_CONFIRMED, request.user)
        except BookingTransitionError as exc:
            return Response({'error': str(exc)}, status=400)

        # Refresh from DB to get the latest house name/info for the email
        house = booking.house
        if booking.user:
            queue_email(
                f'Booking Confirmed - {house.name}',
                (
                    f'Hello {booking.user.get_full_name() or booking.user.username},\n\n'
                    f'Great news! Your booking request for {house.name} has been approved by the admin.\n\n'
                    f'Property: {house.name} ({house.category.name})\n'
                    f'Address: {house.location.address}\n'
                    f'Move-in Date: {booking.start_date}\n\n'
                    'Please log in to your dashboard for more details.'
                ),
                [booking.user.email],
            )

        return Response({'status': 'confirmed'})

    @action(detail=False, methods=['get'], permission_classes=[IsPlatformAdmin])
    def recent_activities(self, request):
        """
        Returns the 5 most recent bookings for admin overview.
        Includes house name and user email.
        """
        recent_bookings = self.get_queryset().select_related('house', 'user').order_by('-created_at')[:5]
        serializer = BookingSerializer(recent_bookings, many=True)
        data = [{**item, 'houseName': item['house_name'], 'userEmail': item['user_email']} for item in serializer.data]
        return Response(data)

    @action(detail=True, methods=['post'], permission_classes=[permissions.IsAuthenticated])
    def cancel(self, request, pk=None):
        booking = self.get_object()

        # Only the booking owner or an admin can cancel
        if not (request.user == booking.user or _user_role(request.user) == 'admin'):
            return Response({'detail': 'You do not have permission to cancel this booking.'}, status=403)

        if booking.status == Booking.STATUS_CANCELLED:
            return Response({'status': 'already_cancelled'})
        try:
            booking = transition_booking(booking.pk, Booking.STATUS_CANCELLED, request.user)
        except BookingTransitionError as exc:
            return Response({'error': str(exc)}, status=400)

        queue_email(
            f'Booking Cancelled - {booking.house.name}',
            (
                f'Booking {booking.id} for {booking.house.name} was cancelled.\n\n'
                f'Property: {booking.house.name} ({booking.house.category.name})\n'
                f'Address: {booking.house.location.address}\n'
                f'Original Move-in Date: {booking.start_date}\n'
                f'Original Move-out Date: {booking.end_date}\n'
            ),
            [email for _, email in settings.ADMINS],
        )

        return Response({'status': 'cancelled'})


class FavoriteHouseViewSet(viewsets.ModelViewSet):
    queryset = FavoriteHouse.objects.all()
    serializer_class = FavoriteHouseSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Users can only see their own favorites
        return self.queryset.filter(user=self.request.user).select_related('house__location__county', 'house__category')

    def perform_create(self, serializer):
        # Ensure the user making the request is set as the favorite's owner
        serializer.save(user=self.request.user)

    @action(detail=True, methods=['post'])
    def remove_favorite(self, request, pk=None):
        # This action is redundant if using standard DELETE, but kept for explicit API design
        favorite = self.get_object()
        favorite.delete()
        return Response(status=204)


class NotificationViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Notification.objects.all()
    serializer_class = NotificationSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Users can only see their own notifications
        return self.queryset.filter(user=self.request.user).order_by('-created_at')

    @action(detail=True, methods=['post'])
    def mark_as_read(self, request, pk=None):
        notification = self.get_object()
        if notification.user != request.user:
            return Response({'detail': 'You do not have permission to perform this action.'}, status=403)
        notification.is_read = True
        notification.save()
        return Response({'status': 'marked as read'})

    @action(detail=False, methods=['get'])
    def unread_count(self, request):
        count = self.get_queryset().filter(is_read=False).count()
        return Response({'unread_count': count})


class MessageViewSet(viewsets.ModelViewSet):
    queryset = Message.objects.none()
    serializer_class = MessageSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        queryset = Message.objects.select_related('sender', 'recipient')
        contact_id = self.request.query_params.get('contact')
        if _user_role(user) == 'admin':
            queryset = queryset.filter(
                Q(sender=user) | Q(recipient=user)
            )
        else:
            queryset = queryset.filter(Q(sender=user) | Q(recipient=user))
        if contact_id:
            try:
                contact_id = int(contact_id)
            except (TypeError, ValueError):
                return queryset.none()
            queryset = queryset.filter(
                (Q(sender=user, recipient_id=contact_id) | Q(sender_id=contact_id, recipient=user))
            )
        return queryset.order_by('created_at')

    def perform_create(self, serializer):
        sender = self.request.user
        recipient = serializer.validated_data['recipient']
        if sender == recipient:
            raise ValidationError({'recipient': 'You cannot message yourself.'})
        sender_is_admin = _user_role(sender) == 'admin'
        recipient_is_admin = _user_role(recipient) == 'admin'
        if sender_is_admin == recipient_is_admin:
            raise ValidationError({'recipient': 'Messages are limited to renter/landlord and admin conversations.'})
        message = serializer.save(sender=sender)
        Notification.objects.create(
            user=recipient,
            title='New message',
            message=f'You received a new message from {sender.get_full_name() or sender.email}.',
        )
        transaction.on_commit(lambda: _broadcast_message_update(message))

    @action(detail=False, methods=['get'])
    def contacts(self, request):
        User = get_user_model()
        if _user_role(request.user) == 'admin':
            contact_ids = Message.objects.filter(
                Q(sender=request.user) | Q(recipient=request.user)
            ).values_list('sender_id', 'recipient_id')
            ids = {user_id for pair in contact_ids for user_id in pair if user_id != request.user.id}
            contacts = User.objects.filter(id__in=ids).select_related('profile').order_by('email')
        else:
            contacts = User.objects.filter(
                Q(profile__role='admin') | Q(is_staff=True) | Q(is_superuser=True)
            ).distinct().order_by('email')
        return Response([
            {
                'id': contact.id,
                'email': contact.email,
                'first_name': contact.first_name,
                'role': _user_role(contact),
            }
            for contact in contacts
        ])

    @action(detail=False, methods=['post'])
    def mark_read(self, request):
        message_ids = request.data.get('ids', [])
        if not isinstance(message_ids, list) or not all(isinstance(item, int) for item in message_ids):
            raise ValidationError({'ids': 'Provide a list of message IDs.'})
        self.get_queryset().filter(id__in=message_ids, recipient=request.user).update(is_read=True)
        return Response({'status': 'marked as read'})
