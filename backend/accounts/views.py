from rest_framework import status
from rest_framework.decorators import api_view, permission_classes, throttle_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle
from rest_framework.generics import GenericAPIView
from rest_framework_simplejwt.tokens import RefreshToken
from drf_spectacular.utils import OpenApiParameter, extend_schema, inline_serializer
from rest_framework import serializers
from .serializers import (
    AuthTokenResponseSerializer,
    UserMeSerializer,
    UserRegistrationSerializer,
    UserLoginSerializer,
)
from django.contrib.auth import get_user_model
from django.contrib.auth.tokens import default_token_generator
from django.utils.http import urlsafe_base64_encode, urlsafe_base64_decode
from django.utils.encoding import force_bytes, force_str
from django.conf import settings
from config.email import queue_email
from datetime import timedelta
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError

User = get_user_model()


class UserMeThrottle(ScopedRateThrottle):
    scope = 'user_me'


def _issue_tokens(user, remember_me=False):
    refresh = RefreshToken.for_user(user)
    if remember_me:
        refresh.set_exp(claim='exp', lifetime=timedelta(days=30))
        refresh.set_iat(claim='iat')
    return refresh


@extend_schema(request=UserRegistrationSerializer, responses={201: AuthTokenResponseSerializer})
@api_view(['POST'])
@permission_classes([AllowAny])
def register(request):
    serializer = UserRegistrationSerializer(data=request.data)
    if serializer.is_valid():
        user = serializer.save()
        remember_me = serializer.validated_data.get('remember_me', False)
        refresh = _issue_tokens(user, remember_me=remember_me)
        return Response({
            'access': str(refresh.access_token),
            'refresh': str(refresh),
            'user_id': user.id,
            'role': user.profile.role,
        }, status=status.HTTP_201_CREATED)
    return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


@extend_schema(request=UserLoginSerializer, responses={200: AuthTokenResponseSerializer})
@api_view(['POST'])
@permission_classes([AllowAny])
def login(request):
    serializer = UserLoginSerializer(data=request.data)
    if serializer.is_valid():
        user = serializer.validated_data['user']
        remember_me = serializer.validated_data.get('remember_me', False)
        refresh = _issue_tokens(user, remember_me=remember_me)
        return Response({
            'access': str(refresh.access_token),
            'refresh': str(refresh),
            'user_id': user.id,
            'is_staff': user.is_staff,
            'role': user.profile.role,
        }, status=status.HTTP_200_OK)

    return Response(
        {'detail': serializer.errors},
        status=status.HTTP_400_BAD_REQUEST,
    )

@extend_schema(
    request=inline_serializer(
        name='PasswordResetRequest',
        fields={'email': serializers.EmailField()},
    ),
    responses={200: inline_serializer(name='PasswordResetResponse', fields={'detail': serializers.CharField()})},
)
@api_view(['POST'])
@permission_classes([AllowAny])
def password_reset_request(request):
    email = request.data.get('email')
    if not email:
        return Response({'detail': 'Email is required.'}, status=status.HTTP_400_BAD_REQUEST)
    
    try:
        user = User.objects.get(email=email)
    except User.DoesNotExist:
        return Response({'detail': 'If the email exists, a reset link will be sent.'}, status=status.HTTP_200_OK)
    
    token = default_token_generator.make_token(user)
    uid = urlsafe_base64_encode(force_bytes(user.pk))
    reset_link = f"{settings.FRONTEND_BASE_URL}/reset-password?uid={uid}&token={token}"
    
    queue_email(
        'Password Reset Request',
        f'Click the link to reset your password: {reset_link}',
        [email],
    )
    
    return Response({'detail': 'If the email exists, a reset link will be sent.'}, status=status.HTTP_200_OK)


@extend_schema(
    parameters=[
        OpenApiParameter('uidb64', str, OpenApiParameter.PATH),
        OpenApiParameter('token', str, OpenApiParameter.PATH),
    ],
    request=inline_serializer(
        name='PasswordResetConfirmRequest',
        fields={'new_password': serializers.CharField(write_only=True)},
    ),
    responses={200: inline_serializer(name='PasswordResetConfirmResponse', fields={'detail': serializers.CharField()})},
)
@api_view(['POST'])
@permission_classes([AllowAny])
def password_reset_confirm(request, uidb64, token):
    try:
        uid = force_str(urlsafe_base64_decode(uidb64))
        user = User.objects.get(pk=uid)
    except (ValueError, User.DoesNotExist, TypeError, OverflowError):
        return Response({'detail': 'Invalid reset link.'}, status=status.HTTP_400_BAD_REQUEST)
    
    if not default_token_generator.check_token(user, token):
        return Response({'detail': 'Invalid or expired token.'}, status=status.HTTP_400_BAD_REQUEST)
    
    new_password = request.data.get('new_password')
    if not new_password:
        return Response({'detail': 'Password is required.'}, status=status.HTTP_400_BAD_REQUEST)
    try:
        validate_password(new_password, user=user)
    except DjangoValidationError as exc:
        return Response({'new_password': exc.messages}, status=status.HTTP_400_BAD_REQUEST)
    
    user.set_password(new_password)
    user.save()
    
    return Response({'detail': 'Password reset successfully.'}, status=status.HTTP_200_OK)


@extend_schema(
    request=inline_serializer(
        name='DeleteAccountRequest',
        fields={'password': serializers.CharField(write_only=True)},
    ),
    responses={204: None},
)
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def delete_account(request):
    password = request.data.get('password')
    if not password:
        return Response({'detail': 'Password is required.'}, status=status.HTTP_400_BAD_REQUEST)

    user = request.user
    if not user.check_password(password):
        return Response({'detail': 'Incorrect password.'}, status=status.HTTP_400_BAD_REQUEST)

    user.delete()
    return Response(status=status.HTTP_204_NO_CONTENT)


class UserMeView(GenericAPIView):
    serializer_class = UserMeSerializer
    permission_classes = [IsAuthenticated]
    throttle_classes = [UserMeThrottle]

    def get(self, request):
        return Response(self.get_serializer(request.user).data)

    def patch(self, request):
        serializer = self.get_serializer(request.user, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(self.get_serializer(request.user).data)
