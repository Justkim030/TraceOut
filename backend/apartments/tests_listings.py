from django.contrib.auth import get_user_model
from django.test import TestCase, override_settings
from rest_framework.test import APIClient

from accounts.models import Profile
from apartments.models import DimensionCategory, DimensionLocation, FactHouse


class ListingAPITests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.category = DimensionCategory.objects.create(name='Bedsitter')

    def make_listing(self, name, latitude, longitude, **kwargs):
        location = DimensionLocation.objects.create(
            address=f'{name} address',
            latitude=latitude,
            longitude=longitude,
        )
        return FactHouse.objects.create(
            name=name,
            category=self.category,
            location=location,
            price=8500,
            available_units=1,
            total_units=1,
            status=FactHouse.STATUS_PUBLISHED,
            is_verified=True,
            contact_phone='+254712345678',
            **kwargs,
        )

    def test_geo_filter_returns_nearest_first(self):
        farther = self.make_listing('Farther', 0, 0.02)
        nearer = self.make_listing('Nearer', 0, 0.01)

        response = self.client.get('/api/v1/houses/?lat=0&lng=0&radius_km=4')

        self.assertEqual(response.status_code, 200)
        results = response.data['results']
        self.assertEqual([item['id'] for item in results], [nearer.id, farther.id])
        self.assertLess(results[0]['distance_km'], results[1]['distance_km'])

    def test_geo_filter_requires_all_parameters(self):
        response = self.client.get('/api/v1/houses/?lat=0&lng=0')

        self.assertEqual(response.status_code, 400)

    @override_settings(CONTACT_DETAILS_AUTHENTICATED_ONLY=True)
    def test_contact_is_hidden_from_anonymous_and_visible_to_authenticated(self):
        house = self.make_listing('Contact test', 0, 0)

        anonymous_response = self.client.get(f'/api/v1/houses/{house.id}/')
        self.assertEqual(anonymous_response.data['contact_phone'], None)

        user = get_user_model().objects.create_user(username='renter', password='securepass123')
        self.client.force_authenticate(user)
        authenticated_response = self.client.get(f'/api/v1/houses/{house.id}/')
        self.assertEqual(authenticated_response.data['contact_phone'], '+254712345678')

    def test_landlord_can_manage_only_owned_listings(self):
        landlord = get_user_model().objects.create_user(username='landlord', password='securepass123')
        landlord.profile.role = Profile.LANDLORD
        landlord.profile.save()
        other_landlord = get_user_model().objects.create_user(username='other-landlord', password='securepass123')
        other_landlord.profile.role = Profile.LANDLORD
        other_landlord.profile.save()
        own_listing = self.make_listing('Owned', 0, 0, owner=landlord)
        other_listing = self.make_listing('Not owned', 0, 0, owner=other_landlord)
        self.client.force_authenticate(landlord)

        own_response = self.client.patch(
            f'/api/v1/houses/{own_listing.id}/',
            {'price': '9000.00'},
            format='json',
        )
        other_response = self.client.patch(
            f'/api/v1/houses/{other_listing.id}/',
            {'price': '9000.00'},
            format='json',
        )

        self.assertEqual(own_response.status_code, 200)
        self.assertIn(other_response.status_code, (403, 404))

