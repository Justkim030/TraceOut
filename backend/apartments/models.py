from django.db import models
from django.core.validators import MinValueValidator, MaxValueValidator
from django.contrib.auth import get_user_model


class County(models.Model):
    name = models.CharField(max_length=100, unique=True)

    def __str__(self):
        return self.name


class DimensionCategory(models.Model):
    name = models.CharField(max_length=50, unique=True)

    def __str__(self):
        return self.name


class DimensionLocation(models.Model):
    address = models.CharField(max_length=255)
    county = models.ForeignKey(County, on_delete=models.SET_NULL, null=True, blank=True)
    landmark = models.CharField(max_length=255, blank=True)
    amenities = models.JSONField(default=list, blank=True)

    latitude = models.FloatField(
        db_index=True,
        validators=[MinValueValidator(-90.0), MaxValueValidator(90.0)]
    )

    longitude = models.FloatField(
        db_index=True,
        validators=[MinValueValidator(-180.0), MaxValueValidator(180.0)]
    )

    def __str__(self):
        return self.address


class FactHouse(models.Model):
    STATUS_DRAFT = 'draft'
    STATUS_PUBLISHED = 'published'
    STATUS_HIDDEN = 'hidden'
    STATUS_CHOICES = [
        (STATUS_DRAFT, 'Draft'),
        (STATUS_PUBLISHED, 'Published'),
        (STATUS_HIDDEN, 'Hidden'),
    ]

    name = models.CharField(max_length=255, default="Unnamed Property", help_text="Name of the apartment, e.g., Sunny Apartments")
    category = models.ForeignKey(DimensionCategory, on_delete=models.CASCADE)
    location = models.ForeignKey(DimensionLocation, on_delete=models.CASCADE)
    owner = models.ForeignKey(
        get_user_model(), on_delete=models.SET_NULL, null=True, blank=True, related_name='rental_listings'
    )
    price = models.DecimalField(
        max_digits=10,
        decimal_places=2,
        validators=[MinValueValidator(0)],
    )
    available_units = models.IntegerField(
        validators=[MinValueValidator(0)]
    )
    total_units = models.IntegerField(
        validators=[MinValueValidator(0)]
    )
    description = models.TextField(blank=True)
    has_gas = models.BooleanField(default=False)
    has_water = models.BooleanField(default=False)
    has_electricity = models.BooleanField(default=False)
    contact_phone = models.CharField(max_length=32, blank=True)
    contact_whatsapp = models.CharField(max_length=32, blank=True)
    contact_name = models.CharField(max_length=255, blank=True)
    source = models.CharField(max_length=255, blank=True)
    source_url = models.URLField(max_length=500, blank=True)
    verified_at = models.DateTimeField(null=True, blank=True)
    is_verified = models.BooleanField(default=False)
    consent_confirmed = models.BooleanField(default=False)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default=STATUS_DRAFT, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.name} - {self.category.name} at {self.location.address}"

    @property
    def is_available(self):
        return self.available_units > 0


class HouseImage(models.Model):
    house = models.ForeignKey(FactHouse, related_name='images', on_delete=models.CASCADE)
    image = models.URLField(max_length=500, blank=True)
    image_file = models.FileField(upload_to='house_images/', blank=True, null=True)
    uploaded_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Image for {self.house.name}"


class Booking(models.Model):
    STATUS_PENDING = 'PENDING'
    STATUS_CONFIRMED = 'CONFIRMED'
    STATUS_CANCELLED = 'CANCELLED'
    STATUS_CHOICES = [
        (STATUS_PENDING, 'Pending'),
        (STATUS_CONFIRMED, 'Confirmed'),
        (STATUS_CANCELLED, 'Cancelled'),
    ]

    user = models.ForeignKey(get_user_model(), on_delete=models.SET_NULL, null=True, blank=True, db_index=True)
    house = models.ForeignKey(FactHouse, on_delete=models.CASCADE, related_name='bookings', db_index=True)
    start_date = models.DateField(db_index=True)
    end_date = models.DateField(db_index=True)
    num_occupants = models.IntegerField(default=1, validators=[MinValueValidator(1)])
    move_in_date_preference = models.DateField(null=True, blank=True)
    notes = models.TextField(blank=True)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default=STATUS_PENDING, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        indexes = [
            models.Index(fields=['user', 'status']),
            models.Index(fields=['house', 'status']),
            models.Index(fields=['-created_at']),
        ]

    def __str__(self):
        return f"Booking {self.id} by {self.user} for {self.house} ({self.status})"

class FavoriteHouse(models.Model):
    user = models.ForeignKey(get_user_model(), on_delete=models.CASCADE, related_name='favorites', db_index=True)
    house = models.ForeignKey(FactHouse, on_delete=models.CASCADE, related_name='favorited_by', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        unique_together = ('user', 'house')

    def __str__(self):
        return f"{self.user.email} - {self.house.name}"


class Notification(models.Model):
    user = models.ForeignKey(get_user_model(), on_delete=models.CASCADE, related_name='notifications', db_index=True)
    title = models.CharField(max_length=255)
    message = models.TextField()
    is_read = models.BooleanField(default=False, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        indexes = [
            models.Index(fields=['user', '-created_at']),
            models.Index(fields=['is_read', '-created_at']),
        ]

    def __str__(self):
        return f"{self.title} for {self.user.email}"


class Message(models.Model):
    sender = models.ForeignKey(
        get_user_model(), on_delete=models.CASCADE, related_name='sent_rental_messages'
    )
    recipient = models.ForeignKey(
        get_user_model(), on_delete=models.CASCADE, related_name='received_rental_messages'
    )
    content = models.TextField(max_length=4000)
    is_read = models.BooleanField(default=False, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        ordering = ['created_at']
        indexes = [
            models.Index(fields=['sender', 'recipient', 'created_at']),
            models.Index(fields=['recipient', 'is_read']),
        ]

    def __str__(self):
        return f'Message {self.pk} from {self.sender_id} to {self.recipient_id}'


class BookingAudit(models.Model):
    """Simple audit log for booking actions."""
    booking = models.ForeignKey(Booking, on_delete=models.CASCADE, related_name='audits', null=True, blank=True)
    action = models.CharField(max_length=50)
    performed_by = models.ForeignKey(get_user_model(), on_delete=models.SET_NULL, null=True, blank=True)
    details = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Audit {self.action} on booking {self.booking_id} by {self.performed_by} at {self.created_at}"
