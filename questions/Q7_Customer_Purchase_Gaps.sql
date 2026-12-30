USE shopsphere_db;


-- QUESTION 7: CUSTOMER PURCHASE GAPS


-- My aim is to find customers who purchased earlier
-- but have not purchased anything recently.
--
-- I am checking three conditions:
--
-- 1. Customer should have at least 3 valid orders.
-- 2. At least 2 orders should be within 60 days.
-- 3. No valid order should exist in the last 90 days.
--
-- I am using the latest order date from my database
-- instead of using today's date.


WITH

-- STEP 1:
-- I am finding the latest order date.
-- This date will be my reporting date.

reporting_date AS (

    SELECT
        MAX(OrderDate) AS LatestOrderDate

    FROM Orders

),


-- STEP 2:
-- I am selecting only valid orders.
-- Cancelled orders should not be counted.

valid_orders AS (

    SELECT
        OrderID,
        CustomerID,
        OrderDate

    FROM Orders

    WHERE OrderStatus <> 'Cancelled'

),


-- STEP 3:
-- I am counting the valid orders for each customer.
--
-- I am also finding their most recent valid order date.

customer_order_summary AS (

    SELECT
        CustomerID,

        COUNT(*) AS TotalOrders,

        MAX(OrderDate) AS LastOrderDate

    FROM valid_orders

    GROUP BY CustomerID

),


-- STEP 4:
-- Now I am finding customers who placed
-- at least two orders within 60 days.
--
-- I am comparing each order with another order
-- belonging to the same customer.
--
-- OrderID <> OrderID makes sure that
-- I am not comparing an order with itself.

customers_with_close_orders AS (

    SELECT DISTINCT
        first_order.CustomerID

    FROM valid_orders first_order

    JOIN valid_orders second_order

        ON first_order.CustomerID = second_order.CustomerID

       AND first_order.OrderID <> second_order.OrderID

       AND second_order.OrderDate BETWEEN
           first_order.OrderDate
           AND DATE_ADD(
               first_order.OrderDate,
               INTERVAL 60 DAY
           )

)


-- STEP 5:
-- Finally, I am displaying customers
-- who satisfy all three conditions.

SELECT

    c.CustomerID,

    c.CustomerName,

    cos.TotalOrders,

    cos.LastOrderDate,

    DATEDIFF(
        rd.LatestOrderDate,
        cos.LastOrderDate
    ) AS DaysSinceLastOrder

FROM customer_order_summary cos

JOIN Customers c
    ON cos.CustomerID = c.CustomerID

JOIN customers_with_close_orders cco
    ON cos.CustomerID = cco.CustomerID

CROSS JOIN reporting_date rd

WHERE

    -- Customer should have at least three valid orders.

    cos.TotalOrders >= 3

    -- Customer should not have a valid order
    -- within the latest 90-day reporting period.

    AND cos.LastOrderDate <
        DATE_SUB(
            rd.LatestOrderDate,
            INTERVAL 90 DAY
        )

ORDER BY
    DaysSinceLastOrder DESC,
    c.CustomerID;

