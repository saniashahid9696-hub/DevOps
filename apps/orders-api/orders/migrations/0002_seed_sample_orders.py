from django.db import migrations


def create_sample_orders(apps, schema_editor):
    Order = apps.get_model("orders", "Order")
    database = schema_editor.connection.alias

    sample_orders = [
        {"customer_name": "Ali Khan", "product": "Laptop", "quantity": 1},
        {"customer_name": "Sara Ahmed", "product": "Wireless Mouse", "quantity": 2},
        {"customer_name": "Usman Malik", "product": "Keyboard", "quantity": 1},
    ]

    for order in sample_orders:
        exists = (
            Order.objects.using(database)
            .filter(
                customer_name=order["customer_name"],
                product=order["product"],
            )
            .exists()
        )
        if not exists:
            Order.objects.using(database).create(**order)


def remove_sample_orders(apps, schema_editor):
    # Keep sample rows on migration rollback to avoid deleting user-created data.
    pass


class Migration(migrations.Migration):
    dependencies = [
        ("orders", "0001_initial"),
    ]

    operations = [
        migrations.RunPython(create_sample_orders, remove_sample_orders),
    ]
