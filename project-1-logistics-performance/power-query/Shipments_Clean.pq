/* Power Query (M) - Shipments Clean & Enrich
   Purpose: Load ERP shipment extract, enforce types, create SLA/cost-variance columns.
*/
let
    Source = Csv.Document(File.Contents("data/shipments.csv"), [Delimiter=",", Columns=15, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"ShipmentID", type text}, {"ShipmentDate", type date}, {"DeliveryDate", type date},
        {"CustomerID", type text}, {"CarrierID", type text}, {"RouteID", type text},
        {"ServiceType", type text}, {"WeightKG", type number}, {"Pieces", Int64.Type},
        {"FreightCostUSD", type number}, {"FuelSurchargeUSD", type number},
        {"ExpectedDeliveryDate", type date}, {"Status", type text}
    }),
    Trimmed = Table.TransformColumns(Typed, {{"ServiceType", Text.Trim, type text}, {"Status", Text.Trim, type text}}),
    AddTotalCost = Table.AddColumn(Trimmed, "TotalCostUSD", each [FreightCostUSD] + [FuelSurchargeUSD], type number),
    AddTransitDays = Table.AddColumn(AddTotalCost, "TransitDays", each Duration.Days([DeliveryDate] - [ShipmentDate]), Int64.Type),
    AddOnTime = Table.AddColumn(AddTransitDays, "OnTimeFlag", each if [DeliveryDate] <= [ExpectedDeliveryDate] then 1 else 0, Int64.Type),
    AddDelayDays = Table.AddColumn(AddOnTime, "DelayDays", each Number.Max({Duration.Days([DeliveryDate] - [ExpectedDeliveryDate]), 0}), Int64.Type),
    AddMonth = Table.AddColumn(AddDelayDays, "ShipmentMonth", each Date.StartOfMonth([ShipmentDate]), type date),
    AddCostPerKG = Table.AddColumn(AddMonth, "CostPerKG", each if [WeightKG] = 0 then null else Number.Round([TotalCostUSD] / [WeightKG], 2), type number),
    AddDataQuality = Table.AddColumn(AddCostPerKG, "DataQualityFlag",
        each if [ShipmentID] = null or [ShipmentDate] = null or [DeliveryDate] = null or [FreightCostUSD] = null
             then "Missing Key Field"
             else if [DeliveryDate] < [ShipmentDate] then "Invalid Dates"
             else "OK", type text),
    FilterValid = Table.SelectRows(AddDataQuality, each [DataQualityFlag] = "OK")
in
    FilterValid
