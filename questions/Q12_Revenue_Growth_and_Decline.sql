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