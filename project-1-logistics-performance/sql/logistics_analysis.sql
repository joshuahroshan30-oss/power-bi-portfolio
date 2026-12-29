-- Freight Forwarding Operations & Delivery Performance Analytics
-- SQL Server extraction / validation script (source: ERP export tables)
-- Author: R. Joshuah Roshan

/* 1. Base shipment fact extract with dimensions */
SELECT
    s.ShipmentID,
    CAST(s.ShipmentDate AS date)              AS ShipmentDate,
    CAST(s.DeliveryDate AS date)              AS DeliveryDate,
    CAST(s.ExpectedDeliveryDate AS date)      AS ExpectedDeliveryDate,
    s.CustomerID,
    c.CustomerName,
    c.Industry,
    s.CarrierID,
    cr.CarrierName,
    cr.Mode,
    s.RouteID,
    r.Origin,
    r.Destination,
    r.Lane,
    s.ServiceType,
    s.WeightKG,
    s.Pieces,
    s.FreightCostUSD,
    s.FuelSurchargeUSD,
    (s.FreightCostUSD + s.FuelSurchargeUSD)   AS TotalCostUSD,
    DATEDIFF(day, s.ShipmentDate, s.DeliveryDate) AS TransitDays,
    CASE WHEN s.DeliveryDate <= s.ExpectedDeliveryDate THEN 1 ELSE 0 END AS OnTimeFlag,
    CASE WHEN s.DeliveryDate > s.ExpectedDeliveryDate
         THEN DATEDIFF(day, s.ExpectedDeliveryDate, s.DeliveryDate) ELSE 0 END AS DelayDays
FROM dbo.Shipments s
LEFT JOIN dbo.Customers c ON s.CustomerID = c.CustomerID
LEFT JOIN dbo.Carriers  cr ON s.CarrierID = cr.CarrierID
LEFT JOIN dbo.Routes    r ON s.RouteID = r.RouteID
WHERE s.Status = 'Delivered';

/* 2. Monthly KPI summary for MIS / management review */
SELECT
    DATEFROMPARTS(YEAR(s.ShipmentDate), MONTH(s.ShipmentDate), 1) AS MonthStart,
    COUNT(*)                                        AS TotalShipments,
    SUM(CASE WHEN s.DeliveryDate <= s.ExpectedDeliveryDate THEN 1 ELSE 0 END) AS OnTimeShipments,
    CAST(100.0 * SUM(CASE WHEN s.DeliveryDate <= s.ExpectedDeliveryDate THEN 1 ELSE 0 END) / NULLIF(COUNT(*),0) AS DECIMAL(5,2)) AS OnTimePct,
    SUM(s.FreightCostUSD + s.FuelSurchargeUSD)     AS TotalCostUSD,
    AVG(DATEDIFF(day, s.ShipmentDate, s.DeliveryDate) * 1.0) AS AvgTransitDays,
    SUM(CASE WHEN s.DeliveryDate > s.ExpectedDeliveryDate THEN 1 ELSE 0 END) AS DelayedShipments
FROM dbo.Shipments s
WHERE s.Status = 'Delivered'
GROUP BY DATEFROMPARTS(YEAR(s.ShipmentDate), MONTH(s.ShipmentDate), 1)
ORDER BY MonthStart;

/* 3. Carrier performance ranking */
WITH CarrierPerf AS (
    SELECT
        cr.CarrierName,
        cr.Mode,
        COUNT(*) AS Shipments,
        CAST(100.0 * SUM(CASE WHEN s.DeliveryDate <= s.ExpectedDeliveryDate THEN 1 ELSE 0 END) / NULLIF(COUNT(*),0) AS DECIMAL(5,2)) AS OnTimePct,
        SUM(s.FreightCostUSD + s.FuelSurchargeUSD) AS TotalCostUSD,
        AVG(DATEDIFF(day, s.ShipmentDate, s.DeliveryDate) * 1.0) AS AvgTransitDays
    FROM dbo.Shipments s
    JOIN dbo.Carriers cr ON s.CarrierID = cr.CarrierID
    GROUP BY cr.CarrierName, cr.Mode
)
SELECT *, RANK() OVER (ORDER BY OnTimePct DESC, AvgTransitDays ASC) AS PerformanceRank
FROM CarrierPerf;

/* 4. Data quality validation checks (pre-load) */
-- Missing keys / nulls
SELECT 'Missing ShipmentID' AS CheckName, COUNT(*) AS IssueCount FROM dbo.Shipments WHERE ShipmentID IS NULL
UNION ALL
SELECT 'Missing Dates', COUNT(*) FROM dbo.Shipments WHERE ShipmentDate IS NULL OR DeliveryDate IS NULL
UNION ALL
SELECT 'Negative/Zero Cost', COUNT(*) FROM dbo.Shipments WHERE FreightCostUSD <= 0
UNION ALL
SELECT 'Delivery Before Shipment', COUNT(*) FROM dbo.Shipments WHERE DeliveryDate < ShipmentDate
UNION ALL
SELECT 'Unknown Carrier', COUNT(*) FROM dbo.Shipments s LEFT JOIN dbo.Carriers c ON s.CarrierID = c.CarrierID WHERE c.CarrierID IS NULL;
