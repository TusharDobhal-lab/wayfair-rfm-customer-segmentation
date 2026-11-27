# Wayfair RFM Customer Segmentation & Power BI Dashboard

An end-to-end customer segmentation analysis using **Python**, **SQL**, **Excel**, and **Power BI** to evaluate customer purchasing behavior across **2,046 customers** and **$1,858,121** in total revenue.

## Key Business Metrics
* **Total Revenue:** $1,858,121 ($1.86M)
* **Total Customers:** 2,046
* **Average Recency:** 196 Days
* **Average Frequency:** 4.1 Orders

## Dashboard Preview

### 1. Executive Overview
High-level revenue distribution, customer counts, and recency vs. frequency trends across all RFM segments (*Champions*, *Loyal Customers*, *Can't Lose Them*, *At Risk*, *New / Promising*, *Need Attention*, and *Lost*).

![Executive Overview](screenshots/executive-overview.png)

### 2. Customer Lookup
Interactive profile lookup allowing stakeholders to filter by `Customer_id` to inspect individual order frequency, recency, total spend, and assigned RFM segment.

![Customer Lookup](screenshots/customer-lookup.png)

## Repository Structure
* `Data/` — Cleaned Excel datasets (`rfm_segments` and `segment_summary`)
* `sql/` — SQL queries used for RFM metric aggregation and segmentation
* `power bi/` — Interactive two-page Power BI report (`.pbix`)
* `screenshots/` — High-resolution exports of both dashboard pages

## Tools Used
* **Python (Jupyter Notebook)** — Data cleaning, RFM scoring, and customer segmentation
* **SQL** — Data querying and segment-level aggregation
* **Microsoft Excel** — Structured data modeling tables
* **Microsoft Power BI** — Interactive two-page executive dashboard and customer lookup tool
*
