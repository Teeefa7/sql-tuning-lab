-- SQL Server Tuning Lab: deterministic fake data
-- 200,000 customers, 5,000 products, 1,000,000 orders, about 2,100,000 order lines.
-- Takes 1 to 3 minutes on a laptop.
USE TuningLab;
GO
SET NOCOUNT ON;

;WITH n AS (SELECT TOP (200000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS i
            FROM sys.all_objects a CROSS JOIN sys.all_objects b)
INSERT dbo.Customers (CustomerCode, FullName, Email, Country, CreatedAt)
SELECT CONCAT('C', RIGHT(CONCAT('0000000', i), 7)),
       CONCAT(N'Customer ', i),
       CONCAT('customer', i, '@example.com'),
       CHOOSE(1 + i % 8, 'Egypt', 'UAE', 'Saudi Arabia', 'Jordan', 'UK', 'Germany', 'USA', 'Canada'),
       DATEADD(DAY, -(i % 1500), '2026-12-01')
FROM n;

;WITH n AS (SELECT TOP (5000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS i FROM sys.all_objects a CROSS JOIN sys.all_objects b)
INSERT dbo.Products (Sku, Name, Category, UnitPrice)
SELECT CONCAT('SKU-', 10000 + i), CONCAT(N'Product ', i),
       CHOOSE(1 + i % 6, 'Laptops', 'Monitors', 'Accessories', 'Networking', 'Storage', 'Printers'),
       CAST(5 + (i * 37 % 995) AS DECIMAL(10,2))
FROM n;

;WITH n AS (SELECT TOP (1000000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS i
            FROM sys.all_objects a CROSS JOIN sys.all_objects b CROSS JOIN sys.all_objects c)
INSERT dbo.Orders (CustomerId, OrderDate, Status, Total, Notes)
SELECT 1 + ABS(CHECKSUM(i * 7919)) % 200000,
       DATEADD(MINUTE, -(ABS(CHECKSUM(i * 104729)) % (60 * 24 * 1095)), '2026-12-01'),
       CHOOSE(1 + ABS(CHECKSUM(i * 31)) % 20, 'Pending', 'Processing', 'Shipped', 'Cancelled',
              'Delivered', 'Delivered', 'Delivered', 'Delivered', 'Delivered', 'Delivered',
              'Delivered', 'Delivered', 'Delivered', 'Delivered', 'Delivered', 'Delivered',
              'Delivered', 'Delivered', 'Delivered', 'Delivered'),
       0,
       CASE WHEN i % 10 = 0 THEN N'Gift wrap requested' END
FROM n;

;WITH lines AS (SELECT v FROM (VALUES (1), (2), (3)) AS t(v))
INSERT dbo.OrderLines (OrderId, ProductId, Quantity, UnitPrice)
SELECT o.OrderId, p.ProductId, 1 + (o.OrderId + l.v) % 5, p.UnitPrice
FROM dbo.Orders o
JOIN lines l ON l.v <= 1 + o.OrderId % 3 + (CASE WHEN o.OrderId % 7 = 0 THEN 1 ELSE 0 END)
JOIN dbo.Products p ON p.ProductId = 1 + ABS(CHECKSUM(o.OrderId * 13 + l.v)) % 5000;

-- Totals stay 0 here on purpose: case 4 fills them, slow way and fast way.
UPDATE STATISTICS dbo.Customers WITH FULLSCAN;
UPDATE STATISTICS dbo.Orders WITH FULLSCAN;
UPDATE STATISTICS dbo.OrderLines WITH FULLSCAN;
GO
