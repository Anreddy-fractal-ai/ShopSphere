USE shopsphere_db;


-- QUESTION 16: DATA INTEGRITY INVESTIGATION


-- (a) I am finding order lines priced more than 50% above today's price.
-- This is a flag to review, not proof that the old price was wrong.

SELECT
    oi.OrderItemID,
    oi.OrderID,
    oi.ProductID,
    oi.UnitSellingPrice AS HistoricalSellingPrice,
    p.Price AS CurrentCatalogPrice
FROM OrderItems oi
JOIN Products p
    ON oi.ProductID = p.ProductID
WHERE oi.UnitSellingPrice > p.Price * 1.50
ORDER BY oi.OrderItemID;


-- (b) I am finding orders that have no successful payment at all.

SELECT
    o.OrderID,
    o.CustomerID,
    o.OrderDate,
    o.OrderStatus
FROM Orders o
WHERE NOT EXISTS (
    SELECT 1
    FROM Payments p
    WHERE p.OrderID = o.OrderID
      AND p.PaymentStatus = 'Success'
)
ORDER BY o.OrderID;


-- (c) I add accepted return quantities per order line and compare
-- that total with the number of units originally purchased.

SELECT
    oi.OrderItemID,
    oi.OrderID,
    oi.ProductID,
    oi.Quantity AS PurchasedQuantity,
    SUM(rt.ReturnedQuantity) AS AcceptedReturnedQuantity
FROM OrderItems oi
JOIN Returns rt
    ON oi.OrderItemID = rt.OrderItemID
WHERE rt.ReturnStatus = 'Accepted'
GROUP BY
    oi.OrderItemID,
    oi.OrderID,
    oi.ProductID,
    oi.Quantity
HAVING SUM(rt.ReturnedQuantity) > oi.Quantity
ORDER BY oi.OrderItemID;


-- (d) I return products that have inventory records and are below
-- the reorder level in every warehouse where they are stocked.

SELECT
    p.ProductID,
    p.ProductName
FROM Products p
WHERE EXISTS (
    SELECT 1
    FROM Inventory i
    WHERE i.ProductID = p.ProductID
)
AND NOT EXISTS (
    SELECT 1
    FROM Inventory i
    WHERE i.ProductID = p.ProductID
      AND i.AvailableQuantity >= i.ReorderLevel
)
ORDER BY p.ProductID;