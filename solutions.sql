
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


