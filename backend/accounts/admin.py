from django.contrib import admin
from django.contrib.auth.models import User
from .models import Profile
from django.contrib import admin

# The built-in User model is already registered with the admin by Django's
# auth app (using `auth.UserAdmin`). Avoid re-registering it here which
# causes an AlreadyRegistered exception on startup. If you need a custom
# admin for a custom user model, register that model or subclass UserAdmin.


@admin.register(Profile)
class ProfileAdmin(admin.ModelAdmin):
    list_display = ('user', 'role', 'phone')
    list_filter = ('role',)
    search_fields = ('user__username', 'user__email', 'phone')

