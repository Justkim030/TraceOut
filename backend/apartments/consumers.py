import json
from channels.generic.websocket import AsyncWebsocketConsumer
from channels.db import database_sync_to_async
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
        text_data_json = json.loads(text_data)
        house_id = text_data_json.get('house_id')
        await self.channel_layer.group_send(
            "houses",
            {
                'type': 'house_update',
                'house_id': house_id
            }
        )

    async def house_update(self, event):
        house_id = event['house_id']
        await self.send(text_data=json.dumps({
            'house_id': house_id
        }))