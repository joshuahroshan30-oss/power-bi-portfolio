# Case study: Yacht procurement, supplier delivery and inventory risk

**R. Joshuah Roshan** | Data Analyst | simulated portfolio project | Jan 2022 - Jul 2023 scenario

## Why I built this report

In procurement, three questions tend to arrive in the same meeting: *how much have we committed, are suppliers delivering when they promised, and what is about to run out?* When I worked as a Data Analyst / Power BI Developer at Cigisped Middle East LLC (Jan 2020 - Jul 2023), the yacht import/export and marine spares side of the business lived with those questions every week. This project is a simulated version of that reporting problem, built as a three-page Power BI report. It does not use any company data.

I wanted the report to be honest about a distinction that is easy to blur: a purchase order can be on time by date and still arrive short, and a part can be "below reorder" without being out of stock. Both of those cases needed their own measure, not a footnote.

## The data I shaped

Four files: 36 purchase orders across 5 yacht projects, 6 suppliers, 14 stocked parts and a 608-row calendar covering January 2022 to August 2023. PO dates run from 4 January 2022 to 26 July 2023.

- 31 POs are `Received`, 3 are `Partially Received` and 2 are `Open`.
- The two open POs are `PO1035` (MedYacht Components, due 19 August 2023) and `PO1036` (OceanTech Electronics, due 20 August 2023). They have no `ReceivedDate`.
- `ExpectedDate` is `PODate + Supplier.LeadTimeDaysStd` and comes in as a source column.
- `TotalPOValueAED = (QtyOrdered x UnitCostAED) + FreightAED`.

## Decisions I made while building

### 1. Received POs and all POs are two different populations, and the report says so

This was the main modelling decision in the project. Total purchase orders (36) and total spend (AED 6,425,890) cover every PO. On-time %, short receipts and both lead-time averages only make sense for POs that have arrived, so they use the **34 received POs** - 31 `Received` plus the 3 `Partially Received` rows that have a receipt date.

That decision is coded into the M flags first: `ReceivedPOFlag`, `OnTimeFlag` and `ShortReceiptFlag` all require `ReceivedDate` to be non-null. An open PO can never be on time, late or short. The DAX measures then follow:

```dax
On-Time PO % = DIVIDE ( [On-Time POs], [Received POs], 0 )
Short Receipt % = DIVIDE ( [Short Receipts], [Received POs], 0 )
```

and both lead-time averages are wrapped in a `CALCULATE` filtered to `ReceivedPOFlag = 1`, even though `AVERAGEX` would ignore the blank actual lead time on open POs anyway. I added the explicit filter so the planned average stays on the same population if a later extract starts filling planned dates for open POs.

The visible consequence is on the overview page: the card says **36 total POs**, and the next card says **73.5% on-time**. I put a note under the cards ("On-Time PO %, Short Receipt % and lead time averages use the 34 received POs only") because without it the two numbers look like they disagree.

### 2. Short receipts are separate from late deliveries

Three POs arrived with fewer units than ordered: `PO1007` (Gulf Marine, 18 of 25 Fuel Filter Elements), `PO1019` (MedYacht, 6 of 8 Navigation Radar Units) and `PO1031` (Gulf Marine, 13 of 18 Fuel Filter Elements). `PO1007` actually arrived on its expected date, which is exactly why I did not fold short receipts into the on-time flag. The report shows 3 short receipts (8.8% of received POs) and lists the POs behind them in the README rather than hiding them in a total.

### 3. Inventory sits on the dimension as a snapshot

`DimPart` holds stock on hand, stock on order, reorder point and standard unit cost. That makes the inventory page a point-in-time view, not a stock ledger, and I state that in the page subtitle ("Snapshot stock position") and in the README.

`InventoryRisk` is a calculated column:

```dax
InventoryRisk =
IF (
    DimPart[StockOnHand] = 0, "Stock-Out",
    IF ( DimPart[StockOnHand] <= DimPart[ReorderPoint], "Below Reorder Point", "Healthy" )
)
```

One subtlety: the risk donut splits the 14 parts into 1 stock-out, 8 below reorder and 5 healthy. The `Below Reorder Parts` card shows **9**, because its measure counts `StockOnHand <= ReorderPoint`, which includes the zero-stock part. I kept both definitions and explained them side by side. In a review someone will ask why 8 + 1 makes 9; better to have the answer on the page than to force one of the numbers to be something it is not.

### 4. Keep the spend page readable

Six suppliers and five projects is small enough that a table works better than a crowded chart. The overview page has the spend cards and monthly column chart on top, and a supplier summary table below with spend, POs, on-time % and average lead time. The scorecard page moves to the supplier conversation: variance against planned lead time (MedYacht at +2.17 days stands out immediately), inbound freight, the country/supplier table and the PO status mix. The inventory page sorts the part table by lowest stock first so the stock-out and low-cover parts appear at the top.

## What the numbers say

- **Spend is AED 6,425,890.** 2022 accounts for AED 4,435,020 and 2023 up to 26 July for AED 1,990,870. The peak months are November 2022 (AED 635,440) and August 2022 (AED 623,870); June 2023 had no POs.
- **On-time delivery is 73.5%** (25 of 34 received POs) - 16.5 points below the 90% target.
- **MedYacht Components is the supplier to act on.** 50.0% on-time (3 of 6 received), +2.17 days against plan, and the highest inbound freight bill (AED 8,840). BlueOcean and OceanTech sit at 66.7%, while Portside is 100% (3 of 3) and the other two UAE suppliers are above 83%.
- **The immediate stock risk is the Thruster Control Unit**: zero on hand, one on order, reorder point 1. Nine of fourteen parts are at or below reorder point. The highest-value part in that group is the Propeller Shaft Assembly (1 on hand, AED 156,000 of stock value, 1 on order).
- **Inventory value is AED 1,058,600.** Engine & Mechanical (AED 269,200), Electronics (AED 254,900) and Deck & Safety (AED 198,150) hold most of it; the single stock-out has no value on hand, which is precisely the problem.

The recommendations I would put in front of a procurement lead are in the README. The short version: a corrective plan for MedYacht starting with the open PO, expedite the Thruster Control Unit, review reorder points for the high-value low-cover parts, follow up the Gulf Marine short receipts, and add quality/rejection data before treating delivery timing as the whole supplier score.

## What I would change next

- **Add receipt lines, not just a received date.** `PO1019` arrived with 6 of 8 units; a receipt-line table would show when the remaining 2 arrived (or whether they never did) and stop the OTD flag from treating a partial receipt as a closed delivery.
- **Replace the snapshot with a stock ledger.** With daily or weekly stock movements, the inventory page could show how often a part stocked out, not only that it is low today.
- **Add quality and commercial fields.** Rejections, warranty claims and payment terms are missing, so the scorecard currently judges suppliers on timing, quantity and freight only.
- **Widen the supplier sample.** With 3 to 7 POs per supplier, one late PO moves a supplier's on-time rate by 14 to 33 points. I would show counts next to every percentage and avoid ranking suppliers on rates alone until there is more history.

## Limitations

- Simulated data. No Cigisped, supplier or customer records are included.
- Five yacht projects across 18 months is a small extract, and per-supplier percentages are volatile.
- Inventory is one snapshot on `DimPart` rather than a transaction history.
- The two open POs have expected dates in August 2023, after the last PO date in the data; their receipt outcomes are not in the extract.
- The SQL file in [`sql/procurement_analysis.sql`](../sql/procurement_analysis.sql) is a reference layer written for SQL Server and has not been run against a live database. The DAX measures are the canonical KPI definitions.
- The `.pbix` opens with cached data; the `.pbip` reads CSVs through `pDataFolder`, which needs to be pointed at your copy of `data/` before a refresh.
