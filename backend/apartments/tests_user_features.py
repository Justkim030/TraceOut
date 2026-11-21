from django.contrib.auth import get_user_model
from django.test import TestCase
from rest_framework.test import APIClient

from apartments.models import DimensionCategory, DimensionLocation, FactHouse, Notification


class FavoriteAndNotificationAPITests(TestCase):
    def setUp(self):
        user_model = get_user_model()
        self.user = user_model.objects.create_user(username='feature-user', password='securepass123')
        self.other_user = user_model.objects.create_user(username='other-feature-user', password='securepass123')
        category = DimensionCategory.objects.create(name='Single Room')
        location = DimensionLocation.objects.create(address='Embu', latitude=-0.5, longitude=37.45)
        self.house = FactHouse.objects.create(
            name='Verified Listing',
            category=category,
            location=location,
            price=8000,
            available_units=1,
            total_units=1,
            status=FactHouse.STATUS_PUBLISHED,
            is_verified=True,
        )
        self.client = APIClient()

    def test_favorites_are_scoped_to_the_owner(self):
        self.client.force_authenticate(self.user)
        created = self.client.post('/api/v1/favorites/', {'house': self.house.id}, format='json')
        self.assertEqual(created.status_code, 201)
        favorite_id = created.data['id']

        self.client.force_authenticate(self.other_user)
        self.assertEqual(self.client.get('/api/v1/favorites/').data, [])
        self.assertEqual(self.client.delete(f'/api/v1/favorites/{favorite_id}/').status_code, 404)

    def test_notifications_are_scoped_and_owner_can_mark_read(self):
        own_notification = Notification.objects.create(user=self.user, title='Booking', message='Your booking changed.')
        other_notification = Notification.objects.create(
            user=self.other_user,
            title='Private',
            message='Not for this user.',
        )
        self.client.force_authenticate(self.user)

        listing = self.client.get('/api/v1/notifications/')
        marked = self.client.post(f'/api/v1/notifications/{own_notification.id}/mark_as_read/')
        other_response = self.client.post(
            f'/api/v1/notifications/{other_notification.id}/mark_as_read/'
        )

        self.assertEqual([item['id'] for item in listing.data], [own_notification.id])
        self.assertEqual(marked.status_code, 200)
        self.assertEqual(other_response.status_code, 404)
        own_notification.refresh_from_db()
        self.assertTrue(own_notification.is_read)
