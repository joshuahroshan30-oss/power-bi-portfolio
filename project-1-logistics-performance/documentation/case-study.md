# Project 1 — Freight Forwarding Operations & Delivery Performance Analytics

**Company context:** Lavinstar Logistics Pvt. Ltd. (Chennai)  
**Domain:** Logistics / Freight Forwarding (B2B)  
**Client scenario:** B2B freight forwarding & shipping clients  
**Environment:** Power BI, Power Query, DAX, SQL Server, MS Excel, ERP, MS Office

## Business problem
Operations teams were tracking shipments across ERP exports and spreadsheets, which made it hard to answer:
- Are we delivering on time by carrier, lane, and customer?
- Which routes/carriers are driving cost variance?
- Where are delay exceptions concentrated, and what is the service impact?

## Solution
Built an end-to-end Power BI reporting solution:
1. **SQL Server extraction** (`sql/logistics_analysis.sql`) — pulled shipment fact + customer/carrier/route dimensions, created KPI summaries, carrier ranking, and data-quality validation checks.
2. **Power Query ETL** (`power-query/Shipments_Clean.pq`) — enforced data types, calculated `TotalCostUSD`, `TransitDays`, `DelayDays`, `OnTimeFlag`, standardized fields, and rejected invalid rows.
3. **Star schema model** — `FactShipments` linked to `DimDate`, `DimCustomer`, `DimCarrier`, `DimRoute` (single-direction, 1:*).
4. **DAX measures** (`dax/measures.dax`) — On-Time Delivery %, cost variance, time intelligence (MTD/YTD/YoY), carrier/service KPIs.
5. **Dashboard** — executive KPI cards + monthly trend + carrier performance + route cost variance + shipment detail.

## Data model (star schema)
- **FactShipments**: ShipmentID, dates, customer/carrier/route keys, weight, pieces, freight/fuel/total cost, transit days, on-time flag, delay days.
- **DimDate**: Date, Year, Quarter, Month, MonthNumber, WeekOfYear (marked as Date table).
- **DimCustomer**: CustomerID, name, industry, city, account manager.
- **DimCarrier**: CarrierID, name, mode, contract rate/kg, region.
- **DimRoute**: RouteID, origin, destination, lane, distance, standard transit days.

Relationships: `DimDate[Date] 1-* FactShipments[ShipmentDate]`, `DimCustomer[CustomerID] 1-* FactShipments[CustomerID]`, `DimCarrier[CarrierID] 1-* FactShipments[CarrierID]`, `DimRoute[RouteID] 1-* FactShipments[RouteID]`.

## Key DAX (examples)
```DAX
On-Time Delivery % = DIVIDE([On-Time Shipments], [Total Shipments], 0)

Cost Variance (USD) = [Total Logistics Cost (USD)] - [Expected Cost (USD)]

Shipments YTD = TOTALYTD([Total Shipments], DimDate[Date])
```

## Dashboard preview
![Dashboard preview](./documentation/dashboard-preview.png)

## Business impact (portfolio scenario)
- Replaced manual MIS consolidation with a single refreshable dashboard.
- Made delay exceptions and cost-variance lanes visible by carrier/route/customer.
- Enabled weekly ops reviews with consistent KPI definitions (OTD, transit, cost variance).

## Files
- `data/` — simulated ERP extracts (CSV)
- `sql/logistics_analysis.sql` — extraction + KPI + validation SQL
- `power-query/Shipments_Clean.pq` — Power Query M ETL
- `dax/measures.dax` — DAX measures
- `FreightForwarding.pbip` + semantic model/report folders — Power BI Project (PBIP)

## Note on CSV paths in Power BI
The TMDL / `.pbip` Power Query partitions reference CSVs using relative paths such as `data/shipments.csv`. If Power BI Desktop prompts for file access on first open, point each source to the matching file in this project's `data\` folder (or create a Power BI parameter `ProjectFolderPath` set to this project's folder and use `ProjectFolderPath & "data/shipments.csv"`).
