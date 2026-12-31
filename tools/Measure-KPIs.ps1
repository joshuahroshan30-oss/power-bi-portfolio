<#
.SYNOPSIS
    Recomputes portfolio KPIs directly from the CSV files and writes kpi-summary.json
    into each project's documentation folder.

.DESCRIPTION
    Every KPI shown in README.md, case-study.md and dashboard pages is derived from this
    exact logic. Run with -Check to verify committed kpi-summary.json matches the CSVs
    without modifying files (used by CI and tools/Test-Portfolio.ps1).
#>
param(
    [string]$PortfolioRoot = (Split-Path -Parent $PSScriptRoot),
    [switch]$Check
)

$ErrorActionPreference = 'Stop'
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function R1([double]$v) { return [math]::Round($v, 1) }
function R2([double]$v) { return [math]::Round($v, 2) }

# =============================================================================
# PROJECT 1
# =============================================================================
$p1Dir = Join-Path $PortfolioRoot 'project-1-logistics-performance'
$s = Import-Csv (Join-Path $p1Dir 'data\shipments.csv')
$carr = Import-Csv (Join-Path $p1Dir 'data\carriers.csv')
$routes = Import-Csv (Join-Path $p1Dir 'data\routes.csv')
$cust = Import-Csv (Join-Path $p1Dir 'data\customers.csv')
$dd = Import-Csv (Join-Path $p1Dir 'data\date_dimension.csv')

$en1 = foreach ($r in $s) {
    $c = $carr | Where-Object { $_.CarrierID -eq $r.CarrierID } | Select-Object -First 1
    $rt = $routes | Where-Object { $_.RouteID -eq $r.RouteID } | Select-Object -First 1
    $sd = [datetime]$r.ShipmentDate
    $ddt = [datetime]$r.DeliveryDate
    $ed = [datetime]$r.ExpectedDeliveryDate
    $totCost = [double]$r.FreightCostUSD + [double]$r.FuelSurchargeUSD
    $expCost = [double]$r.WeightKG * [double]$c.ContractRatePerKG_USD * 1.10
    [pscustomobject]@{
        Carrier = $c.CarrierName; Mode = $c.Mode; Route = "$($rt.Origin) - $($rt.Destination)"; Lane = $rt.Lane
        Month = $sd.ToString('MMM yyyy', $inv); MonthSort = $sd.ToString('yyyy-MM')
        Cost = $totCost; ExpCost = $expCost; Days = ($ddt - $sd).TotalDays; OnTime = ($ddt -le $ed); Weight = [double]$r.WeightKG
    }
}
$totCost1 = ($en1 | Measure-Object Cost -Sum).Sum
$totExp1 = ($en1 | Measure-Object ExpCost -Sum).Sum
$otCount1 = @($en1 | Where-Object { $_.OnTime }).Count

$byCarrier1 = @($en1 | Group-Object Carrier | ForEach-Object {
    $g = $_.Group
    $cst = ($g | Measure-Object Cost -Sum).Sum
    $ex = ($g | Measure-Object ExpCost -Sum).Sum
    [pscustomobject]@{
        Carrier = $_.Name; Mode = $g[0].Mode; Shipments = $g.Count
        OnTimePct = R1 (100.0 * @($g | Where-Object { $_.OnTime }).Count / $g.Count)
        LogisticsCostUSD = [math]::Round($cst, 0)
        CostVariancePct = R1 (100.0 * ($cst - $ex) / $ex)
        AvgTransitDays = R2 (($g | Measure-Object Days -Average).Average)
    }
} | Sort-Object OnTimePct -Descending)

$byMonth1 = @($en1 | Group-Object MonthSort | Sort-Object Name | ForEach-Object {
    $g = $_.Group
    [pscustomobject]@{
        Month = $g[0].Month; Shipments = $g.Count
        OnTimePct = R1 (100.0 * @($g | Where-Object { $_.OnTime }).Count / $g.Count)
        LogisticsCostUSD = [math]::Round(($g | Measure-Object Cost -Sum).Sum, 0)
    }
})

$byRoute1 = @($en1 | Group-Object Route | ForEach-Object {
    $g = $_.Group
    $cst = ($g | Measure-Object Cost -Sum).Sum
    $ex = ($g | Measure-Object ExpCost -Sum).Sum
    [pscustomobject]@{
        Route = $_.Name; Lane = $g[0].Lane; Shipments = $g.Count
        OnTimePct = R1 (100.0 * @($g | Where-Object { $_.OnTime }).Count / $g.Count)
        LogisticsCostUSD = [math]::Round($cst, 0)
        CostVariancePct = R1 (100.0 * ($cst - $ex) / $ex)
    }
} | Sort-Object OnTimePct)

$kpi1 = [ordered]@{
    Project = 'Freight Forwarding Operations & Delivery Performance'
    TotalShipments = $s.Count
    OnTimeShipments = $otCount1
    DelayedShipments = $s.Count - $otCount1
    OnTimeDeliveryPct = R1 (100.0 * $otCount1 / $s.Count)
    TotalFreightCostUSD = [math]::Round(($s | Measure-Object FreightCostUSD -Sum).Sum, 0)
    TotalLogisticsCostUSD = [math]::Round($totCost1, 0)
    ExpectedCostUSD = [math]::Round($totExp1, 0)
    CostVarianceUSD = [math]::Round($totCost1 - $totExp1, 0)
    CostVariancePct = R2 (100.0 * ($totCost1 - $totExp1) / $totExp1)
    AvgTransitDays = R2 (($en1 | Measure-Object Days -Average).Average)
    TotalWeightKG = ($en1 | Measure-Object Weight -Sum).Sum
    MinShipmentDate = ($s | Measure-Object ShipmentDate -Minimum).Minimum
    MaxShipmentDate = ($s | Measure-Object ShipmentDate -Maximum).Maximum
    DimensionRows = [ordered]@{ Carriers = $carr.Count; Routes = $routes.Count; Dates = $dd.Count; Customers = $cust.Count }
    ByCarrier = $byCarrier1
    ByMonth = $byMonth1
    ByRoute = $byRoute1
}

# =============================================================================
# PROJECT 2
# =============================================================================
$p2Dir = Join-Path $PortfolioRoot 'project-2-yacht-procurement'
$po = Import-Csv (Join-Path $p2Dir 'data\purchase_orders.csv')
$sup = Import-Csv (Join-Path $p2Dir 'data\suppliers.csv')
$partsInv = Import-Csv (Join-Path $p2Dir 'data\parts_inventory.csv')

$en2 = foreach ($r in $po) {
    $sp = $sup | Where-Object { $_.SupplierID -eq $r.SupplierID } | Select-Object -First 1
    $pt = $partsInv | Where-Object { $_.PartID -eq $r.PartID } | Select-Object -First 1
    $pod = [datetime]$r.PODate; $exp = [datetime]$r.ExpectedDate
    $rec = if ($r.ReceivedDate) { [datetime]$r.ReceivedDate } else { $null }
    [pscustomobject]@{
        Supplier = $sp.SupplierName; Category = $pt.Category; Project = $r.YachtProject; Status = $r.Status
        Spend = ([double]$r.QtyOrdered * [double]$r.UnitCostAED) + [double]$r.FreightAED
        Received = ($null -ne $rec)
        OnTime = ($null -ne $rec -and $rec -le $exp)
        Short = ($null -ne $rec -and [int]$r.QtyReceived -lt [int]$r.QtyOrdered)
        ActLead = if ($rec) { ($rec - $pod).TotalDays } else { $null }
        PlanLead = ($exp - $pod).TotalDays
        Year = $pod.Year
    }
}
$recPO = @($en2 | Where-Object { $_.Received })
$totSpend2 = ($en2 | Measure-Object Spend -Sum).Sum
$invVal2 = ($partsInv | ForEach-Object { [double]$_.StockOnHand * [double]$_.StdUnitCostAED } | Measure-Object -Sum).Sum
$otPO2 = @($recPO | Where-Object { $_.OnTime }).Count

$bySup2 = @($en2 | Group-Object Supplier | ForEach-Object {
    $g = $_.Group
    $rg = @($g | Where-Object { $_.Received })
    [pscustomobject]@{
        Supplier = $_.Name; POs = $g.Count
        SpendAED = [math]::Round(($g | Measure-Object Spend -Sum).Sum, 0)
        OnTimePOPct = if ($rg.Count -gt 0) { R1 (100.0 * @($rg | Where-Object { $_.OnTime }).Count / $rg.Count) } else { 0 }
        AvgLeadTimeDays = if ($rg.Count -gt 0) { R1 (($rg | Measure-Object ActLead -Average).Average) } else { 0 }
    }
} | Sort-Object SpendAED -Descending)

$byCat2 = @($en2 | Group-Object Category | ForEach-Object {
    $sp = ($_.Group | Measure-Object Spend -Sum).Sum
    [pscustomobject]@{
        Category = $_.Name
        SpendAED = [math]::Round($sp, 0)
        SharePct = R1 (100.0 * $sp / $totSpend2)
    }
} | Sort-Object SpendAED -Descending)

$invRisk = @($partsInv | ForEach-Object {
    $soh = [int]$_.StockOnHand; $rop = [int]$_.ReorderPoint
    $risk = if ($soh -eq 0) { 'Stock-Out' } elseif ($soh -le $rop) { 'Below Reorder Point' } else { 'Healthy' }
    [pscustomobject]@{
        PartID = $_.PartID; PartName = $_.PartName; Category = $_.Category
        StockOnHand = $soh; ReorderPoint = $rop; StockOnOrder = [int]$_.StockOnOrder
        InventoryValueAED = $soh * [double]$_.StdUnitCostAED; InventoryRisk = $risk
    }
} | Sort-Object @{ Expression = { if ($_.InventoryRisk -eq 'Stock-Out') { 0 } elseif ($_.InventoryRisk -eq 'Below Reorder Point') { 1 } else { 2 } } }, PartName)

$kpi2 = [ordered]@{
    Project = 'Yacht Export & Import Procurement and Supply Chain Analytics'
    TotalPOs = $po.Count
    ReceivedPOs = $recPO.Count
    OpenPOs = $po.Count - $recPO.Count
    TotalSpendAED = [math]::Round($totSpend2, 0)
    OnTimePOs = $otPO2
    OnTimePOPct = R1 (100.0 * $otPO2 / $recPO.Count)
    ShortReceipts = @($en2 | Where-Object { $_.Short }).Count
    ShortReceiptPct = R1 (100.0 * @($en2 | Where-Object { $_.Short }).Count / $recPO.Count)
    AvgActualLeadTimeDays = R1 (($recPO | Measure-Object ActLead -Average).Average)
    AvgPlannedLeadTimeDays = R1 (($recPO | Measure-Object PlanLead -Average).Average)
    LeadTimeVarianceDays = R2 (($recPO | Measure-Object ActLead -Average).Average - ($recPO | Measure-Object PlanLead -Average).Average)
    InventoryValueAED = [math]::Round($invVal2, 0)
    StockOutParts = @($partsInv | Where-Object { [int]$_.StockOnHand -eq 0 }).Count
    BelowReorderParts = @($partsInv | Where-Object { [int]$_.StockOnHand -le [int]$_.ReorderPoint }).Count
    Suppliers = $sup.Count
    Parts = $partsInv.Count
    Spend2022AED = [math]::Round(($en2 | Where-Object { $_.Year -eq 2022 } | Measure-Object Spend -Sum).Sum, 0)
    Spend2023YTD_AED = [math]::Round(($en2 | Where-Object { $_.Year -eq 2023 } | Measure-Object Spend -Sum).Sum, 0)
    BySupplier = $bySup2
    ByCategory = $byCat2
    InventoryRiskTable = $invRisk
}

# =============================================================================
# PROJECT 3
# =============================================================================
$p3Dir = Join-Path $PortfolioRoot 'project-3-ring-support-analytics'
$t = Import-Csv (Join-Path $p3Dir 'data\support_tickets.csv')
$ag = Import-Csv (Join-Path $p3Dir 'data\agents.csv')

$en3 = foreach ($r in $t) {
    $target = if ($r.Priority -eq 'Critical' -or $r.Priority -eq 'High') { 4 } elseif ($r.Priority -eq 'Medium') { 8 } else { 24 }
    $cd = [datetime]$r.CreatedDate
    [pscustomobject]@{
        Priority = $r.Priority; Category = $r.IssueCategory; Channel = $r.Channel; AgentID = $r.AgentID; Product = $r.Product
        Date = $cd.ToString('yyyy-MM-dd'); DayLabel = $cd.ToString('MMM dd', $inv)
        Hrs = [double]$r.ResolutionHours; SLA = ([double]$r.ResolutionHours -le $target)
        Esc = ($r.Escalated -eq 'Yes'); FCR = ($r.FirstContactResolution -eq 'Yes'); CSAT = [double]$r.CSAT
    }
}
$totT3 = $t.Count
$slaMet3 = @($en3 | Where-Object { $_.SLA }).Count
$csatAvg3 = ($en3 | Measure-Object CSAT -Average).Average

$byPrio3 = @($en3 | Group-Object Priority | ForEach-Object {
    $g = $_.Group
    [pscustomobject]@{
        Priority = $_.Name; Tickets = $g.Count
        SLACompliancePct = R1 (100.0 * @($g | Where-Object { $_.SLA }).Count / $g.Count)
        AvgResolutionHours = R2 (($g | Measure-Object Hrs -Average).Average)
        AvgCSAT = R2 (($g | Measure-Object CSAT -Average).Average)
    }
} | Sort-Object @{ Expression = { switch ($_.Priority) { 'Critical' { 0 } 'High' { 1 } 'Medium' { 2 } default { 3 } } } })

$byCat3 = @($en3 | Group-Object Category | ForEach-Object {
    $g = $_.Group
    [pscustomobject]@{
        Category = $_.Name; Tickets = $g.Count
        SharePct = R1 (100.0 * $g.Count / $totT3)
        SLACompliancePct = R1 (100.0 * @($g | Where-Object { $_.SLA }).Count / $g.Count)
        FCRPct = R1 (100.0 * @($g | Where-Object { $_.FCR }).Count / $g.Count)
        EscalationPct = R1 (100.0 * @($g | Where-Object { $_.Esc }).Count / $g.Count)
        AvgResolutionHours = R2 (($g | Measure-Object Hrs -Average).Average)
        AvgCSAT = R2 (($g | Measure-Object CSAT -Average).Average)
    }
} | Sort-Object Tickets -Descending)

$byChan3 = @($en3 | Group-Object Channel | ForEach-Object {
    $g = $_.Group
    [pscustomobject]@{
        Channel = $_.Name; Tickets = $g.Count
        SharePct = R1 (100.0 * $g.Count / $totT3)
        SLACompliancePct = R1 (100.0 * @($g | Where-Object { $_.SLA }).Count / $g.Count)
    }
} | Sort-Object Tickets -Descending)

$byDay3 = @($en3 | Group-Object Date | Sort-Object Name | ForEach-Object {
    $g = $_.Group
    [pscustomobject]@{
        Date = $_.Name; DayLabel = $g[0].DayLabel; Tickets = $g.Count
        Escalations = @($g | Where-Object { $_.Esc }).Count
    }
})

$kpi3 = [ordered]@{
    Project = 'Amazon Ring Customer Support Operations Analytics'
    TotalTickets = $totT3
    SLAMetTickets = $slaMet3
    SLABreachedTickets = $totT3 - $slaMet3
    SLACompliancePct = R1 (100.0 * $slaMet3 / $totT3)
    AvgResolutionHours = R2 (($en3 | Measure-Object Hrs -Average).Average)
    EscalatedTickets = @($en3 | Where-Object { $_.Esc }).Count
    EscalationRatePct = R1 (100.0 * @($en3 | Where-Object { $_.Esc }).Count / $totT3)
    FirstContactResolutionPct = R1 (100.0 * @($en3 | Where-Object { $_.FCR }).Count / $totT3)
    AvgCSAT = R2 $csatAvg3
    CSATTopBoxPct = R1 (100.0 * @($en3 | Where-Object { $_.CSAT -ge 4 }).Count / $totT3)
    AvgCSATWhenSLAMet = R2 (($en3 | Where-Object { $_.SLA } | Measure-Object CSAT -Average).Average)
    AvgCSATWhenSLAMissed = R2 (($en3 | Where-Object { -not $_.SLA } | Measure-Object CSAT -Average).Average)
    MinTicketDate = ($en3 | Measure-Object Date -Minimum).Minimum
    MaxTicketDate = ($en3 | Measure-Object Date -Maximum).Maximum
    Agents = $ag.Count
    ByPriority = $byPrio3
    ByCategory = $byCat3
    ByChannel = $byChan3
    ByDay = $byDay3
}

$targets = @(
    @{ Kpi = $kpi1; Dir = (Join-Path $p1Dir 'documentation\kpi-summary.json') },
    @{ Kpi = $kpi2; Dir = (Join-Path $p2Dir 'documentation\kpi-summary.json') },
    @{ Kpi = $kpi3; Dir = (Join-Path $p3Dir 'documentation\kpi-summary.json') }
)

function ConvertTo-CanonicalJson($value) {
    if ($null -eq $value) { return 'null' }
    if ($value -is [System.Collections.IDictionary]) {
        $pairs = foreach ($k in $value.Keys) { '"' + $k + '":' + (ConvertTo-CanonicalJson $value[$k]) }
        return '{' + ($pairs -join ',') + '}'
    }
    if ($value -is [System.Management.Automation.PSCustomObject]) {
        $pairs = foreach ($prop in $value.PSObject.Properties) { '"' + $prop.Name + '":' + (ConvertTo-CanonicalJson $prop.Value) }
        return '{' + ($pairs -join ',') + '}'
    }
    if ($value -is [string]) { return (ConvertTo-Json $value -Compress) }
    if ($value -is [bool]) { if ($value) { return 'true' } else { return 'false' } }
    if ($value -is [System.Collections.IEnumerable]) {
        $items = foreach ($item in $value) { ConvertTo-CanonicalJson $item }
        return '[' + ($items -join ',') + ']'
    }
    if ($value -is [ValueType]) { return ([double]$value).ToString('R', [System.Globalization.CultureInfo]::InvariantCulture) }
    return (ConvertTo-Json $value -Compress -Depth 8)
}

$mismatches = @()
foreach ($tItem in $targets) {
    $json = ($tItem.Kpi | ConvertTo-Json -Depth 8)
    if ($Check) {
        if (-not (Test-Path $tItem.Dir)) {
            $mismatches += "Missing $($tItem.Dir)"
        } else {
            $existing = (Get-Content $tItem.Dir -Raw) | ConvertFrom-Json
            $existingCanonical = ConvertTo-CanonicalJson $existing
            $freshCanonical = ConvertTo-CanonicalJson $tItem.Kpi
            if ($existingCanonical -ne $freshCanonical) {
                $mismatches += "KPI summary out of date for $($tItem.Kpi.Project) - run tools/Measure-KPIs.ps1"
            }
        }
    } else {
        [System.IO.File]::WriteAllText($tItem.Dir, $json + "`n", $utf8NoBom)
        Write-Output ("Wrote " + $tItem.Dir)
    }
}
if ($Check -and $mismatches.Count -gt 0) {
    foreach ($m in $mismatches) { Write-Error $m }
    exit 1
}
return @($kpi1, $kpi2, $kpi3)
