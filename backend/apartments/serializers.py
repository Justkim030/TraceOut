from rest_framework import serializers
from .models import FactHouse, DimensionCategory, DimensionLocation, County, HouseImage
from .models import Booking, FavoriteHouse, Message, Notification
from django.db.models import Q
from django.contrib.auth import get_user_model
from django.conf import settings
from PIL import Image, UnidentifiedImageError


class CountySerializer(serializers.ModelSerializer):
    class Meta:
        model = County
        fields = ['id', 'name']


class DimensionCategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = DimensionCategory
        fields = ['id', 'name']


class DimensionLocationSerializer(serializers.ModelSerializer):
    county = serializers.PrimaryKeyRelatedField(queryset=County.objects.all(), required=False, allow_null=True)

    class Meta:
        model = DimensionLocation
        fields = ['id', 'address', 'landmark', 'amenities', 'latitude', 'longitude', 'county']


class HouseImageSerializer(serializers.ModelSerializer):
    image = serializers.SerializerMethodField()

    class Meta:
        model = HouseImage
        fields = ['id', 'image']

    def get_image(self, obj) -> str | None:
        if obj.image_file:
            image_url = obj.image_file.url
            request = self.context.get('request')
            return request.build_absolute_uri(image_url) if request else image_url
        return obj.image or None


class FactHouseSerializer(serializers.ModelSerializer):
    location = DimensionLocationSerializer(required=False, allow_null=True)

    images = HouseImageSerializer(many=True, read_only=True)

    # Write support: accept category ID
    category = serializers.PrimaryKeyRelatedField(
        queryset=DimensionCategory.objects.all(),
    )
    images_urls = serializers.ListField(
        child=serializers.URLField(),
        write_only=True,
        required=False,
    )
    distance_km = serializers.SerializerMethodField()

    class Meta:
        model = FactHouse
        fields = [
            'id',
            'name',
            'category',
            'location',
            'price',
            'available_units',
            'total_units',
            'description',
            'has_gas',
            'has_water',
            'has_electricity',
            'contact_phone',
            'contact_whatsapp',
            'contact_name',
            'source',
            'source_url',
            'verified_at',
            'is_verified',
            'consent_confirmed',
            'status',
            'owner',
            'images',
            'images_urls',
            'created_at',
            'updated_at',
            'formatted_price',
            'distance_km',
        ]
        read_only_fields = [
            'owner', 'verified_at', 'is_verified', 'consent_confirmed', 'status',
        ]

    def to_internal_value(self, data):
        """
        Support JSON strings for nested fields in multipart/form-data requests.
        Flutter's MultipartRequest sends fields as strings.
        """
        import json
        if isinstance(data.get('location'), str):
            try:
                if hasattr(data, 'copy'):
                    data = data.copy()
                data['location'] = json.loads(data['location'])
            except (ValueError, TypeError):
                pass

        if isinstance(data.get('images_urls'), str):
            try:
                if hasattr(data, 'copy'):
                    data = data.copy()
                data['images_urls'] = json.loads(data['images_urls'])
            except (ValueError, TypeError):
                pass

        # Sanitize images_urls coming from multipart forms.
        # Remove empty/whitespace-only strings so URLField doesn't fail validation.
        images_urls = data.get('images_urls')
        if isinstance(images_urls, list):
            sanitized = []
            for item in images_urls:
                if item is None:
                    continue
                s = str(item).strip()
                # Drop empty/whitespace-only entries; otherwise DRF URLField will reject them.
                if not s:
                    continue
                sanitized.append(s)

            # If everything was empty, treat as not provided.
            data['images_urls'] = sanitized if sanitized else []


        return super().to_internal_value(data)

    def _uploaded_images(self):
        request = self.context.get('request')
        files = request.FILES.getlist('images') if request else []
        for image_file in files:
            if image_file.size > 5 * 1024 * 1024:
                raise serializers.ValidationError({'images': 'Each image must be 5 MB or smaller.'})
            try:
                with Image.open(image_file) as image:
                    if image.format not in {'PNG', 'JPEG', 'GIF', 'WEBP'}:
                        raise serializers.ValidationError({'images': 'Only PNG, JPEG, GIF, and WebP images are allowed.'})
                    image.verify()
            except (UnidentifiedImageError, OSError, ValueError, SyntaxError, Image.DecompressionBombError) as exc:
                raise serializers.ValidationError({'images': 'Upload a valid PNG, JPEG, GIF, or WebP image.'}) from exc
            finally:
                image_file.seek(0)
            if image_file.content_type and image_file.content_type not in {
                'image/png', 'image/jpeg', 'image/gif', 'image/webp',
            }:
                raise serializers.ValidationError({'images': 'Only valid PNG, JPEG, GIF, and WebP images are allowed.'})
        return files

    formatted_price = serializers.SerializerMethodField()

    def get_formatted_price(self, obj) -> str:
        return f"KES {obj.price:,.2f}"

    def get_distance_km(self, obj) -> float | None:
        center = self.context.get('distance_center')
        if center is None:
            return None
        from .geo import distance_km
        return round(distance_km(*center, obj.location.latitude, obj.location.longitude), 3)

    def to_representation(self, instance):
        ret = super().to_representation(instance)
        ret['category'] = DimensionCategorySerializer(instance.category).data
        request = self.context.get('request')
        if (
            settings.CONTACT_DETAILS_AUTHENTICATED_ONLY
            and (request is None or not request.user.is_authenticated)
        ):
            ret['contact_phone'] = None
            ret['contact_whatsapp'] = None
            ret['contact_name'] = None
        return ret

    def create(self, validated_data):
        images_files = self._uploaded_images()
        images_urls = validated_data.pop('images_urls', [])
        location_data = validated_data.pop('location', {})

        # Support empty location payloads coming from multipart forms.
        # If location is missing, try to derive it from address if present.
        address = (location_data.get('address') or validated_data.get('location_address') or '').strip()

        if address:
            location, _ = DimensionLocation.objects.get_or_create(
                address=address,
                defaults={**location_data, 'address': address},
            )
        else:
            # Fallback: create a placeholder location so the house can be created.
            # Latitude/longitude constraints are enforced by the model, so use valid defaults.
            location = DimensionLocation.objects.create(
                address='Unknown location',
                latitude=0.0,
                longitude=0.0,
            )

        # Create the house with the new location instance
        house = FactHouse.objects.create(location=location, **validated_data)
        
        for image_file in images_files:
            HouseImage.objects.create(house=house, image_file=image_file)

        # Save image URLs as HouseImage instances
        for url in images_urls:
            HouseImage.objects.create(house=house, image=url)
        return house

    def update(self, instance, validated_data):
        images_files = self._uploaded_images()
        # Handle nested location updates and image URLs
        images_urls = validated_data.pop('images_urls', None)
        location_data = validated_data.pop('location', None)

        if location_data is not None:
            if instance.location_id:
                for key, value in location_data.items():
                    setattr(instance.location, key, value)
                instance.location.save()
            else:
                instance.location = DimensionLocation.objects.create(**location_data)

        # Update simple fields
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()

        # Add any new image URLs
        if images_urls:
            for url in images_urls:
                HouseImage.objects.create(house=instance, image=url)
        for image_file in images_files:
            HouseImage.objects.create(house=instance, image_file=image_file)

        return instance



class BookingSerializer(serializers.ModelSerializer):
    user = serializers.PrimaryKeyRelatedField(queryset=get_user_model().objects.all(), required=False, allow_null=True)
    user_email = serializers.ReadOnlyField(source='user.email')
    house = serializers.PrimaryKeyRelatedField(queryset=FactHouse.objects.all())
    house_name = serializers.ReadOnlyField(source='house.name')
    # Add new fields
    num_occupants = serializers.IntegerField(required=True, min_value=1)
    move_in_date_preference = serializers.DateField(required=False, allow_null=True)
    notes = serializers.CharField(required=False, allow_blank=True)

    class Meta:
        model = Booking
        fields = ['id', 'user', 'user_email', 'house', 'house_name', 'start_date', 'end_date', 'status', 'num_occupants', 'move_in_date_preference', 'notes', 'created_at']
        read_only_fields = ['id', 'created_at', 'status']

    def validate(self, data):
        """
        Check for overlapping bookings for the same house.
        """
        house = data.get('house')
        start = data.get('start_date')
        end = data.get('end_date')
        num_occupants = data.get('num_occupants', 1)

        if start and end and start > end:
            raise serializers.ValidationError("End date must be after start date.")

        # Check for overlapping CONFIRMED bookings
        overlapping_confirmed = Booking.objects.filter(
            house=house,
            status=Booking.STATUS_CONFIRMED,
            start_date__lte=end,
            end_date__gte=start,
        ).exclude(pk=self.instance.pk if self.instance else None) # Exclude current instance if editing

        # Sum up occupants for confirmed bookings in the period
        total_confirmed_occupants = sum(b.num_occupants for b in overlapping_confirmed)

        # Check for overlapping PENDING bookings
        overlapping_pending = Booking.objects.filter(
            house=house,
            status=Booking.STATUS_PENDING,
            start_date__lte=end,
            end_date__gte=start,
        ).exclude(pk=self.instance.pk if self.instance else None) # Exclude current instance if editing

        # Sum up occupants for pending bookings in the period
        total_pending_occupants = sum(b.num_occupants for b in overlapping_pending)

        # Calculate remaining capacity
        remaining_capacity = house.total_units - total_confirmed_occupants

        if num_occupants > remaining_capacity:
            raise serializers.ValidationError(f"Not enough confirmed capacity for {num_occupants} occupants. Only {remaining_capacity} available.")

        # If there are pending requests, ensure that this new request doesn't over-subscribe the remaining capacity
        # considering both confirmed and pending.
        # This is a more complex check, as it depends on which pending requests might be approved.
        # For simplicity, let's ensure that the sum of (confirmed + current request + all pending) doesn't exceed total_units.
        # A more sophisticated system might involve a queue or more complex scheduling.
        if (total_confirmed_occupants + total_pending_occupants + num_occupants) > house.total_units:
             raise serializers.ValidationError(f"This booking would exceed the total capacity of {house.total_units} units, considering existing confirmed and pending requests.")

        return data

class FavoriteHouseSerializer(serializers.ModelSerializer):
    house_name = serializers.ReadOnlyField(source='house.name')
    house_address = serializers.ReadOnlyField(source='house.location.address')
    house_image_url = serializers.SerializerMethodField()

    class Meta:
        model = FavoriteHouse
        fields = ['id', 'house', 'house_name', 'house_address', 'house_image_url', 'created_at']
        read_only_fields = ['user', 'created_at']

    def get_house_image_url(self, obj) -> str | None:
        image = obj.house.images.first()
        if image:
            if image.image_file:
                image_url = image.image_file.url
                request = self.context.get('request')
                return request.build_absolute_uri(image_url) if request else image_url
            return image.image or None
        return None

class NotificationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Notification
        fields = ['id', 'title', 'message', 'is_read', 'created_at']
        read_only_fields = ['user', 'created_at']


class MessageSerializer(serializers.ModelSerializer):
    sender_email = serializers.ReadOnlyField(source='sender.email')
    recipient_email = serializers.ReadOnlyField(source='recipient.email')
    recipient = serializers.PrimaryKeyRelatedField(queryset=get_user_model().objects.all())

    class Meta:
        model = Message
        fields = ['id', 'sender', 'sender_email', 'recipient', 'recipient_email', 'content', 'is_read', 'created_at']
        read_only_fields = ['id', 'sender', 'sender_email', 'recipient_email', 'is_read', 'created_at']

    def validate_content(self, value):
        value = value.strip()
        if not value:
            raise serializers.ValidationError('Message cannot be empty.')
        return value


class LightHouseSerializer(serializers.ModelSerializer):
    """Lightweight serializer for home/tab listing."""
    thumbnail = serializers.SerializerMethodField()

    class Meta:
        model = FactHouse
        fields = ['id', 'name', 'price', 'available_units', 'thumbnail']

    def get_thumbnail(self, obj):
        first = obj.images.first()
        return first.image if first else None
