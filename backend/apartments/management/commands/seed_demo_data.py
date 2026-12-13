from django.conf import settings
from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand, CommandError

from apartments.models import County, DimensionCategory, DimensionLocation, FactHouse


class Command(BaseCommand):
    help = 'Create clearly labelled fake rental listings for local UI testing.'

    def handle(self, *args, **options):
        if not settings.DEBUG:
            raise CommandError('Demo listings can only be created when DJANGO_DEBUG=True.')

        county, _ = County.objects.get_or_create(name='Nairobi')
        category, _ = DimensionCategory.objects.get_or_create(name='Demo Apartment')
        User = get_user_model()
        demo_owner = User.objects.filter(
            username__startswith='landlord-',
            email__endswith='@staynest.local',
            profile__role='landlord',
        ).first()
        demo_homes = (
            ('DEMO - Garden View Studio', 18000, 1, -1.2864, 36.8172),
            ('DEMO - Courtyard One Bedroom', 26000, 2, -1.2921, 36.8219),
        )
        for name, price, units, latitude, longitude in demo_homes:
            existing = FactHouse.objects.filter(name=name).first()
            if existing:
                if demo_owner and existing.owner_id != demo_owner.id:
                    existing.owner = demo_owner
                    existing.save(update_fields=['owner', 'updated_at'])
                continue
            location = DimensionLocation.objects.create(
                address=f'DEMO ONLY - {name.removeprefix("DEMO - ")}',
                county=county,
                landmark='Demo address; not a real rental',
                latitude=latitude,
                longitude=longitude,
            )
            FactHouse.objects.create(
                name=name,
                category=category,
                location=location,
                owner=demo_owner,
                price=price,
                available_units=units,
                total_units=units,
                description='Fake local test data. This is not a real rental offer or available property.',
                status=FactHouse.STATUS_PUBLISHED,
                is_verified=True,
                consent_confirmed=True,
            )
        self.stdout.write(self.style.SUCCESS('Local demo listings are ready; they are not real properties.'))
