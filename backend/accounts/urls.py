from django.urls import path
from . import views

urlpatterns = [
    path('password-reset/', views.password_reset_request, name='password_reset_request'),
    path('password-reset-confirm/<uidb64>/<token>/', views.password_reset_confirm, name='password_reset_confirm'),
    path('account/delete/', views.delete_account, name='delete_account'),
]