# Freight Forwarding Operations & Delivery Performance

**Power BI portfolio project - logistics and supply chain analytics**

I built this three-page Power BI report to answer a question I kept running into in freight forwarding: *are we delivering on time, and where is the extra cost coming from?* The report tracks 120 shipments, four carriers, six trade lanes and eight customers between **2 Jul 2025 and 19 Mar 2026**.

> **Data note:** this is a simulated dataset that mirrors the freight-forwarding reporting scenario from my time as a Data Analyst / Power BI Developer at **Lavinstar Logistics Pvt. Ltd. (Jul 2025 - Apr 2026)**. No employer or customer data is included. Every number below comes from the CSV files in [`data/`](./data) and is reproduced by [`tools/Measure-KPIs.ps1`](../tools/Measure-KPIs.ps1).

---

## Dashboard pages

| Executive Overview | Carrier & Lane Performance |
|---|---|
| ![Executive Overview](./documentation/dashboard-preview.png) | ![Carrier and Lane Performance](./documentation/carrier-lanes.png) |

![Cost and Variance Analysis](./documentation/cost-analysis.png)

All three screenshots are from the saved `FreightForwarding.pbix` open in Power BI Desktop.

---

## At a glance

| | |
|---|---|
| **Role / context** | Data Analyst / Power BI Developer, Lavinstar Logistics Pvt. Ltd. - Jul 2025 to Apr 2026 |
| **Report period** | 2 Jul 2025 - 19 Mar 2026 |
| **Grain** | One row per shipment in `FactShipments` |
| **Data size** | 120 shipments, 4 carriers, 6 routes, 8 customers, 274 calendar dates |
| **Tools** | Power BI Desktop, Power Query (M), DAX, star schema modelling, SQL (validation scripts), CSV extracts |
| **Main file** | [`FreightForwarding.pbix`](./FreightForwarding.pbix) (opens with cached data) |
| **Source project** | [`FreightForwarding.pbip`](./FreightForwarding.pbip) (PBIR report + TMDL semantic model) |

### Headline results

| KPI | Result | Definition |
|---|---:|---|
| Total shipments | **120** | Delivered shipments in the period |
| On-time deliveries | **100** (83.3%) | `DeliveryDate <= ExpectedDeliveryDate` |
| Delayed shipments | **20** | `DeliveryDate > ExpectedDeliveryDate` |
| On-time delivery vs target | **-6.7 pts** | 83.3% against a 90.0% target |
| Average delay (delayed only) | **2.00 days** | Mean delay across the 20 late shipments; longest delay 4 days |
| Total logistics cost | **$245,476** | Freight $223,155 + fuel surcharge $22,321 |
| Expected cost (benchmark) | **$239,806** | Weight x contract rate/kg x 1.10 for each shipment |
| Cost variance | **+$5,670 (2.36%)** | Actual cost above benchmark |
| Average transit time | **4.40 days** | `DeliveryDate - ShipmentDate` |
| Total weight | **169,780 kg** | Sum of `WeightKG` |
| Cost per kg | **$1.45** | Total logistics cost / total weight |
| Average cost per shipment | **$2,045.63** | Total logistics cost / 120 |

---

## What the data shows

### 1. On-time delivery is below target, and TransGlobe is the main drag

| Carrier | Mode | Shipments | On-time % | Avg transit (days) | Logistics cost | Variance vs benchmark |
|---|---|---:|---:|---:|---:|---:|
| SkyLink Cargo | Air | 31 | **90.3%** | 4.10 | $73,397 | +$1,140 (1.6%) |
| SwiftHaul Logistics | Road | 34 | 88.2% | 4.29 | $52,283 | +$798 (1.5%) |
| Oceanic Freight Lines | Sea | 25 | 80.0% | 4.12 | $57,983 | +$1,924 (3.4%) |
| TransGlobe Carriers | Road | 30 | **73.3%** | 5.07 | $61,813 | +$1,808 (3.0%) |
| **Total** | | **120** | **83.3%** | **4.40** | **$245,476** | **+$5,670 (2.36%)** |

- Only SkyLink Cargo clears the 90% target (90.3%, 28 of 31 shipments). TransGlobe is lowest at 73.3% (22 of 30) and also has the slowest average transit time at 5.07 days.
- TransGlobe's average is 0.78 days slower than the other road carrier, SwiftHaul (4.29 days). That gap is visible on the road-heavy lanes.

### 2. Cost is 2.36% over benchmark, spread across every carrier

- Oceanic has the largest dollar overrun (**+$1,924**, 3.4%) and TransGlobe the second largest (**+$1,808**, 3.0%). SkyLink and SwiftHaul are closer to benchmark (+1.6% and +1.5%).
- On a per-kg basis, Oceanic is the cheapest carrier at **$0.85/kg** and SkyLink the most expensive at **$4.69/kg** because it flies freight. Unit cost alone does not make SkyLink the problem - it is the only carrier meeting the OTD target.
- Cost variance by lane group sums to the same **$5,670**:

| Lane group | Cost variance | % of benchmark |
|---|---:|---:|
| South | $736.65 | 1.75% |
| West | $1,124.35 | 3.00% |
| North | $2,036.10 | 2.68% |
| Export | $1,772.85 | 2.10% |
| **Total** | **$5,670** | **2.36%** |

  (Lane rows add to $5,669.95 before rounding.)

### 3. The weakest months line up with the weakest lanes

| Month | Shipments | On-time % | Logistics cost | Cost variance % |
|---|---:|---:|---:|---:|
| Jul 2025 | 15 | 100.0% | $33,243 | 0.22% |
| Aug 2025 | 13 | 76.9% | $27,162 | 3.91% |
| Sep 2025 | 15 | 80.0% | $30,331 | 2.78% |
| Oct 2025 | 14 | 92.9% | $27,502 | 1.45% |
| Nov 2025 | 13 | 69.2% | $23,152 | 4.34% |
| Dec 2025 | 13 | 100.0% | $28,039 | 0.49% |
| Jan 2026 | 14 | 85.7% | $27,643 | 2.10% |
| Feb 2026 | 13 | 76.9% | $30,972 | 2.19% |
| Mar 2026 | 10 | **60.0%** | $17,432 | **6.29%** |

- July and December 2025 both hit 100% OTD; November 2025 (69.2%) and March 2026 (60.0%) were the weakest.
- March 2026 has only 10 shipments (the period ends on 19 March), so I treat it as a partial month. It still carries the highest cost variance in the dataset (6.29%).
- By lane, Chennai - Singapore (90.0%) and Delhi - Chennai (90.0%) are the strongest; Mumbai - Dubai (85.0%) and Chennai - Bengaluru (85.0%) sit in the middle; Chennai - Delhi and Chennai - Mumbai are both at 75.0%.
- All eight customers ship exactly 15 times. BlueWave Trading is the only one at 100% OTD (0.42% variance). FreshHarvest Foods has the highest cost variance (4.71%, 80.0% OTD) and Orion Auto Parts the lowest OTD (73.3%, 2.46% variance).

### What I would take to the operations review

1. **Review TransGlobe lane by lane.** 73.3% OTD and a 5.07-day average transit time are the clearest service issues in the dataset. Check whether the misses are concentrated on particular routes or dispatch days before changing the carrier mix.
2. **Audit fuel and accessorial charges for Oceanic and TransGlobe.** The benchmark covers freight plus 10% fuel; Oceanic (+$1,924) and TransGlobe (+$1,808) are the largest gaps, while their base rates look competitive.
3. **Treat March 2026 as a warning, not a trend.** Close the month first, then compare the 60% OTD and 6.29% variance with April before acting on it.
4. **Keep SkyLink on time-critical Air freight.** It is the priciest per kg but the only carrier above the 90% target.
5. **Collect delay reasons.** The dataset has the dates and the cost, not the cause. Adding a delay-reason code to the shipment extract would let the next version split carrier misses from customer-caused or customs delays.

---

## How I built it

### 1. Raw data

Five CSV files in [`data/`](./data):

| File | Rows | What it holds |
|---|---:|---|
| `shipments.csv` | 120 | One row per shipment: dates, customer, carrier, route, service type, weight, pieces, freight, fuel, expected delivery date, status |
| `carriers.csv` | 4 | Carrier name, mode, contract rate per kg, region |
| `routes.csv` | 6 | Origin, destination, distance, standard transit days, lane group |
| `customers.csv` | 8 | Customer name, industry, city, country, account manager |
| `date_dimension.csv` | 274 | Calendar from 1 Jul 2025 to 31 Mar 2026 with year, quarter, month, sort keys and week number |

### 2. Power Query (M) preparation

The full query is in [`power-query/Shipments_Clean.pq`](./power-query/Shipments_Clean.pq) and matches the `FactShipments` partition in the semantic model.

- Reads the CSV through the `pDataFolder` parameter, promotes headers and sets data types.
- Adds the columns the report needs, so the DAX layer stays simple:

```m
AddTotalCost = Table.AddColumn(Typed, "TotalCostUSD", each [FreightCostUSD] + [FuelSurchargeUSD], type number),
AddTransitDays = Table.AddColumn(AddTotalCost, "TransitDays", each Duration.Days([DeliveryDate] - [ShipmentDate]), Int64.Type),
AddOnTime = Table.AddColumn(AddTransitDays, "OnTimeFlag", each if [DeliveryDate] <= [ExpectedDeliveryDate] then 1 else 0, Int64.Type),
AddDelayDays = Table.AddColumn(AddOnTime, "DelayDays", each List.Max({Duration.Days([DeliveryDate] - [ExpectedDeliveryDate]), 0}), Int64.Type),
AddMonth = Table.AddColumn(AddDelayDays, "ShipmentMonth", each Date.StartOfMonth([ShipmentDate]), type date)
```

`ExpectedDeliveryDate` is already in the source file as `ShipmentDate + StandardTransitDays`, and fuel is 10% of freight in the extract. I kept both as source columns rather than recalculating them in DAX.

### 3. Star schema

```mermaid
erDiagram
    DimDate ||--o{ FactShipments : "ShipmentDate"
    DimCustomer ||--o{ FactShipments : "CustomerID"
    DimCarrier ||--o{ FactShipments : "CarrierID"
    DimRoute ||--o{ FactShipments : "RouteID"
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
    DimCustomer {
        string CustomerID PK
        string CustomerName
        string Industry
        string City
        string Country
        string AccountManager
    }
    DimCarrier {
        string CarrierID PK
        string CarrierName
        string Mode
        double ContractRatePerKG_USD
        string Region
    }
    DimRoute {
        string RouteID PK
        string Origin
        string Destination
        int DistanceKM
        int StandardTransitDays
        string Lane
        string RouteLabel
    }
    FactShipments {
        string ShipmentID PK
        date ShipmentDate FK
        date DeliveryDate
        date ExpectedDeliveryDate
        string CustomerID FK
        string CarrierID FK
        string RouteID FK
        string ServiceType
        double WeightKG
        int Pieces
        double FreightCostUSD
        double FuelSurchargeUSD
        double TotalCostUSD
        int TransitDays
        int OnTimeFlag
        int DelayDays
        date ShipmentMonth
        string Status
    }
```

- Four single-direction many-to-one relationships from `FactShipments` to `DimDate` (`ShipmentDate`), `DimCustomer`, `DimCarrier` and `DimRoute`.
- `DimDate` is the marked date table. `MonthName` sorts by `MonthNumber` and `MonthYear` sorts by `MonthYearSort`; both sort columns are hidden.
- `DimRoute[RouteLabel]` is a calculated column: `Origin & " - " & Destination`.
- Foreign keys on the fact table (`CustomerID`, `CarrierID`, `RouteID`) are hidden from report view.
- Power BI Desktop adds `LocalDateTable_*` tables when it saves the model because `DeliveryDate`, `ExpectedDeliveryDate` and `ShipmentMonth` are date columns. Those are Desktop's automatic date hierarchies, not part of the business model.

The model relationships are defined in [`relationships.tmdl`](./FreightForwarding.SemanticModel/definition/relationships.tmdl).

### 4. DAX measures

All 17 measures live in [`_Measures.tmdl`](./FreightForwarding.SemanticModel/definition/tables/_Measures.tmdl) and are mirrored in [`dax/measures.dax`](./dax/measures.dax).

| Measure | Format | What it does |
|---|---|---|
| `Total Shipments` | `#,0` | `COUNTROWS ( FactShipments )` |
| `On-Time Shipments` | `#,0` | Shipments with `OnTimeFlag = 1` |
| `Delayed Shipments` | `#,0` | Shipments with `OnTimeFlag = 0` |
| `On-Time Delivery %` | `0.0%` | On-time / total, with 0 as the fallback |
| `Total Freight Cost (USD)` | `$#,0` | Sum of `FreightCostUSD` |
| `Total Fuel Surcharge (USD)` | `$#,0` | Sum of `FuelSurchargeUSD` |
| `Total Logistics Cost (USD)` | `$#,0` | Sum of `TotalCostUSD` (freight + fuel) |
| `Expected Cost (USD)` | `$#,0` | Weight x carrier rate x 1.10, row by row |
| `Cost Variance (USD)` | `$#,0` | Actual logistics cost minus expected cost |
| `Cost Variance %` | `0.00%` | Variance / expected cost |
| `Avg Transit Days` | `0.00` | Average `TransitDays` |
| `Avg Delay Days (Delayed Only)` | `0.00` | Average `DelayDays` where `OnTimeFlag = 0` |
| `Total Weight (KG)` | `#,0` | Sum of `WeightKG` |
| `Cost per KG (USD)` | `$#,0.00` | Total logistics cost / total weight |
| `Avg Cost per Shipment (USD)` | `$#,0.00` | Total logistics cost / total shipments |
| `OTD Target %` | `0.0%` | Constant 0.90 used for the 90% target shown in the visual titles |
| `Cost per KG Target` | `$#,0.00` | Expected cost / total weight |

The two measures worth reading closely:

```dax
Expected Cost (USD) =
SUMX (
    FactShipments,
    FactShipments[WeightKG] * RELATED ( DimCarrier[ContractRatePerKG_USD] ) * 1.10
)

Avg Delay Days (Delayed Only) =
CALCULATE ( AVERAGE ( FactShipments[DelayDays] ), FactShipments[OnTimeFlag] = 0 )
```

`SUMX` calculates the benchmark per shipment, so the measure still works when a report page is filtered to one carrier or lane. `ExpectedDeliveryDate`, `TotalCostUSD`, `TransitDays`, `OnTimeFlag` and `DelayDays` are prepared in Power Query, which keeps the DAX readable.

### 5. Report design

| Page | What is on it | Why it is there |
|---|---|---|
| **Executive Overview** | 5 KPI cards, monthly OTD trend, OTD by carrier (with the 90% target in the title), logistics spend by lane, spend share by mode; slicers for Carrier, Transport Mode and Shipment Month | The first page is for the operations lead: target, trend, and where the money goes |
| **Carrier & Lane Performance** | 5 cards (delayed shipments, average delay, on-time shipments, total weight, cost per kg), carrier scorecard table, OTD by lane, shipment volume by mode, customer delivery and spend table; slicers for mode, lane group and origin city | Moves from "are we late?" to "who and where" |
| **Cost & Variance Analysis** | 5 cards (freight, fuel, expected cost, variance, average cost per shipment), monthly variance vs benchmark, cost per kg by carrier, cost breakdown by carrier, variance share by lane group; slicers for customer, mode and month | Explains the gap between what we spent and what the contract rates say we should have spent |

Every page keeps the five KPI cards across the top. Pages 2 and 3 add a supporting table at the bottom, so the eye follows the same path on each tab. Slicers are checkbox lists where the list is short (carrier, mode, lane group, origin city) and dropdowns where it is longer (month, customer); every page starts with all values selected.

### 6. SQL scripts

[`sql/logistics_analysis.sql`](./sql/logistics_analysis.sql) holds four SQL Server queries I kept with the project for teams that store the same tables in a database: the shipment fact extract, a monthly KPI summary, a carrier ranking, and five data-quality checks (missing keys, missing dates, non-positive freight, delivery before shipment, unknown carrier).

The Power BI files do not depend on SQL Server - they read the CSV files directly. The SQL is a reference and validation layer, not something the report executes.

---

## Data dictionary

### `FactShipments` (120 rows)

| Column | Type | Source | Notes |
|---|---|---|---|
| `ShipmentID` | Text | CSV | Key, e.g. `SH0001` |
| `ShipmentDate` | Date | CSV | Shipment dispatch date |
| `DeliveryDate` | Date | CSV | Actual delivery date |
| `CustomerID` | Text | CSV | Hidden key to `DimCustomer` |
| `CarrierID` | Text | CSV | Hidden key to `DimCarrier` |
| `RouteID` | Text | CSV | Hidden key to `DimRoute` |
| `ServiceType` | Text | CSV | Mirrors the carrier's mode (Air, Road, Sea) |
| `WeightKG` | Decimal | CSV | Chargeable weight |
| `Pieces` | Whole number | CSV | Piece count |
| `FreightCostUSD` | Decimal | CSV | Base freight charge |
| `FuelSurchargeUSD` | Decimal | CSV | Fuel surcharge (10% of freight in this dataset) |
| `ExpectedDeliveryDate` | Date | CSV | `ShipmentDate + StandardTransitDays` |
| `Status` | Text | CSV | All 120 rows are `Delivered` |
| `TotalCostUSD` | Decimal | Power Query | `FreightCostUSD + FuelSurchargeUSD` |
| `TransitDays` | Whole number | Power Query | `DeliveryDate - ShipmentDate` |
| `OnTimeFlag` | Whole number | Power Query | 1 if `DeliveryDate <= ExpectedDeliveryDate`, else 0. Hidden |
| `DelayDays` | Whole number | Power Query | Days late, floored at 0 |
| `ShipmentMonth` | Date | Power Query | First day of the shipment month |

### Dimension tables

| Table | Columns | Notes |
|---|---|---|
| `DimCustomer` (8 rows) | `CustomerID`, `CustomerName`, `Industry`, `City`, `Country`, `AccountManager` | One row per customer |
| `DimCarrier` (4 rows) | `CarrierID`, `CarrierName`, `Mode`, `ContractRatePerKG_USD`, `Region` | Contract rate drives Expected Cost |
| `DimRoute` (6 rows) | `RouteID`, `Origin`, `Destination`, `DistanceKM`, `StandardTransitDays`, `Lane`, `RouteLabel` | `RouteLabel` = Origin - Destination (calculated column) |
| `DimDate` (274 rows) | `Date`, `Year`, `Quarter`, `MonthName`, `MonthNumber`, `MonthYear`, `MonthYearSort`, `WeekOfYear` | Marked date table; `MonthNumber` and `MonthYearSort` are hidden sort keys |

The date table is rebuilt from `date_dimension.csv` on every refresh and includes the full months either side of the shipment window.

---

## Project files

| Path | What it is |
|---|---|
| `FreightForwarding.pbix` | Real Power BI Desktop file, saved from Desktop with data loaded (opens offline) |
| `FreightForwarding.pbip` + `.Report/` + `.SemanticModel/` | Power BI Project source: PBIR report pages and TMDL semantic model |
| `data/` | Five CSV files (simulated) |
| `power-query/Shipments_Clean.pq` | Power Query M for `FactShipments` |
| `dax/measures.dax` | All DAX measures in one readable file |
| `sql/logistics_analysis.sql` | SQL Server extraction and validation queries |
| `documentation/dashboard-preview.png` | Executive Overview screenshot |
| `documentation/carrier-lanes.png` | Carrier & Lane Performance screenshot |
| `documentation/cost-analysis.png` | Cost & Variance Analysis screenshot |
| `documentation/kpi-summary.json` | Machine-readable KPI output from the CSVs |
| `documentation/case-study.md` | Longer case study: context, decisions and reflection |

---

## Open and refresh the report

### Option A - just look at it

Open **`FreightForwarding.pbix`** in Power BI Desktop. The data is already loaded in the file, so the three pages render without any file-path setup. The screenshots in this README come from that file.

### Option B - inspect or edit the source

1. Open **`FreightForwarding.pbip`** in Power BI Desktop (PBIP support is on by default in current versions).
2. The model reads CSVs through a text parameter called **`pDataFolder`**. It currently points to the folder on my machine:
   `C:/Users/Administrator/OneDrive/Documents/Default Project/portfolio/project-1-logistics-performance/data/`
3. Point it to your copy of `data/` - either in **Transform data -> Manage Parameters**, or by editing the `expression pDataFolder` line in `FreightForwarding.SemanticModel/definition/expressions.tmdl` while Desktop is closed. Keep the trailing slash.
4. Click **Home -> Refresh**. If Desktop adds a warning about external changes or asks to apply changes, accept it and refresh once more.
5. Expected row counts after refresh: `FactShipments` 120, `DimCarrier` 4, `DimCustomer` 8, `DimRoute` 6, `DimDate` 274.

When Desktop saves a PBIP it may add `LocalDateTable_*`, `DateTableTemplate_*` and `cultures/en-US.tmdl` files. Those are normal Desktop artefacts and are already included in the committed model.

### Verify the numbers yourself

From the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Measure-KPIs.ps1 -Check
```

This recomputes the KPIs from the CSVs and compares them with `documentation/kpi-summary.json`. The wider repository checks live in [`tools/Test-Portfolio.ps1`](../tools/Test-Portfolio.ps1).

---

## Limitations

- The data is simulated for portfolio purposes. It is shaped like a real freight-forwarding extract, not copied from one.
- 120 shipments across nine months gives 10-15 rows per month and 20 rows per lane. Percentages move a lot from one month to the next.
- March 2026 is a partial month (shipments to 19 March, 10 rows).
- The extract does not include a delay reason, invoice number or accessorial breakdown. The cost analysis compares actual cost with the contract-rate benchmark; it cannot explain why a shipment cost more.
- The SQL file is written for SQL Server but has not been executed against a live database in this repository.

---

## Links

- [Case study](./documentation/case-study.md)
- [KPI summary JSON](./documentation/kpi-summary.json)
- [Portfolio home](../README.md)
