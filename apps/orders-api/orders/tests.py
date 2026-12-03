from unittest.mock import patch

from django.test import SimpleTestCase


class OrdersAPITests(SimpleTestCase):
    def test_health_endpoint(self):
        response = self.client.get("/health")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["status"], "healthy")
        self.assertEqual(response.json()["service"], "orders-api")

    @patch("orders.views.Order.objects")
    def test_get_orders(self, mock_orders):
        mock_orders.values.return_value.order_by.return_value = [
            {
                "id": 1,
                "customer_name": "Ali",
                "product": "Laptop",
                "quantity": 1,
                "created_at": None,
            }
        ]

        response = self.client.get("/orders")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(len(response.json()["orders"]), 1)
        self.assertEqual(
            response.json()["orders"][0]["customer_name"],
            "Ali",
        )

    def test_orders_rejects_post(self):
        response = self.client.post("/orders")

        self.assertEqual(response.status_code, 405)
