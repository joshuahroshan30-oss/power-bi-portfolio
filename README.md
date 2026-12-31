# R. Joshuah Roshan - Power BI & Data Analytics Portfolio

![Validate portfolio](https://github.com/joshuahroshan30-oss/power-bi-portfolio/actions/workflows/validate.yml/badge.svg?branch=main)

I am a data analyst based in Perambur, Chennai, with **4+ years of experience in the technology industry, including 4 years specializing in Power BI**. I use Power BI Desktop, DAX, Power Query (M) and SQL to turn operational data into reports that answer specific business questions.

This repository holds three end-to-end Power BI projects. Each one has the saved Power BI Desktop file (`.pbix`), the Power BI Project source (`.pbip` with PBIR report and TMDL semantic model), the CSV files, the Power Query and DAX, a SQL validation script, and a plain-English write-up with the numbers worked through. All three datasets are **simulated** - no employer, client or customer data is included. The [data note](#about-the-data) below explains the context for each one.

---

## The three projects

| | |
|---|---|
| [![Freight forwarding overview](project-1-logistics-performance/documentation/dashboard-preview.png)](project-1-logistics-performance/README.md) | [![Yacht procurement overview](project-2-yacht-procurement/documentation/dashboard-preview.png)](project-2-yacht-procurement/README.md) |
| **[Project 1 - Freight Forwarding Operations & Delivery Performance](project-1-logistics-performance/README.md)**<br>Are we delivering on time, and where is the cost variance coming from?<br>Jul 2025 - Mar 2026 | **[Project 2 - Yacht Procurement & Supply Chain Analytics](project-2-yacht-procurement/README.md)**<br>How much have we committed, are suppliers on time, and which parts are running out?<br>Jan 2022 - Jul 2023 |
| [![Ring support overview](project-3-ring-support-analytics/documentation/dashboard-preview.png)](project-3-ring-support-analytics/README.md) | **What all three have in common**<br>Real `.pbix` saved from Power BI Desktop, `.pbip` source, simulated CSVs, KPI tables recomputed by script, and a validation test that runs in CI. |
| **[Project 3 - Amazon Ring Customer Support Operations Analytics](project-3-ring-support-analytics/README.md)**<br>Are we meeting SLA, where are tickets escalating, and is CSAT holding up?<br>Oct - Nov 2026 | Support operations only - no sales or revenue metrics. |

### At a glance

| Project | Period | Grain / size | Headline results | Main files |
|---|---|---|---|---|
| **1. Freight Forwarding Operations & Delivery Performance** | 2 Jul 2025 - 19 Mar 2026 | 120 shipments, 4 carriers, 6 trade lanes, 8 customers, 274 dates | **83.3%** on-time (100 of 120) vs 90% target; logistics cost **$245,476** vs **$239,806** benchmark (**+$5,670**, 2.36%) | [README](project-1-logistics-performance/README.md) - [case study](project-1-logistics-performance/documentation/case-study.md) - [`.pbix`](project-1-logistics-performance/FreightForwarding.pbix) |
| **2. Yacht Procurement & Supply Chain Analytics** | PO dates 4 Jan 2022 - 26 Jul 2023 (2 open POs due Aug 2023) | 36 POs (34 received, 2 open), 6 suppliers, 14 stocked parts, 608 dates | Spend **AED 6,425,890**; **73.5%** on-time (25 of 34 received) vs 90% target; **3** short receipts (8.8%); inventory value **AED 1,058,600** with **1** stock-out | [README](project-2-yacht-procurement/README.md) - [case study](project-2-yacht-procurement/documentation/case-study.md) - [`.pbix`](project-2-yacht-procurement/YachtProcurement.pbix) |
| **3. Amazon Ring Customer Support Operations Analytics** | 5 Oct - 4 Nov 2026 | 60 resolved tickets, 5 agents, 7 products, 10 issue categories, 3 channels, 61 dates | **85.0%** SLA compliance (51 of 60) vs 90% target; **53.3%** FCR; average CSAT **4.23 / 5**; **18.3%** escalation rate | [README](project-3-ring-support-analytics/README.md) - [case study](project-3-ring-support-analytics/documentation/case-study.md) - [`.pbix`](project-3-ring-support-analytics/RingSupportAnalytics.pbix) |

---

## What I can show with these projects (ATS keywords)

The keywords below are not a list I copied in - each one maps to something you can open and check in the repository.

| Skill / keyword | Where it shows up |
|---|---|
| **Power BI Desktop** | Three `.pbix` files saved from Power BI Desktop (65% zoom, 1920x1080 screenshots taken from the saved files) |
| **Power BI Project (PBIP), PBIR, TMDL** | Each project has a `.pbip` with `*.Report` (PBIR `visual.json` pages) and `*.SemanticModel` (TMDL tables, measures, relationships) |
| **DAX measures** | 17 measures in Project 1, 20 in Project 2, 16 in Project 3; `DIVIDE`, `SUMX`, `RELATED`, `CALCULATE`, `AVERAGEX`, `DISTINCTCOUNT`, `COUNTROWS`; all in `dax/measures.dax` and `_Measures.tmdl` |
| **Power Query (M) / Power Query Editor** | Custom columns for cost, transit days, lead time, SLA target, SLA met, FCR, escalation and top-box CSAT flags; `power-query/*.pq` |
| **Data Modeling / star schema** | Fact tables joined to dimension tables (Date, Carrier, Customer, Route, Supplier, Part, Agent); marked date tables with sort-by-column keys; hidden keys and helper flags |
| **KPI reporting and dashboard design** | Three pages per report - overview, driver/scorecard, and detail - with KPI cards, trend charts, donut shares, tables and slicers |
| **Logistics and supply chain analytics** | On-time delivery (OTD), average transit days, average delay days, freight cost vs contract benchmark, cost per kg, cost variance by carrier and lane, customer delivery summary |
| **Procurement and supplier analytics** | Purchase order spend, on-time PO %, short receipt %, supplier scorecard, actual vs planned lead time, supplier lead-time variance, inbound freight by supplier |
| **Inventory analysis** | Stock on hand vs reorder point, stock-out parts, below-reorder-parts count, inventory value by category and risk status |
| **Customer support analytics** | SLA compliance by priority, average resolution hours, first contact resolution (FCR), escalation rate, CSAT average, CSAT top box %, CSAT when SLA met vs missed, agent scorecard, issue-category view |
| **SQL (SQL Server)** | `sql/*.sql` - extraction, KPI summary, ranking and data-quality queries kept as a reference layer; the Power BI files read the CSVs directly |
| **Validation and CI** | `tools/Measure-KPIs.ps1` recomputes every KPI from the CSVs; `tools/Test-Portfolio.ps1` checks schemas, relationships, KPI math, PBIP/TMDL/PBIR and docs; GitHub Actions runs it on every push |
| **Stakeholder communication / documentation** | Root and per-project READMEs, case studies with decisions and limitations, plain-English findings and recommendations |

---

## How the numbers are checked

Every KPI in the READMEs, case studies and `kpi-summary.json` files comes from the CSVs in each project's `data/` folder.

```powershell
# Recompute the KPIs from the CSVs and compare with the committed kpi-summary.json files
powershell -ExecutionPolicy Bypass -File .\tools\Measure-KPIs.ps1 -Check

# Run the full repository check (CSV schemas, referential integrity, KPI math, PBIP/TMDL/PBIR, docs)
powershell -ExecutionPolicy Bypass -File .\tools\Test-Portfolio.ps1
```

- [`tools/Measure-KPIs.ps1`](tools/Measure-KPIs.ps1) rebuilds `documentation/kpi-summary.json` for all three projects. `-Check` does not write anything; it exits with code 1 if any committed summary is out of date.
- [`tools/Test-Portfolio.ps1`](tools/Test-Portfolio.ps1) is the wider test. It checks:
  - CSV headers, row counts, unique keys, foreign keys and date ranges against each role period;
  - business rules such as `ServiceType = Carrier.Mode`, expected date formulas, fuel surcharge = 10% of freight, short receipts only on received POs, and "Escalated = Yes never has FCR = Yes";
  - KPI math recomputed independently and compared with `kpi-summary.json`;
  - the `.pbix` files are real ZIP archives with a `DataModel`, the PBIP report pages each contain 15 visuals with no `filterConfig`, the TMDL has the expected measure counts (17, 20 and 16) and relationships, and `pDataFolder` points at the project's `data/` folder;
  - the committed docs contain the headline values, are ASCII, have no broken local links, and do not bring back stale files such as `dashboard.html`.
- [`.github/workflows/validate.yml`](.github/workflows/validate.yml) runs the same test on `windows-latest` for every push and pull request, and on demand.

The badge at the top of this README is the status of that workflow.

---

## Opening the Power BI files

### Just want to look at a report?

Open the `.pbix` file in Power BI Desktop:

- Project 1: [`project-1-logistics-performance/FreightForwarding.pbix`](project-1-logistics-performance/FreightForwarding.pbix)
- Project 2: [`project-2-yacht-procurement/YachtProcurement.pbix`](project-2-yacht-procurement/YachtProcurement.pbix)
- Project 3: [`project-3-ring-support-analytics/RingSupportAnalytics.pbix`](project-3-ring-support-analytics/RingSupportAnalytics.pbix)

Each `.pbix` was saved from Power BI Desktop with its data already loaded. It opens with cached data, so the pages, cards and charts render without any folder setup. All screenshots in this repository were taken from these saved files.

### Want to inspect or change the model?

Open the `.pbip` file (for example [`FreightForwarding.pbip`](project-1-logistics-performance/FreightForwarding.pbip)) in Power BI Desktop. The report reads the CSVs through a text parameter called **`pDataFolder`**. In the committed files it points at the folder on my machine, for example:

```
C:/Users/Administrator/OneDrive/Documents/Default Project/portfolio/project-1-logistics-performance/data/
```

Before refreshing on your machine, point `pDataFolder` at your own copy of the project's `data/` folder - either in **Transform data -> Manage Parameters**, or by editing `expression pDataFolder` in `*.SemanticModel/definition/expressions.tmdl` while Desktop is closed - then use **Home -> Refresh**. Keep the trailing slash. Each project README has the step-by-step version and the row counts to expect after refresh.

Power BI Desktop adds `LocalDateTable_*`, `DateTableTemplate_*` and `cultures/en-US.tmdl` when it saves a PBIP. Those come from Desktop's automatic date/time setting and are not part of the business star schema. The hand-built relationships (for example `FactShipments[ShipmentDate] -> DimDate[Date]`) are the ones the report uses.

---

## About the data

All three datasets are **simulated** and were generated for this portfolio. They are shaped like real extracts from the roles on my resume, but no records come from an employer, client or customer system, and the names, emails and figures are invented.

| Project | Scenario it is modelled on | My role and dates |
|---|---|---|
| 1. Freight forwarding | B2B shipment delivery, carrier and trade lane performance, freight cost variance | Data Analyst / Power BI Developer, Lavinstar Logistics Pvt. Ltd. - Jul 2025 to Apr 2026 |
| 2. Yacht procurement | Yacht export/import procurement, marine spares suppliers, stock and reorder risk | Data Analyst / Power BI Developer, Cigisped Middle East LLC, Dubai - Jan 2020 to Jul 2023 |
| 3. Ring customer support | Inbound support tickets for Ring video doorbells, cameras and Protect Plan; SLA, FCR, escalation and CSAT | Customer Support (Amazon Ring process), Sutherland Global Services - Aug 2026 to Present |

Project 3 is support operations analytics only. It deliberately contains no sales, revenue or customer-account data. Each project's report period fits inside the dates of the relevant role.

---

## Repository layout

```
power-bi-portfolio/
|-- README.md                         (this file)
|-- LICENSE
|-- .gitignore                        (ignores Power BI local cache and editor files)
|-- .github/workflows/validate.yml    (CI: runs tools/Test-Portfolio.ps1 on windows-latest)
|-- assets/                           (report theme JSON)
|-- tools/
|   |-- Measure-KPIs.ps1              (recomputes kpi-summary.json from the CSVs; -Check mode)
|   |-- Test-Portfolio.ps1            (repository checks used locally and in CI)
|   |-- Generate-Data.ps1             (generates the simulated CSVs)
|   |-- Build-Models.ps1              (writes the TMDL/PBIP model source)
|   `-- Build-Reports.ps1             (writes the PBIR report pages)
|-- project-1-logistics-performance/
|   |-- README.md, FreightForwarding.pbix, FreightForwarding.pbip
|   |-- FreightForwarding.Report/     (PBIR pages: Overview, CarrierLanes, CostAnalysis)
|   |-- FreightForwarding.SemanticModel/ (TMDL model, 17 measures)
|   |-- data/                         (shipments, carriers, routes, customers, date_dimension)
|   |-- power-query/, dax/, sql/
|   `-- documentation/                (case-study.md, kpi-summary.json, 3 screenshots)
|-- project-2-yacht-procurement/
|   |-- README.md, YachtProcurement.pbix, YachtProcurement.pbip
|   |-- YachtProcurement.Report/      (PBIR pages: Overview, SupplierScorecard, InventoryRisk)
|   |-- YachtProcurement.SemanticModel/ (TMDL model, 20 measures)
|   |-- data/                         (purchase_orders, suppliers, parts_inventory, date_dimension)
|   |-- power-query/, dax/, sql/
|   `-- documentation/                (case-study.md, kpi-summary.json, 3 screenshots)
`-- project-3-ring-support-analytics/
    |-- README.md, RingSupportAnalytics.pbix, RingSupportAnalytics.pbip
    |-- RingSupportAnalytics.Report/  (PBIR pages: Overview, IssueDrivers, AgentPerformance)
    |-- RingSupportAnalytics.SemanticModel/ (TMDL model, 16 measures)
    |-- data/                         (support_tickets, agents, date_dimension)
    |-- power-query/, dax/, sql/
    `-- documentation/                (case-study.md, kpi-summary.json, 3 screenshots)
```

Local Power BI caches (`**/.pbi/`), `Thumbs.db` and editor temp files are ignored, so the repository contains only the source, the saved reports and the documentation.

---

## Contact

- **Email:** joshuahroshan3027@gmail.com
- **Location:** Perambur, Chennai, Tamil Nadu, India
- **GitHub:** [github.com/joshuahroshan30-oss](https://github.com/joshuahroshan30-oss)

If you are reviewing one of the projects for a role, the README for each project starts with the headline results and then explains how I built the model and where the numbers come from.
