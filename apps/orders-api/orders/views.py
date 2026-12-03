from django.http import JsonResponse
from django.views.decorators.http import require_GET

from .models import Order


@require_GET
def health(request):
    return JsonResponse({"status": "healthy", "service": "orders-api"})


@require_GET
def get_orders(request):
    orders = Order.objects.values(
        "id", "customer_name", "product", "quantity", "created_at"
    ).order_by("-created_at")

    return JsonResponse({"orders": list(orders)})
