USE shopsphere_db;


-- QUESTION 11: INVENTORY RISK ANALYSIS


-- I am checking stock against sales in the latest 30-day period.
-- Accepted returns in that same period are subtracted from sold units.
-- The period includes the reporting date and the previous 29 dates.
--
-- I calculate stock, sales and returns separately first. This keeps
-- warehouse rows from multiplying the order and return totals.

WITH

reporting_date AS (

    SELECT MAX(OrderDate) AS LatestOrderDate
    FROM Orders

),

stock_by_product AS (

    SELECT
        ProductID,
        SUM(AvailableQuantity) AS AvailableStock
    FROM Inventory
    GROUP BY ProductID

),

units_sold_in_period AS (

    SELECT
        oi.ProductID,
        SUM(oi.Quantity) AS UnitsSold
    FROM OrderItems oi
    JOIN Orders o
        ON oi.OrderID = o.OrderID
    CROSS JOIN reporting_date rd
    WHERE o.OrderStatus <> 'Cancelled'
      AND o.OrderDate BETWEEN
          DATE_SUB(rd.LatestOrderDate, INTERVAL 29 DAY)
          AND rd.LatestOrderDate
    GROUP BY oi.ProductID

),

accepted_returns_in_period AS (

    SELECT
        oi.ProductID,
        SUM(rt.ReturnedQuantity) AS UnitsReturned
    FROM Returns rt
    JOIN OrderItems oi
        ON rt.OrderItemID = oi.OrderItemID
    JOIN Orders o
        ON oi.OrderID = o.OrderID
    CROSS JOIN reporting_date rd
    WHERE rt.ReturnStatus = 'Accepted'
      AND o.OrderStatus <> 'Cancelled'
      AND rt.ReturnDate BETWEEN
          DATE_SUB(rd.LatestOrderDate, INTERVAL 29 DAY)
          AND rd.LatestOrderDate
    GROUP BY oi.ProductID

),

product_totals AS (

    SELECT
        p.ProductID,
        p.ProductName,
        COALESCE(sbp.AvailableStock, 0) AS AvailableStock,
        COALESCE(us.UnitsSold, 0)
            - COALESCE(ar.UnitsReturned, 0) AS NetUnitsSold
    FROM Products p
    LEFT JOIN stock_by_product sbp
        ON p.ProductID = sbp.ProductID
    LEFT JOIN units_sold_in_period us
        ON p.ProductID = us.ProductID
    LEFT JOIN accepted_returns_in_period ar
        ON p.ProductID = ar.ProductID

),

daily_sales AS (

    SELECT
        ProductID,
        ProductName,
        AvailableStock,
        NetUnitsSold,
        CASE
            WHEN NetUnitsSold > 0 THEN NetUnitsSold / 30.0
            ELSE 0
        END AS AverageDailySales
    FROM product_totals

)

SELECT
    ProductID,
    ProductName,
    AvailableStock,
    NetUnitsSold,
    ROUND(AverageDailySales, 2) AS AverageDailySales,
    CASE
        WHEN NetUnitsSold > 0
            THEN ROUND(AvailableStock / AverageDailySales, 2)
        ELSE NULL
    END AS EstimatedDaysRemaining,
    CASE
        WHEN NetUnitsSold <= 0 THEN 'No Sales'
        WHEN AvailableStock = 0 THEN 'Critical'
        WHEN AvailableStock / AverageDailySales < 7 THEN 'Critical'
        WHEN AvailableStock / AverageDailySales < 15 THEN 'Warning'
        ELSE 'Healthy'
    END AS RiskCategory
FROM daily_sales
ORDER BY ProductID;