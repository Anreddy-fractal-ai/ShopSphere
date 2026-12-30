USE shopsphere_db;

-- I use this short report to confirm the sample data meets the assignment
-- minimums before I review the longer business queries.

SELECT 'Customers' AS CheckName, COUNT(*) AS Actual, 30 AS Minimum,
       COUNT(*) >= 30 AS Passed
FROM Customers
UNION ALL
SELECT 'Categories', COUNT(*), 6, COUNT(*) >= 6 FROM Categories
UNION ALL
SELECT 'Products', COUNT(*), 25, COUNT(*) >= 25 FROM Products
UNION ALL
SELECT 'Warehouses', COUNT(*), 4, COUNT(*) >= 4 FROM Warehouses
UNION ALL
SELECT 'Inventory rows', COUNT(*), 40, COUNT(*) >= 40 FROM Inventory
UNION ALL
SELECT 'Orders', COUNT(*), 100, COUNT(*) >= 100 FROM Orders
UNION ALL
SELECT 'Order items', COUNT(*), 200, COUNT(*) >= 200 FROM OrderItems
UNION ALL
SELECT 'Payments', COUNT(*), 110, COUNT(*) >= 110 FROM Payments
UNION ALL
SELECT 'Returns', COUNT(*), 15, COUNT(*) >= 15 FROM Returns
UNION ALL
SELECT 'Refunds', COUNT(*), 10, COUNT(*) >= 10 FROM Refunds;

-- These checks confirm that useful edge cases exist in the sample data.

SELECT
    'Customers without non-cancelled orders' AS Scenario,
    COUNT(*) AS MatchingRows
FROM Customers c
WHERE NOT EXISTS (
    SELECT 1
    FROM Orders o
    WHERE o.CustomerID = c.CustomerID
      AND o.OrderStatus <> 'Cancelled'
)
UNION ALL
SELECT
    'Orders with multiple successful payments',
    COUNT(*)
FROM (
    SELECT OrderID
    FROM Payments
    WHERE PaymentStatus = 'Success'
    GROUP BY OrderID
    HAVING COUNT(*) > 1
) multi_payment_orders
UNION ALL
SELECT
    'Products with no valid sales and active category',
    COUNT(*)
FROM Products p
JOIN Categories c
    ON p.CategoryID = c.CategoryID
WHERE c.CategoryStatus = 'Active'
  AND EXISTS (
      SELECT 1
      FROM Inventory i
      WHERE i.ProductID = p.ProductID
        AND i.AvailableQuantity > 0
  )
  AND NOT EXISTS (
      SELECT 1
      FROM OrderItems oi
      JOIN Orders o
          ON oi.OrderID = o.OrderID
      WHERE oi.ProductID = p.ProductID
        AND o.OrderStatus <> 'Cancelled'
  );

-- Customers 29 and 30 each have one $800 valid purchase in the sample.

SELECT
    c.CustomerID,
    c.CustomerName,
    SUM(p.Amount) AS SuccessfulPaymentTotal
FROM Customers c
JOIN Orders o
    ON c.CustomerID = o.CustomerID
JOIN Payments p
    ON o.OrderID = p.OrderID
WHERE c.CustomerID IN (29, 30)
  AND o.OrderStatus <> 'Cancelled'
  AND p.PaymentStatus = 'Success'
GROUP BY c.CustomerID, c.CustomerName
ORDER BY c.CustomerID;