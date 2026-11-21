from django.db import transaction
from django.db.models import F

from apartments.models import Booking, BookingAudit, FactHouse, Notification


class BookingTransitionError(Exception):
    pass


def _apply_inventory_transition(house, old_status, new_status, num_occupants):
    if old_status == new_status:
        return
    if old_status != Booking.STATUS_CONFIRMED and new_status == Booking.STATUS_CONFIRMED:
        if house.available_units < num_occupants:
            raise BookingTransitionError(
                f'Not enough units available. Needed: {num_occupants}, Available: {house.available_units}'
            )
        FactHouse.objects.filter(pk=house.pk).update(
            available_units=F('available_units') - num_occupants
        )
    elif old_status == Booking.STATUS_CONFIRMED and new_status == Booking.STATUS_CANCELLED:
        FactHouse.objects.filter(pk=house.pk).update(
            available_units=F('available_units') + num_occupants
        )
    elif old_status == Booking.STATUS_CONFIRMED:
        raise BookingTransitionError(f'Unsupported booking transition: {old_status} to {new_status}')


def synchronize_booking_inventory(instance, old_status, new_status):
    if old_status == new_status:
        return
    with transaction.atomic():
        house = FactHouse.objects.select_for_update().get(pk=instance.house_id)
        _apply_inventory_transition(house, old_status, new_status, instance.num_occupants)


def transition_booking(booking_id, new_status, performed_by=None):
    if new_status not in {value for value, _ in Booking.STATUS_CHOICES}:
        raise BookingTransitionError(f'Unsupported booking status: {new_status}')

    with transaction.atomic():
        booking = Booking.objects.select_for_update().get(pk=booking_id)
        old_status = booking.status
        if old_status == new_status:
            return booking
        if (old_status, new_status) not in {
            (Booking.STATUS_PENDING, Booking.STATUS_CONFIRMED),
            (Booking.STATUS_PENDING, Booking.STATUS_CANCELLED),
            (Booking.STATUS_CONFIRMED, Booking.STATUS_CANCELLED),
        }:
            raise BookingTransitionError(f'Unsupported booking transition: {old_status} to {new_status}')

        house = FactHouse.objects.select_for_update().get(pk=booking.house_id)
        _apply_inventory_transition(house, old_status, new_status, booking.num_occupants)
        Booking.objects.filter(pk=booking.pk).update(status=new_status)
        booking.status = new_status
        BookingAudit.objects.create(
            booking=booking,
            action='confirmed' if new_status == Booking.STATUS_CONFIRMED else 'cancelled',
            performed_by=performed_by,
            details=f'Booking status changed from {old_status} to {new_status}.',
        )
        if booking.user:
            action = 'confirmed' if new_status == Booking.STATUS_CONFIRMED else 'cancelled'
            Notification.objects.create(
                user=booking.user,
                title=f'Your Booking for {booking.house.name} {action.title()}!',
                message=(
                    f'Your booking for {booking.house.name} from {booking.start_date} '
                    f'to {booking.end_date} has been {action}.'
                ),
            )
        return booking


def restore_inventory_after_delete(instance):
    if instance.status == Booking.STATUS_CONFIRMED:
        synchronize_booking_inventory(instance, Booking.STATUS_CONFIRMED, Booking.STATUS_CANCELLED)
