
-- SHOPSPHERE E-COMMERCE DATABASE
-- Section B 
-- Database Schema Implementation


-- First, I am creating the database for my ShopSphere project.
-- IF NOT EXISTS helps me avoid an error if it is already there.

CREATE DATABASE IF NOT EXISTS shopsphere_db;

-- Now I am selecting my database.
-- All the tables I create below will be inside this database.

USE shopsphere_db;


-- TABLE 1: CUSTOMERS


-- This table stores the details of customers.
-- For example, Ram, Shanmukha and Sravani can register
-- and place orders on our shopping website.
--
-- CustomerID is the unique number for each customer.
-- Email should not repeat for two different customers.

CREATE TABLE Customers (

    CustomerID INT PRIMARY KEY,

    CustomerName VARCHAR(100) NOT NULL,

    Email VARCHAR(150) NOT NULL UNIQUE,

    RegistrationDate DATE NOT NULL,

    City VARCHAR(100) NOT NULL

);



-- TABLE 2: CATEGORIES


-- This table stores product categories.
--
-- Example:
-- Electronics is a main category.
-- Computers can be a subcategory of Electronics.
--
-- ParentCategoryID helps me connect a subcategory
-- to its main category.
--
-- A main category will have NULL as ParentCategoryID.

CREATE TABLE Categories (

    CategoryID INT PRIMARY KEY,

    CategoryName VARCHAR(100) NOT NULL UNIQUE,

    ParentCategoryID INT NULL,

    CategoryStatus ENUM(
        'Active',
        'Inactive'
    ) NOT NULL DEFAULT 'Active',

    CONSTRAINT fk_category_parent
        FOREIGN KEY (ParentCategoryID)
        REFERENCES Categories(CategoryID)
        ON DELETE RESTRICT,

    CONSTRAINT chk_category_parent
        CHECK (
            ParentCategoryID IS NULL
            OR ParentCategoryID <> CategoryID
        )

);


-- TABLE 3: PRODUCTS


-- This table stores all the products available in our shop.
--
-- Example:
-- Laptop, Mouse, Keyboard, Monitor and Mobile.
--
-- Each product belongs to one category.
-- Price cannot be negative.
--
-- I am also storing the product status
-- so I can identify active and inactive products.

CREATE TABLE Products (

    ProductID INT PRIMARY KEY,

    ProductName VARCHAR(150) NOT NULL,

    CategoryID INT NOT NULL,

    Price DECIMAL(12,2) NOT NULL,

    ProductStatus ENUM(
        'Active',
        'Inactive'
    ) NOT NULL,

    CONSTRAINT chk_product_price
        CHECK (Price >= 0),

    CONSTRAINT fk_product_category
        FOREIGN KEY (CategoryID)
        REFERENCES Categories(CategoryID)
        ON DELETE RESTRICT

);



-- TABLE 4: WAREHOUSES


-- Our company stores products in different warehouses.
--
-- Example:
-- Bengaluru warehouse
-- Hyderabad warehouse
-- Chennai warehouse
-- Vijayawada warehouse
--
-- Capacity tells me how many units a warehouse can hold.
-- Capacity cannot be negative.

CREATE TABLE Warehouses (

    WarehouseID INT PRIMARY KEY,

    Location VARCHAR(100) NOT NULL,

    Capacity INT NOT NULL,

    CONSTRAINT chk_warehouse_capacity
        CHECK (Capacity >= 0)

);


-- TABLE 5: INVENTORY


-- This table tells me how much stock is available
-- for each product in each warehouse.
--
-- Example:
-- Laptop may have 20 units in Bengaluru
-- and 15 units in Hyderabad.
--
-- One product can be stored in many warehouses.
-- One warehouse can store many products.
--
-- ProductID and WarehouseID together are the primary key.
-- This stops me from adding the same product-warehouse
-- combination more than once.

CREATE TABLE Inventory (

    ProductID INT NOT NULL,

    WarehouseID INT NOT NULL,

    AvailableQuantity INT NOT NULL,

    ReorderLevel INT NOT NULL,

    PRIMARY KEY (
        ProductID,
        WarehouseID
    ),

    CONSTRAINT chk_inventory_quantity
        CHECK (AvailableQuantity >= 0),

    CONSTRAINT chk_inventory_reorder
        CHECK (ReorderLevel >= 0),

    CONSTRAINT fk_inventory_product
        FOREIGN KEY (ProductID)
        REFERENCES Products(ProductID)
        ON DELETE RESTRICT,

    CONSTRAINT fk_inventory_warehouse
        FOREIGN KEY (WarehouseID)
        REFERENCES Warehouses(WarehouseID)
        ON DELETE RESTRICT

);



-- TABLE 6: ORDERS


-- This table stores the orders placed by customers.
--
-- Example:
-- Ram can place three different orders.
-- All three orders will have different OrderIDs,
-- but they can have the same CustomerID.
--
-- OrderStatus tells me whether an order is placed,
-- shipped, delivered or cancelled.

CREATE TABLE Orders (

    OrderID INT PRIMARY KEY,

    CustomerID INT NOT NULL,

    OrderDate DATE NOT NULL,

    OrderStatus ENUM(
        'Placed',
        'Shipped',
        'Delivered',
        'Cancelled'
    ) NOT NULL,

    CONSTRAINT fk_order_customer
        FOREIGN KEY (CustomerID)
        REFERENCES Customers(CustomerID)
        ON DELETE RESTRICT

);



-- TABLE 7: ORDER ITEMS


-- One order can contain multiple products.
--
-- Example:
-- Shanmukha places one order containing:
-- 1 Laptop
-- 2 Mouse units
-- 1 Keyboard
--
-- Instead of storing all these products in one column,
-- I am storing each product in a separate row.
--
-- UnitSellingPrice is very important.
-- It stores the price at which the product was sold.
--
-- Even if the product price changes tomorrow,
-- the old order price should remain the same.

CREATE TABLE OrderItems (

    OrderItemID INT PRIMARY KEY,

    OrderID INT NOT NULL,

    ProductID INT NOT NULL,

    Quantity INT NOT NULL,

    UnitSellingPrice DECIMAL(12,2) NOT NULL,

    CONSTRAINT chk_order_quantity
        CHECK (Quantity > 0),

    CONSTRAINT chk_order_selling_price
        CHECK (UnitSellingPrice >= 0),

    CONSTRAINT fk_orderitem_order
        FOREIGN KEY (OrderID)
        REFERENCES Orders(OrderID)
        ON DELETE RESTRICT,

    CONSTRAINT fk_orderitem_product
        FOREIGN KEY (ProductID)
        REFERENCES Products(ProductID)
        ON DELETE RESTRICT

);



-- TABLE 8: PAYMENTS


-- This table stores payment details.
--
-- Example:
-- Ram purchases a laptop for Rs. 55000.
-- He may pay Rs. 30000 first and Rs. 25000 later.
--
-- That means one order can have multiple payments.
--
-- I am also storing the payment status
-- because some payments may fail.

CREATE TABLE Payments (

    PaymentID INT PRIMARY KEY,

    OrderID INT NOT NULL,

    PaymentDate DATE NOT NULL,

    Amount DECIMAL(12,2) NOT NULL,

    PaymentStatus ENUM(
        'Success',
        'Failed',
        'Pending'
    ) NOT NULL,

    CONSTRAINT chk_payment_amount
        CHECK (Amount >= 0),

    CONSTRAINT fk_payment_order
        FOREIGN KEY (OrderID)
        REFERENCES Orders(OrderID)
        ON DELETE RESTRICT

);


-- TABLE 9: RETURNS


-- Sometimes customers return purchased products.
--
-- Example:
-- Sravani purchased two keyboards.
-- She may return only one keyboard.
--
-- ReturnedQuantity stores how many units were returned.
--
-- ReturnStatus tells me whether the return
-- was accepted, rejected or is still pending.
--
-- One order item can have multiple return requests.

CREATE TABLE Returns (

    ReturnID INT PRIMARY KEY,

    OrderItemID INT NOT NULL,

    ReturnedQuantity INT NOT NULL,

    ReturnDate DATE NOT NULL,

    ReturnStatus ENUM(
        'Accepted',
        'Rejected',
        'Pending'
    ) NOT NULL,

    CONSTRAINT chk_return_quantity
        CHECK (ReturnedQuantity > 0),

    CONSTRAINT fk_return_orderitem
        FOREIGN KEY (OrderItemID)
        REFERENCES OrderItems(OrderItemID)
        ON DELETE RESTRICT

);



-- TABLE 10: REFUNDS


-- This table stores the money returned to customers.
--
-- Example:
-- Shanmukha returns a product worth Rs. 1500.
-- The company may refund Rs. 1000 first
-- and the remaining Rs. 500 later.
--
-- That means one return can have multiple refunds.
--
-- Every refund must be connected to a return.

CREATE TABLE Refunds (

    RefundID INT PRIMARY KEY,

    ReturnID INT NOT NULL,

    Amount DECIMAL(12,2) NOT NULL,

    RefundDate DATE NOT NULL,

    RefundStatus ENUM(
        'Completed',
        'Pending',
        'Failed'
    ) NOT NULL,

    CONSTRAINT chk_refund_amount
        CHECK (Amount >= 0),

    CONSTRAINT fk_refund_return
        FOREIGN KEY (ReturnID)
        REFERENCES Returns(ReturnID)
        ON DELETE RESTRICT

);


-- TABLE 11: PRICE REVISIONS


-- This is an additional table for Question 15.
--
-- In Question 15, I need to increase prices by 8%.
--
-- But I should not increase the same product price
-- again and again whenever I run the query.
--
-- So I am keeping a record of which products
-- have already received a particular price revision.
--
-- ProductID and RevisionCode together are unique.

CREATE TABLE PriceRevisions (

    ProductID INT NOT NULL,

    RevisionCode VARCHAR(50) NOT NULL,

    RevisedOn DATE NOT NULL,

    OriginalPrice DECIMAL(12,2) NOT NULL,

    RevisedPrice DECIMAL(12,2) NOT NULL,

    PRIMARY KEY (
        ProductID,
        RevisionCode
    ),

    CONSTRAINT fk_revision_product
        FOREIGN KEY (ProductID)
        REFERENCES Products(ProductID)
        ON DELETE RESTRICT,

    CONSTRAINT chk_revision_prices
        CHECK (
            OriginalPrice >= 0
            AND RevisedPrice >= 0
        )

);


-- DATABASE VERIFICATION


-- Now I am checking whether all my tables were created.

SHOW TABLES;


-- I am checking the structure of each table.

DESCRIBE Customers;

DESCRIBE Categories;

DESCRIBE Products;

DESCRIBE Warehouses;

DESCRIBE Inventory;

DESCRIBE Orders;

DESCRIBE OrderItems;

DESCRIBE Payments;

DESCRIBE Returns;

DESCRIBE Refunds;

DESCRIBE PriceRevisions;


-- I am checking the foreign key relationships.
-- This helps me confirm that my tables are connected.

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'shopsphere_db'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY
    TABLE_NAME,
    COLUMN_NAME;


-- Finally, I am checking the total number of tables.

SELECT
    COUNT(*) AS TotalTables
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'shopsphere_db'
  AND TABLE_TYPE = 'BASE TABLE';


