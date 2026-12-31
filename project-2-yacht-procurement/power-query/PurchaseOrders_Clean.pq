/* Power Query (M) - Purchase Orders Clean & Enrich (matches FactPO partition in PBIP)
   Uses parameter pDataFolder (folder path ending in / or \ pointing to the project's data folder).
   Open POs (ReceivedDate = null) are excluded from On-Time % and Short Receipt % denominators.
*/
let
    Source = Csv.Document(File.Contents(pDataFolder & "purchase_orders.csv"), [Delimiter=",", Columns=13, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    NullEmptyRec = Table.ReplaceValue(Promoted, "", null, Replacer.ReplaceValue, {"ReceivedDate"}),
    Typed = Table.TransformColumnTypes(NullEmptyRec, {{"POID", type text}, {"PODate", type date}, {"ExpectedDate", type date}, {"ReceivedDate", type date}, {"SupplierID", type text}, {"PartID", type text}, {"YachtProject", type text}, {"QtyOrdered", Int64.Type}, {"QtyReceived", Int64.Type}, {"UnitCostAED", type number}, {"FreightAED", type number}, {"Status", type text}, {"Currency", type text}}, "en-US"),
    AddTotalValue = Table.AddColumn(Typed, "TotalPOValueAED", each ([QtyOrdered] * [UnitCostAED]) + [FreightAED], type number),
    AddLeadTime = Table.AddColumn(AddTotalValue, "ActualLeadTimeDays", each if [ReceivedDate] = null then null else Duration.Days([ReceivedDate] - [PODate]), Int64.Type),
    AddPlannedLead = Table.AddColumn(AddLeadTime, "PlannedLeadTimeDays", each Duration.Days([ExpectedDate] - [PODate]), Int64.Type),
    AddReceivedPOFlag = Table.AddColumn(AddPlannedLead, "ReceivedPOFlag", each if [ReceivedDate] <> null then 1 else 0, Int64.Type),
    AddOnTime = Table.AddColumn(AddReceivedPOFlag, "OnTimeFlag", each if [ReceivedDate] <> null and [ReceivedDate] <= [ExpectedDate] then 1 else 0, Int64.Type),
    AddShort = Table.AddColumn(AddOnTime, "ShortReceiptFlag", each if [ReceivedDate] <> null and [QtyReceived] < [QtyOrdered] then 1 else 0, Int64.Type),
    AddMonth = Table.AddColumn(AddShort, "POMonth", each Date.StartOfMonth([PODate]), type date)
in
    AddMonth
