-- @@title Catch-all search procedure
-- @@problem The order search screen uses one procedure with optional filters written as (@p IS NULL OR col = @p). SQL Server builds one plan that must work for every combination, so it scans instead of seeking on the customer index.
-- @@fix Add OPTION (RECOMPILE) so each call gets a plan for the filters actually supplied (dynamic SQL with sp_executesql is the alternative for very high call rates).
-- @@reset
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Orders_CustomerId')
    CREATE INDEX IX_Orders_CustomerId ON dbo.Orders (CustomerId) INCLUDE (OrderDate, Status, Total);
DROP PROCEDURE IF EXISTS dbo.SearchOrders_Before;
DROP PROCEDURE IF EXISTS dbo.SearchOrders_After;
EXEC ('CREATE PROCEDURE dbo.SearchOrders_Before @CustomerId INT = NULL, @Status VARCHAR(12) = NULL, @From DATETIME2(0) = NULL, @To DATETIME2(0) = NULL AS
SELECT TOP (100) o.OrderId, o.CustomerId, o.OrderDate, o.Status, o.Total
FROM dbo.Orders o
WHERE (@CustomerId IS NULL OR o.CustomerId = @CustomerId)
  AND (@Status IS NULL OR o.Status = @Status)
  AND (@From IS NULL OR o.OrderDate >= @From)
  AND (@To IS NULL OR o.OrderDate < @To)
ORDER BY o.OrderDate DESC;');
EXEC ('CREATE PROCEDURE dbo.SearchOrders_After @CustomerId INT = NULL, @Status VARCHAR(12) = NULL, @From DATETIME2(0) = NULL, @To DATETIME2(0) = NULL AS
SELECT TOP (100) o.OrderId, o.CustomerId, o.OrderDate, o.Status, o.Total
FROM dbo.Orders o
WHERE (@CustomerId IS NULL OR o.CustomerId = @CustomerId)
  AND (@Status IS NULL OR o.Status = @Status)
  AND (@From IS NULL OR o.OrderDate >= @From)
  AND (@To IS NULL OR o.OrderDate < @To)
ORDER BY o.OrderDate DESC
OPTION (RECOMPILE);');
-- @@before
EXEC dbo.SearchOrders_Before @CustomerId = 123456;
-- @@fix-sql
SELECT 1; -- The fix is OPTION (RECOMPILE) inside the procedure.
-- @@after
EXEC dbo.SearchOrders_After @CustomerId = 123456;
