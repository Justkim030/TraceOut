import secrets

from django.conf import settings
from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand, CommandError


class Command(BaseCommand):
    help = 'Create temporary renter, landlord, and admin accounts for local PWA testing.'

    def handle(self, *args, **options):
        if not settings.DEBUG:
            raise CommandError('Demo users can only be created when DJANGO_DEBUG=True.')

        User = get_user_model()
        suffix = secrets.token_hex(3)
        accounts = (
            ('renter', f'tester-{suffix}@staynest.local', False),
            ('landlord', f'landlord-{suffix}@staynest.local', False),
            ('admin', f'admin-{suffix}@staynest.local', True),
        )
        for role, email, is_staff in accounts:
            password = secrets.token_urlsafe(18)
            user = User.objects.create_user(
                username=f'{role}-{suffix}',
                email=email,
                password=password,
                is_staff=is_staff,
            )
            user.profile.role = 'admin' if is_staff else role
            user.profile.save(update_fields=['role'])
            self.stdout.write(f'{role.title()} test account')
            self.stdout.write(f'  Email: {email}')
            self.stdout.write(f'  Password: {password}')
