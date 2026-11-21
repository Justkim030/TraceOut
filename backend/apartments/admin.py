from django.contrib import admin
from .models import (
	FactHouse, County, DimensionCategory, DimensionLocation, HouseImage, Booking,
	FavoriteHouse, Notification,
)
from .services.bookings import BookingTransitionError, transition_booking



@admin.register(Booking)
class BookingAdmin(admin.ModelAdmin):
	list_display = ('id', 'user', 'house', 'num_occupants', 'start_date', 'end_date', 'status', 'created_at')
	list_filter = ('status', 'start_date', 'end_date')
	search_fields = ('user__email', 'house__name', 'house__location__address') # Added address
	actions = ['confirm_bookings']

	def confirm_bookings(self, request, queryset):
		processed = 0
		for booking in queryset:
			if booking.status == Booking.STATUS_CONFIRMED:
				continue
			try:
				transition_booking(booking.pk, Booking.STATUS_CONFIRMED, request.user)
				processed += 1
			except BookingTransitionError as exc:
				self.message_user(request, f'Booking {booking.id}: {exc}', level='ERROR')
		if processed:
			self.message_user(request, f'{processed} booking(s) confirmed.')

	confirm_bookings.short_description = 'Confirm selected bookings'

	def has_add_permission(self, request):
		return False

	def has_delete_permission(self, request, obj=None):
		return False

@admin.register(FavoriteHouse) # Register FavoriteHouse
class FavoriteHouseAdmin(admin.ModelAdmin):
    list_display = ('user', 'house', 'created_at')
    list_filter = ('created_at', 'house__category', 'house__location__county')
    search_fields = ('user__email', 'house__name', 'house__location__address')
    raw_id_fields = ('user', 'house') # Useful for selecting related objects

@admin.register(Notification) # Register Notification
class NotificationAdmin(admin.ModelAdmin):
    list_display = ('user', 'title', 'is_read', 'created_at')
    list_filter = ('is_read', 'created_at')
    search_fields = ('user__email', 'title', 'message')
    raw_id_fields = ('user',)


admin.site.register(FactHouse)
admin.site.register(County)
admin.site.register(DimensionCategory)
admin.site.register(DimensionLocation)
admin.site.register(HouseImage)
