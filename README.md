# ShopSphere - E-Commerce Database Management

## Project Overview

This project designs a MySQL 8.0+ e-commerce database and answers the ShopSphere
business questions with readable SQL. The comments use simple first-person
explanations so I can follow why each step is needed.

## Run the Project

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

The standalone answers are in `questions/`. The combined Q5-Q16 script is
`solutions.sql`. The relationship diagram is `ER_Diagram.pdf`; normalization,
assumptions and query reasoning are in `explanation.pdf`.

## Assignment Answers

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
The actual plan depends on live table size and statistics, so I do not invent
EXPLAIN values here.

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

## Verified Command Output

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

The inventory insert count in `data.sql` is 69. The SQL result rows and actual
before/after Q14 plans depend on executing the scripts against MySQL; they are
not hardcoded in this README. In the current workspace, MySQL rejected the
available account before any SQL script could run, so no database result output
is claimed here.

## Additional Assumptions

- A qualifying order has any status other than `Cancelled`.
- Successful payments have status `Success`; completed refunds have status
	`Completed`; accepted returns have status `Accepted`.
- Q11 counts sales by order date and returns by return date within the same
	reporting window.
- Q9 allocates payments by original item value and attributes refunds to the
	product attached to that return.
- Q15's revision code identifies this named price campaign; a later campaign
	should use a different code.

## Files

- `schema.sql`: database tables, keys and constraints.
- `data.sql`: reproducible sample inserts generated by `generate_data.py`.
- `solutions.sql`: combined Q5-Q16 solutions.
- `questions/`: standalone SQL scripts for each question.
- `tests/assignment_checks.sql`: row-count and sample-scenario checks.
- `ER_Diagram.pdf`: relationship diagram.
- `explanation.pdf`: normalization, assumptions and query reasoning.

## Author

Anreddy Reddy
EOF