-- @@title Parameter type mismatch
-- @@problem CustomerCode is VARCHAR, but the app sends the value as NVARCHAR (the .NET default for strings). SQL Server converts every row, so the unique index cannot be used for a seek.
-- @@fix Send the parameter as VARCHAR(20) to match the column (in Dapper: new DbString { IsAnsi = true, Length = 20 }; in EF Core: configure the column as IsUnicode(false)).
-- @@reset
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Orders_CustomerId')
    CREATE INDEX IX_Orders_CustomerId ON dbo.Orders (CustomerId) INCLUDE (OrderDate, Status, Total);
-- @@before
DECLARE @code NVARCHAR(20) = N'C0123456';
SELECT c.CustomerId, c.FullName, o.OrderId, o.OrderDate, o.Total
FROM dbo.Customers c
JOIN dbo.Orders o ON o.CustomerId = c.CustomerId
WHERE c.CustomerCode = @code;
-- @@fix-sql
SELECT 1; -- No schema change: the fix is in the application's parameter type.
-- @@after
DECLARE @code VARCHAR(20) = 'C0123456';
SELECT c.CustomerId, c.FullName, o.OrderId, o.OrderDate, o.Total
FROM dbo.Customers c
JOIN dbo.Orders o ON o.CustomerId = c.CustomerId
WHERE c.CustomerCode = @code;
