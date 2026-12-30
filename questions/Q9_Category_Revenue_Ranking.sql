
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


