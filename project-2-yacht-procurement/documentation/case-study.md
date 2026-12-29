# Project 2 — Yacht Export & Import Procurement and Supply Chain Analytics

**Company context:** Cigisped Middle East LLC (Dubai, UAE)  
**Domain:** Yacht Export & Import / Marine Supply Chain  
**Client scenario:** Yacht owners, dealers & marine equipment suppliers  
**Environment:** Power BI, Power Query, DAX, SQL Server, MS Excel, ERP, MS Office

## Business problem
Procurement and supply chain teams needed a single view of purchase spend, supplier lead-time reliability, and inventory risk for yacht spare parts and marine equipment. Manual tracking made it difficult to catch late POs, short receipts, and stock-out risks before they affected yacht delivery schedules.

## Solution
- **SQL Server** (`sql/procurement_analysis.sql`): PO fact extraction, supplier scorecard, inventory-risk flags, spend by project/month.
- **Power Query** (`power-query/PurchaseOrders_Clean.pq`): type enforcement, total PO value, actual/planned lead time, on-time/short-receipt flags, spend bands.
- **Data model (star schema):** `FactPO` + `DimSupplier` + `DimPart` + `DimDate`.
- **DAX** (`dax/measures.dax`): Total Spend (AED), On-Time PO %, Avg Lead Time, Lead Time Variance, Stock-Out/Below-Reorder counts, Inventory Value.
- **Dashboard:** executive KPIs, monthly spend trend, supplier on-time scorecard, inventory risk table.

## Data model
- **FactPO:** POID, dates, supplier/part keys, project, qty ordered/received, unit cost, freight, total value, lead-time days, on-time/short-receipt flags.
- **DimSupplier:** SupplierID, name, country, category, standard lead time.
- **DimPart:** PartID, name, category, UOM, std cost, reorder point, stock on hand/order.
- **DimDate:** calendar table (marked as Date table).

## Key DAX
```DAX
Total Spend (AED) = SUM ( FactPO[TotalPOValueAED] )
On-Time PO % = DIVIDE ( [On-Time POs], [Total POs], 0 )
Lead Time Variance (Days) = [Avg Actual Lead Time (Days)] - [Avg Planned Lead Time (Days)]
Below Reorder Parts = CALCULATE ( COUNTROWS ( DimPart ), DimPart[StockOnHand] <= DimPart[ReorderPoint] )
```

## Dashboard preview
![Dashboard preview](./documentation/dashboard-preview.png)

## Business impact (portfolio scenario)
- Consolidated PO, supplier, and inventory data into one refreshable view.
- Highlighted late suppliers and short receipts driving project delays.
- Flagged below-reorder/stock-out parts for proactive procurement action.

## Files
- `data/` — simulated procurement/inventory extracts (CSV)
- `sql/`, `power-query/`, `dax/` — implementation scripts
- `documentation/dashboard-preview.png` — dashboard snapshot
