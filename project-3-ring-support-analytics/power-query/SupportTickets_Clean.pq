/* Power Query (M) - Ring Support Tickets Clean & Enrich */
let
    Source = Csv.Document(File.Contents("data/support_tickets.csv"), [Delimiter=",", Columns=14, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"TicketID", type text}, {"CreatedDate", type datetime}, {"ResolvedDate", type datetime},
        {"AgentID", type text}, {"Channel", type text}, {"Product", type text},
        {"IssueCategory", type text}, {"Priority", type text}, {"Status", type text},
        {"ResolutionHours", type number}, {"CSAT", Int64.Type},
        {"Escalated", type text}, {"FirstContactResolution", type text}
    }),
    CleanTxt = Table.TransformColumns(Typed, List.Transform({"Channel","Product","IssueCategory","Priority","Status","Escalated","FirstContactResolution"}, each {_, Text.Trim, type text})),
    AddCreatedDateOnly = Table.AddColumn(CleanTxt, "CreatedDateOnly", each Date.From([CreatedDate]), type date),
    AddCreatedHour = Table.AddColumn(AddCreatedDateOnly, "CreatedHour", each Time.Hour(Time.From([CreatedDate])), Int64.Type),
    AddCSATFlag = Table.AddColumn(AddCreatedHour, "CSATFlag", each if [CSAT] >= 4 then 1 else 0, Int64.Type),
    AddEscFlag = Table.AddColumn(AddCSATFlag, "EscalatedFlag", each if [Escalated] = "Yes" then 1 else 0, Int64.Type),
    AddFCRFlag = Table.AddColumn(AddEscFlag, "FCRFlag", each if [FirstContactResolution] = "Yes" then 1 else 0, Int64.Type),
    AddSLATargetHours = Table.AddColumn(AddFCRFlag, "SLATargetHours", each if [Priority] = "Critical" then 4 else if [Priority] = "High" then 4 else if [Priority] = "Medium" then 8 else 24, Int64.Type),
    AddSLAMetFlag = Table.AddColumn(AddSLATargetHours, "SLAMetFlag", each if [ResolutionHours] <= [SLATargetHours] then 1 else 0, Int64.Type)
in
    AddSLAMetFlag
