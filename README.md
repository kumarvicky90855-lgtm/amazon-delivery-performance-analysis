# Amazon Delivery Performance Analysis

SQL Server and Power BI project that looks at what slows deliveries down and how often the delivery promise is missed.

![Dashboard](dashboard.png)

## Dataset
Amazon Delivery Dataset from Kaggle (sujalsuthar): 43,739 orders, 11 Feb to 6 Apr 2022.

## Tools
SQL Server (SSMS), Power BI, DAX

## Process
1. Profiled the raw data for NULLs, blanks, duplicates and invalid values.
2. Built a `clean_delivery` table with correct data types and fixed text values.
3. Added fields such as order hour, day part, pickup wait and distance.
4. Built the dashboard and validated the KPIs with SQL.

## Key results (SLA assumed as 120 minutes)
| KPI | Value |
|---|---|
| Total orders | 43,739 |
| Average delivery time | 124.91 min |
| On-time delivery | 48.81% |
| Late orders | 22,392 |
| Average agent rating | 4.63 |

- Jam traffic averages 147.76 min, against 101.35 min in low traffic.
- Metropolitan areas are on time for only 44.08% of orders.

## Files
| File | Description |
|---|---|
| `amazon_delivery.csv` | Raw data |
| `amazon_delivery_perfomence.sql` | Cleaning and analysis queries |
| `Amazon_Delivery_Perfomence_Analysis.pbix` | Power BI dashboard |
| `Amazon_Delivery_Performance_Business_Report.docx` | Business report |
| `Data_Validation_Using_SQL.docx` | SQL validation of dashboard values |
