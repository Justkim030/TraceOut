from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import (
    FactHouseViewSet, CountyViewSet, DimensionLocationViewSet, DimensionCategoryViewSet,
    BookingViewSet, MessageViewSet,
)
from .views import FavoriteHouseViewSet, NotificationViewSet

router = DefaultRouter()
router.register(r'houses', FactHouseViewSet, basename='house')
router.register(r'counties', CountyViewSet, basename='county')
router.register(r'locations', DimensionLocationViewSet, basename='location')
router.register(r'categories', DimensionCategoryViewSet, basename='category')
router.register(r'bookings', BookingViewSet, basename='booking')
router.register(r'favorites', FavoriteHouseViewSet, basename='favorite')
router.register(r'notifications', NotificationViewSet, basename='notification')
router.register(r'messages', MessageViewSet, basename='message')

urlpatterns = [
    path('', include(router.urls)),
]