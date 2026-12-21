-- @@title Scalar function per row
-- @@problem A "top customers" screen calls a scalar function for every customer in the country, which runs one query per row (about 25,000 times). SET STATISTICS IO hides those reads, so measure elapsed time.
-- @@fix Replace the function with a set-based CROSS APPLY so the count is computed in one plan.
-- @@reset
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Orders_CustomerId')
    CREATE INDEX IX_Orders_CustomerId ON dbo.Orders (CustomerId) INCLUDE (OrderDate, Status, Total);
DROP FUNCTION IF EXISTS dbo.fn_CustomerOrderCount;
EXEC ('CREATE FUNCTION dbo.fn_CustomerOrderCount (@CustomerId INT) RETURNS INT WITH INLINE = OFF AS
BEGIN
    RETURN (SELECT COUNT(*) FROM dbo.Orders WHERE CustomerId = @CustomerId AND Status <> ''Cancelled'');
END');
-- @@before
SELECT TOP (50) c.CustomerId, c.FullName, dbo.fn_CustomerOrderCount(c.CustomerId) AS OrderCount
FROM dbo.Customers c
WHERE c.Country = 'Egypt'
ORDER BY OrderCount DESC, c.CustomerId;
-- @@fix-sql
SELECT 1; -- The fix is a query rewrite.
-- @@after
SELECT TOP (50) c.CustomerId, c.FullName, x.OrderCount
FROM dbo.Customers c
CROSS APPLY (SELECT COUNT(*) AS OrderCount FROM dbo.Orders o
             WHERE o.CustomerId = c.CustomerId AND o.Status <> 'Cancelled') x
WHERE c.Country = 'Egypt'
ORDER BY x.OrderCount DESC, c.CustomerId;
