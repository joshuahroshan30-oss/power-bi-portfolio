/* Power Query (M) - Shipments Clean & Enrich (matches FactShipments partition in PBIP)
   Uses parameter pDataFolder (folder path ending in / or \ pointing to the project's data folder).
   Benchmark expected cost (in DAX Expected Cost (USD)) = WeightKG * ContractRatePerKG_USD * 1.10
*/
let
    Source = Csv.Document(File.Contents(pDataFolder & "shipments.csv"), [Delimiter=",", Columns=13, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {{"ShipmentID", type text}, {"ShipmentDate", type date}, {"DeliveryDate", type date}, {"CustomerID", type text}, {"CarrierID", type text}, {"RouteID", type text}, {"ServiceType", type text}, {"WeightKG", type number}, {"Pieces", Int64.Type}, {"FreightCostUSD", type number}, {"FuelSurchargeUSD", type number}, {"ExpectedDeliveryDate", type date}, {"Status", type text}}, "en-US"),
    AddTotalCost = Table.AddColumn(Typed, "TotalCostUSD", each [FreightCostUSD] + [FuelSurchargeUSD], type number),
    AddTransitDays = Table.AddColumn(AddTotalCost, "TransitDays", each Duration.Days([DeliveryDate] - [ShipmentDate]), Int64.Type),
    AddOnTime = Table.AddColumn(AddTransitDays, "OnTimeFlag", each if [DeliveryDate] <= [ExpectedDeliveryDate] then 1 else 0, Int64.Type),
    AddDelayDays = Table.AddColumn(AddOnTime, "DelayDays", each List.Max({Duration.Days([DeliveryDate] - [ExpectedDeliveryDate]), 0}), Int64.Type),
    AddMonth = Table.AddColumn(AddDelayDays, "ShipmentMonth", each Date.StartOfMonth([ShipmentDate]), type date)
in
    AddMonth
