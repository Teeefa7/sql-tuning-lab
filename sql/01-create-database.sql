-- SQL Server Tuning Lab: schema
-- Creates a realistic order-management database. Run on SQL Server 2019 or later.
IF DB_ID('TuningLab') IS NULL CREATE DATABASE TuningLab;
GO
USE TuningLab;
GO
ALTER DATABASE TuningLab SET RECOVERY SIMPLE;
GO
DROP TABLE IF EXISTS dbo.OrderLines;
DROP TABLE IF EXISTS dbo.Orders;
DROP TABLE IF EXISTS dbo.Products;
DROP TABLE IF EXISTS dbo.Customers;
GO
CREATE TABLE dbo.Customers
(
    CustomerId   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Customers PRIMARY KEY,
    CustomerCode VARCHAR(20)  NOT NULL,          -- varchar on purpose: case 2 shows implicit conversion
    FullName     NVARCHAR(100) NOT NULL,
    Email        VARCHAR(200) NOT NULL,
    Country      VARCHAR(40)  NOT NULL,
    CreatedAt    DATETIME2(0) NOT NULL
);
CREATE TABLE dbo.Products
(
    ProductId  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Products PRIMARY KEY,
    Sku        VARCHAR(20)   NOT NULL,
    Name       NVARCHAR(100) NOT NULL,
    Category   VARCHAR(40)   NOT NULL,
    UnitPrice  DECIMAL(10,2) NOT NULL
);
CREATE TABLE dbo.Orders
(
    OrderId     INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Orders PRIMARY KEY,
    CustomerId  INT           NOT NULL CONSTRAINT FK_Orders_Customers REFERENCES dbo.Customers(CustomerId),
    OrderDate   DATETIME2(0)  NOT NULL,
    Status      VARCHAR(12)   NOT NULL,
    Total       DECIMAL(12,2) NOT NULL CONSTRAINT DF_Orders_Total DEFAULT (0),
    Notes       NVARCHAR(400) NULL
);
CREATE TABLE dbo.OrderLines
(
    OrderLineId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_OrderLines PRIMARY KEY,
    OrderId     INT           NOT NULL CONSTRAINT FK_OrderLines_Orders REFERENCES dbo.Orders(OrderId),
    ProductId   INT           NOT NULL CONSTRAINT FK_OrderLines_Products REFERENCES dbo.Products(ProductId),
    Quantity    INT           NOT NULL,
    UnitPrice   DECIMAL(10,2) NOT NULL
);
-- Only the indexes a typical "first version" app has. The cases add the right ones.
CREATE UNIQUE INDEX UX_Customers_CustomerCode ON dbo.Customers(CustomerCode);
GO
