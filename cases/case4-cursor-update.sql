-- @@title Row-by-row cursor update
-- @@problem A nightly stored procedure loops over one month of orders with a cursor and runs one UPDATE per order.
-- @@fix One set-based UPDATE that joins the summed order lines.
-- @@reset
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_OrderLines_OrderId')
    CREATE INDEX IX_OrderLines_OrderId ON dbo.OrderLines (OrderId) INCLUDE (Quantity, UnitPrice);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Orders_OrderDate')
    CREATE INDEX IX_Orders_OrderDate ON dbo.Orders (OrderDate);
-- @@before
SET NOCOUNT ON;
DECLARE @id INT, @total DECIMAL(12,2);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT OrderId FROM dbo.Orders WHERE OrderDate >= '2026-05-01' AND OrderDate < '2026-06-01';
OPEN c;
FETCH NEXT FROM c INTO @id;
WHILE @@FETCH_STATUS = 0
BEGIN
    SELECT @total = SUM(Quantity * UnitPrice) FROM dbo.OrderLines WHERE OrderId = @id;
    UPDATE dbo.Orders SET Total = ISNULL(@total, 0) WHERE OrderId = @id;
    FETCH NEXT FROM c INTO @id;
END
CLOSE c;
DEALLOCATE c;
-- @@fix-sql
SELECT 1; -- The fix is a rewrite of the procedure body.
-- @@after
SET NOCOUNT ON;
UPDATE o
SET Total = ISNULL(x.Total, 0)
FROM dbo.Orders o
OUTER APPLY (SELECT SUM(l.Quantity * l.UnitPrice) AS Total FROM dbo.OrderLines l WHERE l.OrderId = o.OrderId) x
WHERE o.OrderDate >= '2026-05-01' AND o.OrderDate < '2026-06-01';
