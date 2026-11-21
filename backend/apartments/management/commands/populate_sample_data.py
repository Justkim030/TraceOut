from django.core.management.base import BaseCommand, CommandError


class Command(BaseCommand):
    help = 'Deprecated: sample listings are not verified rental data.'

    def handle(self, *args, **options):
        raise CommandError(
            'This command no longer creates sample listings. Collect consented data and use import_rentals.'
        )
