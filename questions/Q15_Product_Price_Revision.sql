USE shopsphere_db;


-- QUESTION 15: PRODUCT PRICE REVISION


-- I start at Electronics and follow its child categories so
-- products in deeper Electronics subcategories are included too.
-- A small revision record lets me safely run this price change again.

WITH RECURSIVE

electronics_categories AS (

    SELECT CategoryID
    FROM Categories
    WHERE CategoryName = 'Electronics'

    UNION ALL

    SELECT child.CategoryID
    FROM Categories child
    JOIN electronics_categories parent
        ON child.ParentCategoryID = parent.CategoryID

),

latest_order_date AS (

    SELECT MAX(OrderDate) AS LatestOrderDate
    FROM Orders

),

eligible_products AS (

    SELECT
        p.ProductID,
        p.ProductName,
        p.Price AS CurrentPrice
    FROM Products p
    JOIN electronics_categories ec
        ON p.CategoryID = ec.CategoryID
    CROSS JOIN latest_order_date lod
    WHERE p.ProductStatus = 'Active'
      AND EXISTS (
          SELECT 1
          FROM OrderItems oi
          JOIN Orders o
              ON oi.OrderID = o.OrderID
          WHERE oi.ProductID = p.ProductID
            AND o.OrderStatus <> 'Cancelled'
            AND o.OrderDate >= DATE_SUB(
                lod.LatestOrderDate,
                INTERVAL 90 DAY
            )
            AND o.OrderDate <= lod.LatestOrderDate
      )
      AND NOT EXISTS (
          SELECT 1
          FROM PriceRevisions pr
          WHERE pr.ProductID = p.ProductID
            AND pr.RevisionCode = 'electronics_8pct_latest90d'
      )

)

-- First I display the products that qualify for the increase.

SELECT
    ProductID,
    ProductName,
    CurrentPrice
FROM eligible_products
ORDER BY ProductID;


-- I save each original and new price before changing the catalogue.
-- The unique product/revision key prevents recording it twice.

INSERT INTO PriceRevisions (
    ProductID,
    RevisionCode,
    RevisedOn,
    OriginalPrice,
    RevisedPrice
)
WITH RECURSIVE

electronics_categories AS (

    SELECT CategoryID
    FROM Categories
    WHERE CategoryName = 'Electronics'

    UNION ALL

    SELECT child.CategoryID
    FROM Categories child
    JOIN electronics_categories parent
        ON child.ParentCategoryID = parent.CategoryID

),

latest_order_date AS (

    SELECT MAX(OrderDate) AS LatestOrderDate
    FROM Orders

)

SELECT
    p.ProductID,
    'electronics_8pct_latest90d',
    CURRENT_DATE,
    p.Price,
    ROUND(p.Price * 1.08, 2)
FROM Products p
JOIN electronics_categories ec
    ON p.CategoryID = ec.CategoryID
CROSS JOIN latest_order_date lod
WHERE p.ProductStatus = 'Active'
  AND EXISTS (
      SELECT 1
      FROM OrderItems oi
      JOIN Orders o
          ON oi.OrderID = o.OrderID
      WHERE oi.ProductID = p.ProductID
        AND o.OrderStatus <> 'Cancelled'
        AND o.OrderDate >= DATE_SUB(lod.LatestOrderDate, INTERVAL 90 DAY)
        AND o.OrderDate <= lod.LatestOrderDate
  )
  AND NOT EXISTS (
      SELECT 1
      FROM PriceRevisions pr
      WHERE pr.ProductID = p.ProductID
        AND pr.RevisionCode = 'electronics_8pct_latest90d'
  );


-- I only apply a saved revision when the catalogue still has its
-- recorded original price. A second run does not add 8% again.

UPDATE Products p
JOIN PriceRevisions pr
    ON p.ProductID = pr.ProductID
SET p.Price = pr.RevisedPrice
WHERE pr.RevisionCode = 'electronics_8pct_latest90d'
  AND p.Price = pr.OriginalPrice;