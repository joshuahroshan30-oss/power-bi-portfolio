# Case study: Freight forwarding delivery and cost

**R. Joshuah Roshan** | Data Analyst | simulated portfolio project | Jul 2025 - Mar 2026 scenario

## Why I built this report

When I was working as a Data Analyst / Power BI Developer at Lavinstar Logistics Pvt. Ltd. (Jul 2025 - Apr 2026), the question that came up in almost every operations review was simple to ask and awkward to answer: *are we delivering on time, and if not, what is it costing us?* The answer usually lived in a spreadsheet that had one view for the ops team, another for accounts, and a different number for each carrier.

I built this report as a practice version of that problem. It is not a copy of any company report - the data is simulated - but the shape of the question is the same one I worked with. I wanted three pages: one an operations lead could read in a minute, one that names the carriers and lanes behind the misses, and one that explains the gap between what we spent and what our contract rates say we should have spent.

## The data I shaped

Five CSV files: 120 shipments, 4 carriers, 6 trade routes, 8 customers and a 274-row calendar covering July 2025 to March 2026. The shipments run from 2 July 2025 to 19 March 2026, so March is only half a month (10 shipments).

A few rules live in the data itself, and I kept them there:

- `ServiceType` on the shipment is the carrier's mode (Air, Road or Sea).
- `ExpectedDeliveryDate` is `ShipmentDate + StandardTransitDays` from the route file, and it arrives as a column in the extract. I did not want two definitions of "expected" floating around, so the report reads the source column.
- Fuel surcharge is 10% of freight in this dataset. That is also the assumption in the cost benchmark: weight x contract rate per kg x 1.10.

The source files are in [`data/`](../data), and the query is in [`power-query/Shipments_Clean.pq`](../power-query/Shipments_Clean.pq).

## Decisions I made while building

### 1. Put the row-level logic in Power Query, keep the DAX for aggregation

Five columns are added in M: `TotalCostUSD` (freight + fuel), `TransitDays` (delivery date minus shipment date), `OnTimeFlag` (1 when delivery is on or before expected), `DelayDays` (days late, floored at 0) and `ShipmentMonth` (first day of the shipment month).

I added `OnTimeFlag` and `DelayDays` in M rather than writing date logic into every measure because I wanted the cards, the carrier table and the lane chart to agree by construction. Once a shipment is flagged, `On Time Delivery %` is just `DIVIDE ( [On-Time Shipments], [Total Shipments], 0 )`. If the flag is right, every visual that uses the measure is right.

`DelayDays` uses `List.Max({Duration.Days(DeliveryDate - ExpectedDeliveryDate), 0})`. With `List.Max` the on-time rows hold a zero instead of a negative number, which keeps the column safe to sum later even though the card only averages delayed rows.

### 2. Model it as a small star, not one flat table

The flat shipment extract would have been enough to make the first page. It would not have been enough to add a carrier contract rate or compare lanes without duplicating text and risking inconsistent totals. So I split the single file into `FactShipments` plus four dimensions: `DimCarrier`, `DimCustomer`, `DimRoute` and `DimDate`. Each relationship is many-to-one, single direction, with the fact table on the many side.

Two details are easy to miss and matter in review:

- `DimRoute[RouteLabel]` is a calculated column, `Origin & " - " & Destination`, so charts can show "Chennai - Singapore" rather than two separate fields.
- `MonthName` sorts by `MonthNumber` and `MonthYear` sorts by `MonthYearSort`. Both sort columns are hidden so report authors do not drag them into visuals by accident. The foreign keys on the fact table (`CustomerID`, `CarrierID`, `RouteID`) are hidden for the same reason.

Power BI Desktop adds `LocalDateTable_*` and `DateTableTemplate_*` tables when it saves the model, because `DeliveryDate`, `ExpectedDeliveryDate` and `ShipmentMonth` are date columns and automatic date/time is on. They are Desktop artefacts, not part of the business model. I left them in the committed PBIP because they are what Desktop generates on save, but the report's date filtering runs through `DimDate` on `ShipmentDate`.

### 3. The one measure that needed more than a SUM

`Expected Cost (USD)` is the benchmark: for each shipment, weight x that carrier's contract rate x 1.10.

```dax
Expected Cost (USD) =
SUMX (
    FactShipments,
    FactShipments[WeightKG] * RELATED ( DimCarrier[ContractRatePerKG_USD] ) * 1.10
)
```

I used `SUMX` over the fact table rather than `SUM ( WeightKG ) * AVERAGE ( ContractRate )` because the rate belongs to the carrier on each row. The row-level version still works when the page is filtered to a single carrier or a single lane, which is exactly when someone is likely to ask "what should this lane have cost?" It also means `Cost Variance %` is simply variance divided by expected cost, with no hidden weighting in another measure.

I did not need time-intelligence functions. The report compares each month with its own benchmark and lets the date table handle filtering; there is no year-over-year measure because the dataset covers nine months.

## What the numbers say

The full KPI table is in the [README](../README.md); the short version:

- **On-time delivery is 83.3%** (100 of 120) against a 90% target. 20 shipments were late, by 2.00 days on average and 4 days at worst.
- **The problem is concentrated in one road carrier.** TransGlobe is at 73.3% (22 of 30) with a 5.07-day average transit time, compared with 88.2% and 4.29 days for SwiftHaul, the other road carrier. SkyLink is the only carrier above target at 90.3% (28 of 31), and it is the only air carrier.
- **Cost is 2.36% over benchmark**, a $5,670 gap on $239,806 expected. Oceanic carries the largest dollar overrun (+$1,924, 3.4%) and TransGlobe the second (+$1,808, 3.0%). SkyLink is the most expensive per kg ($4.69) but the closest to on-time; Oceanic is the cheapest per kg ($0.85) but has the weakest cost control against its own rate.
- **Two months stand out.** July and December 2025 both hit 100% OTD. November 2025 fell to 69.2% and March 2026 to 60.0%, with March also showing the widest cost variance (+6.29%). March has only 10 shipments, so I call it a partial-month warning rather than a trend.
- **Customer view:** every customer has 15 shipments. BlueWave Trading is the only one at 100% OTD and also has the lowest cost variance (0.42%). Orion Auto Parts is lowest on OTD at 73.3%, while FreshHarvest Foods has the highest variance at 4.71%.

If I were taking this to an operations review, I would start with TransGlobe lane by lane, ask Oceanic and TransGlobe to explain the charges above the contract benchmark, and leave SkyLink on time-critical air freight. I would also ask for a delay-reason code in the next extract - the report can say where and when shipments were late, but not why.

## What I would change next

- **Add a delay reason.** Right now the fact table has dates and cost but no cause. A single reason column (carrier, customs, customer, weather) would turn the lane chart into something a team can act on.
- **Add accessorial charges.** The benchmark compares freight plus 10% fuel with a single contract rate. If detention, handling or documentation fees were included, the variance would be split into rate variance and volume variance.
- **Lengthen the history.** Ten to fifteen shipments a month means one bad week moves a monthly percentage a lot. A full year would make the month-on-month lines worth reading.
- **Decide on automatic date/time.** Turning it off before the next build would stop `LocalDateTable_*` tables cluttering the model. I kept it on for this project because that is how Desktop produced the file I tested.

## Limitations

- The data is simulated for portfolio purposes. No Lavinstar, customer or carrier data is included.
- The SQL script in [`sql/logistics_analysis.sql`](../sql/logistics_analysis.sql) is a reference layer written for SQL Server. The report reads the CSVs directly and the SQL has not been run against a live database.
- There is no invoice number, accessorial breakdown or delay reason in the extract.
- The committed `.pbix` opens with cached data. The `.pbip` source reads CSVs through `pDataFolder`, which points to my local folder and needs to be changed before a refresh on another machine. The README explains both paths.
