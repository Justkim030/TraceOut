from django.contrib.auth import get_user_model
from rest_framework import serializers
from rest_framework.authtoken.models import Token
from django.conf import settings
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db import IntegrityError, transaction

User = get_user_model()



class UserRegistrationSerializer(serializers.ModelSerializer):
    username = serializers.CharField(required=False, allow_blank=True)
    password = serializers.CharField(write_only=True, min_length=settings.PASSWORD_MIN_LENGTH)
    token = serializers.CharField(read_only=True)
    remember_me = serializers.BooleanField(required=False, default=False)

    class Meta:
        model = User
        fields = [
            'id',
            'username',
            'email',
            'first_name',
            'last_name',
            'password',
            'token',
            'remember_me',
        ]
        extra_kwargs = {
            'password': {'write_only': True},
            'first_name': {'required': False, 'allow_blank': True},
            'last_name': {'required': False, 'allow_blank': True},
        }

    def create(self, validated_data):
        username = validated_data.get('username') or ''
        if not username:
            email = validated_data.get('email', '')
            base_username = email.split('@')[0] if email else ''
            username = base_username
            counter = 1
            while User.objects.filter(username=username).exists():
                username = f'{base_username}{counter}'
                counter += 1

        try:
            with transaction.atomic():
                user = User.objects.create_user(
                    username=username,
                    email=validated_data.get('email', ''),
                    first_name=validated_data.get('first_name', ''),
                    last_name=validated_data.get('last_name', ''),
                    password=validated_data.get('password', ''),
                )
                Token.objects.create(user=user)
        except IntegrityError as exc:
            raise serializers.ValidationError({'username': ['A user with this username already exists.']})

        return user

    def validate_password(self, value):
        try:
            validate_password(value)
        except DjangoValidationError as exc:
            raise serializers.ValidationError(exc.messages) from exc
        return value

    def to_representation(self, instance):
        representation = super().to_representation(instance)
        token = Token.objects.get(user=instance)
        representation['token'] = token.key
        representation['is_staff'] = instance.is_staff
        return representation



class UserLoginSerializer(serializers.Serializer):
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True)
    remember_me = serializers.BooleanField(required=False, default=False)
    token = serializers.CharField(read_only=True)
    user_id = serializers.IntegerField(read_only=True)
    is_staff = serializers.BooleanField(read_only=True)
    
    def validate(self, data):
        email = data.get('email')
        password = data.get('password')

        if not email or not password:
            raise serializers.ValidationError('Must include both email and password.')

        try:
            user = User.objects.get(email=email)
        except User.DoesNotExist:
            raise serializers.ValidationError('Unable to log in with provided credentials.')

        if not user.check_password(password):
            raise serializers.ValidationError('Unable to log in with provided credentials.')
        if not user.is_active:
            raise serializers.ValidationError('User account is disabled.')

        data['user'] = user
        data['is_staff'] = user.is_staff
        return data


class UserMeSerializer(serializers.Serializer):
    id = serializers.IntegerField(read_only=True)
    username = serializers.CharField(read_only=True)
    email = serializers.EmailField(read_only=True)
    first_name = serializers.CharField(required=False, allow_blank=True, max_length=150)
    last_name = serializers.CharField(required=False, allow_blank=True, max_length=150)
    phone = serializers.CharField(required=False, allow_blank=True, max_length=32)
    role = serializers.CharField(source='profile.role', read_only=True)

    def to_representation(self, instance):
        data = super().to_representation(instance)
        data['phone'] = instance.profile.phone
        return data

    def update(self, instance, validated_data):
        phone = validated_data.pop('phone', None)
        for field in ('first_name', 'last_name'):
            if field in validated_data:
                setattr(instance, field, validated_data[field])
        if validated_data:
            instance.save(update_fields=[*validated_data.keys()])
        if phone is not None:
            instance.profile.phone = phone
            instance.profile.save(update_fields=['phone'])
        return instance


class AuthTokenResponseSerializer(serializers.Serializer):
    access = serializers.CharField()
    refresh = serializers.CharField()
    user_id = serializers.IntegerField()
    role = serializers.ChoiceField(choices=['renter', 'landlord', 'admin'])
    is_staff = serializers.BooleanField(required=False)
