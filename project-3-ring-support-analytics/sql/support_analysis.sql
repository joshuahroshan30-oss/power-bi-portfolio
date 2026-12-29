-- Amazon Ring Customer Support Operations Analytics
-- SQL Server extraction / validation script (CRM ticketing export)
-- Author: R. Joshuah Roshan

/* 1. Ticket fact extract with SLA targets */
SELECT
    t.TicketID,
    t.CreatedDate,
    t.ResolvedDate,
    CAST(t.CreatedDate AS date) AS TicketDate,
    t.AgentID,
    a.AgentName,
    a.Team,
    t.Channel,
    t.Product,
    t.IssueCategory,
    t.Priority,
    t.Status,
    t.ResolutionHours,
    CASE t.Priority WHEN 'Critical' THEN 4 WHEN 'High' THEN 4 WHEN 'Medium' THEN 8 ELSE 24 END AS SLATargetHours,
    CASE WHEN t.ResolutionHours <= CASE t.Priority WHEN 'Critical' THEN 4 WHEN 'High' THEN 4 WHEN 'Medium' THEN 8 ELSE 24 END
         THEN 1 ELSE 0 END AS SLAMetFlag,
    t.CSAT,
    CASE WHEN t.CSAT >= 4 THEN 1 ELSE 0 END AS CSATFlag,
    CASE WHEN t.Escalated = 'Yes' THEN 1 ELSE 0 END AS EscalatedFlag,
    CASE WHEN t.FirstContactResolution = 'Yes' THEN 1 ELSE 0 END AS FCRFlag
FROM dbo.SupportTickets t
LEFT JOIN dbo.Agents a ON t.AgentID = a.AgentID
WHERE t.Status IN ('Resolved', 'Closed');

/* 2. Daily support KPI summary for ops huddle */
SELECT
    CAST(t.CreatedDate AS date) AS TicketDate,
    COUNT(*) AS Tickets,
    CAST(100.0 * SUM(CASE WHEN t.ResolutionHours <= CASE t.Priority WHEN 'Critical' THEN 4 WHEN 'High' THEN 4 WHEN 'Medium' THEN 8 ELSE 24 END THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS SLACompliancePct,
    AVG(t.ResolutionHours) AS AvgResolutionHours,
    SUM(CASE WHEN t.Escalated = 'Yes' THEN 1 ELSE 0 END) AS Escalations,
    AVG(t.CSAT * 1.0) AS AvgCSAT
FROM dbo.SupportTickets t
GROUP BY CAST(t.CreatedDate AS date)
ORDER BY TicketDate;

/* 3. Issue category Pareto */
SELECT
    t.IssueCategory,
    COUNT(*) AS Tickets,
    CAST(100.0 * COUNT(*) / (SELECT COUNT(*) FROM dbo.SupportTickets) AS DECIMAL(5,2)) AS SharePct,
    AVG(t.ResolutionHours) AS AvgResolutionHours,
    AVG(t.CSAT * 1.0) AS AvgCSAT
FROM dbo.SupportTickets t
GROUP BY t.IssueCategory
ORDER BY Tickets DESC;
