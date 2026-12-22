/* =============================================================================
   04_data_quality_checks.sql
   -----------------------------------------------------------------------------
   Checks to run before refreshing the Power BI model. Every query returns a
   single row: CheckName, FailedRows. FailedRows = 0 means the check passed.
   ============================================================================= */

SELECT N'Fact rows with unknown product'      AS CheckName, COUNT(*) AS FailedRows
FROM rpt.FactSales s
WHERE NOT EXISTS (SELECT 1 FROM rpt.DimProduct p WHERE p.ProductKey = s.ProductKey)

UNION ALL
SELECT N'Fact rows with unknown order date', COUNT(*)
FROM rpt.FactSales s
WHERE NOT EXISTS (SELECT 1 FROM rpt.DimDate d WHERE d.DateKey = s.OrderDateKey)

UNION ALL
SELECT N'Internet rows with unknown customer', COUNT(*)
FROM rpt.FactSales s
WHERE s.Channel = N'Internet'
  AND NOT EXISTS (SELECT 1 FROM rpt.DimCustomer c WHERE c.CustomerKey = s.CustomerKey)

UNION ALL
SELECT N'Duplicate order lines', COUNT(*)
FROM (
    SELECT Channel, SalesOrderNumber, SalesOrderLineNumber
    FROM rpt.FactSales
    GROUP BY Channel, SalesOrderNumber, SalesOrderLineNumber
    HAVING COUNT(*) > 1
) dup

UNION ALL
SELECT N'Ship date before order date', COUNT(*)
FROM rpt.FactSales s
WHERE s.ShipDateKey < s.OrderDateKey

UNION ALL
SELECT N'Non-positive quantity or sales amount', COUNT(*)
FROM rpt.FactSales s
WHERE s.Quantity <= 0 OR s.SalesAmount <= 0

UNION ALL
SELECT N'Sales amount differs from qty x price - discount (> 0.01)', COUNT(*)
FROM rpt.FactSales s
WHERE ABS(s.SalesAmount - (s.Quantity * s.UnitPrice - s.DiscountAmount)) > 0.01;
