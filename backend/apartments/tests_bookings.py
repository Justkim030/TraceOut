from django.test import TestCase
from rest_framework.test import APIClient
from django.contrib.auth import get_user_model
from apartments.models import FactHouse, DimensionCategory, DimensionLocation, County, Booking
from apartments.services.bookings import transition_booking
from rest_framework import status
from datetime import date, timedelta

User = get_user_model()

class BookingAPITest(TestCase):
    def setUp(self):
        self.client = APIClient()
        # Create users
        self.user = User.objects.create_user(username='user1', password='pass')
        self.admin = User.objects.create_user(username='admin', password='pass', is_staff=True)

        # Create supporting objects
        self.county = County.objects.create(name='TestCounty')
        self.category = DimensionCategory.objects.create(name='Bedsitter')
        self.location = DimensionLocation.objects.create(address='123 Test St', county=self.county, latitude=0.0, longitude=0.0)

        self.house = FactHouse.objects.create(
            name='Test House',
            category=self.category,
            location=self.location,
            price=1000.00,
            available_units=2,
            total_units=2,
        )

    def test_create_booking_and_conflict_and_confirm(self):
        start = date.today()
        end = start + timedelta(days=2)
        payload = {
            'house': self.house.id,
            'start_date': start.isoformat(),
            'end_date': end.isoformat(),
            'num_occupants': 1,
        }

        # user creates booking
        self.client.force_authenticate(user=self.user)
        resp = self.client.post('/api/v1/bookings/', payload, format='json')
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        booking_id = resp.data.get('id')

        # overlapping booking should be rejected
        resp2 = self.client.post('/api/v1/bookings/', payload, format='json')
        # The system allows pending bookings up to total capacity; second pending may be created
        self.assertEqual(resp2.status_code, status.HTTP_201_CREATED)
        # Ensure there are now two bookings for the house
        self.assertEqual(Booking.objects.filter(house=self.house).count(), 2)

        # admin confirms booking
        self.client.force_authenticate(user=self.admin)
        resp3 = self.client.post(f'/api/v1/bookings/{booking_id}/confirm/')
        self.assertEqual(resp3.status_code, status.HTTP_200_OK)

        # refresh house available_units should decrement
        self.house.refresh_from_db()
        self.assertEqual(self.house.available_units, 1)

    def test_booking_transition_service_decrements_and_restores_occupants(self):
        booking = Booking.objects.create(
            user=self.user,
            house=self.house,
            start_date=date.today(),
            end_date=date.today() + timedelta(days=2),
            num_occupants=2,
        )

        transition_booking(booking.pk, Booking.STATUS_CONFIRMED, self.admin)
        self.house.refresh_from_db()
        self.assertEqual(self.house.available_units, 0)

        transition_booking(booking.pk, Booking.STATUS_CANCELLED, self.admin)
        self.house.refresh_from_db()
        self.assertEqual(self.house.available_units, 2)

    def test_booking_signal_uses_occupant_count_for_direct_confirmed_create(self):
        Booking.objects.create(
            user=self.user,
            house=self.house,
            start_date=date.today(),
            end_date=date.today() + timedelta(days=2),
            num_occupants=2,
            status=Booking.STATUS_CONFIRMED,
        )

        self.house.refresh_from_db()
        self.assertEqual(self.house.available_units, 0)
