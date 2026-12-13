from django.urls import path
from . import consumers

websocket_urlpatterns = [
    path('ws/houses/', consumers.HouseConsumer.as_asgi()),
    path('ws/messages/<int:contact_id>/', consumers.MessageConsumer.as_asgi()),
]