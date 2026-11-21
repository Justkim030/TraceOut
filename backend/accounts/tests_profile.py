from django.contrib.auth import get_user_model
from django.test import TestCase
from rest_framework.test import APIClient

from accounts.models import Profile


class UserProfileAPITests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = get_user_model().objects.create_user(
            username='profile-user',
            email='profile@example.test',
            password='securepass123',
            first_name='Before',
        )

    def test_me_requires_authentication(self):
        response = self.client.get('/api/v1/users/me/')
        self.assertEqual(response.status_code, 401)

    def test_me_get_and_patch(self):
        self.client.force_authenticate(self.user)

        get_response = self.client.get('/api/v1/users/me/')
        self.assertEqual(get_response.status_code, 200)
        self.assertEqual(get_response.data['email'], 'profile@example.test')
        self.assertEqual(get_response.data['role'], Profile.RENTER)

        patch_response = self.client.patch(
            '/api/v1/users/me/',
            {'first_name': 'Updated', 'phone': '+254712345678'},
            format='json',
        )

        self.assertEqual(patch_response.status_code, 200)
        self.assertEqual(patch_response.data['first_name'], 'Updated')
        self.assertEqual(patch_response.data['phone'], '+254712345678')
        self.user.refresh_from_db()
        self.assertEqual(self.user.first_name, 'Updated')
        self.assertEqual(self.user.profile.phone, '+254712345678')
