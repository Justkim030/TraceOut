from django.db import models

# Create your models here.
from django.conf import settings
from django.db import models


class Profile(models.Model):
    RENTER = 'renter'
    LANDLORD = 'landlord'
    ADMIN = 'admin'
    ROLE_CHOICES = [
        (RENTER, 'Renter'),
        (LANDLORD, 'Landlord/Agent'),
        (ADMIN, 'Admin'),
    ]

    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='profile')
    role = models.CharField(max_length=20, choices=ROLE_CHOICES, default=RENTER)
    phone = models.CharField(max_length=32, blank=True)

    def __str__(self):
        return f'{self.user} ({self.role})'