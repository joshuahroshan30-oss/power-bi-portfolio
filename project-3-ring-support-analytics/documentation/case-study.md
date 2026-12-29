# Project 3 — Amazon Ring Customer Support Operations Analytics

**Company context:** Sutherland Global Services — Amazon Ring process (Customer Support)  
**Domain:** Smart Home Security / Consumer Electronics (Video Doorbells, Security Cameras & Alarm Systems)  
**Client:** Amazon Ring  
**Environment:** CRM / Support Ticketing Systems, MS Office, Power BI (analytics extension)

> This project is a **support operations analytics** case study — matching my Customer Support role on Amazon Ring (device setup, app connectivity, troubleshooting, ticket logging, SLA/TAT tracking, and escalations), **not** a sales/revenue dashboard.

## Business problem
Support supervisors need a daily view of inbound ticket volume, SLA/TAT compliance, resolution time, escalations, and recurring device/service issues so recurring problems can be shared with supervisors for service improvement.

## Solution
- **CRM ticket ETL** (`power-query/SupportTickets_Clean.pq`): type enforcement, hour/date extraction, priority-based SLA targets (Critical/High = 4h, Medium = 8h, Low = 24h), SLA/CSAT/Escalation/FCR flags.
- **SQL** (`sql/support_analysis.sql`): resolved ticket extract with SLA calculation, daily KPI huddle report, issue-category Pareto.
- **Data model:** `FactTickets` (grain: 1 row per ticket) + `DimAgent`, `DimDate`.
- **DAX** (`dax/measures.dax`): Total Tickets, SLA Compliance %, Avg Resolution Hours, Escalation Rate %, FCR %, Avg CSAT / CSAT Top Box %.
- **Dashboard:** daily ticket trend, SLA compliance by priority, top issue categories (setup, connectivity/Wi-Fi, subscription/billing), escalation & CSAT metrics.

## Key DAX
```DAX
SLA Compliance % = DIVIDE ( [SLA Met Tickets], [Total Tickets], 0 )
Escalation Rate % = DIVIDE ( [Escalated Tickets], [Total Tickets], 0 )
First Contact Resolution % = DIVIDE ( [FCR Tickets], [Total Tickets], 0 )
```

## Dashboard preview
![Dashboard preview](./documentation/dashboard-preview.png)

## Business impact (portfolio scenario)
- Surfaces recurring issues (Wi-Fi connectivity, setup, billing/subscription) for supervisor feedback loops.
- Highlights priority SLAs at risk of breach and agent/tier workload distribution.
- Tracks CSAT alongside operational speed so faster resolution doesn't come at the cost of quality.

## Files
- `data/` — simulated CRM ticket exports (CSV)
- `sql/`, `power-query/`, `dax/` — implementation scripts
- `documentation/dashboard-preview.png` — dashboard snapshot
