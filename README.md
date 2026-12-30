# ShopSphere E-Commerce Database

MySQL 8.0+ database design, reproducible sample data, business-query solutions,
and execution evidence for ShopSphere Retail Pvt. Ltd.

## Contents

- [Quick Start](#quick-start)
- [Data Model](#data-model)
- [Assignment Solutions](#assignment-solutions)
- [Execution Evidence](#execution-evidence)
- [Assumptions](#assumptions)
- [Project Files](#project-files)

## Quick Start

Use a MySQL account that can create a database. From this folder, run these
commands in the VS Code terminal, entering the password only at the prompt:

```bash
mysql -u YOUR_MYSQL_USER -p < schema.sql
mysql -u YOUR_MYSQL_USER -p < data.sql
mysql -u YOUR_MYSQL_USER -p < solutions.sql
mysql -u YOUR_MYSQL_USER -p < tests/assignment_checks.sql
```

Run the first three scripts in order against a fresh database. `solutions.sql`
creates the reporting view and index and applies the named 8% price revision.
Run it once after loading the sample data. Q14's standalone file also creates
the index, so do not run that file after the combined solutions script unless
the index has first been removed.

The standalone SQL scripts are in `questions/`; `solutions.sql` runs Q5-Q16
together. The scripts contain plain-language comments explaining the logic.

## Data Model

![ShopSphere entity relationship diagram](docs/ShopSphere_ER_Diagram.png)

Download the [ER diagram PDF](ER_Diagram.pdf) or open its
[Graphviz source](docs/ShopSphere_ER_Diagram.dot).

<details>
<summary>Brief answer overview for Q1-Q16</summary>

### Q1: Relational Design

I use Customers, Categories, Products, Warehouses, Inventory, Orders,
OrderItems, Payments, Returns and Refunds. Each table has a primary key and
foreign keys connect related records. One customer can place many orders. An
order can contain many products and a product can appear in many orders, so
OrderItems resolves that many-to-many relationship. Inventory resolves the
many-to-many relationship between products and warehouses. Categories can point
to a parent category. An order can have many payments; an order item can have
many returns; a return can have many refunds. See `ER_Diagram.pdf` for the
relationship drawing.

### Q2: Normalization

The legacy row stores lists of products, quantities, prices and warehouses in
single fields. That breaks 1NF, makes searching and totals difficult, repeats
customer details and can cause insertion, update and deletion anomalies. I
split the lists into one order-item row per product, then store customer,
product, category, warehouse, payment, return and refund details in their own
tables. Inventory and OrderItems hold the relationships between entities. This
structure reaches 3NF because each table describes one subject and non-key
details depend on that table's key. `docs/Normalization_Explanation.md` has the
step-by-step examples and anomaly explanations.

### Q3: Schema and Integrity

`schema.sql` creates `shopsphere_db` and defines primary/foreign keys, unique
customer emails, required fields, nonnegative money and inventory checks, and
restrictive delete rules. In particular, a category used by a product cannot
be deleted silently. Category status is included so reports can distinguish
active and inactive categories. Historical selling price is stored on each
order item, so later catalog changes do not rewrite old purchases.

### Q4: Sample Data

`generate_data.py` creates repeatable Telugu/Indian-name sample records. It
includes customers with and without orders, repeat purchases, an inactive
category, unsold products, cancelled orders, multiple and failed payments,
accepted returns, completed refunds and a pair of customers with equal spending.
Customers 29 and 30 each have one successful Rs. 800 purchase in the sample.

The generated file contains 30 customers, 7 categories, 26 products, 4
warehouses, 69 inventory rows, 122 orders, 282 order items, 153 payments, 25
returns and 11 refunds. Each count meets or exceeds the required minimum.

### Q5: Customer Spending

I total successful payments and completed refunds separately per qualifying
order, then total those amounts per customer. This prevents payment/refund joins
from multiplying money. I compare customers with at least one non-cancelled
order against their average net spending. Output: customer ID/name, net
spending and the average.

### Q6: Products With No Sales

I use `NOT EXISTS` to exclude products found on any non-cancelled order, sum
stock across warehouses, and require an active category. Output: product ID,
product name, category name and total available stock.

### Q7: Customer Purchase Gaps

I use the latest order date in the dataset as the reporting date. I keep
customers with at least three non-cancelled orders, find a pair no more than 60
days apart, and require their latest order to be older than the 90-day window.
Output: customer ID/name, order count, last order date and days since that date.

### Q8: Payment Reconciliation

I calculate original order value from historical item prices, accepted return
value, completed refunds and successful payments in separate totals. Accepted
returns are displayed but are not treated as refunds. Outstanding balance is
original value minus completed refunds minus successful payments. Output:
order ID and each of those amounts; only nonzero balances are shown.

### Q9: Category Revenue Ranking

I split successful order payments among products according to each item's
share of the original order value, exclude cancelled orders, and subtract
completed refunds from the product on the returned order item. `RANK()` gives
equal revenue equal ranks; filtering ranks through three keeps every product
tied at third place. Output: category, product, net revenue and revenue rank.

### Q10: Monthly Purchase Streaks

I keep one purchase-month row per customer, ignoring cancelled orders, then
group adjacent months. This counts multiple orders in one month once and also
handles a December-to-January boundary. Only streaks of at least three months
are returned. Output: customer ID/name, start month, end month and streak
length.

### Q11: Inventory Risk

I sum warehouse stock, non-cancelled units sold and accepted units returned
separately. The 30-day window includes the reporting date and the previous 29
dates; sales use order date and returns use return date. Average daily sales is
net units divided by 30. Positive sales with zero stock are Critical; otherwise
days remaining classify stock as Critical below 7, Warning below 15, or Healthy
at 15 or more. Zero or negative net units are labeled No Sales. Output: product,
stock, net units, average daily sales, estimated days and risk category.

### Q12: Revenue Growth

I count successful payments and completed refunds in their event months and
exclude events belonging to cancelled orders. A recursive month list fills
months without revenue between the first and last order months. Window
functions calculate previous-month revenue, cumulative revenue and rank. Growth
is NULL for the first month and when the previous month's revenue is zero.
Output: revenue month, current/prior revenue, growth percentage, cumulative
revenue and rank.

### Q13: Customer Reporting View

The view aggregates qualifying order counts, successful payments and completed
refunds independently before joining them to all customers. That avoids join
multiplication and keeps customers with no qualifying orders. The final query
shows the top 10 by net spending. Output: customer ID/name, qualifying order
count, payments, refunds, net spending and most recent qualifying order date.

### Q14: Query Optimization

The query filters Orders by date and groups by customer. At millions of rows, a
full scan reads many irrelevant rows and grouping may need a temporary result.
The proposed covering index is `(OrderDate, CustomerID)`: the first column
supports the date range and the second supplies the selected/grouped value. The
SQL runs `EXPLAIN` before and after the index; compare access type, selected key,
estimated rows and `Extra`. The index may not help when the table is small, the
date filter matches most rows, or the optimizer estimates a scan is cheaper.
The actual plan depends on table size and statistics. The before/after plan
captured from the isolated MySQL run is included in the execution results below.

### Q15: Product Price Revision

I recursively find Electronics and its descendants, then select active products
with a non-cancelled sale in the latest 90 days. The eligible-product SELECT is
shown before the change. I record original and revised prices under a unique
revision code, then update only when the catalog price still equals the saved
original price. A rerun therefore does not apply the same 8% increase twice.

### Q16: Integrity Investigation

The four queries flag (a) historical item prices over 50% above today's
catalog price, (b) orders with no successful payment, (c) order items whose
accepted return total exceeds purchased quantity, and (d) stocked products
below reorder level in every warehouse that has them. These are investigation
leads, not proof of an error.

</details>

## Assignment Solutions

### Q1: Design Steps

1. I make one table for each main subject: customer, category, product,
	warehouse, order, payment, return and refund.
2. I give each table its own primary key. Foreign keys connect child rows to
	their parent rows, such as `Orders.CustomerID` to `Customers.CustomerID`.
3. I model one customer to many orders, one order to many order items, one
	product to many order items, and one order to many payments.
4. Products and warehouses are many-to-many, so `Inventory` stores each
	product/warehouse pair once. Orders and products are many-to-many, so
	`OrderItems` stores each purchased line and its historical price.
5. Categories use a self-referencing parent key. Returns attach to order
	items; refunds attach to returns. The ER PDF shows these links.

### Q2: Normalization Steps

1. **1NF:** I split comma-separated products, quantities and prices into one
	order-item row per product. Each field then holds one value.
2. **2NF:** I move customer and product facts out of the order line. The line
	keeps only the order, product, quantity and price charged for that purchase.
3. **3NF:** I keep category and warehouse details in their own tables and
	reference them by IDs. This stops non-key facts from depending on other
	non-key facts in the same table.
4. This avoids insertion anomalies (a product can exist before a sale), update
	anomalies (a city is changed once in Customers), and deletion anomalies
	(removing an order does not erase the product itself).

### Q3: Schema Checks

I use `DECIMAL(12,2)` for money; `NOT NULL` for required values; `UNIQUE` for
customer email and category name; and `CHECK` rules for nonnegative amounts,
prices, stock and capacity. The composite inventory primary key prevents a
duplicate product/warehouse pair. Foreign keys use restrictive deletion so
referenced products and categories are not silently removed. `OrderItems` keeps
`UnitSellingPrice` to preserve the amount charged at purchase time.

### Q4: Data Preparation

The generator uses fixed rules instead of random independent rows, so foreign
keys and business scenarios stay consistent every run. It inserts parent rows
before child rows, creates products across multiple warehouses, and includes
repeat buyers, customers without orders, cancelled orders, failed/split
payments, returns and refunds. The recorded MySQL database in the transcript
has 120 orders. The latest checked-in generator adds two equal-spend test orders
and therefore generates 122 orders, 282 order items and 153 payments. Reload a
fresh database to make its counts match that latest generated file.

### Q5: Spending Calculation

1. I remove cancelled orders from the customer population.
2. I sum successful payment rows by order and completed refund rows by order
	in separate calculations. I never join raw payments directly to raw
	refunds, because multiple rows on both sides would multiply each other.
3. I subtract refunds from payments, sum the net values per customer, then
	average those customer totals. Customers with no qualifying order do not
	change the average.
4. The final rows contain only customers above that average.

### Q6: No-Sale Products

1. I begin with products that have an inventory row and an active category.
2. `NOT EXISTS` checks there is no order item for that product on any
	non-cancelled order. It also handles a missing order match without treating
	`NULL` as a sale.
3. I add the warehouse quantities by product and keep products whose total is
	positive. The result names the product and category with total stock.

### Q7: Customer Gaps

1. I get `MAX(Orders.OrderDate)` as the report date, not the computer's current
	date.
2. I use only non-cancelled orders to count each customer's orders and last
	purchase.
3. I compare separate orders for the same customer to find at least one pair
	no more than 60 days apart. The `OrderID` comparison prevents an order from
	being paired with itself.
4. I keep customers with at least three orders whose last order is earlier
	than the report date minus 90 days. The result includes days since last order.

### Q8: Payment Reconciliation

1. Original value is the sum of `Quantity * UnitSellingPrice` per order.
2. Accepted return value is the sum of returned units times the saved unit
	price. It is reported separately; accepting a return does not prove that a
	refund was paid.
3. Completed refunds and successful payments are also summed independently by
	order. `LEFT JOIN` and `COALESCE` keep orders with no payment/return rows.
4. I calculate `OriginalOrderValue - CompletedRefundAmount -
	SuccessfulPaymentAmount` and show only nonzero balances.

### Q9: Product Revenue Ranking

1. I calculate each item's original value and the whole order's original value.
2. For each valid order, I allocate its successful payments using
	`item value / order value`. `NULLIF` protects a zero-value order.
3. I subtract completed refunds from the product linked through the return's
	order item, then total net revenue by product.
4. I rank inside each category with `RANK()`. Filtering `RevenueRank <= 3`
	retains all products tied at rank three. Cancelled orders never enter these
	totals.

### Q10: Monthly Streaks

1. I convert each qualifying order date to its first-of-month date and use
	`DISTINCT` so multiple same-month orders count once.
2. `ROW_NUMBER()` numbers those months for each customer.
3. Subtracting the row number in months from each purchase month produces one
	shared group key for adjacent months. A missing month changes the key and
	starts another streak; the month arithmetic also crosses year boundaries.
4. I group by customer and streak key, then keep groups of at least three.

### Q11: Inventory Risk Steps

1. I total `AvailableQuantity` across warehouses separately from sales.
2. I total quantities from non-cancelled orders dated between the reporting
	date minus 29 days and the reporting date, inclusive.
3. I total accepted return quantities whose `ReturnDate` falls in that same
	window and subtract them from sold units.
4. Average daily sales is net units divided by 30. If net sales are zero or
	negative, average sales is zero, estimated days is `NULL`, and the label is
	`No Sales`. Positive sales with no stock are `Critical`; otherwise the days
	remaining thresholds are under 7, under 15, and 15 or more.

### Q12: Monthly Revenue Steps

1. I sum successful payments by `PaymentDate` month and completed refunds by
	`RefundDate` month, excluding both events for cancelled orders.
2. A recursive CTE generates every month from the month of the earliest order
	through the month of the latest order. A `LEFT JOIN` fills empty months with
	zero revenue.
3. `LAG()` gets the previous month, a cumulative window sum adds revenue over
	time, and `RANK()` orders months by net revenue.
4. Growth is `(current - previous) / previous * 100`; it is `NULL` if there is
	no previous month or the previous revenue is zero.

### Q13: Reporting View

I compute order count/date, successful payments and completed refunds in three
separate grouped results. I left-join those results to every customer. This
keeps customers with no qualifying orders and prevents payment/refund
multiplication. The query after the view sorts net spending descending and
returns ten rows at most.

### Q14: Index and Plan

The query needs rows at or after a date and groups them by customer. The
`(OrderDate, CustomerID)` index starts with the range-filter column and carries
the customer ID needed by the query. `EXPLAIN` is run once before and once
after `CREATE INDEX`; compare `type`, `key`, `rows` and `Extra`. The index can
lose when most rows match the date range, the table is small, or the cost of
using the index is greater than scanning. On the included 122-order test data,
the optimizer chose the existing customer foreign-key index before and after;
the detailed plans are shown in Execution Evidence.

### Q15: Safe Price Change

1. A recursive CTE starts at the `Electronics` category and walks down all
	child categories, including grandchildren.
2. The eligible-product query requires an active product and at least one
	non-cancelled order in the latest 90-day range.
3. I record the original price and the rounded 8% revised price with a fixed
	revision code. The product/revision primary key and `NOT EXISTS` guard keep
	the same campaign from being recorded twice.
4. The update only changes rows whose current price still equals the recorded
	original. A later intentional campaign should have a different revision
	code.

### Q16: Integrity Checks

1. I compare a historical line price to 1.5 times the current catalog price.
2. `NOT EXISTS` finds orders without any successful payment row.
3. I sum all accepted return quantities per order item and compare that sum
	with the purchased quantity.
4. I require at least one inventory location, then check there is no location
	whose available quantity is at or above its reorder level. These queries
	flag records for review; they do not prove an error.

## Execution Evidence

Running `python3 generate_data.py` produced:

```text
data.sql created successfully.
Customers: 30
Categories: 7
Products: 26
Warehouses: 4
Orders: 122
OrderItems: 282
Payments: 153
Returns: 25
Refunds: 11
```

The inventory insert count in `data.sql` is 69. The following execution output
was supplied from MySQL 8.0.32 on Ubuntu. It is kept as a transcript, not as
hardcoded query output in the SQL files. The attached run reports the older
loaded-data counts (120 orders, 280 items and 151 payments); the checked-in
generator now produces 122, 282 and 153 respectively.

<details>
<summary>Earlier diagnostics supplied from MySQL (120-order dataset)</summary>

### Commands Used

I open the MySQL client from the VS Code Bash terminal, provide my password at
the hidden prompt, and then run SQL at the `mysql>` prompt. Shell commands such
as `git log` belong at the Bash prompt, not inside MySQL.

```bash
mysql -u root -p
```

```sql
USE shopsphere_db;

SELECT CustomerID, CustomerName, Email, City
FROM Customers
ORDER BY CustomerID
LIMIT 10;

SELECT ProductID, ProductName, Price, ProductStatus
FROM Products
ORDER BY ProductID
LIMIT 10;

SELECT 'Customers' AS TableName, COUNT(*) AS TotalRecords FROM Customers
UNION ALL SELECT 'Categories', COUNT(*) FROM Categories
UNION ALL SELECT 'Products', COUNT(*) FROM Products
UNION ALL SELECT 'Warehouses', COUNT(*) FROM Warehouses
UNION ALL SELECT 'Inventory', COUNT(*) FROM Inventory
UNION ALL SELECT 'Orders', COUNT(*) FROM Orders
UNION ALL SELECT 'OrderItems', COUNT(*) FROM OrderItems
UNION ALL SELECT 'Payments', COUNT(*) FROM Payments
UNION ALL SELECT 'Returns', COUNT(*) FROM Returns
UNION ALL SELECT 'Refunds', COUNT(*) FROM Refunds;

SELECT MAX(OrderDate) AS ReportingDate FROM Orders;

SELECT c.CustomerID,
	   c.CustomerName,
	   COUNT(o.OrderID) AS TotalOrders,
	   MAX(o.OrderDate) AS LastOrderDate
FROM Customers c
JOIN Orders o ON c.CustomerID = o.CustomerID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY c.CustomerID, c.CustomerName
HAVING COUNT(o.OrderID) >= 3
ORDER BY LastOrderDate;

SELECT OrderID,
	   SUM(Quantity * UnitSellingPrice) AS OriginalOrderValue
FROM OrderItems
GROUP BY OrderID
ORDER BY OrderID
LIMIT 5;

SELECT OrderID,
	   SUM(Amount) AS SuccessfulPaymentAmount
FROM Payments
WHERE PaymentStatus = 'Success'
GROUP BY OrderID
ORDER BY OrderID
LIMIT 5;

SELECT oi.OrderID,
	   SUM(rt.ReturnedQuantity) AS AcceptedUnits,
	   SUM(rt.ReturnedQuantity * oi.UnitSellingPrice) AS AcceptedReturnValue
FROM Returns rt
JOIN OrderItems oi ON rt.OrderItemID = oi.OrderItemID
WHERE rt.ReturnStatus = 'Accepted'
GROUP BY oi.OrderID
ORDER BY oi.OrderID
LIMIT 5;

SELECT CustomerID,
	   DATE_FORMAT(OrderDate, '%Y-%m') AS PurchaseMonth,
	   COUNT(*) AS TotalOrders
FROM Orders
WHERE OrderStatus <> 'Cancelled'
GROUP BY CustomerID, DATE_FORMAT(OrderDate, '%Y-%m')
ORDER BY CustomerID, PurchaseMonth;

EXIT;
```

### Customer and Product Samples

The customer-table excerpt in the supplied message starts at ID 2, so I show
only the rows that were actually included there. The product query returned all
ten requested rows.

```text
CustomerID | CustomerName | Email                  | City
2          | Shanmukha    | shanmukha2@example.com | Vijayawada
3          | Sravani      | sravani3@example.com   | Visakhapatnam
4          | Sai Teja     | saiteja4@example.com   | Warangal
5          | Anusha       | anusha5@example.com    | Guntur
6          | Venkatesh    | venkatesh6@example.com | Hyderabad
7          | Harika       | harika7@example.com    | Vijayawada
8          | Nikhil       | nikhil8@example.com    | Visakhapatnam
9          | Bhavani      | bhavani9@example.com   | Warangal
10         | Karthik      | karthik10@example.com  | Guntur
```

```text
ProductID | ProductName | Price    | ProductStatus
1         | Laptop      | 55000.00 | Active
2         | Mouse       | 800.00   | Active
3         | Keyboard    | 1500.00  | Active
4         | Monitor     | 12000.00 | Active
5         | Phone       | 25000.00 | Active
6         | Charger     | 900.00   | Active
7         | Earbuds     | 2200.00  | Active
8         | Speaker     | 3500.00  | Active
9         | Tablet      | 18000.00 | Active
10        | Webcam      | 2400.00  | Active
10 rows in set (0.00 sec)
```

### Record Counts and Reporting Date

```text
+------------+--------------+
| TableName  | TotalRecords |
+------------+--------------+
| Customers  |           30 |
| Categories |            7 |
| Products   |           26 |
| Warehouses |            4 |
| Inventory  |           69 |
| Orders     |          120 |
| OrderItems |          280 |
| Payments   |          151 |
| Returns    |           25 |
| Refunds    |           11 |
+------------+--------------+
10 rows in set (0.01 sec)

+---------------+
| ReportingDate |
+---------------+
| 2026-03-16    |
+---------------+
1 row in set (0.00 sec)
```

### Customer Order Summary Output

The supplied diagnostic query lists qualifying order count and last order
date for customers with at least three non-cancelled orders. It does not apply
Q7's additional 60-day-pair and 90-day inactivity conditions, so it is an
intermediate data check, not the final Q7 answer.

```text
CustomerID | CustomerName | TotalOrders | LastOrderDate
18         | Mahesh       | 3           | 2025-07-29
2          | Shanmukha    | 4           | 2025-10-22
23         | Arjun        | 3           | 2025-11-06
3          | Sravani      | 5           | 2025-11-11
10         | Karthik      | 5           | 2025-11-16
17         | Pavani       | 5           | 2025-11-21
24         | Mounika      | 4           | 2025-11-26
4          | Sai Teja     | 6           | 2025-12-01
11         | Srinivas     | 4           | 2025-12-06
25         | Varun        | 4           | 2025-12-16
5          | Anusha       | 5           | 2025-12-21
12         | Lahari       | 3           | 2025-12-26
19         | Divya        | 4           | 2025-12-31
26         | Deepika      | 4           | 2026-01-05
6          | Venkatesh    | 5           | 2026-01-10
13         | Pranavi      | 3           | 2026-01-15
20         | Tejaswi      | 4           | 2026-01-20
27         | Manoj        | 4           | 2026-01-25
7          | Harika       | 4           | 2026-01-30
14         | Charan       | 4           | 2026-02-04
21         | Naveen       | 4           | 2026-02-09
1          | Ram          | 5           | 2026-02-14
8          | Nikhil       | 5           | 2026-02-19
15         | Keerthana    | 4           | 2026-02-24
22         | Sushmitha    | 4           | 2026-03-01
9          | Bhavani      | 4           | 2026-03-11
16         | Ravi         | 4           | 2026-03-16
27 rows in set (0.00 sec)
```

### Sample Order, Payment and Return Values

These are the first five grouped rows from the supplied MySQL session. Accepted
return value is shown for reference and is not subtracted unless a refund is
completed.

```text
OrderID | OriginalOrderValue
1       | 49500.00
2       | 8200.00
3       | 9300.00
4       | 10200.00
5       | 12300.00

OrderID | SuccessfulPaymentAmount
1       | 49500.00
2       | 8200.00
3       | 9300.00
4       | 10200.00
5       | 12300.00

OrderID | AcceptedUnits | AcceptedReturnValue
8       | 1             | 55000.00
15      | 1             | 25000.00
22      | 1             | 800.00
30      | 1             | 3400.00
37      | 1             | 3900.00
```

### Monthly Purchase Diagnostic Output

This diagnostic groups non-cancelled orders by customer and month. Multiple
orders in a month are shown with their count here; Q10's streak query correctly
reduces each customer/month to one month before finding consecutive streaks.
The 111 rows from the supplied terminal output are compacted by customer below
without changing their month/count values.

```text
CustomerID | PurchaseMonth: order count
1  | 2025-01:1, 2025-04:1, 2025-05:1, 2025-10:1, 2026-02:1
2  | 2025-01:1, 2025-05:1, 2025-06:1, 2025-10:1
3  | 2025-01:2, 2025-05:1, 2025-06:1, 2025-11:1
4  | 2025-01:2, 2025-03:1, 2025-06:1, 2025-07:1, 2025-12:1
5  | 2025-01:1, 2025-02:1, 2025-03:1, 2025-08:1, 2025-12:1
6  | 2025-02:1, 2025-03:1, 2025-04:1, 2025-08:1, 2026-01:1
7  | 2025-02:1, 2025-03:1, 2025-05:1, 2026-01:1
8  | 2025-02:1, 2025-04:1, 2025-05:1, 2025-10:1, 2026-02:1
9  | 2025-05:1, 2025-06:1, 2025-10:1, 2026-03:1
10 | 2025-01:1, 2025-02:1, 2025-05:1, 2025-07:1, 2025-11:1
11 | 2025-02:1, 2025-03:1, 2025-07:1, 2025-12:1
12 | 2025-02:1, 2025-08:1, 2025-12:1
13 | 2025-04:1, 2025-09:1, 2026-01:1
14 | 2025-04:1, 2025-05:1, 2025-09:1, 2026-02:1
15 | 2025-04:1, 2025-05:1, 2025-10:1, 2026-02:1
16 | 2025-05:1, 2025-06:1, 2025-11:1, 2026-03:1
17 | 2025-01:1, 2025-02:1, 2025-06:1, 2025-07:1, 2025-11:1
18 | 2025-02:1, 2025-03:1, 2025-07:1
19 | 2025-03:1, 2025-04:1, 2025-08:1, 2025-12:1
20 | 2025-03:1, 2025-04:1, 2025-09:1, 2026-01:1
21 | 2025-04:1, 2025-05:1, 2025-09:1, 2026-02:1
22 | 2025-04:1, 2025-06:1, 2025-10:1, 2026-03:1
23 | 2025-01:1, 2025-05:1, 2025-11:1
24 | 2025-01:1, 2025-03:1, 2025-07:1, 2025-11:1
25 | 2025-02:1, 2025-03:1, 2025-08:1, 2025-12:1
26 | 2025-03:1, 2025-04:1, 2025-08:1, 2026-01:1
27 | 2025-03:1, 2025-04:1, 2025-09:1, 2026-01:1
```

The user-supplied transcript also includes a product catalog sample for IDs
1-10 (Laptop Rs. 55,000; Mouse Rs. 800; Keyboard Rs. 1,500; Monitor Rs.
12,000; Phone Rs. 25,000; Charger Rs. 900; Earbuds Rs. 2,200; Speaker Rs.
3,500; Tablet Rs. 18,000; Webcam Rs. 2,400). All ten are Active.

</details>

## Executed Assignment Results: Q5-Q16

I also loaded the latest checked-in `schema.sql` and `data.sql` into an
isolated MySQL 8.0.32 instance, then ran `solutions.sql` from top to bottom.
The following are the actual result rows captured from that run. This current
seed has 122 orders, 282 order items and 153 payments. The earlier transcript
above came from a database loaded before the two equal-spending sample orders
were added, so its counts and some query totals differ.

<details>
<summary>Full query results from the current seed (122 orders)</summary>

### Q5 Output

```text
CustomerID | CustomerName | TotalNetSpending | AverageCustomerSpending
7  | Harika    | 254000.00 | 127962.07
9  | Bhavani   | 233000.00 | 127962.07
2  | Shanmukha | 217700.00 | 127962.07
27 | Manoj     | 208900.00 | 127962.07
5  | Anusha    | 201700.00 | 127962.07
21 | Naveen    | 197900.00 | 127962.07
15 | Keerthana | 186400.00 | 127962.07
22 | Sushmitha | 171400.00 | 127962.07
4  | Sai Teja  | 170400.00 | 127962.07
25 | Varun     | 161200.00 | 127962.07
17 | Pavani    | 154700.00 | 127962.07
1  | Ram       | 153200.00 | 127962.07
11 | Srinivas  | 149400.00 | 127962.07
14 | Charan    | 148700.00 | 127962.07
8  | Nikhil    | 142500.00 | 127962.07
20 | Tejaswi   | 138700.00 | 127962.07
10 | Karthik   | 129400.00 | 127962.07
17 rows in set
```

### Q6 Output

```text
ProductID | ProductName | CategoryName | TotalAvailableStock
26        | Headphones  | Audio        | 59
1 row in set
```

### Q7 Output

```text
CustomerID | CustomerName | TotalOrders | LastOrderDate | DaysSinceLastOrder
18 | Mahesh    | 3 | 2025-07-29 | 230
2  | Shanmukha | 4 | 2025-10-22 | 145
3  | Sravani   | 5 | 2025-11-11 | 125
10 | Karthik   | 5 | 2025-11-16 | 120
17 | Pavani    | 5 | 2025-11-21 | 115
24 | Mounika   | 4 | 2025-11-26 | 110
4  | Sai Teja  | 6 | 2025-12-01 | 105
11 | Srinivas  | 4 | 2025-12-06 | 100
8 rows in set
```

### Q8 Output

```text
OrderID | OriginalOrderValue | AcceptedReturnValue | CompletedRefundAmount | SuccessfulPaymentAmount | OutstandingBalance
8   | 168500.00 | 55000.00 | 55000.00 | 168500.00 | -55000.00
11  | 9000.00   | 0.00     | 0.00     | 0.00      | 9000.00
13  | 9600.00   | 0.00     | 0.00     | 9500.00   | 100.00
22  | 9200.00   | 800.00   | 800.00   | 0.00      | 8400.00
26  | 8200.00   | 0.00     | 0.00     | 8100.00   | 100.00
33  | 36800.00  | 0.00     | 0.00     | 0.00      | 36800.00
37  | 9600.00   | 3900.00  | 3900.00  | 9600.00   | -3900.00
39  | 65000.00  | 0.00     | 0.00     | 64900.00  | 100.00
44  | 8300.00   | 2000.00  | 0.00     | 0.00      | 8300.00
51  | 9300.00   | 1100.00  | 1100.00  | 9300.00   | -1100.00
55  | 79800.00  | 0.00     | 0.00     | 0.00      | 79800.00
65  | 44500.00  | 0.00     | 0.00     | 44400.00  | 100.00
66  | 9900.00   | 1600.00  | 1600.00  | 0.00      | 8300.00
77  | 12300.00  | 0.00     | 0.00     | 0.00      | 12300.00
78  | 59000.00  | 0.00     | 0.00     | 58900.00  | 100.00
81  | 36800.00  | 12000.00 | 12000.00 | 36800.00  | -12000.00
88  | 120500.00 | 55000.00 | 55000.00 | 0.00      | 65500.00
91  | 10200.00  | 0.00     | 0.00     | 10100.00  | 100.00
95  | 32200.00  | 25000.00 | 25000.00 | 32200.00  | -25000.00
99  | 9300.00   | 0.00     | 0.00     | 0.00      | 9300.00
102 | 59000.00  | 18000.00 | 18000.00 | 59000.00  | -18000.00
110 | 11000.00  | 3400.00  | 3400.00  | 0.00      | 7600.00
117 | 7800.00   | 600.00   | 600.00   | 7700.00   | -500.00
23 rows in set
```

### Q9 Output

```text
CategoryName        | ProductID | ProductName  | NetRevenue  | RevenueRank
Audio               | 8         | Speaker      | 94500.00    | 1
Audio               | 15        | Smart Watch  | 82500.00    | 2
Audio               | 7         | Earbuds      | 59319.51    | 3
Computers           | 1         | Laptop       | 1430000.00  | 1
Computers           | 4         | Monitor      | 299919.10   | 2
Computers           | 11        | Printer      | 229480.90   | 3
Electronics         | 5         | Phone        | 624923.08   | 1
Electronics         | 9         | Tablet       | 215908.47   | 2
Electronics         | 13        | Router       | 50400.00    | 3
Home Appliances     | 20        | Iron         | 56000.00    | 1
Kitchen             | 16        | Mixer        | 93468.75    | 1
Kitchen             | 19        | Cooker       | 78194.24    | 2
Kitchen             | 17        | Kettle       | 44947.06    | 3
Lifestyle           | 22        | Shoes        | 59996.31    | 1
Lifestyle           | 21        | Backpack     | 18000.00    | 2
Lifestyle           | 23        | Bottle       | 14965.87    | 3
Mobile Accessories  | 14        | Power Bank   | 38380.49    | 1
Mobile Accessories  | 3         | Keyboard     | 22500.00    | 2
Mobile Accessories  | 2         | Mouse        | 19997.29    | 3
19 rows in set
```

### Q10 Output

```text
CustomerID | CustomerName | StreakStartMonth | StreakEndMonth | ConsecutiveMonths
5          | Anusha       | 2025-01-01      | 2025-03-01    | 3
6          | Venkatesh    | 2025-02-01      | 2025-04-01    | 3
2 rows in set
```

### Q11 Output

```text
ProductID | ProductName  | AvailableStock | NetUnitsSold | AverageDailySales | EstimatedDaysRemaining | RiskCategory
1  | Laptop       | 109 | 0  | 0.00 | NULL    | No Sales
2  | Mouse        | 83  | 1  | 0.03 | 2490.00 | Healthy
3  | Keyboard     | 80  | 3  | 0.10 | 800.00  | Healthy
4  | Monitor      | 52  | -1 | 0.00 | NULL    | No Sales
5  | Phone        | 65  | 2  | 0.07 | 975.00  | Healthy
6  | Charger      | 83  | 0  | 0.00 | NULL    | No Sales
7  | Earbuds      | 55  | 2  | 0.07 | 825.00  | Healthy
8  | Speaker      | 47  | 0  | 0.00 | NULL    | No Sales
9  | Tablet       | 86  | 0  | 0.00 | NULL    | No Sales
10 | Webcam       | 118 | 3  | 0.10 | 1180.00 | Healthy
11 | Printer      | 89  | 0  | 0.00 | NULL    | No Sales
12 | SSD          | 89  | 3  | 0.10 | 890.00  | Healthy
13 | Router       | 61  | 1  | 0.03 | 1830.00 | Healthy
14 | Power Bank   | 11  | 3  | 0.10 | 110.00  | Healthy
15 | Smart Watch  | 92  | 0  | 0.00 | NULL    | No Sales
16 | Mixer        | 64  | 0  | 0.00 | NULL    | No Sales
17 | Kettle       | 53  | 1  | 0.03 | 1590.00 | Healthy
18 | Toaster      | 95  | 0  | 0.00 | NULL    | No Sales
19 | Cooker       | 127 | 3  | 0.10 | 1270.00 | Healthy
20 | Iron         | 95  | 2  | 0.07 | 1425.00 | Healthy
21 | Backpack     | 98  | 0  | 0.00 | NULL    | No Sales
22 | Shoes        | 70  | 1  | 0.03 | 2100.00 | Healthy
23 | Bottle       | 17  | 0  | 0.00 | NULL    | No Sales
24 | Lamp         | 101 | 0  | 0.00 | NULL    | No Sales
25 | Notebook     | 73  | 0  | 0.00 | NULL    | No Sales
26 | Headphones   | 59  | 0  | 0.00 | NULL    | No Sales
26 rows in set
```

### Q12 Output

```text
RevenueMonth | NetRevenue | PreviousMonthRevenue | GrowthPercentage | CumulativeRevenue | RevenueRank
2025-01-01 | 115100.00 | NULL     | NULL    | 115100.00  | 12
2025-02-01 | 450900.00 | 115100.00 | 291.75  | 566000.00  | 2
2025-03-01 | 524200.00 | 450900.00 | 16.26   | 1090200.00 | 1
2025-04-01 | 171800.00 | 524200.00 | -67.23  | 1262000.00 | 10
2025-05-01 | 364800.00 | 171800.00 | 112.34  | 1626800.00 | 4
2025-06-01 | 403400.00 | 364800.00 | 10.58   | 2030200.00 | 3
2025-07-01 | 257200.00 | 403400.00 | -36.24  | 2287400.00 | 8
2025-08-01 | 69300.00  | 257200.00 | -73.06  | 2356700.00 | 15
2025-09-01 | 158700.00 | 69300.00  | 129.00  | 2515400.00 | 11
2025-10-01 | 282500.00 | 158700.00 | 78.01   | 2797900.00 | 6
2025-11-01 | 262700.00 | 282500.00 | -7.01   | 3060600.00 | 7
2025-12-01 | 97050.00  | 262700.00 | -63.06  | 3157650.00 | 13
2026-01-01 | 175350.00 | 97050.00  | 80.68   | 3333000.00 | 9
2026-02-01 | 291300.00 | 175350.00 | 66.12   | 3624300.00 | 5
2026-03-01 | 86600.00  | 291300.00 | -70.27  | 3710900.00 | 14
15 rows in set
```

### Q13 Output

```text
CustomerID | CustomerName | QualifyingOrderCount | SuccessfulPayments | CompletedRefunds | NetSpending | MostRecentQualifyingOrderDate
7  | Harika    | 4 | 254000.00 | 0.00    | 254000.00 | 2026-01-30
9  | Bhavani   | 4 | 233000.00 | 0.00    | 233000.00 | 2026-03-11
2  | Shanmukha | 4 | 217700.00 | 0.00    | 217700.00 | 2025-10-22
27 | Manoj     | 4 | 208900.00 | 0.00    | 208900.00 | 2026-01-25
5  | Anusha    | 5 | 201700.00 | 0.00    | 201700.00 | 2025-12-21
21 | Naveen    | 4 | 197900.00 | 0.00    | 197900.00 | 2026-02-09
15 | Keerthana | 4 | 189800.00 | 3400.00 | 186400.00 | 2026-02-24
22 | Sushmitha | 4 | 171400.00 | 0.00    | 171400.00 | 2026-03-01
4  | Sai Teja  | 6 | 172000.00 | 1600.00 | 170400.00 | 2025-12-01
25 | Varun     | 4 | 161200.00 | 0.00    | 161200.00 | 2025-12-16
10 rows in set
```

### Q14 EXPLAIN Output

On this small 122-order sample, the optimizer chose the existing customer
foreign-key index in both plans, not the new date index. That is a useful
example of why an index's presence does not guarantee its selection; a large
production table with representative statistics may choose differently.

```text
Before index
id | select_type | table | type  | possible_keys       | key                | rows | filtered | Extra
1  | SIMPLE      | o     | index | fk_order_customer   | fk_order_customer  | 122  | 33.33    | Using where

After index
id | select_type | table | type  | possible_keys                                      | key                | rows | filtered | Extra
1  | SIMPLE      | o     | index | fk_order_customer,idx_orders_orderdate_customer   | fk_order_customer  | 122  | 100.00   | Using where
```

### Q15 Eligible Product Output

These are the products selected before the price update. The revision is then
recorded and applied once.

```text
ProductID | ProductName | CurrentPrice
1  | Laptop      | 55000.00
2  | Mouse       | 800.00
3  | Keyboard    | 1500.00
4  | Monitor     | 12000.00
5  | Phone       | 25000.00
6  | Charger     | 900.00
7  | Earbuds     | 2200.00
8  | Speaker     | 3500.00
9  | Tablet      | 18000.00
10 | Webcam      | 2400.00
11 | Printer     | 8500.00
12 | SSD         | 4200.00
13 | Router      | 2100.00
14 | Power Bank  | 1600.00
15 | Smart Watch | 5500.00
15 rows in set
```

### Q16 Output

In this sample there were no rows flagged by (a) the historical-price check or
(c) the over-return check. The other two queries returned:

```text
(b) Orders with no successful payment
OrderID | CustomerID | OrderDate  | OrderStatus
11      | 24         | 2025-03-01 | Delivered
22      | 20         | 2025-04-25 | Shipped
33      | 16         | 2025-06-19 | Placed
44      | 12         | 2025-08-13 | Delivered
55      | 8          | 2025-10-07 | Shipped
66      | 4          | 2025-12-01 | Placed
77      | 27         | 2026-01-25 | Delivered
88      | 23         | 2025-01-05 | Shipped
99      | 19         | 2025-03-01 | Placed
110     | 15         | 2025-04-25 | Delivered

(d) Product below reorder level in every stocked warehouse
ProductID | ProductName
14        | Power Bank
```

</details>

## Assumptions

- A qualifying order has any status other than `Cancelled`.
- Successful payments have status `Success`; completed refunds have status
	`Completed`; accepted returns have status `Accepted`.
- Q11 counts sales by order date and returns by return date within the same
	reporting window.
- Q9 allocates payments by original item value and attributes refunds to the
	product attached to that return.
- Q15's revision code identifies this named price campaign; a later campaign
	should use a different code.

## Project Files

- `schema.sql`: database tables, keys and constraints.
- `data.sql`: reproducible sample inserts generated by `generate_data.py`.
- `solutions.sql`: combined Q5-Q16 solutions.
- `questions/`: standalone SQL scripts for each question.
- `tests/assignment_checks.sql`: row-count and sample-scenario checks.
- `ER_Diagram.pdf`: relationship diagram.
- `docs/ShopSphere_ER_Diagram.png`: ER image embedded above.
- `explanation.pdf`: normalization, assumptions and query reasoning.

## Author

Anreddy Reddy
EOF