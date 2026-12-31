# Yacht Procurement & Supply Chain Analytics

**Power BI portfolio project - procurement, supplier and inventory analytics**

I built this three-page Power BI report to give a procurement team one place to check three things: *how much have we committed, are suppliers delivering when they said they would, and which parts are close to running out?* It covers **36 purchase orders, 6 suppliers and 14 stocked parts** with PO dates from **4 Jan 2022 to 26 Jul 2023**.

> **Data note:** this is a simulated dataset that mirrors the yacht import/export and marine spares procurement scenario from my time as a Data Analyst / Power BI Developer at **Cigisped Middle East LLC, Dubai (Jan 2020 - Jul 2023)**. No employer, supplier or customer data is included. Every number in this README comes from the CSV files in [`data/`](./data) and is reproduced by [`tools/Measure-KPIs.ps1`](../tools/Measure-KPIs.ps1).

---

## Dashboard pages

| Procurement Overview | Supplier Scorecard |
|---|---|
| ![Procurement Overview](./documentation/dashboard-preview.png) | ![Supplier Scorecard](./documentation/supplier-scorecard.png) |

![Inventory Risk and Stock](./documentation/inventory-risk.png)

All three screenshots are from the saved `YachtProcurement.pbix` open in Power BI Desktop.

---

## At a glance

| | |
|---|---|
| **Role / context** | Data Analyst / Power BI Developer, Cigisped Middle East LLC, Dubai - Jan 2020 to Jul 2023 |
| **Report period** | PO dates 4 Jan 2022 - 26 Jul 2023; two open POs were due 19 and 20 Aug 2023 |
| **Grain** | One row per purchase order in `FactPO`; one row per part in `DimPart` |
| **Data size** | 36 POs (34 received, 2 open), 6 suppliers, 14 parts, 5 yacht projects, 608 calendar dates |
| **Tools** | Power BI Desktop, Power Query (M), DAX, star schema modelling, SQL (validation scripts), CSV extracts |
| **Main file** | [`YachtProcurement.pbix`](./YachtProcurement.pbix) (opens with cached data) |
| **Source project** | [`YachtProcurement.pbip`](./YachtProcurement.pbip) (PBIR report + TMDL semantic model) |

### Headline results

| KPI | Result | Definition |
|---|---:|---|
| Total purchase orders | **36** | All POs, including the two still open |
| Received POs | **34** | POs with a `ReceivedDate` |
| Open POs | **2** | `PO1035` and `PO1036` |
| Total spend | **AED 6,425,890** | `(QtyOrdered x UnitCostAED) + FreightAED` for all 36 POs; 2022 AED 4,435,020 and 2023 to 26 Jul AED 1,990,870 |
| On-time POs | **25 of 34** | Received on or before `ExpectedDate`, using received POs only |
| On-time PO % | **73.5%** | Well below the 90.0% target |
| Short receipts | **3 of 34 (8.8%)** | Received POs where `QtyReceived < QtyOrdered` |
| Average actual lead time | **24.3 days** | Mean `ReceivedDate - PODate` across received POs |
| Average planned lead time | **24.1 days** | Mean `ExpectedDate - PODate` across received POs |
| Lead-time variance | **+0.21 days** | Actual minus planned; positive means slower than planned |
| Inventory value | **AED 1,058,600** | `StockOnHand x StdUnitCostAED` across 14 parts |
| Stock-out parts | **1** | `StockOnHand = 0`: Thruster Control Unit |
| Below reorder point / at-or-below reorder | **8 / 9** | 8 parts below reorder point; 9 parts at or below reorder once the stock-out part is included |

### One rule to know before comparing the numbers

Open POs have no `ReceivedDate`, so they cannot be on time or late. They are included in **Total POs (36), total spend and Avg PO Value**, but excluded from **On-Time PO %, Short Receipt % and both lead-time averages**, which use the **34 received POs**. That is why the cards on the overview page say 36 POs while the on-time card says 73.5%.

---

## What the data shows

### 1. Spend is concentrated in five projects and four big categories

| Yacht project | POs | Spend (AED) | Share |
|---|---:|---:|---:|
| MY Ocean Pearl | 8 | 1,540,230 | 24.0% |
| MY Desert Star | 7 | 1,376,320 | 21.4% |
| MY Royal Dune | 7 | 1,343,530 | 20.9% |
| MY Azure Wave | 7 | 1,222,330 | 19.0% |
| MY Blue Horizon | 7 | 943,480 | 14.7% |

| Supplier category | Spend (AED) | Share |
|---|---:|---:|
| Propulsion Systems | 1,574,370 | 24.5% |
| Engine & Mechanical | 1,512,470 | 23.5% |
| Electronics | 1,488,770 | 23.2% |
| Electrical & Navigation | 1,322,140 | 20.6% |
| Deck & Safety | 405,190 | 6.3% |
| Consumables | 122,950 | 1.9% |

- Monthly spend peaked in **November 2022 (AED 635,440)** and **August 2022 (AED 623,870)**. June 2023 had no POs. The 2022 total was AED 4,435,020; 2023 up to 26 July was AED 1,990,870.
- The top four categories each sit between 20.6% and 24.5% of spend, so no single category dominates. Deck & Safety and Consumables together are only 8.2%.

### 2. Supplier delivery is uneven - MedYacht is the clear outlier

| Supplier | Country | POs (received) | Spend (AED) | On-time % | Avg actual lead (d) | Planned (d) | Variance (d) |
|---|---|---|---:|---:|---:|---:|---:|
| Portside Consumables | UAE | 3 (3) | 122,950 | **100.0%** | 13.0 | 14.0 | -1.00 |
| Gulf Marine Supplies | UAE | 7 (7) | 1,512,470 | 85.7% | 19.6 | 20.0 | -0.43 |
| HarborFast Spares | UAE | 6 (6) | 405,190 | 83.3% | 17.0 | 18.0 | -1.00 |
| BlueOcean Systems | Germany | 6 (6) | 1,574,370 | 66.7% | 35.7 | 35.0 | +0.67 |
| OceanTech Electronics | UK | 7 (6) | 1,488,770 | 66.7% | 25.3 | 25.0 | +0.33 |
| MedYacht Components | Italy | 7 (6) | 1,322,140 | **50.0%** | 30.2 | 28.0 | **+2.17** |
| **Total** | | **36 (34)** | **6,425,890** | **73.5%** | **24.3** | **24.1** | **+0.21** |

- **MedYacht Components** has the lowest on-time rate (50.0%, 3 of 6 received POs) and the largest average delay against plan (+2.17 days). It also carries the highest inbound freight charges (AED 8,840).
- The three UAE suppliers (Portside, Gulf Marine, HarborFast) all deliver ahead of plan on average. Gulf Marine accounts for two of the three short receipts.
- **OceanTech Electronics** and **BlueOcean Systems** both sit at 66.7% on-time; OceanTech is slightly behind plan (+0.33 days) while BlueOcean is close to its 35-day standard lead time (+0.67 days).
- The three short receipts are `PO1007` (Gulf Marine, 18 of 25 Fuel Filter Elements), `PO1019` (MedYacht, 6 of 8 Navigation Radar Units) and `PO1031` (Gulf Marine, 13 of 18 Fuel Filter Elements). Short receipts are tracked separately from on-time delivery because a PO can arrive on the expected date with fewer units than ordered.

### 3. Inventory is the bigger immediate risk

| Inventory risk | Parts | Stock value (AED) |
|---|---:|---:|
| Healthy (stock above reorder point) | 5 | 619,150 |
| Below reorder point | 8 | 439,450 |
| Stock-out (zero on hand) | 1 | 0 |
| **Total** | **14** | **1,058,600** |

- **Thruster Control Unit (PRT12)** is out of stock (0 on hand, 1 on order, reorder point 1). It is the single stock-out.
- Nine of 14 parts are at or below their reorder point: the one stock-out plus eight parts below reorder. Together those parts hold AED 439,450 of stock value.
- The highest-value part below reorder is the **Propeller Shaft Assembly (PRT10)**: 1 on hand, reorder point 1, AED 156,000 of stock value, with only 1 on order. Other low-cover parts include GPS Chartplotter (PRT11, 1 on hand), Navigation Radar Unit (PRT04, 1 on hand) and Generator Control Module (PRT05, 2 on hand).
- Stock value by category explains where the inventory sits: Engine & Mechanical AED 269,200, Electronics AED 254,900, Deck & Safety AED 198,150, Propulsion Systems AED 156,000, Electrical & Navigation AED 101,200 and Consumables AED 79,150.

### 4. Two POs remained open at extraction

| PO | Supplier | Part | Qty | Value (AED) | Expected date | Status |
|---|---|---|---:|---:|---|---|
| `PO1035` | MedYacht Components | Navigation Radar Unit | 2 | 97,450 | 19 Aug 2023 | Open |
| `PO1036` | OceanTech Electronics | GPS Chartplotter | 3 | 117,820 | 20 Aug 2023 | Open |

Both are due after the last PO date in the dataset (26 Jul 2023) but fall in August, so they stay outside the on-time and lead-time measures until they are received. They still count in spend and in the 36 total POs.

### What I would take to the procurement review

1. **Put MedYacht on a corrective action plan.** 50.0% on-time and +2.17 days average against plan, with the highest inbound freight bill (AED 8,840). Review open commitments on `PO1035` first.
2. **Expedite the Thruster Control Unit.** Zero on hand with only one on order is the clearest stock risk in the snapshot. Confirm the delivery date before the next yacht work package starts.
3. **Re-check reorder points for high-value, low-cover parts.** Propeller Shaft Assembly, GPS Chartplotter, Navigation Radar Unit and Generator Control Module are all at 1-2 units on hand. A one-piece delay on any of them stalls a project.
4. **Follow up the two short receipts from Gulf Marine.** They look better on the on-time measure than they should: `PO1007` arrived on its expected date and `PO1031` two days late, both with fewer units than ordered. The short-receipt measure keeps the missing quantity visible.
5. **Keep using Portside and HarborFast for consumables and deck items.** Both beat plan on average; HarborFast is at 83.3% on-time (5 of 6), Portside at 100% (3 of 3).
6. **Add quality and rejection data next.** The model tracks dates and quantities, not defects or warranty claims, so a supplier with perfect timing could still be a quality risk that this report cannot see.

---

## How I built it

### 1. Raw data

Four CSV files in [`data/`](./data):

| File | Rows | What it holds |
|---|---:|---|
| `purchase_orders.csv` | 36 | PO ID, PO date, expected date, received date (blank for open POs), supplier, part, yacht project, quantities, unit cost, freight, status, currency |
| `suppliers.csv` | 6 | Supplier name, country, category, standard lead time, contact email |
| `parts_inventory.csv` | 14 | Part name, category, unit of measure, standard cost, reorder point, stock on hand, stock on order |
| `date_dimension.csv` | 608 | Calendar from 1 Jan 2022 to 31 Aug 2023 with year, quarter, month, sort keys and week number |

### 2. Power Query (M) preparation

The query is in [`power-query/PurchaseOrders_Clean.pq`](./power-query/PurchaseOrders_Clean.pq) and matches the `FactPO` partition.

- Blank `ReceivedDate` values become `null` before typing, so open POs do not fail date conversion.
- Calculated columns added in M:

```m
AddTotalValue = Table.AddColumn(Typed, "TotalPOValueAED", each ([QtyOrdered] * [UnitCostAED]) + [FreightAED], type number),
AddLeadTime = Table.AddColumn(AddTotalValue, "ActualLeadTimeDays", each if [ReceivedDate] = null then null else Duration.Days([ReceivedDate] - [PODate]), Int64.Type),
AddPlannedLead = Table.AddColumn(AddLeadTime, "PlannedLeadTimeDays", each Duration.Days([ExpectedDate] - [PODate]), Int64.Type),
AddReceivedPOFlag = Table.AddColumn(AddPlannedLead, "ReceivedPOFlag", each if [ReceivedDate] <> null then 1 else 0, Int64.Type),
AddOnTime = Table.AddColumn(AddReceivedPOFlag, "OnTimeFlag", each if [ReceivedDate] <> null and [ReceivedDate] <= [ExpectedDate] then 1 else 0, Int64.Type),
AddShort = Table.AddColumn(AddOnTime, "ShortReceiptFlag", each if [ReceivedDate] <> null and [QtyReceived] < [QtyOrdered] then 1 else 0, Int64.Type),
AddMonth = Table.AddColumn(AddShort, "POMonth", each Date.StartOfMonth([PODate]), type date)
```

A short-receipt flag is only set for received POs, so an open PO with `QtyReceived = 0` is never counted as short.

### 3. Star schema

```mermaid
erDiagram
    DimDate ||--o{ FactPO : "PODate"
    DimSupplier ||--o{ FactPO : "SupplierID"
    DimPart ||--o{ FactPO : "PartID"
    DimDate {
        date Date PK
        int Year
        string Quarter
        string MonthName
        int MonthNumber
        string MonthYear
        int MonthYearSort
        int WeekOfYear
    }
    DimSupplier {
        string SupplierID PK
        string SupplierName
        string Country
        string Category
        int LeadTimeDaysStd
        string ContactEmail
    }
    DimPart {
        string PartID PK
        string PartName
        string Category
        string UOM
        double StdUnitCostAED
        int ReorderPoint
        int StockOnHand
        int StockOnOrder
        string InventoryRisk
    }
    FactPO {
        string POID PK
        date PODate FK
        date ExpectedDate
        date ReceivedDate
        string SupplierID FK
        string PartID FK
        string YachtProject
        int QtyOrdered
        int QtyReceived
        double UnitCostAED
        double FreightAED
        string Status
        string Currency
        double TotalPOValueAED
        int ActualLeadTimeDays
        int PlannedLeadTimeDays
        int ReceivedPOFlag
        int OnTimeFlag
        int ShortReceiptFlag
        date POMonth
    }
```

- `FactPO` has single-direction many-to-one relationships to `DimDate` (`PODate`), `DimSupplier` and `DimPart`.
- The inventory snapshot lives on `DimPart` (stock on hand, stock on order, reorder point, standard cost). This is a point-in-time view at extraction, not a stock ledger. `InventoryRisk` is a calculated column:

```dax
InventoryRisk =
IF (
    DimPart[StockOnHand] = 0, "Stock-Out",
    IF ( DimPart[StockOnHand] <= DimPart[ReorderPoint], "Below Reorder Point", "Healthy" )
)
```

- `Below Reorder Parts` uses `StockOnHand <= ReorderPoint` without excluding zero, so it counts 9 parts: the 1 stock-out plus 8 below reorder. The risk donut splits those into separate groups (1 / 8 / 5).
- `SupplierID` and `PartID` are hidden on the fact table. `DimDate` is the marked date table with `MonthName` and `MonthYear` sorted by hidden numeric keys.
- Desktop adds `LocalDateTable_*` tables for `ExpectedDate`, `ReceivedDate` and `POMonth` when it saves the model; they are automatic date hierarchies built from date columns.

Relationships are in [`relationships.tmdl`](./YachtProcurement.SemanticModel/definition/relationships.tmdl).

### 4. DAX measures

All 20 measures are in [`_Measures.tmdl`](./YachtProcurement.SemanticModel/definition/tables/_Measures.tmdl) and [`dax/measures.dax`](./dax/measures.dax).

| Measure | Format | What it does |
|---|---|---|
| `Total POs` | `#,0` | `COUNTROWS ( FactPO )` |
| `Received POs` | `#,0` | POs with `ReceivedPOFlag = 1` |
| `Open POs` | `#,0` | Total POs minus received POs |
| `Total Spend (AED)` | `#,0` | Sum of `TotalPOValueAED` (goods + freight) |
| `Total Freight (AED)` | `#,0` | Sum of `FreightAED` |
| `Avg PO Value (AED)` | `#,0` | Total spend / total POs |
| `On-Time POs` | `#,0` | POs with `OnTimeFlag = 1` |
| `On-Time PO %` | `0.0%` | On-time POs / received POs |
| `Short Receipts` | `#,0` | POs with `ShortReceiptFlag = 1` |
| `Short Receipt %` | `0.0%` | Short receipts / received POs |
| `Avg Actual Lead Time (Days)` | `0.0` | `AVERAGEX` over `ActualLeadTimeDays`; blanks are ignored |
| `Avg Planned Lead Time (Days)` | `0.0` | `AVERAGEX` over `PlannedLeadTimeDays` for received POs |
| `Lead Time Variance (Days)` | `+0.00;-0.00;0.00` | Actual minus planned; always shows a sign |
| `Inventory Value (AED)` | `#,0` | `SUMX ( DimPart, StockOnHand x StdUnitCostAED )` |
| `Stock-Out Parts` | `#,0` | Parts with `StockOnHand = 0` |
| `Below Reorder Parts` | `#,0` | Parts with `StockOnHand <= ReorderPoint` (includes stock-outs) |
| `Stocked Parts` | `#,0` | `COUNTROWS ( DimPart )` |
| `Stock On Hand` | `#,0` | Sum of `StockOnHand` |
| `Reorder Point` | `#,0` | Sum of `ReorderPoint` |
| `OTD Target %` | `0.0%` | Constant 0.90 used in the on-time titles |

The denominator rule is written straight into the measures:

```dax
On-Time PO % = DIVIDE ( [On-Time POs], [Received POs], 0 )

Short Receipt % = DIVIDE ( [Short Receipts], [Received POs], 0 )

Avg Planned Lead Time (Days) =
CALCULATE ( AVERAGEX ( FactPO, FactPO[PlannedLeadTimeDays] ), FactPO[ReceivedPOFlag] = 1 )

Lead Time Variance (Days) =
[Avg Actual Lead Time (Days)] - [Avg Planned Lead Time (Days)]
```

Because `AVERAGEX` ignores blanks and open POs have a blank `ActualLeadTimeDays`, both averages end up on the same 34 received POs. The explicit `ReceivedPOFlag` filter on the planned average keeps that true even if a future extract starts populating planned dates on open POs.

### 5. Report design

| Page | What is on it | Why it is there |
|---|---|---|
| **Procurement Overview** | 5 KPI cards (spend, total POs, on-time %, average actual lead time, open POs), monthly PO spend column chart, on-time % by supplier, spend share by yacht project, supplier summary table; slicers for supplier, project and PO month | Answers "how much, with whom, and are they on time?" |
| **Supplier Scorecard** | 5 cards (on-time POs, on-time %, lead-time variance, short receipts, short receipt %), lead-time variance by supplier, inbound freight charges by supplier, country and supplier performance table, PO status mix donut; slicers for country, category and PO status | Moves from the overall number to the supplier conversation |
| **Inventory Risk & Stock** | 5 cards (inventory value, stocked parts, stock-outs, below-reorder parts, open POs), part stock position table sorted by lowest stock first, part count by risk status donut, stock value by category, stock value by risk status; slicers for part category, risk status and part | Connects procurement performance to what is actually on the shelf |

Two small design choices that matter in review:

- The **Part Stock Position** table is sorted by on-hand quantity ascending, so the stock-out and the lowest-cover parts are at the top. The table has a scrollbar because 14 parts do not fit in one screen at 65% zoom.
- The **PO Status Mix** donut uses the raw `Status` values: Received 86.1% (31), Partially Received 8.3% (3) and Open 5.6% (2). Partially Received is the same three POs that drive the short-receipt measure.

### 6. SQL scripts

[`sql/procurement_analysis.sql`](./sql/procurement_analysis.sql) contains four SQL Server queries kept as a reference layer: the PO fact extract, the supplier scorecard, the inventory risk classification and spend by project and month.

The Power BI files read the CSVs directly; the SQL has not been run against a live database in this repository.

---

## Data dictionary

### `FactPO` (36 rows)

| Column | Type | Source | Notes |
|---|---|---|---|
| `POID` | Text | CSV | Key, e.g. `PO1001` |
| `PODate` | Date | CSV | PO issue date |
| `ExpectedDate` | Date | CSV | `PODate + Supplier.LeadTimeDaysStd` |
| `ReceivedDate` | Date | CSV | Blank for the two open POs; converted to `null` in M |
| `SupplierID` | Text | CSV | Hidden key to `DimSupplier` |
| `PartID` | Text | CSV | Hidden key to `DimPart` |
| `YachtProject` | Text | CSV | Project charged for the PO |
| `QtyOrdered` | Whole number | CSV | Units ordered |
| `QtyReceived` | Whole number | CSV | Units received (0 on open POs) |
| `UnitCostAED` | Decimal | CSV | Agreed unit cost in AED |
| `FreightAED` | Decimal | CSV | Inbound freight charge in AED |
| `Status` | Text | CSV | Received, Partially Received or Open |
| `Currency` | Text | CSV | All rows are AED |
| `TotalPOValueAED` | Decimal | Power Query | `QtyOrdered x UnitCostAED + FreightAED` |
| `ActualLeadTimeDays` | Whole number | Power Query | `ReceivedDate - PODate`; blank on open POs |
| `PlannedLeadTimeDays` | Whole number | Power Query | `ExpectedDate - PODate` |
| `ReceivedPOFlag` | Whole number | Power Query | 1 if `ReceivedDate` is not null. Hidden |
| `OnTimeFlag` | Whole number | Power Query | 1 if received on or before `ExpectedDate`. Hidden |
| `ShortReceiptFlag` | Whole number | Power Query | 1 if received and `QtyReceived < QtyOrdered`. Hidden |
| `POMonth` | Date | Power Query | First day of the PO month |

### Dimension tables

| Table | Columns | Notes |
|---|---|---|
| `DimSupplier` (6 rows) | `SupplierID`, `SupplierName`, `Country`, `Category`, `LeadTimeDaysStd`, `ContactEmail` | `LeadTimeDaysStd` is the source of the planned lead time |
| `DimPart` (14 rows) | `PartID`, `PartName`, `Category`, `UOM`, `StdUnitCostAED`, `ReorderPoint`, `StockOnHand`, `StockOnOrder`, `InventoryRisk` | Inventory snapshot; `InventoryRisk` is a DAX calculated column |
| `DimDate` (608 rows) | `Date`, `Year`, `Quarter`, `MonthName`, `MonthNumber`, `MonthYear`, `MonthYearSort`, `WeekOfYear` | Marked date table; hidden sort keys |

---

## Project files

| Path | What it is |
|---|---|
| `YachtProcurement.pbix` | Real Power BI Desktop file, saved from Desktop with data loaded (opens offline) |
| `YachtProcurement.pbip` + `.Report/` + `.SemanticModel/` | Power BI Project source: PBIR report pages and TMDL semantic model |
| `data/` | Four CSV files (simulated) |
| `power-query/PurchaseOrders_Clean.pq` | Power Query M for `FactPO` |
| `dax/measures.dax` | All DAX measures in one readable file |
| `sql/procurement_analysis.sql` | SQL Server extraction and validation queries |
| `documentation/dashboard-preview.png` | Procurement Overview screenshot |
| `documentation/supplier-scorecard.png` | Supplier Scorecard screenshot |
| `documentation/inventory-risk.png` | Inventory Risk & Stock screenshot |
| `documentation/kpi-summary.json` | Machine-readable KPI output from the CSVs |
| `documentation/case-study.md` | Longer case study: context, decisions and reflection |

---

## Open and refresh the report

### Option A - just look at it

Open **`YachtProcurement.pbix`** in Power BI Desktop. The data is already loaded in the file, so all three pages render without any path setup. The screenshots in this README come from that file.

### Option B - inspect or edit the source

1. Open **`YachtProcurement.pbip`** in Power BI Desktop.
2. The model reads CSVs through the text parameter **`pDataFolder`**, currently set to my local folder:
   `C:/Users/Administrator/OneDrive/Documents/Default Project/portfolio/project-2-yacht-procurement/data/`
3. Change it to your copy of `data/` in **Transform data -> Manage Parameters**, or edit `expression pDataFolder` in `YachtProcurement.SemanticModel/definition/expressions.tmdl` while Desktop is closed. Keep the trailing slash.
4. Click **Home -> Refresh**. Accept any prompt about external changes or applying pending changes, then refresh if needed.
5. Expected row counts after refresh: `FactPO` 36, `DimSupplier` 6, `DimPart` 14, `DimDate` 608. With no filters, the overview cards should read AED 6,425,890 spend, 36 total POs, 73.5% on-time, 24.3 days average actual lead time and 2 open POs.

Desktop may add `LocalDateTable_*`, `DateTableTemplate_*` and `cultures/en-US.tmdl` files when it saves a PBIP; those are normal and are already in the committed model.

### Verify the numbers yourself

From the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Measure-KPIs.ps1 -Check
```

This recomputes the KPIs from the CSVs and compares them with `documentation/kpi-summary.json`. The wider repository checks live in [`tools/Test-Portfolio.ps1`](../tools/Test-Portfolio.ps1).

---

## Limitations

- The data is simulated for portfolio purposes and shaped like a real procurement extract, not copied from one.
- There are only 6 suppliers and 36 POs, and the per-supplier counts are 3 to 7 POs. A single late PO moves a supplier's on-time rate by 14 to 33 points, so the percentages are directional rather than statistically stable.
- Inventory is a single snapshot on `DimPart`, not a transaction history. The report can say what is low today; it cannot say how often a part stocked out over the year.
- The two open POs (`PO1035`, `PO1036`) have due dates in August 2023, after the last PO date in the data. Their eventual receipt dates are not in the extract.
- The extract has no quality, rejection, warranty or payment-term data. Supplier recommendations cover delivery and freight only.

---

## Links

- [Case study](./documentation/case-study.md)
- [KPI summary JSON](./documentation/kpi-summary.json)
- [Portfolio home](../README.md)
