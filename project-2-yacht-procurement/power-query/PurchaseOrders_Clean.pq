/* Power Query (M) - Purchase Orders Clean & Enrich */
let
    Source = Csv.Document(File.Contents("data/purchase_orders.csv"), [Delimiter=",", Columns=14, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"POID", type text}, {"PODate", type date}, {"ExpectedDate", type date}, {"ReceivedDate", type date},
        {"SupplierID", type text}, {"PartID", type text}, {"YachtProject", type text},
        {"QtyOrdered", Int64.Type}, {"QtyReceived", Int64.Type}, {"UnitCostAED", type number},
        {"FreightAED", type number}, {"Status", type text}, {"Currency", type text}
    }),
    AddTotalValue = Table.AddColumn(Typed, "TotalPOValueAED", each ([QtyOrdered] * [UnitCostAED]) + [FreightAED], type number),
    AddLeadTime = Table.AddColumn(AddTotalValue, "ActualLeadTimeDays", each if [ReceivedDate] = null then null else Duration.Days([ReceivedDate] - [PODate]), Int64.Type),
    AddPlannedLead = Table.AddColumn(AddLeadTime, "PlannedLeadTimeDays", each Duration.Days([ExpectedDate] - [PODate]), Int64.Type),
    AddOnTime = Table.AddColumn(AddPlannedLead, "OnTimeFlag", each if [ReceivedDate] <> null and [ReceivedDate] <= [ExpectedDate] then 1 else 0, Int64.Type),
    AddShort = Table.AddColumn(AddOnTime, "ShortReceiptFlag", each if [QtyReceived] < [QtyOrdered] then 1 else 0, Int64.Type),
    AddMonth = Table.AddColumn(AddShort, "POMonth", each Date.StartOfMonth([PODate]), type date),
    AddSpendCategory = Table.AddColumn(AddMonth, "SpendBand", each if [TotalPOValueAED] >= 100000 then "High Value (>=100k AED)" else if [TotalPOValueAED] >= 25000 then "Medium (25k-100k AED)" else "Low (<25k AED)", type text)
in
    AddSpendCategory
