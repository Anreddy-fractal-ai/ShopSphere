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

