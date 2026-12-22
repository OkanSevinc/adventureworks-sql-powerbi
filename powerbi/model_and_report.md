# Power BI model and report design

## 1. Load the data

1. Restore **AdventureWorksDW** on SQL Server (see the main README).
2. Run `sql/01_reporting_views.sql`.
3. Power BI Desktop → **Get data → SQL Server** → select the five views in the `rpt` schema:
   `FactSales`, `DimDate`, `DimProduct`, `DimCustomer`, `DimTerritory` (Import mode).
4. Rename the tables to drop the `rpt` prefix.

## 2. Model (star schema)

```mermaid
erDiagram
    DimDate      ||--o{ FactSales : "DateKey = OrderDateKey"
    DimProduct   ||--o{ FactSales : "ProductKey"
    DimCustomer  ||--o{ FactSales : "CustomerKey"
    DimTerritory ||--o{ FactSales : "SalesTerritoryKey"
```

| From (many) | To (one) | Cardinality | Filter direction |
|---|---|---|---|
| FactSales[OrderDateKey] | DimDate[DateKey] | Many-to-one | Single |
| FactSales[ProductKey] | DimProduct[ProductKey] | Many-to-one | Single |
| FactSales[CustomerKey] | DimCustomer[CustomerKey] | Many-to-one | Single |
| FactSales[SalesTerritoryKey] | DimTerritory[SalesTerritoryKey] | Many-to-one | Single |

Model settings:
- Mark **DimDate** as date table (Table tools → Mark as date table → `Date`).
- Sort `DimDate[Month]` by `MonthNumber`.
- Hide all key columns and the raw amount columns in FactSales; expose measures only.
- Create a hierarchy in DimProduct: **Category → Subcategory → Product**.
- Create a hierarchy in DimDate: **Year → Quarter → Month → Date**.
- Add the measures from `measures.dax` to an empty `_Measures` table.

Formats: Revenue / Profit `#,0` (currency), margins and growth `0.0%`.

## 3. Report pages

### Page 1 — Executive overview
- KPI cards: **Revenue**, **Gross Profit**, **Gross Margin %**, **Orders**, **Revenue YoY Arrow**
- Line chart: Revenue and Revenue PY by YearMonth
- Clustered bar: Revenue by Category
- Donut: Revenue by Channel
- Slicers: Year, Channel, Territory Group

### Page 2 — Product performance
- Matrix: Category → Subcategory → Product with Revenue, Gross Margin %, Revenue % of Total, Product Rank
- Scatter: Revenue (x) vs Gross Margin % (y) per Subcategory, size = Quantity
- Top N filter on the matrix (Top 10 by Revenue)

### Page 3 — Geography
- Filled map / Azure map: Revenue by Country
- Bar chart: Revenue by Region, colour by Group
- Table: Region, Revenue, Revenue YoY %, Gross Margin %

### Page 4 — Customers (Internet channel)
- Cards: Customers, New Customers, Returning Customers, Average Order Value
- Column chart: New vs Returning Customers by YearMonth
- Bar charts: Revenue by IncomeBand, Revenue by Education
- Page-level filter: Channel = Internet

## 4. Screenshots

Save page screenshots as PNG to `docs/screenshots/` with these names so the main README picks them up:
`01_overview.png`, `02_products.png`, `03_geography.png`, `04_customers.png`.
