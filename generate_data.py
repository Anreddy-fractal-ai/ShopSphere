
from datetime import date, timedelta
from pathlib import Path

output = []

def add(sql):
    output.append(sql)

def insert(table, values):
    formatted = []

    for value in values:
        if value is None:
            formatted.append("NULL")
        elif isinstance(value, str):
            formatted.append("'" + value.replace("'", "''") + "'")
        else:
            formatted.append(str(value))

    add(
        f"INSERT INTO {table} VALUES "
        f"({', '.join(formatted)});"
    )


add("USE shopsphere_db;")
add("")
add("-- I am adding fixed sample data so I get the same records every time.")
add("")


# ==========================================================
# CUSTOMERS
# ==========================================================

names = [
    "Ram", "Shanmukha", "Sravani", "Sai Teja", "Anusha",
    "Venkatesh", "Harika", "Nikhil", "Bhavani", "Karthik",
    "Srinivas", "Lahari", "Pranavi", "Charan", "Keerthana",
    "Ravi", "Pavani", "Mahesh", "Divya", "Tejaswi",
    "Naveen", "Sushmitha", "Arjun", "Mounika", "Varun",
    "Deepika", "Manoj", "Sahithi", "Pavan", "Sindhu"
]

cities = [
    "Hyderabad", "Vijayawada", "Visakhapatnam",
    "Warangal", "Guntur"
]

add("-- Customer details are stored separately from orders.")

for index, name in enumerate(names, start=1):
    email = name.lower().replace(" ", "") + str(index) + "@example.com"

    insert(
        "Customers",
        (
            index,
            name,
            email,
            "2024-01-01",
            cities[(index - 1) % len(cities)]
        )
    )


# ==========================================================
# CATEGORIES
# ==========================================================

add("")
add("-- Main categories are inserted before their subcategories.")

categories = [
    (1, "Electronics", None, "Active"),
    (2, "Home Appliances", None, "Active"),
    (3, "Lifestyle", None, "Inactive"),
    (4, "Computers", 1, "Active"),
    (5, "Mobile Accessories", 1, "Active"),
    (6, "Kitchen", 2, "Active"),
    (7, "Audio", 1, "Active")
]

for record in categories:
    insert("Categories", record)


# ==========================================================
# PRODUCTS
# ==========================================================

add("")
add("-- Every product is connected to one category.")

product_names = [
    "Laptop", "Mouse", "Keyboard", "Monitor",
    "Phone", "Charger", "Earbuds", "Speaker",
    "Tablet", "Webcam", "Printer", "SSD",
    "Router", "Power Bank", "Smart Watch",
    "Mixer", "Kettle", "Toaster", "Cooker",
    "Iron", "Backpack", "Shoes", "Bottle",
    "Lamp", "Notebook", "Headphones"
]

category_ids = [
    4, 5, 5, 4, 1, 5, 7, 7, 1, 4, 4, 4, 1,
    5, 7, 6, 6, 6, 6, 2, 3, 3, 3, 3, 3, 7
]

prices = [
    55000, 800, 1500, 12000, 25000, 900,
    2200, 3500, 18000, 2400, 8500, 4200,
    2100, 1600, 5500, 3900, 1800, 2600,
    3400, 2000, 1500, 2400, 600, 1100,
    100, 2800
]

for index, product in enumerate(product_names):
    insert(
        "Products",
        (
            index + 1,
            product,
            category_ids[index],
            prices[index],
            "Inactive" if index == 24 else "Active"
        )
    )


# ==========================================================
# WAREHOUSES
# ==========================================================

add("")
add("-- Products can be stored in different warehouses.")

warehouses = [
    (1, "Bengaluru", 2000),
    (2, "Hyderabad", 2000),
    (3, "Chennai", 2000),
    (4, "Vijayawada", 2000)
]

for record in warehouses:
    insert("Warehouses", record)


# ==========================================================
# INVENTORY
# ==========================================================

add("")
add("-- Inventory connects products with warehouses.")

for product_id in range(1, 27):
    for warehouse_id in range(1, 5):

        if (product_id + warehouse_id) % 3 != 0:
            quantity = (product_id * 7 + warehouse_id * 11) % 60
            reorder_level = 8 + product_id % 5

            insert(
                "Inventory",
                (
                    product_id,
                    warehouse_id,
                    quantity,
                    reorder_level
                )
            )


# ==========================================================
# ORDERS AND ORDER ITEMS
# ==========================================================

add("")
add("-- I am creating orders with their purchased products.")

orders = []
order_items = []
payments = []
returns = []
refunds = []

item_id = 0
payment_id = 0

starting_date = date(2025, 1, 5)

for order_id in range(1, 121):

    customer_id = (
        order_id
        if order_id <= 8
        else 1 + (order_id * 7 % 27)
    )

    order_date = starting_date + timedelta(
        days=(order_id * 5) % 440
    )

    order_status = (
        "Cancelled"
        if order_id % 17 == 0
        else ["Placed", "Shipped", "Delivered"][order_id % 3]
    )

    orders.append(
        (
            order_id,
            customer_id,
            str(order_date),
            order_status
        )
    )

    order_total = 0

    number_of_items = 2 + int(order_id % 3 == 0)

    for item_number in range(number_of_items):

        item_id += 1

        product_id = 1 + (
            (order_id * 3 + item_number * 7) % 24
        )

        quantity = 1 + (order_id + item_number) % 3

        selling_price = prices[product_id - 1]

        order_total += quantity * selling_price

        order_items.append(
            (
                item_id,
                order_id,
                product_id,
                quantity,
                selling_price
            )
        )

        # Some purchased items are returned.
        if item_id % 17 == 0:

            return_id = len(returns) + 1

            returns.append(
                (
                    return_id,
                    item_id,
                    1,
                    str(order_date + timedelta(days=7)),
                    "Accepted"
                )
            )

            # Some accepted returns receive a refund.
            if return_id % 3 != 0:

                refunds.append(
                    (
                        len(refunds) + 1,
                        return_id,
                        selling_price,
                        str(order_date + timedelta(days=12)),
                        "Completed"
                    )
                )

        elif item_id % 29 == 0:

            returns.append(
                (
                    len(returns) + 1,
                    item_id,
                    1,
                    str(order_date + timedelta(days=8)),
                    "Rejected"
                )
            )

    # Some orders intentionally have no successful payment.
    if order_id % 11 != 0:

        # Some customers pay in two parts.
        if order_id % 4 == 0:

            payment_id += 1

            payments.append(
                (
                    payment_id,
                    order_id,
                    str(order_date),
                    order_total / 2,
                    "Success"
                )
            )

            payment_id += 1

            payments.append(
                (
                    payment_id,
                    order_id,
                    str(order_date + timedelta(days=1)),
                    order_total / 2,
                    "Success"
                )
            )

        else:

            payment_id += 1

            amount = (
                order_total - 100
                if order_id % 13 == 0
                else order_total
            )

            payments.append(
                (
                    payment_id,
                    order_id,
                    str(order_date),
                    amount,
                    "Success"
                )
            )

    # Some payment attempts fail.
    if order_id % 9 == 0:

        payment_id += 1

        payments.append(
            (
                payment_id,
                order_id,
                str(order_date),
                order_total,
                "Failed"
            )
        )


# These two customers have the same valid purchase total, so I can check
# how the spending query handles a tie without relying on random data.
equal_spend_date = starting_date + timedelta(days=300)

for order_id, customer_id in ((121, 29), (122, 30)):

    orders.append(
        (
            order_id,
            customer_id,
            str(equal_spend_date),
            "Delivered"
        )
    )

    item_id += 1
    order_items.append(
        (
            item_id,
            order_id,
            2,
            1,
            prices[1]
        )
    )

    payment_id += 1
    payments.append(
        (
            payment_id,
            order_id,
            str(equal_spend_date),
            prices[1],
            "Success"
        )
    )


# ==========================================================
# INSERT RECORDS IN THE CORRECT ORDER
# ==========================================================

add("")
add("-- First I insert orders because order items depend on them.")

for record in orders:
    insert("Orders", record)

add("")
add("-- Now I insert the products purchased in each order.")

for record in order_items:
    insert("OrderItems", record)

add("")
add("-- Payment records are connected to existing orders.")

for record in payments:
    insert("Payments", record)

add("")
add("-- Return records are connected to existing order items.")

for record in returns:
    insert("Returns", record)

add("")
add("-- Refund records are connected to existing returns.")

for record in refunds:
    insert("Refunds", record)


# ==========================================================
# SAVE SQL FILE
# ==========================================================

Path("data.sql").write_text(
    "\n".join(output) + "\n",
    encoding="utf-8"
)

print("data.sql created successfully.")
print("Customers:", len(names))
print("Categories:", len(categories))
print("Products:", len(product_names))
print("Warehouses:", len(warehouses))
print("Orders:", len(orders))
print("OrderItems:", len(order_items))
print("Payments:", len(payments))
print("Returns:", len(returns))
print("Refunds:", len(refunds))
