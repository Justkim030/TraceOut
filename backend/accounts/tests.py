from django.test import TestCase
from django.contrib.auth import get_user_model
from rest_framework.test import APIClient
from rest_framework.authtoken.models import Token
import json

User = get_user_model()

class AuthAPITests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.register_url = '/api/v1/auth/register/'
        self.login_url = '/api/v1/auth/login/'
        
    def test_user_registration_success(self):
        """Test successful user registration"""
        data = {
            'username': 'testuser',
            'email': 'test@example.com',
            'password': 'securepass123',
            'first_name': 'Test',
            'last_name': 'User'
        }
        response = self.client.post(self.register_url, data, format='json')
        self.assertEqual(response.status_code, 201)
        self.assertIn('access', response.json())
        self.assertIn('refresh', response.json())
        self.assertIn('user_id', response.json())
        self.assertTrue(User.objects.filter(username='testuser').exists())
        
    def test_user_registration_duplicate_username(self):
        """Test registration with duplicate username"""
        # Create first user
        User.objects.create_user(
            username='testuser',
            email='test@example.com',
            password='securepass123',
            first_name='Test',
            last_name='User'
        )
        
        # Try to register with same username
        data = {
            'username': 'testuser',
            'email': 'test2@example.com',
            'password': 'securepass123',
            'first_name': 'Test2',
            'last_name': 'User2'
        }
        response = self.client.post(self.register_url, data, format='json')
        self.assertEqual(response.status_code, 400)
        self.assertIn('username', response.json())
        
    def test_user_registration_missing_fields(self):
        """Test registration with missing optional fields - should still succeed"""
        data = {
            'email': 'test2@example.com',
            'password': 'securepass123'
        }
        response = self.client.post(self.register_url, data, format='json')
        self.assertEqual(response.status_code, 201)
        self.assertTrue(User.objects.filter(email='test2@example.com').exists())
        
    def test_user_login_success(self):
        """Test successful user login"""
        # Create user first
        user = User.objects.create_user(
            username='testuser',
            email='test@example.com',
            password='securepass123',
            first_name='Test',
            last_name='User'
        )
        
        # Test login
        data = {
            'email': 'test@example.com',
            'password': 'securepass123'
        }
        response = self.client.post(self.login_url, data, format='json')
        self.assertEqual(response.status_code, 200)
        self.assertIn('access', response.json())
        self.assertIn('refresh', response.json())
        self.assertIn('user_id', response.json())
        self.assertEqual(response.json()['user_id'], user.id)
        
    def test_user_login_invalid_credentials(self):
        """Test login with invalid credentials"""
        # Create user
        User.objects.create_user(
            username='testuser',
            email='test@example.com',
            password='securepass123',
            first_name='Test',
            last_name='User'
        )
        
        # Test with wrong password
        data = {
            'email': 'test@example.com',
            'password': 'wrongpassword'
        }
        response = self.client.post(self.login_url, data, format='json')
        self.assertEqual(response.status_code, 400)
        self.assertIn('detail', response.json())
        self.assertIn('non_field_errors', response.json()['detail'])
        
    def test_user_login_nonexistent_email(self):
        """Test login with nonexistent email"""
        data = {
            'email': 'nonexistent@example.com',
            'password': 'anypassword'
        }
        response = self.client.post(self.login_url, data, format='json')
        self.assertEqual(response.status_code, 400)
        self.assertIn('detail', response.json())
        self.assertIn('non_field_errors', response.json()['detail'])