USE shopsphere_db;


-- QUESTION 10: CONSECUTIVE MONTHLY PURCHASING BEHAVIOUR


-- I am finding customers who purchased products
-- in at least three consecutive calendar months.
--
-- Cancelled orders are not counted.
-- Multiple orders in one month count only once.
-- The calculation also works when the year changes.

WITH

-- First, I am finding the unique purchase months.

purchase_months AS (

    SELECT DISTINCT

        CustomerID,

        CAST(
            DATE_FORMAT(OrderDate, '%Y-%m-01')
            AS DATE
        ) AS PurchaseMonth

    FROM Orders

    WHERE OrderStatus <> 'Cancelled'

),

-- Now I am numbering the purchase months
-- separately for every customer.

numbered_months AS (

    SELECT

        CustomerID,

        PurchaseMonth,

        ROW_NUMBER() OVER (
            PARTITION BY CustomerID
            ORDER BY PurchaseMonth
        ) AS MonthPosition

    FROM purchase_months

),

-- I am creating a group number for consecutive months.
--
-- When months are consecutive, subtracting the
-- row position keeps the same group date.

streak_groups AS (

    SELECT

        CustomerID,

        PurchaseMonth,

        DATE_SUB(
            PurchaseMonth,
            INTERVAL MonthPosition MONTH
        ) AS StreakGroup

    FROM numbered_months

),

-- Now I am calculating each streak's
-- starting month, ending month and length.

streak_summary AS (

    SELECT

        CustomerID,

        MIN(PurchaseMonth) AS StreakStartMonth,

        MAX(PurchaseMonth) AS StreakEndMonth,

        COUNT(*) AS ConsecutiveMonths

    FROM streak_groups

    GROUP BY
        CustomerID,
        StreakGroup

    HAVING COUNT(*) >= 3

)

-- Finally, I am displaying all qualifying streaks.

SELECT

    c.CustomerID,

    c.CustomerName,

    ss.StreakStartMonth,

    ss.StreakEndMonth,

    ss.ConsecutiveMonths

FROM streak_summary ss

JOIN Customers c
    ON ss.CustomerID = c.CustomerID

ORDER BY
    c.CustomerID,
    ss.StreakStartMonth;