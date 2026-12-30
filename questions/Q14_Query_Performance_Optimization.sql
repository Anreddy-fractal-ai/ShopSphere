USE shopsphere_db;


-- QUESTION 14: QUERY PERFORMANCE OPTIMIZATION


-- First I check the query plan before adding my index.
-- On a small sample, MySQL may still choose a table scan because
-- reading the whole table is cheap at this size.

EXPLAIN
SELECT
    o.CustomerID,
    COUNT(*) AS TotalOrders
FROM Orders o
WHERE o.OrderDate >= '2025-01-01'
GROUP BY o.CustomerID;


-- The date comes first because it is the filter. CustomerID is also
-- in the index, so MySQL can read both needed columns from the index.
-- Run this file once after loading the schema and data.

CREATE INDEX idx_orders_orderdate_customer
    ON Orders (OrderDate, CustomerID);


-- I run the same plan again to compare access type, selected key
-- and estimated rows with the plan shown before the index.

EXPLAIN
SELECT
    o.CustomerID,
    COUNT(*) AS TotalOrders
FROM Orders o
WHERE o.OrderDate >= '2025-01-01'
GROUP BY o.CustomerID;