from django.apps import AppConfig


class ApartmentsConfig(AppConfig):
    name = 'apartments'

    def ready(self):
        # Import signal handlers
        from . import signals  # noqa: F401
