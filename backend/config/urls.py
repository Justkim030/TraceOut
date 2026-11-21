from django.contrib import admin
from django.urls import path, include
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerView
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView, TokenBlacklistView
from accounts import views as accounts_views
from .health import health

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/v1/', include('apartments.urls')),
    path('api/schema/', SpectacularAPIView.as_view(), name='schema'),
    path('api/docs/', SpectacularSwaggerView.as_view(url_name='schema'), name='swagger-ui'),
    path('api/v1/auth/register/', accounts_views.register, name='register'),
    path('api/v1/auth/login/', accounts_views.login, name='login'),
    path('api/v1/auth/', include('accounts.urls')),
    path('api/v1/users/me/', accounts_views.UserMeView.as_view(), name='user_me'),
    path('api/v1/auth/token/', TokenObtainPairView.as_view(), name='token_obtain_pair'),
    path('api/v1/auth/token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    path('api/v1/auth/token/blacklist/', TokenBlacklistView.as_view(), name='token_blacklist'),
    path('health/', health, name='health'),
]