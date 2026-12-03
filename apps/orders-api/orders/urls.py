from django.urls import path

from . import views

urlpatterns = [
    path("health", views.health, name="health"),
    path("orders", views.get_orders, name="get_orders"),
]
