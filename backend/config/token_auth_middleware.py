from urllib.parse import parse_qs
from django.contrib.auth.models import AnonymousUser
from rest_framework.authtoken.models import Token
from asgiref.sync import sync_to_async


class TokenAuthMiddleware:
    """ASGI middleware that authenticates via a `token` querystring param.

    This middleware is an ASGI app wrapper. It sets `scope['user']` when a
    valid `token` query param is provided.
    """
    def __init__(self, inner):
        self.inner = inner

    async def __call__(self, scope, receive, send):
        # Work on a mutable copy of scope
        scope = dict(scope)
        query_string = scope.get('query_string', b'').decode()
        params = parse_qs(query_string)
        token_vals = params.get('token') or params.get('auth_token')
        token_key = token_vals[0] if token_vals else None

        if token_key:
            try:
                token = await sync_to_async(Token.objects.select_related('user').get)(key=token_key)
                scope['user'] = token.user
            except Token.DoesNotExist:
                scope['user'] = AnonymousUser()

        return await self.inner(scope, receive, send)


def TokenAuthMiddlewareStack(inner):
    return TokenAuthMiddleware(inner)
