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


# Assignment Notes

## Q1: Relationships and Keys

- `Customers.CustomerID`, `Categories.CategoryID`, `Products.ProductID`,
	`Warehouses.WarehouseID`, `Orders.OrderID`, `OrderItems.OrderItemID`,
	`Payments.PaymentID`, `Returns.ReturnID` and `Refunds.RefundID` identify rows.
- `Orders.CustomerID` connects each order to one customer. One customer can
	have many orders.
- `OrderItems` connects orders and products. One order can contain many
	products, and one product can appear in many orders.
- `Inventory` connects products and warehouses. Its two-column primary key
	prevents the same product/warehouse pair from being entered twice.
- `Categories.ParentCategoryID` connects a subcategory to its parent category.
- Payments belong to orders, returns belong to order items, and refunds belong
	to returns. Each of these relationships can have multiple child records.
- `Products.CategoryID` uses `ON DELETE RESTRICT`, so a category that is still
	used by a product cannot be silently removed.

## Q3 and Q4: Implementation and Sample Data

I use `DECIMAL` for money, foreign keys for relationships, and checks for
nonnegative money, inventory, and warehouse capacity. Customer email and
category name are unique. A category status was added so Q6 can really exclude
inactive categories instead of pretending they are all active.

The repeatable sample data contains 30 customers, 7 categories, 26 products,
4 warehouses, 69 inventory rows, 122 orders, 282 order items, 153 payments,
25 returns and 11 refunds. It includes customers without orders, a repeat buyer,
products without sales, a cancelled order, split and failed payments, an
accepted return, a completed refund, and two customers with equal spending.

## Q5-Q16: How I Approached the Questions

- **Q5:** I total successful payments and completed refunds by order first,
	then combine them by customer. The average uses only customers with at least
	one non-cancelled order.
- **Q6:** I use `NOT EXISTS` to exclude products with any non-cancelled order,
	add warehouse quantities, and require an active category.
- **Q7:** I use the latest order date in the data as the reporting date. A
	self-join checks for two separate valid orders within 60 days.
- **Q8:** I calculate order value, accepted return value, refunds and payments
	separately before joining the totals. A return is shown for information; it
	is not treated as a refund.
- **Q9:** I allocate each valid order's successful payments to its items using
	each item's share of the original order value. Completed refunds reduce the
	product they belong to. `RANK()` keeps ties and returns all rank-three ties.
- **Q10:** I keep one row per customer per purchase month, then group adjacent
	months. This also works across December and January.
- **Q11:** I total stock, non-cancelled sales and accepted returns separately.
	The 30-day window includes the reporting date and the previous 29 dates;
	returns are counted by their return date. Zero or negative net units are
	reported as `No Sales`; zero stock with positive sales is `Critical`.
- **Q12:** I record successful payments and completed refunds in their event
	months, create a calendar month series across the order-date range, and use
	window functions for previous-month revenue, cumulative revenue and rank.
	Growth is `NULL` when the previous month is zero.
- **Q13:** The view aggregates qualifying orders, successful payments and
	completed refunds separately before joining them to all customers. This
	includes customers with no qualifying orders without multiplying totals.
- **Q14:** The proposed covering index is
	`(OrderDate, CustomerID)`: the date supports the range filter and the second
	column is also needed by the query. The script runs `EXPLAIN` both before and
	after creating the index.
- **Q15:** I recursively collect Electronics and its descendants, select
	active products sold in the latest 90 days, and save each original and new
	price under a unique revision code. The update only changes a product while
	its price still equals the recorded original price.
- **Q16:** The four queries flag unusually high historical prices, orders with
	no successful payment, excessive accepted returns, and products below their
	reorder level in every warehouse where they are stocked. A flag is a reason
	to investigate, not proof that the data is wrong.

## Additional Assumptions

1. A qualifying order is any order whose status is not `Cancelled`.
2. Category status is `Active` or `Inactive`; sample categories use both values.
3. Q11 attributes sales to the order date and returns to the return date.
	 This makes the selected 30-day period consistent and explicit.
4. Q9 uses original item values as weights when splitting an order's successful
	 payments. If the full order has a zero original value, it has no allocatable
	 payment share.
5. Refunds are attributed to the product on the return's order item. Accepted
	 returns alone do not reduce payment revenue.
6. Q15's revision code represents this one named 8% campaign. A later separate
	 campaign should use a different code.

## Q14: EXPLAIN Notes

The before-and-after `EXPLAIN` statements are in `solutions.sql`. Compare the
access type, chosen key, estimated rows and `Extra` fields. On a large table,
the date-first index can avoid reading rows outside the requested date range;
including `CustomerID` can make the index cover the selected and grouped
columns. The grouping can still require extra work, and an index may not help
when the date filter matches most rows, the table is small, or the optimizer
estimates that a table scan is cheaper. Record the actual plan from the target
MySQL server because its estimates depend on table size and statistics.