# AdventureWorks Sales Analytics — SQL Server & Power BI

End-to-end sales analytics project on Microsoft's **AdventureWorksDW** sample data warehouse:
a T-SQL reporting layer, analytical SQL queries, data quality checks and a Power BI star-schema model with DAX measures.

![SQL Server](https://img.shields.io/badge/SQL%20Server-CC2927?style=flat&logo=microsoftsqlserver&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-F2C811?style=flat&logo=powerbi&logoColor=black)
![DAX](https://img.shields.io/badge/DAX-1F6F43?style=flat)

## Business questions

1. How are revenue, gross profit and margin developing by year and sales channel?
2. Which product categories are growing, and which products drive most of the revenue?
3. Which territories perform best within each region?
4. Who are our most valuable internet customers, and how many come back?
5. Is the data reliable enough to report on?

## Architecture

```mermaid
flowchart LR
    A[(AdventureWorksDW<br/>dbo tables)] --> B[rpt views<br/>01_reporting_views.sql]
    B --> C[Analysis queries<br/>02 / 03]
    B --> D[Data quality checks<br/>04]
    B --> E[Power BI model<br/>star schema + DAX]
    E --> F[Report:<br/>Overview · Products · Geography · Customers]
```

The `rpt` views combine internet and reseller sales into one fact table, flatten the product hierarchy and give columns business-friendly names. Power BI reads only from these views.

## Repository structure

| Path | Content |
|---|---|
| `sql/01_reporting_views.sql` | Reporting layer: `rpt.FactSales`, `rpt.DimProduct`, `rpt.DimCustomer`, `rpt.DimDate`, `rpt.DimTerritory` |
| `sql/02_sales_analysis.sql` | Revenue & margin by channel, YoY growth by category (LAG), top products, running totals and moving averages, territory ranking, Pareto analysis |
| `sql/03_customer_analysis.sql` | RFM segmentation (NTILE), new vs. returning customers, quarterly cohort retention |
| `sql/04_data_quality_checks.sql` | Orphan keys, duplicate order lines, date logic and amount consistency checks |
| `powerbi/measures.dax` | DAX measures: margin, YTD, prior year, YoY %, rolling 3 months, share of total, ranking, new customers |
| `powerbi/model_and_report.md` | Relationships, model settings and report page design |
| `powerbi/pbip/` | Power BI project (open `AdventureWorks.pbip`): semantic model in TMDL and the 4-page report |
| `data/` | CSV extracts of the `rpt` views used by the Power BI project |
| `docs/screenshots/` | Report screenshots |

## Key findings

Figures are from the sample data (orders Dec 2010 – Jan 2014; year-over-year comparisons use the full years 2011–2013).

- **Total revenue is $109.8M**: $80.5M through resellers and $29.4M online.
- **The two channels have very different economics.** Internet sales run at a **~41% gross margin**, while reseller sales stay between **−1.5% and 3.3%** and turn negative in 2013 (−$0.49M gross profit on $33.6M revenue). Reseller pricing is the first thing to review.
- **Bikes are the core business** ($42.3M in 2013, +49% YoY), but **Accessories grew ~7x in 2013** ($0.15M → $1.05M) and Clothing +58%, so the product mix is broadening.
- **Revenue is concentrated:** 88 of 350 products sold (25%) generate 80% of revenue. The top product, *Mountain-200 Black, 38*, alone brings in $4.4M (4.0%).
- **Customer base:** of 18,484 internet customers, the *Loyal* segment (4,214 customers with 2+ orders and recent activity) produces $11.2M, while 2,109 *At Risk* repeat customers ($7.9M historical revenue) have not ordered for ~9 months on average.
- **Data quality:** all seven checks pass (no orphan keys, duplicates or inconsistent amounts).

## Report

Power BI report screenshots will be added here. The model, measures and page design are documented in [`powerbi/model_and_report.md`](powerbi/model_and_report.md).

<!-- Screenshot table: un-comment after adding PNGs to docs/screenshots/
| Overview | Products |
|---|---|
| ![Overview](docs/screenshots/01_overview.png) | ![Products](docs/screenshots/02_products.png) |
| **Geography** | **Customers** |
| ![Geography](docs/screenshots/03_geography.png) | ![Customers](docs/screenshots/04_customers.png) |
-->

## How to run

**Quick start (no SQL Server needed):** download the repository, open `powerbi/pbip/AdventureWorks.pbip` in Power BI Desktop and refresh. The model loads CSV extracts of the reporting views from `data/` on GitHub (choose *Anonymous* when asked for credentials).

**Full setup:**

1. Install SQL Server (Developer or Express edition) and SSMS.
2. Download `AdventureWorksDW2022.bak` from the [official Microsoft page](https://learn.microsoft.com/en-us/sql/samples/adventureworks-install-configure) and restore it.
3. Run the scripts in `sql/` in order (01 creates the views, 02–04 are read-only queries).
4. Build the Power BI model following `powerbi/model_and_report.md`.

## Data source and license

The data is Microsoft's **AdventureWorksDW** sample database from [microsoft/sql-server-samples](https://github.com/microsoft/sql-server-samples), released under the MIT License. It is fictional and contains no real customer data.
The SQL, DAX and documentation in this repository are released under the MIT License (see `LICENSE`).
