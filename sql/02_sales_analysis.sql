/* =============================================================================
   02_sales_analysis.sql
   -----------------------------------------------------------------------------
   Business questions answered with T-SQL on top of the rpt views.
   Note: 2010 (3 days) and 2014 (Jan only) are partial years in the sample data,
   so year-over-year comparisons use full years 2011-2013.
   ============================================================================= */

/* Q1. Revenue, gross profit and margin by year and channel ------------------ */
SELECT
    d.[Year],
    s.Channel,
    SUM(s.SalesAmount)                                          AS Revenue,
    SUM(s.GrossProfit)                                          AS GrossProfit,
    CAST(SUM(s.GrossProfit) / NULLIF(SUM(s.SalesAmount), 0) AS decimal(6,4)) AS GrossMargin
FROM rpt.FactSales AS s
JOIN rpt.DimDate   AS d ON d.DateKey = s.OrderDateKey
WHERE d.[Year] BETWEEN 2011 AND 2013
GROUP BY d.[Year], s.Channel
ORDER BY d.[Year], s.Channel;


/* Q2. Year-over-year growth by product category ----------------------------- */
WITH yearly AS
(
    SELECT
        p.Category,
        d.[Year],
        SUM(s.SalesAmount) AS Revenue
    FROM rpt.FactSales  AS s
    JOIN rpt.DimDate    AS d ON d.DateKey    = s.OrderDateKey
    JOIN rpt.DimProduct AS p ON p.ProductKey = s.ProductKey
    WHERE d.[Year] BETWEEN 2011 AND 2013
    GROUP BY p.Category, d.[Year]
)
SELECT
    Category,
    [Year],
    Revenue,
    LAG(Revenue) OVER (PARTITION BY Category ORDER BY [Year])  AS PrevYearRevenue,
    CAST((Revenue - LAG(Revenue) OVER (PARTITION BY Category ORDER BY [Year]))
         / NULLIF(LAG(Revenue) OVER (PARTITION BY Category ORDER BY [Year]), 0) AS decimal(8,4)) AS YoYGrowth
FROM yearly
ORDER BY Category, [Year];


/* Q3. Top 10 products by revenue and their share of total ------------------- */
WITH product_sales AS
(
    SELECT
        p.Product,
        p.Category,
        SUM(s.SalesAmount) AS Revenue,
        SUM(s.GrossProfit) AS GrossProfit
    FROM rpt.FactSales  AS s
    JOIN rpt.DimProduct AS p ON p.ProductKey = s.ProductKey
    GROUP BY p.Product, p.Category
)
SELECT TOP (10)
    Product,
    Category,
    Revenue,
    GrossProfit,
    CAST(Revenue / SUM(Revenue) OVER () AS decimal(6,4))       AS ShareOfTotal
FROM product_sales
ORDER BY Revenue DESC;


/* Q4. Monthly revenue with running total and 3-month moving average -------- */
WITH monthly AS
(
    SELECT
        d.YearMonth,
        SUM(s.SalesAmount) AS Revenue
    FROM rpt.FactSales AS s
    JOIN rpt.DimDate   AS d ON d.DateKey = s.OrderDateKey
    WHERE s.Channel = N'Internet'
    GROUP BY d.YearMonth
)
SELECT
    YearMonth,
    Revenue,
    SUM(Revenue) OVER (ORDER BY YearMonth ROWS UNBOUNDED PRECEDING)          AS RunningTotal,
    AVG(Revenue) OVER (ORDER BY YearMonth ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS MovingAvg3M
FROM monthly
ORDER BY YearMonth;


/* Q5. Revenue by sales territory group and its rank inside the group ------- */
SELECT
    t.[Group],
    t.Region,
    SUM(s.SalesAmount)                                                      AS Revenue,
    RANK() OVER (PARTITION BY t.[Group] ORDER BY SUM(s.SalesAmount) DESC)   AS RankInGroup
FROM rpt.FactSales    AS s
JOIN rpt.DimTerritory AS t ON t.SalesTerritoryKey = s.SalesTerritoryKey
GROUP BY t.[Group], t.Region
ORDER BY t.[Group], RankInGroup;


/* Q6. Pareto: how many products make up 80% of revenue? -------------------- */
WITH product_sales AS
(
    SELECT s.ProductKey, SUM(s.SalesAmount) AS Revenue
    FROM rpt.FactSales AS s
    GROUP BY s.ProductKey
),
ranked AS
(
    SELECT
        ProductKey,
        Revenue,
        SUM(Revenue) OVER (ORDER BY Revenue DESC, ProductKey ROWS UNBOUNDED PRECEDING)
            / SUM(Revenue) OVER ()                                  AS CumulativeShare
    FROM product_sales
)
SELECT
    COUNT(*)                                                         AS ProductsSold,
    SUM(CASE WHEN CumulativeShare <= 0.80 THEN 1 ELSE 0 END) + 1     AS ProductsFor80Pct
FROM ranked;
