from django.contrib.auth.models import AnonymousUser
from rest_framework.authtoken.models import Token
from asgiref.sync import sync_to_async
from rest_framework.exceptions import AuthenticationFailed
from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework_simplejwt.exceptions import InvalidToken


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
        subprotocols = scope.get('subprotocols', [])
        token_key = subprotocols[1] if len(subprotocols) > 1 and subprotocols[0] == 'staynest' else None

        if token_key:
            try:
                token = await sync_to_async(Token.objects.select_related('user').get)(key=token_key)
                scope['user'] = token.user
            except Token.DoesNotExist:
                try:
                    jwt_auth = JWTAuthentication()
                    validated_token = await sync_to_async(jwt_auth.get_validated_token)(token_key)
                    scope['user'] = await sync_to_async(jwt_auth.get_user)(validated_token)
                except (InvalidToken, AuthenticationFailed):
                    scope['user'] = AnonymousUser()

        return await self.inner(scope, receive, send)


def TokenAuthMiddlewareStack(inner):
    return TokenAuthMiddleware(inner)
