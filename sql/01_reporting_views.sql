/* =============================================================================
   01_reporting_views.sql
   -----------------------------------------------------------------------------
   Creates a thin reporting layer (schema: rpt) on top of AdventureWorksDW.
   Power BI connects only to these views, never to the raw dbo tables:
     - column names are business friendly
     - internet and reseller sales are combined into one fact with a Channel column
     - the product hierarchy (category > subcategory > product) is flattened
   Target: SQL Server 2016+ (CREATE OR ALTER requires 2016 SP1)
   ============================================================================= */

IF SCHEMA_ID(N'rpt') IS NULL
    EXEC (N'CREATE SCHEMA rpt AUTHORIZATION dbo;');
GO

/* -----------------------------------------------------------------------------
   rpt.FactSales : one row per order line, both sales channels
   ----------------------------------------------------------------------------- */
CREATE OR ALTER VIEW rpt.FactSales
AS
SELECT
    N'Internet'                          AS Channel,
    f.SalesOrderNumber,
    f.SalesOrderLineNumber,
    f.OrderDateKey,
    f.ShipDateKey,
    f.ProductKey,
    f.CustomerKey,
    CAST(NULL AS int)                    AS ResellerKey,
    f.SalesTerritoryKey,
    f.PromotionKey,
    f.OrderQuantity                      AS Quantity,
    f.UnitPrice,
    f.DiscountAmount,
    f.SalesAmount,
    f.TotalProductCost,
    f.SalesAmount - f.TotalProductCost   AS GrossProfit,
    f.TaxAmt                             AS TaxAmount,
    f.Freight
FROM dbo.FactInternetSales AS f

UNION ALL

SELECT
    N'Reseller',
    r.SalesOrderNumber,
    r.SalesOrderLineNumber,
    r.OrderDateKey,
    r.ShipDateKey,
    r.ProductKey,
    CAST(NULL AS int),
    r.ResellerKey,
    r.SalesTerritoryKey,
    r.PromotionKey,
    r.OrderQuantity,
    r.UnitPrice,
    r.DiscountAmount,
    r.SalesAmount,
    r.TotalProductCost,
    r.SalesAmount - r.TotalProductCost,
    r.TaxAmt,
    r.Freight
FROM dbo.FactResellerSales AS r;
GO

/* -----------------------------------------------------------------------------
   rpt.DimProduct : flattened product hierarchy
   ----------------------------------------------------------------------------- */
CREATE OR ALTER VIEW rpt.DimProduct
AS
SELECT
    p.ProductKey,
    p.ProductAlternateKey                                   AS ProductCode,
    p.EnglishProductName                                    AS Product,
    ISNULL(sc.EnglishProductSubcategoryName, N'(None)')     AS Subcategory,
    ISNULL(pc.EnglishProductCategoryName,   N'(None)')      AS Category,
    ISNULL(p.Color, N'NA')                                  AS Color,
    p.ModelName                                             AS Model,
    p.ListPrice,
    p.StandardCost,
    CASE WHEN p.EndDate IS NULL THEN N'Current' ELSE N'Discontinued' END AS ProductStatus
FROM dbo.DimProduct AS p
LEFT JOIN dbo.DimProductSubcategory AS sc ON sc.ProductSubcategoryKey = p.ProductSubcategoryKey
LEFT JOIN dbo.DimProductCategory    AS pc ON pc.ProductCategoryKey    = sc.ProductCategoryKey;
GO

/* -----------------------------------------------------------------------------
   rpt.DimCustomer : customer with geography and simple segments
   ----------------------------------------------------------------------------- */
CREATE OR ALTER VIEW rpt.DimCustomer
AS
SELECT
    c.CustomerKey,
    c.CustomerAlternateKey                        AS CustomerCode,
    CONCAT(c.FirstName, N' ', c.LastName)          AS Customer,
    CASE c.Gender WHEN N'M' THEN N'Male' WHEN N'F' THEN N'Female' ELSE N'Unknown' END AS Gender,
    c.YearlyIncome,
    CASE
        WHEN c.YearlyIncome <  50000 THEN N'< 50K'
        WHEN c.YearlyIncome < 100000 THEN N'50K - 100K'
        ELSE N'100K +'
    END                                            AS IncomeBand,
    c.EnglishEducation                             AS Education,
    c.EnglishOccupation                            AS Occupation,
    c.DateFirstPurchase,
    g.City,
    g.StateProvinceName                            AS StateProvince,
    g.EnglishCountryRegionName                     AS Country
FROM dbo.DimCustomer  AS c
LEFT JOIN dbo.DimGeography AS g ON g.GeographyKey = c.GeographyKey;
GO

/* -----------------------------------------------------------------------------
   rpt.DimDate : calendar used by Power BI (marked as date table)
   ----------------------------------------------------------------------------- */
CREATE OR ALTER VIEW rpt.DimDate
AS
SELECT
    d.DateKey,
    d.FullDateAlternateKey                                   AS [Date],
    d.CalendarYear                                           AS [Year],
    CONCAT(N'Q', d.CalendarQuarter)                          AS [Quarter],
    d.MonthNumberOfYear                                      AS MonthNumber,
    d.EnglishMonthName                                       AS [Month],
    CONCAT(d.CalendarYear, N'-', RIGHT(CONCAT(N'0', d.MonthNumberOfYear), 2)) AS YearMonth,
    d.EnglishDayNameOfWeek                                   AS [Weekday],
    d.FiscalYear
FROM dbo.DimDate AS d;
GO

/* -----------------------------------------------------------------------------
   rpt.DimTerritory
   ----------------------------------------------------------------------------- */
CREATE OR ALTER VIEW rpt.DimTerritory
AS
SELECT
    t.SalesTerritoryKey,
    t.SalesTerritoryRegion   AS Region,
    t.SalesTerritoryCountry  AS Country,
    t.SalesTerritoryGroup    AS [Group]
FROM dbo.DimSalesTerritory AS t;
GO
