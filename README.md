# Power BI Portfolio — R. Joshuah Roshan

**Data Analyst / Power BI Developer** | Chennai, India  
📧 joshuahroshan3027@gmail.com | 📞 +91 7010815119 | LinkedIn / Naukri: search **Joshuah Roshan R**

Results-driven Data Analyst with 4+ years of experience in the technology industry, including 4 years specializing in Power BI. I build end-to-end reporting solutions: SQL extraction, Power Query ETL, star-schema data modeling, DAX measures, and executive-ready dashboards that drive decisions.

---

## What this portfolio demonstrates

| Skill | Where to see it |
|---|---|
| **Power BI Desktop / Service-ready design** | All 3 projects (Project 1 includes `.pbip` Power BI Project files, theme, report pages) |
| **Power Query (M) ETL** | `power-query/*.pq` — appends, merges, conditional columns, type enforcement, data-quality flags |
| **Data modeling (star schema)** | [`relationships.tmdl`](./project-1-logistics-performance/FreightForwarding.SemanticModel/definition/relationships.tmdl) + semantic model TMDL tables |
| **DAX (KPIs, time intelligence, % share, rankings)** | `dax/measures.dax` — CALCULATE, DIVIDE, SUMX, DATEADD, YTD, dynamic titles |
| **DAX measures library** | [`_Measures.tmdl`](./project-1-logistics-performance/FreightForwarding.SemanticModel/definition/tables/_Measures.tmdl) — 13 KPI measures in PBIP/TMDL format |
| **SQL Server (extraction/validation)** | `sql/*.sql` — joins, CTEs, aggregations, data-quality checks |
| **Excel / MIS reporting** | KPI definitions + CSV sources structured for Excel pivot/MIS workflows |
| **Domain analytics** | Logistics & freight forwarding, marine procurement/supply chain, customer support operations |

> **Note on data:** These are portfolio case studies built with **simulated business data** that mirrors the real-world reporting scenarios from my resume projects. No confidential employer data is included.

---

## Projects

### 1) Freight Forwarding Operations & Delivery Performance Analytics
**Domain:** Logistics / Freight Forwarding (B2B) | **Company context:** Lavinstar Logistics Pvt. Ltd.  
**Stack:** Power BI, Power Query, DAX, SQL Server, Excel, ERP extract (CSV)

**Business problem:** Operations and management lacked a single view of shipment delivery performance, cost variance, and delay exceptions across carriers/routes.

**What I built:**
- Star-schema model (Shipments fact + Customer/Carrier/Route/Date dimensions)
- ETL in Power Query: cleaned ERP extracts, standardized dates/status, merged rate cards, created cost-variance and SLA flags
- DAX KPIs: On-Time Delivery %, Total Shipments, Freight Cost, Cost Variance %, Avg Transit Days, Delayed Shipments
- Interactive dashboard: executive KPI cards, monthly trend, carrier performance, route cost variance, drill-through-ready detail

📁 [Open project](./project-1-logistics-performance/)  
![Logistics Dashboard](./project-1-logistics-performance/documentation/dashboard-preview.png)

---

### 2) Yacht Export & Import Procurement and Supply Chain Analytics
**Domain:** Yacht Export & Import / Marine Supply Chain | **Company context:** Cigisped Middle East LLC  
**Stack:** Power BI, Power Query, DAX, SQL Server, Excel, ERP extract (CSV)

**Business problem:** Procurement and management needed visibility into spend, supplier lead times, inventory risk, and import/export shipment status for yacht spares and marine equipment.

**What I built:**
- Star-schema model (Purchase Orders fact + Supplier/Part/Date dimensions + Inventory snapshot)
- ETL: normalized supplier/part master data, calculated lead-time days, flagged late POs and stock-out risk
- DAX KPIs: Total Spend (AED), On-Time PO %, Avg Lead Time, Stock-Out Risk Items, Inventory Value, Spend by Category
- Dashboard: spend trends, supplier scorecard, inventory risk table, PO status tracking

📁 [Open project](./project-2-yacht-procurement/)  
![Procurement Dashboard](./project-2-yacht-procurement/documentation/dashboard-preview.png)

---

### 3) Amazon Ring Customer Support Operations Analytics
**Domain:** Smart Home Security / Consumer Electronics | **Company context:** Sutherland Global Services (Amazon Ring process)  
**Stack:** Power BI, Power Query, DAX, Excel, CRM/ticket export (CSV)

**Business problem:** Support leads needed to monitor ticket volume, SLA/TAT compliance, escalation rate, and issue drivers for Ring device support.

**What I built:**
- Star-schema model (Support Tickets fact + Date/Agent/Issue/Channel dimensions)
- ETL: cleaned ticket exports, standardized priorities/categories, computed resolution hours and SLA breach flags
- DAX KPIs: Tickets, SLA Compliance %, Avg Resolution Hours, Escalation Rate, CSAT %, FCR %
- Dashboard: daily volume trend, issue-category breakdown, SLA by priority, agent queue view

📁 [Open project](./project-3-ring-support-analytics/)  
![Support Dashboard](./project-3-ring-support-analytics/documentation/dashboard-preview.png)

---

## How to use

1. **View quickly:** open the `dashboard-preview.png` and `documentation/` in each project.
2. **Review the logic:** read `sql/`, `power-query/`, and `dax/` for the real implementation.
3. **Open in Power BI Desktop (recommended):** install [Power BI Desktop](https://powerbi.microsoft.com/desktop/), then open the `.pbip` file (Project 1) to inspect the model, measures, and report.
4. **Reproduce from raw data:** load CSVs from `data/` into Power BI / Excel and apply the included M/DAX/SQL scripts.

> **Note on CSV paths in Power BI:** The `.pbip` / TMDL partitions reference CSVs via relative `data/*.csv` paths. If Power BI Desktop prompts for file access on first open, point each source to the matching file in `project-1-logistics-performance/data/` (or set a `ProjectFolderPath` parameter to that folder).

## Tools & skills
Power BI Desktop • Power Query (M) • DAX • SQL Server • Excel (Pivot/MIS) • Data Modeling (Star Schema) • ETL • Data Validation • KPI Design • Dashboard UX

---
*Built by R. Joshuah Roshan — open to Data Analyst / Power BI Developer opportunities.*
