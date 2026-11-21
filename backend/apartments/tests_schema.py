import json

from django.test import TestCase
from rest_framework.test import APIClient


class OpenAPISchemaTests(TestCase):
    def test_schema_documents_versioned_api_and_user_profile(self):
        response = APIClient().get(
            '/api/schema/',
            HTTP_ACCEPT='application/vnd.oai.openapi+json',
        )

        self.assertEqual(response.status_code, 200)
        schema = json.loads(response.content)
        self.assertEqual(schema['info']['title'], 'StayNest API')
        self.assertIn('/api/v1/users/me/', schema['paths'])
        self.assertIn('get', schema['paths']['/api/v1/users/me/'])
        self.assertIn('patch', schema['paths']['/api/v1/users/me/'])
