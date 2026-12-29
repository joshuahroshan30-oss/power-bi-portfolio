-- Yacht Export & Import Procurement and Supply Chain Analytics
-- SQL Server extraction / validation script
-- Author: R. Joshuah Roshan

/* 1. PO fact extract with supplier and part dimensions */
SELECT
    po.POID,
    CAST(po.PODate AS date)          AS PODate,
    CAST(po.ExpectedDate AS date)    AS ExpectedDate,
    CAST(po.ReceivedDate AS date)    AS ReceivedDate,
    po.SupplierID,
    s.SupplierName,
    s.Country AS SupplierCountry,
    s.Category AS SupplierCategory,
    po.PartID,
    p.PartName,
    p.Category AS PartCategory,
    po.YachtProject,
    po.QtyOrdered,
    po.QtyReceived,
    po.UnitCostAED,
    po.FreightAED,
    (po.QtyOrdered * po.UnitCostAED) + po.FreightAED AS TotalPOValueAED,
    DATEDIFF(day, po.PODate, po.ReceivedDate)        AS ActualLeadTimeDays,
    DATEDIFF(day, po.PODate, po.ExpectedDate)         AS PlannedLeadTimeDays,
    CASE WHEN po.ReceivedDate <= po.ExpectedDate THEN 1 ELSE 0 END AS OnTimeFlag,
    CASE WHEN po.QtyReceived < po.QtyOrdered THEN 1 ELSE 0 END     AS ShortReceiptFlag,
    po.Status
FROM dbo.PurchaseOrders po
LEFT JOIN dbo.Suppliers s ON po.SupplierID = s.SupplierID
LEFT JOIN dbo.Parts p ON po.PartID = p.PartID;

/* 2. Supplier scorecard */
SELECT
    s.SupplierName,
    s.Country,
    COUNT(*) AS POCount,
    SUM((po.QtyOrdered * po.UnitCostAED) + po.FreightAED) AS TotalSpendAED,
    CAST(100.0 * SUM(CASE WHEN po.ReceivedDate <= po.ExpectedDate THEN 1 ELSE 0 END) / NULLIF(COUNT(*),0) AS DECIMAL(5,2)) AS OnTimePct,
    AVG(DATEDIFF(day, po.PODate, po.ReceivedDate) * 1.0) AS AvgActualLeadDays,
    SUM(CASE WHEN po.QtyReceived < po.QtyOrdered THEN 1 ELSE 0 END) AS ShortReceipts
FROM dbo.PurchaseOrders po
JOIN dbo.Suppliers s ON po.SupplierID = s.SupplierID
GROUP BY s.SupplierName, s.Country
ORDER BY TotalSpendAED DESC;

/* 3. Inventory risk (reorder / stock-out) */
SELECT
    p.PartID,
    p.PartName,
    p.Category,
    p.StockOnHand,
    p.StockOnOrder,
    p.ReorderPoint,
    CASE
        WHEN p.StockOnHand = 0 THEN 'Stock-Out'
        WHEN p.StockOnHand <= p.ReorderPoint THEN 'Below Reorder Point'
        ELSE 'Healthy'
    END AS InventoryRisk
FROM dbo.Parts p
ORDER BY CASE WHEN p.StockOnHand = 0 THEN 1 WHEN p.StockOnHand <= p.ReorderPoint THEN 2 ELSE 3 END, p.PartName;

/* 4. Spend by yacht project and month */
SELECT
    po.YachtProject,
    DATEFROMPARTS(YEAR(po.PODate), MONTH(po.PODate), 1) AS MonthStart,
    SUM((po.QtyOrdered * po.UnitCostAED) + po.FreightAED) AS SpendAED
FROM dbo.PurchaseOrders po
GROUP BY po.YachtProject, DATEFROMPARTS(YEAR(po.PODate), MONTH(po.PODate), 1)
ORDER BY MonthStart, SpendAED DESC;
