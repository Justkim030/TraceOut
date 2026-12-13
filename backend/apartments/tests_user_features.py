from asgiref.sync import async_to_sync
from channels.testing import WebsocketCommunicator
from django.contrib.auth import get_user_model
from django.test import TestCase, TransactionTestCase
from rest_framework.test import APIClient
from rest_framework_simplejwt.tokens import RefreshToken

from apartments.models import DimensionCategory, DimensionLocation, FactHouse, Message, Notification
from config.asgi import application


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


class MessageAPITests(TestCase):
    def setUp(self):
        user_model = get_user_model()
        self.renter = user_model.objects.create_user(username='message-renter', email='renter@example.test', password='securepass123')
        self.other_renter = user_model.objects.create_user(username='message-other', email='other@example.test', password='securepass123')
        self.admin = user_model.objects.create_user(
            username='message-admin',
            email='admin@example.test',
            password='securepass123',
            is_staff=True,
        )
        self.client = APIClient()

    def test_renter_can_message_admin_and_only_read_own_thread(self):
        self.client.force_authenticate(self.renter)
        response = self.client.post(
            '/api/v1/messages/',
            {'recipient': self.admin.id, 'content': 'Is the home still available?'},
            format='json',
        )

        self.assertEqual(response.status_code, 201)
        self.assertEqual(response.data['sender'], self.renter.id)
        self.assertTrue(Notification.objects.filter(user=self.admin, title='New message').exists())
        self.assertEqual(self.client.get('/api/v1/messages/').data[0]['content'], 'Is the home still available?')
        self.assertEqual(self.client.get(f'/api/v1/messages/?contact={self.other_renter.id}').data, [])

    def test_messages_cannot_be_sent_between_non_admin_users(self):
        self.client.force_authenticate(self.renter)
        response = self.client.post(
            '/api/v1/messages/',
            {'recipient': self.other_renter.id, 'content': 'Private message'},
            format='json',
        )
        self.assertEqual(response.status_code, 400)
        self.assertEqual(Message.objects.count(), 0)

    def test_admin_can_mark_received_messages_as_read(self):
        message = Message.objects.create(
            sender=self.renter,
            recipient=self.admin,
            content='Please call me.',
        )
        self.client.force_authenticate(self.admin)
        response = self.client.post('/api/v1/messages/mark_read/', {'ids': [message.id]}, format='json')
        self.assertEqual(response.status_code, 200)
        message.refresh_from_db()
        self.assertTrue(message.is_read)


class MessageWebSocketTests(TransactionTestCase):
    def setUp(self):
        user_model = get_user_model()
        self.renter = user_model.objects.create_user(username='socket-renter', password='securepass123')
        self.admin = user_model.objects.create_user(
            username='socket-admin',
            password='securepass123',
            is_staff=True,
        )
        self.other_renter = user_model.objects.create_user(username='socket-other', password='securepass123')

    def test_jwt_authenticates_message_websocket_and_rejects_non_admin_contact(self):
        access = str(RefreshToken.for_user(self.renter).access_token)
        async_to_sync(self._check_websockets)(access)

    async def _check_websockets(self, access):
        communicator = WebsocketCommunicator(
            application,
            f'/ws/messages/{self.admin.id}/',
            subprotocols=['staynest', access],
        )
        connected, protocol = await communicator.connect()
        self.assertTrue(connected)
        self.assertEqual(protocol, 'staynest')
        await communicator.disconnect()

        invalid_contact = WebsocketCommunicator(
            application,
            f'/ws/messages/{self.other_renter.id}/',
            subprotocols=['staynest', access],
        )
        connected, close_code = await invalid_contact.connect()
        self.assertFalse(connected)
        self.assertEqual(close_code, 4403)

        query_token = WebsocketCommunicator(
            application,
            f'/ws/messages/{self.admin.id}/?token={access}',
        )
        connected, close_code = await query_token.connect()
        self.assertFalse(connected)
        self.assertEqual(close_code, 4401)


class ListingPublicationTests(TestCase):
    def setUp(self):
        user_model = get_user_model()
        self.admin = user_model.objects.create_user(
            username='publisher-admin',
            password='securepass123',
            is_staff=True,
        )
        self.renter = user_model.objects.create_user(username='publisher-renter', password='securepass123')
        category = DimensionCategory.objects.create(name='Publication Test')
        location = DimensionLocation.objects.create(address='Test address', latitude=0, longitude=0)
        self.house = FactHouse.objects.create(
            name='Draft listing',
            category=category,
            location=location,
            price=10000,
            available_units=1,
            total_units=1,
        )
        self.client = APIClient()

    def test_only_admin_can_publish_after_confirming_listing_permission(self):
        self.client.force_authenticate(self.renter)
        self.assertEqual(
            self.client.post(f'/api/v1/houses/{self.house.id}/publish/').status_code,
            403,
        )

        self.client.force_authenticate(self.admin)
        missing_consent = self.client.post(
            f'/api/v1/houses/{self.house.id}/publish/',
            {'consent_confirmed': False},
            format='json',
        )
        self.assertEqual(missing_consent.status_code, 400)

        published = self.client.post(
            f'/api/v1/houses/{self.house.id}/publish/',
            {'consent_confirmed': True},
            format='json',
        )
        self.assertEqual(published.status_code, 200)
        self.house.refresh_from_db()
        self.assertEqual(self.house.status, FactHouse.STATUS_PUBLISHED)
        self.assertTrue(self.house.is_verified)
        self.assertTrue(self.house.consent_confirmed)
