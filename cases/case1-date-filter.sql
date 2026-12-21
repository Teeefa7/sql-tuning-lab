-- @@title Date filter + missing index
-- @@problem The monthly report wraps OrderDate in YEAR() and MONTH(), so SQL Server must read every order, and there is no index on Status or OrderDate.
-- @@fix Rewrite the filter as a date range and add a covering index on (Status, OrderDate).
-- @@reset
DROP INDEX IF EXISTS IX_Orders_Status_OrderDate ON dbo.Orders;
-- @@before
SELECT o.OrderId, o.CustomerId, o.OrderDate, o.Total
FROM dbo.Orders o
WHERE YEAR(o.OrderDate) = 2026 AND MONTH(o.OrderDate) = 6 AND o.Status = 'Delivered'
ORDER BY o.OrderDate;
-- @@fix-sql
CREATE INDEX IX_Orders_Status_OrderDate ON dbo.Orders (Status, OrderDate) INCLUDE (CustomerId, Total);
-- @@after
SELECT o.OrderId, o.CustomerId, o.OrderDate, o.Total
FROM dbo.Orders o
WHERE o.OrderDate >= '2026-06-01' AND o.OrderDate < '2026-07-01' AND o.Status = 'Delivered'
ORDER BY o.OrderDate;
