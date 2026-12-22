/* =============================================================================
   03_customer_analysis.sql
   -----------------------------------------------------------------------------
   Internet customers: RFM segmentation, new vs. returning customers and
   first-purchase cohort retention.
   Reference date for recency = day after the last order in the data set.
   ============================================================================= */

/* Q1. RFM segmentation ----------------------------------------------------- */
WITH orders AS
(
    SELECT
        s.CustomerKey,
        s.SalesOrderNumber,
        d.[Date]          AS OrderDate,
        SUM(s.SalesAmount) AS OrderAmount
    FROM rpt.FactSales AS s
    JOIN rpt.DimDate   AS d ON d.DateKey = s.OrderDateKey
    WHERE s.Channel = N'Internet'
    GROUP BY s.CustomerKey, s.SalesOrderNumber, d.[Date]
),
ref AS
(
    SELECT DATEADD(DAY, 1, MAX(OrderDate)) AS RefDate FROM orders
),
rfm AS
(
    SELECT
        o.CustomerKey,
        DATEDIFF(DAY, MAX(o.OrderDate), MAX(r.RefDate))  AS RecencyDays,
        COUNT(*)                                         AS Frequency,
        SUM(o.OrderAmount)                               AS Monetary
    FROM orders AS o
    CROSS JOIN ref AS r
    GROUP BY o.CustomerKey
),
scored AS
(
    SELECT
        CustomerKey, RecencyDays, Frequency, Monetary,
        NTILE(5) OVER (ORDER BY RecencyDays DESC) AS R,   -- 5 = most recent
        NTILE(5) OVER (ORDER BY Monetary   ASC)  AS M     -- 5 = highest spend
        -- Frequency is used as-is: most customers have 1-3 orders, so quintiles
        -- would split identical values into different buckets.
    FROM rfm
)
SELECT
    CASE
        WHEN R >= 4 AND Frequency >= 3 AND M >= 4 THEN N'Champions'
        WHEN R >= 3 AND Frequency >= 2            THEN N'Loyal'
        WHEN R >= 4 AND Frequency  = 1            THEN N'New / Promising'
        WHEN R <= 2 AND Frequency >= 2            THEN N'At Risk'
        WHEN R <= 2 AND Frequency  = 1            THEN N'Lost'
        ELSE N'Needs Attention'
    END                         AS Segment,
    COUNT(*)                    AS Customers,
    AVG(RecencyDays)            AS AvgRecencyDays,
    AVG(CAST(Frequency AS decimal(10,2))) AS AvgOrders,
    SUM(Monetary)               AS Revenue
FROM scored
GROUP BY
    CASE
        WHEN R >= 4 AND Frequency >= 3 AND M >= 4 THEN N'Champions'
        WHEN R >= 3 AND Frequency >= 2            THEN N'Loyal'
        WHEN R >= 4 AND Frequency  = 1            THEN N'New / Promising'
        WHEN R <= 2 AND Frequency >= 2            THEN N'At Risk'
        WHEN R <= 2 AND Frequency  = 1            THEN N'Lost'
        ELSE N'Needs Attention'
    END
ORDER BY Revenue DESC;


/* Q2. New vs. returning customers per month -------------------------------- */
WITH first_order AS
(
    SELECT s.CustomerKey, MIN(s.OrderDateKey) AS FirstOrderDateKey
    FROM rpt.FactSales AS s
    WHERE s.Channel = N'Internet'
    GROUP BY s.CustomerKey
)
SELECT
    d.YearMonth,
    COUNT(DISTINCT CASE WHEN s.OrderDateKey =  fo.FirstOrderDateKey THEN s.CustomerKey END) AS NewCustomers,
    COUNT(DISTINCT CASE WHEN s.OrderDateKey >  fo.FirstOrderDateKey THEN s.CustomerKey END) AS ReturningCustomers
FROM rpt.FactSales AS s
JOIN first_order   AS fo ON fo.CustomerKey = s.CustomerKey
JOIN rpt.DimDate   AS d  ON d.DateKey      = s.OrderDateKey
WHERE s.Channel = N'Internet'
GROUP BY d.YearMonth
ORDER BY d.YearMonth;


/* Q3. Cohort retention: share of each first-purchase quarter cohort that
       ordered again in later quarters ---------------------------------------- */
WITH cust_quarter AS
(
    SELECT DISTINCT
        s.CustomerKey,
        d.[Year] * 4 + CAST(RIGHT(d.[Quarter], 1) AS int) - 1 AS QuarterIndex
    FROM rpt.FactSales AS s
    JOIN rpt.DimDate   AS d ON d.DateKey = s.OrderDateKey
    WHERE s.Channel = N'Internet'
),
cohort AS
(
    SELECT CustomerKey, MIN(QuarterIndex) AS CohortQuarter
    FROM cust_quarter
    GROUP BY CustomerKey
),
activity AS
(
    SELECT
        c.CohortQuarter,
        cq.QuarterIndex - c.CohortQuarter AS QuartersSinceFirst,
        COUNT(*)                         AS ActiveCustomers
    FROM cust_quarter AS cq
    JOIN cohort       AS c ON c.CustomerKey = cq.CustomerKey
    GROUP BY c.CohortQuarter, cq.QuarterIndex - c.CohortQuarter
)
SELECT
    CONCAT(a.CohortQuarter / 4, N'-Q', a.CohortQuarter % 4 + 1)       AS Cohort,
    a.QuartersSinceFirst,
    a.ActiveCustomers,
    CAST(1.0 * a.ActiveCustomers
         / MAX(CASE WHEN a.QuartersSinceFirst = 0 THEN a.ActiveCustomers END)
               OVER (PARTITION BY a.CohortQuarter) AS decimal(6,4))   AS RetentionRate
FROM activity AS a
ORDER BY a.CohortQuarter, a.QuartersSinceFirst;
