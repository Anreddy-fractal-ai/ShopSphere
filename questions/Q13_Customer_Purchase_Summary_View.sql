USE shopsphere_db;


-- QUESTION 13: BUSINESS REPORTING VIEW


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