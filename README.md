# ShopSphere - E-Commerce Database Management

## Project Overview

This is my MySQL graded assignment based on ShopSphere Retail Pvt. Ltd.

The main aim of this project is to create an e-commerce database
and use SQL queries to solve real business problems.

## Technologies Used

- MySQL 8.0+
- MySQL Workbench
- Ubuntu Linux
- Git and GitHub

## Main Features

1. Customer management
2. Product and category management
3. Warehouse inventory tracking
4. Order management
5. Payment tracking
6. Product returns and refunds
7. Customer spending analysis
8. Revenue reporting
9. Inventory risk analysis
10. Database performance optimization

## Assignment Sections

- Section A: Database Design and Normalization
- Section B: Database Implementation and Data Integrity
- Section C: Advanced SQL Problem-Solving
- Section D: Complex Business Analytics
- Section E: Views, Indexes and Optimization
- Section F: Data Modification and Integrity

## Author

Anreddy Reddy

## Note

This project is developed for the MySQL graded assignment.
SQL queries include simple comments to explain the logic.

## Run the Project

Use a MySQL 8.0+ account that can create a database. From this folder, run
these commands in the VS Code terminal and enter the MySQL password when asked:

```bash
mysql -u YOUR_MYSQL_USER -p < schema.sql
mysql -u YOUR_MYSQL_USER -p < data.sql
mysql -u YOUR_MYSQL_USER -p < solutions.sql
```

Run the scripts in this order on a fresh database. `solutions.sql` creates the
reporting view and index and applies the one-time price revision, so run it once
after loading the sample data. `tests/assignment_checks.sql` contains quick
checks for the required record counts and useful sample-data cases.

The relationship diagram is in `ER_Diagram.pdf`; the written normalization,
assumptions, and query notes are in `explanation.pdf`.

## Sample Data Notes

The data generator creates repeatable Telugu names and business scenarios.
Customers Ram and Shanmukha are included, and customers 29 and 30 have equal
spending so the average-spending query can be checked with a tie. Lifestyle is
inactive to test the category-status filter. Some customers have no orders,
some products have no sales, and the data includes split, failed, and missing
payments along with accepted returns and completed refunds.
EOF