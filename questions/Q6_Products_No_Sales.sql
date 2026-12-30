
USE shopsphere_db;


-- QUESTION 6: PRODUCTS WITH NO SALES


-- I am finding products that have stock available
-- but have not been sold through a valid order.
--
-- Cancelled orders should not count as sales.
--
-- My Categories table does not have a status column.
-- So I am treating the existing categories as active.


SELECT
    p.ProductID,
    p.ProductName,
    c.CategoryName,
    SUM(i.AvailableQuantity) AS TotalAvailableStock

FROM Products p

-- I am getting the category name for each product.

JOIN Categories c
    ON p.CategoryID = c.CategoryID

-- I am checking the stock available in warehouses.

JOIN Inventory i
    ON p.ProductID = i.ProductID

-- I am checking whether the product has any valid sales.
-- If a valid sale exists, that product should not appear.

WHERE NOT EXISTS (

    SELECT 1

    FROM OrderItems oi

    JOIN Orders o
        ON oi.OrderID = o.OrderID

    WHERE oi.ProductID = p.ProductID
      AND o.OrderStatus <> 'Cancelled'

)

-- One product may be available in several warehouses.
-- So I am adding the available quantities together.

GROUP BY
    p.ProductID,
    p.ProductName,
    c.CategoryName

-- I only want products that have some stock available.

HAVING SUM(i.AvailableQuantity) > 0

ORDER BY p.ProductID;


