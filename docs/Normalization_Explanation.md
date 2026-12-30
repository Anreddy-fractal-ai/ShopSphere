# ShopSphere - Database Normalization

## Section A 

### What is Normalization?

Normalization means arranging data properly in different tables.

I am doing this so that:
- The same information is not repeated unnecessarily.
- Data can be inserted easily.
- Data can be updated without confusion.
- Data can be deleted without affecting unrelated information.
- SQL queries become easier to understand and maintain.

---

# Q2(a): Problems in the Old Database 

## Original Legacy Data

The company was storing multiple products, quantities,
prices and warehouse locations in single columns.

| OrderID | Customer | City | Products | Quantities | Prices | Warehouses |
|---|---|---|---|---|---|---|
| 1001 | Rahul | Hyderabad | Laptop, Mouse | 1, 2 | 55000, 800 | Bangalore, Hyderabad |
| 1002 | Priya | Chennai | Keyboard, Monitor | 1, 1 | 1500, 12000 | Chennai, Bangalore |

## Problems I Identified

### 1. Multiple Values in One Column

The Products column contains more than one product.

For example:

Laptop, Mouse

This makes it difficult to search for an individual product.

### 2. Repeated Customer Information

If Rahul places ten orders, his name and city
may be repeated ten times.

This wastes storage and may create inconsistent data.

### 3. Difficult Calculations

When quantities and prices are stored as comma-separated
values, calculating the total amount becomes difficult.

For example:

Laptop = 1 × 55000 = 55000

Mouse = 2 × 800 = 1600

Total = 56600

### 4. Difficult Updates

If a customer changes their city, we may need to update
many order records.

If we miss one record, the information becomes inconsistent.

### 5. Unclear Warehouse Relationships

The old data does not clearly show which product belongs
to which warehouse.

The warehouse information should be stored separately.

---

# Q2(b): Convert the Data into 3NF 

## First Normal Form (1NF)

### Rule

Each column should contain only one value.

### What I Changed

I separated the products into individual rows.

| OrderID | Customer | City | Product | Quantity | Price |
|---|---|---|---|---|---|
| 1001 | Rahul | Hyderabad | Laptop | 1 | 55000 |
| 1001 | Rahul | Hyderabad | Mouse | 2 | 800 |
| 1002 | Priya | Chennai | Keyboard | 1 | 1500 |
| 1002 | Priya | Chennai | Monitor | 1 | 12000 |

### My Explanation

Now every row contains only one product.

This makes it easier to calculate quantities and prices.

However, customer details are still repeated.

So I need to improve the structure further.

---

# Second Normal Form (2NF)

### Rule

The table should already be in 1NF.

Also, every non-key column should depend on the whole
candidate key, not just part of a composite key.

### What I Changed

I separated customer details, order details and product details.

## Customers

| CustomerID | CustomerName | City |
|---|---|---|
| 1 | Rahul | Hyderabad |
| 2 | Priya | Chennai |

## Orders

| OrderID | CustomerID |
|---|---|
| 1001 | 1 |
| 1002 | 2 |

## Products

| ProductID | ProductName |
|---|---|
| 1 | Laptop |
| 2 | Mouse |
| 3 | Keyboard |
| 4 | Monitor |

## OrderItems

| OrderItemID | OrderID | ProductID | Quantity | UnitSellingPrice |
|---|---|---|---|---|
| 1 | 1001 | 1 | 1 | 55000 |
| 2 | 1001 | 2 | 2 | 800 |
| 3 | 1002 | 3 | 1 | 1500 |
| 4 | 1002 | 4 | 1 | 12000 |

### My Explanation

I separated customer and product information
from the order items.

Now I do not need to repeat the customer's name and city
for every purchased product.

The OrderItems table connects orders and products.

The UnitSellingPrice stores the price charged
when the customer purchased the product.

---

# Third Normal Form (3NF)

### Rule

The database should already be in 2NF.

Non-key information should not depend on another
non-key attribute.

### What I Changed

I separated the remaining details into their own tables.

The final ShopSphere database contains:

1. Customers
2. Categories
3. Products
4. Warehouses
5. Inventory
6. Orders
7. OrderItems
8. Payments
9. Returns
10. Refunds

I also created PriceRevisions as an additional table
for tracking product price changes.

## Example

Instead of storing CategoryName directly in Products,
I store CategoryID.

The category name is maintained in Categories.

Similarly, instead of storing WarehouseLocation
inside Products, I use Inventory to connect
Products and Warehouses.

### My Explanation

Now each table has its own responsibility.

Customer details are stored in Customers.

Product details are stored in Products.

Category details are stored in Categories.

Order details are stored in Orders.

Purchased product details are stored in OrderItems.

Warehouse details are stored in Warehouses.

Inventory connects products and warehouses.

This reduces unnecessary duplication and makes
the database easier to maintain.

---

# Q2(c): Preventing Database Anomalies 

## 1. Insertion Anomaly

### Problem

In the old database, adding a new product could be difficult
if the product had not yet been ordered.

### Example

Suppose ShopSphere introduces a new product called
Bluetooth Speaker.

I should be able to add it even when nobody has purchased it.

### Solution

Because I have a separate Products table,
I can add the product without creating an order.

This prevents the insertion anomaly.

---

## 2. Update Anomaly

### Problem

Suppose Ram changes his city from Hyderabad
to Bengaluru.

If his city is stored in ten different order records,
I may need to update all ten records.

If I forget one, the database will contain
different cities for the same customer.

### Solution

I store the customer's city in the Customers table.

Now I only need to update one record.

This prevents the update anomaly.

---

## 3. Deletion Anomaly

### Problem

Suppose Shanmukha purchased a Mouse.

If I delete his order from a badly designed table,
I might accidentally lose the product information too.

### Solution

I store product details separately in Products.

The product details do not depend on a particular order.

Also, foreign key restrictions prevent me from
accidentally deleting referenced records.

This prevents the deletion anomaly.

---

# Final Conclusion

I converted the old multi-valued order records
into a properly structured relational database.

I followed:

- First Normal Form (1NF)
- Second Normal Form (2NF)
- Third Normal Form (3NF)

The final database separates customers, products,
categories, warehouses, orders, payments, returns
and refunds.

This helps me reduce duplicate information,
maintain data consistency and perform business
analysis using SQL.

## Important Assumption

The old dataset lists warehouses without clearly mapping
each warehouse to an individual purchased product.

I have not guessed that mapping.

The final Inventory table represents product availability
across warehouses. It does not claim to record which
warehouse fulfilled each historical order.