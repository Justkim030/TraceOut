import logging

from django.db.models.signals import pre_save, post_save, post_delete
from django.dispatch import receiver
from django.core.exceptions import ObjectDoesNotExist
from .models import Booking, FactHouse
from .services.bookings import (
    BookingTransitionError,
    restore_inventory_after_delete,
    synchronize_booking_inventory,
)

logger = logging.getLogger(__name__)


@receiver(pre_save, sender=Booking)
def booking_pre_save(sender, instance, **kwargs):
    # store previous status on instance for post_save to compare
    try:
        instance._previous_status = Booking.objects.only('status').get(pk=instance.pk).status
    except ObjectDoesNotExist:
        instance._previous_status = None


@receiver(post_save, sender=Booking)
def booking_post_save(sender, instance, created, **kwargs):
    old_status = getattr(instance, '_previous_status', None)
    new_status = instance.status
    if created:
        old_status = None
    if old_status == new_status:
        return
    try:
        synchronize_booking_inventory(instance, old_status, new_status)
    except (BookingTransitionError, FactHouse.DoesNotExist):
        logger.exception('Could not synchronize inventory for booking %s', instance.pk)


@receiver(post_delete, sender=Booking)
def booking_post_delete(sender, instance, **kwargs):
    try:
        restore_inventory_after_delete(instance)
    except FactHouse.DoesNotExist:
        logger.exception('Could not restore inventory for deleted booking %s', instance.pk)
