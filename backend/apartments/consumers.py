import json
from channels.db import database_sync_to_async
from channels.generic.websocket import AsyncWebsocketConsumer
from django.contrib.auth import get_user_model
from .models import FactHouse


class HouseConsumer(AsyncWebsocketConsumer):
    async def connect(self):
        await self.channel_layer.group_add(
            "houses",
            self.channel_name
        )
        await self.accept()

    async def disconnect(self, close_code):
        await self.channel_layer.group_discard(
            "houses",
            self.channel_name
        )

    async def receive(self, text_data):
        await self.close(code=4403)

    async def house_update(self, event):
        house_id = event['house_id']
        await self.send(text_data=json.dumps({
            'house_id': house_id
        }))


class MessageConsumer(AsyncWebsocketConsumer):
    async def connect(self):
        self.user = self.scope['user']
        self.contact_id = self.scope['url_route']['kwargs']['contact_id']
        if not self.user.is_authenticated:
            await self.close(code=4401)
            return
        if not await self.can_access_contact():
            await self.close(code=4403)
            return

        low_id, high_id = sorted((self.user.id, self.contact_id))
        self.conversation_group = f'messages_{low_id}_{high_id}'
        await self.channel_layer.group_add(self.conversation_group, self.channel_name)
        await self.accept(subprotocol='staynest')
        await self.channel_layer.group_send(
            self.conversation_group,
            {'type': 'presence_update', 'user_id': self.user.id, 'online': True},
        )

    async def disconnect(self, close_code):
        if hasattr(self, 'conversation_group'):
            await self.channel_layer.group_discard(self.conversation_group, self.channel_name)
            await self.channel_layer.group_send(
                self.conversation_group,
                {'type': 'presence_update', 'user_id': self.user.id, 'online': False},
            )

    @database_sync_to_async
    def can_access_contact(self):
        User = get_user_model()
        try:
            contact = User.objects.select_related('profile').get(pk=self.contact_id)
        except User.DoesNotExist:
            return False
        user_role = 'admin' if self.user.is_staff or self.user.is_superuser else self.user.profile.role
        contact_role = 'admin' if contact.is_staff or contact.is_superuser else contact.profile.role
        return user_role != contact_role

    async def message_update(self, event):
        await self.send(text_data=json.dumps({
            'type': 'message',
            'message_id': event['message_id'],
        }))

    async def presence_update(self, event):
        if event['user_id'] != self.user.id:
            await self.send(text_data=json.dumps({
                'type': 'presence',
                'user_id': event['user_id'],
                'online': event['online'],
            }))