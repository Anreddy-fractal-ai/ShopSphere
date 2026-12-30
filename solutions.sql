
USE shopsphere_db;

-- QUESTION 5: CUSTOMER SPENDING ANALYSIS


-- My aim is to find customers who spent more than
-- the average spending of customers with valid orders.
--
-- I am following these rules:
--
-- 1. Cancelled orders should not be counted.
-- 2. Failed payments should not be counted.
-- 3. Completed refunds should be deducted.
-- 4. The same payment should not be counted twice.
--
-- Net Spending = Successful Payments - Completed Refunds


WITH

-- STEP 1:
-- First, I am finding all the valid orders.
-- Cancelled orders are not useful for this calculation.

valid_orders AS (

    SELECT
        OrderID,
        CustomerID
    FROM Orders
    WHERE OrderStatus <> 'Cancelled'

),


-- STEP 2:
-- Now I am adding only successful payments.
--
-- I am calculating the total for each order separately.
-- This is important because one order can have
-- multiple payments.

successful_payments AS (

    SELECT
        OrderID,
        SUM(Amount) AS TotalPaid

    FROM Payments

    WHERE PaymentStatus = 'Success'

    GROUP BY OrderID

),


-- STEP 3:
-- Now I am calculating completed refunds.
--
-- A refund belongs to a return.
-- A return belongs to an order item.
-- An order item belongs to an order.
--
-- I am following these connections to find
-- the correct order for each refund.
--
-- I am grouping refunds by OrderID before
-- joining them with payments.

completed_refunds AS (

    SELECT
        oi.OrderID,
        SUM(rf.Amount) AS TotalRefunded

    FROM Refunds rf

    JOIN Returns rt
        ON rf.ReturnID = rt.ReturnID

    JOIN OrderItems oi
        ON rt.OrderItemID = oi.OrderItemID

    WHERE rf.RefundStatus = 'Completed'

    GROUP BY oi.OrderID

),


-- STEP 4:
-- Now I am calculating the spending for each valid order.
--
-- COALESCE changes NULL into zero.
--
-- For example, if an order has no refund,
-- I should deduct zero instead of getting NULL.

order_spending AS (

    SELECT
        vo.OrderID,
        vo.CustomerID,

        COALESCE(sp.TotalPaid, 0)
        -
        COALESCE(cr.TotalRefunded, 0)
        AS NetOrderSpending

    FROM valid_orders vo

    LEFT JOIN successful_payments sp
        ON vo.OrderID = sp.OrderID

    LEFT JOIN completed_refunds cr
        ON vo.OrderID = cr.OrderID

),


-- STEP 5:
-- One customer can place many orders.
--
-- So I am adding the net spending of all
-- valid orders for each customer.

customer_spending AS (

    SELECT
        c.CustomerID,
        c.CustomerName,

        SUM(os.NetOrderSpending) AS TotalNetSpending

    FROM Customers c

    JOIN order_spending os
        ON c.CustomerID = os.CustomerID

    GROUP BY
        c.CustomerID,
        c.CustomerName

),


-- STEP 6:
-- Now I am calculating the average spending
-- of customers who have at least one valid order.
--
-- Customers without valid orders are not included.

average_spending AS (

    SELECT
        AVG(TotalNetSpending) AS AverageCustomerSpending

    FROM customer_spending

)


-- STEP 7:
-- Finally, I am displaying customers whose
-- net spending is greater than the average.

SELECT

    cs.CustomerID,

    cs.CustomerName,

    ROUND(
        cs.TotalNetSpending,
        2
    ) AS TotalNetSpending,

    ROUND(
        av.AverageCustomerSpending,
        2
    ) AS AverageCustomerSpending

FROM customer_spending cs

CROSS JOIN average_spending av

WHERE
    cs.TotalNetSpending > av.AverageCustomerSpending

ORDER BY
    cs.TotalNetSpending DESC,
    cs.CustomerID;


USE shopsphere_db;


-- QUESTION 6: PRODUCTS WITH NO SALES


-- I am finding products that have stock available
-- but have not been sold through a valid order.
--
-- Cancelled orders should not count as sales.
-- Inactive categories should not appear in this report.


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

AND c.CategoryStatus = 'Active'

-- One product may be available in several warehouses.
-- So I am adding the available quantities together.

GROUP BY
    p.ProductID,
    p.ProductName,
    c.CategoryName

-- I only want products that have some stock available.

HAVING SUM(i.AvailableQuantity) > 0

ORDER BY p.ProductID;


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

USE shopsphere_db;


-- QUESTION 8: ORDER PAYMENT RECONCILIATION


-- I am checking whether the money received for each order
-- matches the original order amount after completed refunds.
--
-- I am calculating each amount separately because
-- one order can have many products and payments.
--
-- If I join everything directly, the same payment
-- might be counted multiple times.
--
-- Outstanding Balance =
-- Original Order Value - Completed Refunds - Successful Payments


WITH

-- STEP 1:
-- First, I am calculating the original value of each order.
--
-- Quantity tells me how many units were purchased.
-- UnitSellingPrice tells me the price charged at that time.
--
-- I am using the old selling price,
-- not the current product catalogue price.

original_order_amount AS (

    SELECT
        OrderID,

        SUM(
            Quantity * UnitSellingPrice
        ) AS OriginalOrderValue

    FROM OrderItems

    GROUP BY OrderID

),


-- STEP 2:
-- Now I am calculating the value of accepted returns.
--
-- Only accepted returns are counted here.
-- Rejected and pending returns are ignored.
--
-- This amount is only for reporting.
-- I should not subtract it from the outstanding balance.

accepted_return_amount AS (

    SELECT
        oi.OrderID,

        SUM(
            rt.ReturnedQuantity * oi.UnitSellingPrice
        ) AS AcceptedReturnValue

    FROM Returns rt

    JOIN OrderItems oi
        ON rt.OrderItemID = oi.OrderItemID

    WHERE rt.ReturnStatus = 'Accepted'

    GROUP BY oi.OrderID

),


-- STEP 3:
-- Now I am adding the completed refunds for each order.
--
-- A refund belongs to a return.
-- A return belongs to an order item.
-- An order item belongs to an order.
--
-- I am following these relationships to find
-- the correct order for every refund.

completed_refund_amount AS (

    SELECT
        oi.OrderID,

        SUM(
            rf.Amount
        ) AS CompletedRefundAmount

    FROM Refunds rf

    JOIN Returns rt
        ON rf.ReturnID = rt.ReturnID

    JOIN OrderItems oi
        ON rt.OrderItemID = oi.OrderItemID

    WHERE rf.RefundStatus = 'Completed'

    GROUP BY oi.OrderID

),


-- STEP 4:
-- Now I am adding successful payments for each order.
--
-- Failed and pending payments should not count
-- as money received by the company.

successful_payment_amount AS (

    SELECT
        OrderID,

        SUM(
            Amount
        ) AS SuccessfulPaymentAmount

    FROM Payments

    WHERE PaymentStatus = 'Success'

    GROUP BY OrderID

),


-- STEP 5:
-- Now I am bringing all the calculated amounts together.
--
-- I am using LEFT JOIN because some orders may not
-- have payments, returns or refunds.
--
-- COALESCE changes missing amounts into zero.

order_reconciliation AS (

    SELECT

        o.OrderID,

        COALESCE(
            oa.OriginalOrderValue,
            0
        ) AS OriginalOrderValue,

        COALESCE(
            ar.AcceptedReturnValue,
            0
        ) AS AcceptedReturnValue,

        COALESCE(
            cr.CompletedRefundAmount,
            0
        ) AS CompletedRefundAmount,

        COALESCE(
            sp.SuccessfulPaymentAmount,
            0
        ) AS SuccessfulPaymentAmount

    FROM Orders o

    LEFT JOIN original_order_amount oa
        ON o.OrderID = oa.OrderID

    LEFT JOIN accepted_return_amount ar
        ON o.OrderID = ar.OrderID

    LEFT JOIN completed_refund_amount cr
        ON o.OrderID = cr.OrderID

    LEFT JOIN successful_payment_amount sp
        ON o.OrderID = sp.OrderID

)


-- STEP 6:
-- Finally, I am calculating the outstanding balance.
--
-- I only want orders where the balance is not zero.
--
-- A positive balance means the calculated amount
-- is still outstanding.
--
-- A negative balance means successful payments
-- exceed the calculated amount after refunds.

SELECT

    OrderID,

    ROUND(
        OriginalOrderValue,
        2
    ) AS OriginalOrderValue,

    ROUND(
        AcceptedReturnValue,
        2
    ) AS AcceptedReturnValue,

    ROUND(
        CompletedRefundAmount,
        2
    ) AS CompletedRefundAmount,

    ROUND(
        SuccessfulPaymentAmount,
        2
    ) AS SuccessfulPaymentAmount,

    ROUND(
        OriginalOrderValue
        - CompletedRefundAmount
        - SuccessfulPaymentAmount,
        2
    ) AS OutstandingBalance

FROM order_reconciliation

WHERE
    OriginalOrderValue
    - CompletedRefundAmount
    - SuccessfulPaymentAmount <> 0

ORDER BY
    OrderID;


USE shopsphere_db;


-- QUESTION 9: CATEGORY-WISE PRODUCT REVENUE RANKING


-- I am finding the top three products in every category
-- based on their net revenue.
--
-- I am following these rules:
--
-- 1. Cancelled orders should not be counted.
-- 2. Only successful payments should be counted.
-- 3. Payment money should be shared between products
--    based on their original order-item values.
-- 4. Completed refunds should be deducted.
-- 5. Products with equal revenue should receive equal ranks.
-- 6. All products tied at rank three should be included.


WITH

-- STEP 1:
-- First, I am selecting valid orders.
-- Cancelled orders should not contribute to revenue.

valid_orders AS (

    SELECT
        OrderID

    FROM Orders

    WHERE OrderStatus <> 'Cancelled'

),


-- STEP 2:
-- Now I am calculating the original value of each order.
--
-- I am using Quantity * UnitSellingPrice.
--
-- This is the historical selling price,
-- not the current product price.

order_original_value AS (

    SELECT
        oi.OrderID,

        SUM(
            oi.Quantity * oi.UnitSellingPrice
        ) AS OriginalOrderValue

    FROM OrderItems oi

    JOIN valid_orders vo
        ON oi.OrderID = vo.OrderID

    GROUP BY oi.OrderID

),


-- STEP 3:
-- Now I am adding successful payments for each order.
--
-- I am doing this separately because one order
-- can have multiple payment records.

successful_order_payments AS (

    SELECT
        p.OrderID,

        SUM(p.Amount) AS SuccessfulPaymentAmount

    FROM Payments p

    JOIN valid_orders vo
        ON p.OrderID = vo.OrderID

    WHERE p.PaymentStatus = 'Success'

    GROUP BY p.OrderID

),


-- STEP 4:
-- Now I am calculating completed refunds
-- for each individual order item.
--
-- I am connecting Refunds with Returns
-- and then connecting Returns with OrderItems.
--
-- This helps me deduct the refund from
-- the correct purchased product.

item_completed_refunds AS (

    SELECT
        rt.OrderItemID,

        SUM(rf.Amount) AS CompletedRefundAmount

    FROM Returns rt

    JOIN Refunds rf
        ON rt.ReturnID = rf.ReturnID

    WHERE rf.RefundStatus = 'Completed'

    GROUP BY rt.OrderItemID

),


-- STEP 5:
-- Now I am calculating revenue for each order item.
--
-- First, I find the original value of the item.
--
-- Then I divide that value by the total order value.
-- This gives me the item's share of the order.
--
-- I multiply that share by successful payments.
--
-- Finally, I subtract completed refunds.
--
-- NULLIF prevents division by zero when
-- an order has zero original value.

item_net_revenue AS (

    SELECT

        oi.OrderItemID,

        oi.ProductID,

        oi.OrderID,

        (
            COALESCE(
                sop.SuccessfulPaymentAmount,
                0
            )

            *

            (
                oi.Quantity * oi.UnitSellingPrice
            )

            /

            NULLIF(
                oov.OriginalOrderValue,
                0
            )

        ) AS AllocatedPayment,

        COALESCE(
            icr.CompletedRefundAmount,
            0
        ) AS CompletedRefundAmount

    FROM OrderItems oi

    JOIN valid_orders vo
        ON oi.OrderID = vo.OrderID

    JOIN order_original_value oov
        ON oi.OrderID = oov.OrderID

    LEFT JOIN successful_order_payments sop
        ON oi.OrderID = sop.OrderID

    LEFT JOIN item_completed_refunds icr
        ON oi.OrderItemID = icr.OrderItemID

),


-- STEP 6:
-- Now I am adding revenue for each product.
--
-- A product can appear in many different orders.
-- So I am combining all its allocated payments
-- and subtracting its completed refunds.

product_net_revenue AS (

    SELECT

        ProductID,

        SUM(
            COALESCE(AllocatedPayment, 0)
            -
            CompletedRefundAmount
        ) AS NetRevenue

    FROM item_net_revenue

    GROUP BY ProductID

),


-- STEP 7:
-- Now I am connecting products with categories.
--
-- I am using LEFT JOIN for revenue because
-- some products may not have any sales.
--
-- Such products will have zero revenue.

category_product_revenue AS (

    SELECT

        c.CategoryID,

        c.CategoryName,

        p.ProductID,

        p.ProductName,

        COALESCE(
            pnr.NetRevenue,
            0
        ) AS NetRevenue

    FROM Categories c

    JOIN Products p
        ON c.CategoryID = p.CategoryID

    LEFT JOIN product_net_revenue pnr
        ON p.ProductID = pnr.ProductID

),


-- STEP 8:
-- Now I am ranking products inside each category.
--
-- PARTITION BY starts the ranking again
-- whenever the category changes.
--
-- RANK gives the same rank to products
-- that have the same net revenue.

ranked_products AS (

    SELECT

        CategoryName,

        ProductID,

        ProductName,

        NetRevenue,

        RANK() OVER (

            PARTITION BY CategoryID

            ORDER BY NetRevenue DESC

        ) AS RevenueRank

    FROM category_product_revenue

)


-- STEP 9:
-- Finally, I am displaying products
-- whose revenue rank is 1, 2 or 3.
--
-- If multiple products are tied at rank three,
-- all of them will be included.

SELECT

    CategoryName,

    ProductID,

    ProductName,

    ROUND(
        NetRevenue,
        2
    ) AS NetRevenue,

    RevenueRank

FROM ranked_products

WHERE RevenueRank <= 3

ORDER BY
    CategoryName,
    RevenueRank,
    ProductID;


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


USE shopsphere_db;


-- QUESTION 11: INVENTORY RISK ANALYSIS


-- I am checking stock against sales in the latest 30-day period.
-- Accepted returns in that same period are subtracted from sold units.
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


USE shopsphere_db;


-- QUESTION 12: REVENUE GROWTH AND DECLINE


-- I am reporting every calendar month between the first and last
-- order dates, even when a month has no payment or refund activity.
-- Payments and completed refunds are counted in their own event month.

WITH RECURSIVE

order_date_bounds AS (

    SELECT
        MIN(OrderDate) AS FirstOrderDate,
        MAX(OrderDate) AS LastOrderDate
    FROM Orders

),

payment_events AS (

    SELECT
        CAST(DATE_FORMAT(p.PaymentDate, '%Y-%m-01') AS DATE) AS EventMonth,
        SUM(p.Amount) AS EventAmount
    FROM Payments p
    JOIN Orders o
        ON p.OrderID = o.OrderID
    WHERE p.PaymentStatus = 'Success'
      AND o.OrderStatus <> 'Cancelled'
    GROUP BY CAST(DATE_FORMAT(p.PaymentDate, '%Y-%m-01') AS DATE)

),

refund_events AS (

    SELECT
        CAST(DATE_FORMAT(rf.RefundDate, '%Y-%m-01') AS DATE) AS EventMonth,
        -SUM(rf.Amount) AS EventAmount
    FROM Refunds rf
    JOIN Returns rt
        ON rf.ReturnID = rt.ReturnID
    JOIN OrderItems oi
        ON rt.OrderItemID = oi.OrderItemID
    JOIN Orders o
        ON oi.OrderID = o.OrderID
    WHERE rf.RefundStatus = 'Completed'
      AND o.OrderStatus <> 'Cancelled'
    GROUP BY CAST(DATE_FORMAT(rf.RefundDate, '%Y-%m-01') AS DATE)

),

all_revenue_events AS (

    SELECT EventMonth, EventAmount FROM payment_events
    UNION ALL
    SELECT EventMonth, EventAmount FROM refund_events

),

calendar_months AS (

    SELECT
        CAST(DATE_FORMAT(FirstOrderDate, '%Y-%m-01') AS DATE) AS RevenueMonth,
        CAST(DATE_FORMAT(LastOrderDate, '%Y-%m-01') AS DATE) AS LastMonth
    FROM order_date_bounds
    WHERE FirstOrderDate IS NOT NULL

    UNION ALL

    SELECT
        DATE_ADD(RevenueMonth, INTERVAL 1 MONTH),
        LastMonth
    FROM calendar_months
    WHERE RevenueMonth < LastMonth

),

monthly_revenue AS (

    SELECT
        cm.RevenueMonth,
        COALESCE(SUM(event_rows.EventAmount), 0) AS NetRevenue
    FROM calendar_months cm
    LEFT JOIN all_revenue_events event_rows
        ON cm.RevenueMonth = event_rows.EventMonth
    GROUP BY cm.RevenueMonth

),

revenue_with_previous_month AS (

    SELECT
        RevenueMonth,
        NetRevenue,
        LAG(NetRevenue) OVER (ORDER BY RevenueMonth) AS PreviousMonthRevenue
    FROM monthly_revenue

),

revenue_metrics AS (

    SELECT
        RevenueMonth,
        NetRevenue,
        PreviousMonthRevenue,
        SUM(NetRevenue) OVER (
            ORDER BY RevenueMonth
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS CumulativeRevenue,
        RANK() OVER (ORDER BY NetRevenue DESC) AS RevenueRank
    FROM revenue_with_previous_month

)

SELECT
    RevenueMonth,
    ROUND(NetRevenue, 2) AS NetRevenue,
    ROUND(PreviousMonthRevenue, 2) AS PreviousMonthRevenue,
    CASE
        WHEN PreviousMonthRevenue IS NULL OR PreviousMonthRevenue = 0
            THEN NULL
        ELSE ROUND(
            (NetRevenue - PreviousMonthRevenue)
            / PreviousMonthRevenue * 100,
            2
        )
    END AS GrowthPercentage,
    ROUND(CumulativeRevenue, 2) AS CumulativeRevenue,
    RevenueRank
FROM revenue_metrics
ORDER BY RevenueMonth;


USE shopsphere_db;


-- QUESTION 13: CUSTOMER PURCHASE SUMMARY VIEW


-- I summarize orders, payments and refunds separately before joining.
-- That way, multiple payments cannot multiply the order count or refunds.
-- Customers with no qualifying orders still appear with zero totals.

CREATE OR REPLACE VIEW vw_customer_purchase_summary AS

SELECT
    c.CustomerID,
    c.CustomerName,
    COALESCE(order_totals.QualifyingOrderCount, 0) AS QualifyingOrderCount,
    COALESCE(payment_totals.SuccessfulPayments, 0) AS SuccessfulPayments,
    COALESCE(refund_totals.CompletedRefunds, 0) AS CompletedRefunds,
    COALESCE(payment_totals.SuccessfulPayments, 0)
        - COALESCE(refund_totals.CompletedRefunds, 0) AS NetSpending,
    order_totals.MostRecentQualifyingOrderDate
FROM Customers c
LEFT JOIN (
    SELECT
        CustomerID,
        COUNT(*) AS QualifyingOrderCount,
        MAX(OrderDate) AS MostRecentQualifyingOrderDate
    FROM Orders
    WHERE OrderStatus <> 'Cancelled'
    GROUP BY CustomerID
) order_totals
    ON c.CustomerID = order_totals.CustomerID
LEFT JOIN (
    SELECT
        o.CustomerID,
        SUM(p.Amount) AS SuccessfulPayments
    FROM Orders o
    JOIN Payments p
        ON o.OrderID = p.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
      AND p.PaymentStatus = 'Success'
    GROUP BY o.CustomerID
) payment_totals
    ON c.CustomerID = payment_totals.CustomerID
LEFT JOIN (
    SELECT
        o.CustomerID,
        SUM(rf.Amount) AS CompletedRefunds
    FROM Orders o
    JOIN OrderItems oi
        ON o.OrderID = oi.OrderID
    JOIN Returns rt
        ON oi.OrderItemID = rt.OrderItemID
    JOIN Refunds rf
        ON rt.ReturnID = rf.ReturnID
    WHERE o.OrderStatus <> 'Cancelled'
      AND rf.RefundStatus = 'Completed'
    GROUP BY o.CustomerID
) refund_totals
    ON c.CustomerID = refund_totals.CustomerID;


-- I am showing the ten customers with the highest net spending.

SELECT
    CustomerID,
    CustomerName,
    QualifyingOrderCount,
    SuccessfulPayments,
    CompletedRefunds,
    NetSpending,
    MostRecentQualifyingOrderDate
FROM vw_customer_purchase_summary
ORDER BY NetSpending DESC, CustomerID
LIMIT 10;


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

SELECT
    ProductID,
    ProductName,
    CurrentPrice
FROM eligible_products
ORDER BY ProductID;


-- I save each original and new price before changing the catalogue.
-- If I run this insert again, the primary key keeps the same product
-- from being recorded a second time for this revision.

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
-- recorded original price. A second run therefore does not add 8% again.

UPDATE Products p
JOIN PriceRevisions pr
    ON p.ProductID = pr.ProductID
SET p.Price = pr.RevisedPrice
WHERE pr.RevisionCode = 'electronics_8pct_latest90d'
  AND p.Price = pr.OriginalPrice;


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