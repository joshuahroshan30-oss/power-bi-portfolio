<#
.SYNOPSIS
    Generates the simulated CSV datasets for all three Power BI portfolio projects.

.DESCRIPTION
    Uses fixed random seeds so every run produces identical CSVs.
    Business rules and cross-metric correlations are enforced by construction:
      Project 1 (Freight Forwarding - context: Jul 2025 - Apr 2026 role):
        - ServiceType = Carrier.Mode; Sea only on Export lanes, Road/Air on Domestic, Air/Sea on Export.
        - ExpectedDeliveryDate = ShipmentDate + Route.StandardTransitDays.
        - FuelSurchargeUSD = 10% of FreightCostUSD.
        - Expected benchmark cost = WeightKG * ContractRatePerKG_USD * 1.10.
        - Delayed shipments incur higher expedite/spot rate factors (cost & service correlation).
        - Balanced carrier volumes (30-34 shipments each) and realistic carrier OTD spread.
      Project 2 (Yacht Procurement - context: Jan 2020 - Jul 2023 role):
        - Supplier.Category = Part.Category on every PO.
        - ExpectedDate = PODate + Supplier.LeadTimeDaysStd.
        - Open POs (July 2023, snapshot 2023-07-31) have no ReceivedDate and ExpectedDate in Aug 2023.
        - Each of 12 parts ordered 3 times (36 POs); lead-time reliability varies by supplier country/category.
      Project 3 (Amazon Ring Support - context: Aug 2026 - Present role):
        - Ticket window Oct 5 - Nov 4, 2026 (inside Aug 2026 - Present).
        - ResolutionHours = (ResolvedDate - CreatedDate) in hours.
        - SLA targets: Critical/High 4h, Medium 8h, Low 24h; SLAMetFlag = ResolutionHours <= target.
        - Escalated = Yes => FirstContactResolution = No.
        - SLA misses correlate with lower CSAT; escalations correlate with longer resolution.
        - Agent assignment matches Team (Voice / Chat / Escalations) and Shift (Day / Night).

.NOTES
    ALL DATA IS SIMULATED FOR PORTFOLIO DEMONSTRATION. No confidential employer data is used.
#>
param(
    [string]$PortfolioRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$inv = [System.Globalization.CultureInfo]::InvariantCulture

function Save-Csv {
    param([array]$Rows, [string]$Path)
    $csv = $Rows | ConvertTo-Csv -NoTypeInformation
    [System.IO.File]::WriteAllLines($Path, $csv, $utf8NoBom)
    Write-Output ("Wrote {0} ({1} rows)" -f (Split-Path -Leaf $Path), $Rows.Count)
}

function New-DateDimension {
    param([datetime]$Start, [datetime]$End, [string]$Path)
    $rows = New-Object System.Collections.Generic.List[object]
    $d = $Start
    while ($d -le $End) {
        $q = [int][math]::Floor(($d.Month - 1) / 3) + 1
        $week = $inv.Calendar.GetWeekOfYear($d, [System.Globalization.CalendarWeekRule]::FirstFourDayWeek, [DayOfWeek]::Monday)
        $rows.Add([pscustomobject]@{
            Date          = $d.ToString('yyyy-MM-dd')
            Year          = $d.Year
            Quarter       = "Q$q"
            MonthName     = $d.ToString('MMM', $inv)
            MonthNumber   = $d.Month
            MonthYear     = $d.ToString('MMM yyyy', $inv)
            MonthYearSort = ($d.Year * 100) + $d.Month
            WeekOfYear    = $week
        })
        $d = $d.AddDays(1)
    }
    Save-Csv -Rows $rows.ToArray() -Path $Path
}

# =============================================================================
# PROJECT 1 - FREIGHT FORWARDING
# =============================================================================
$p1Data = Join-Path (Join-Path $PortfolioRoot 'project-1-logistics-performance') 'data'
$rng1 = New-Object System.Random(202507)
$carriers1 = Import-Csv (Join-Path $p1Data 'carriers.csv')
$carrierById = @{}
foreach ($c in $carriers1) { $carrierById[$c.CarrierID] = $c }
$routes1 = Import-Csv (Join-Path $p1Data 'routes.csv')
$routeById = @{}
foreach ($r in $routes1) { $routeById[$r.RouteID] = $r }

# Exact carrier counts per route -> CR1: 34, CR2: 31, CR3: 25, CR4: 30 (total 120)
$routeCarrierCounts = @{
    'R01' = @{ CR1 = 9; CR4 = 7; CR2 = 4 }
    'R02' = @{ CR1 = 9; CR4 = 7; CR2 = 4 }
    'R03' = @{ CR1 = 8; CR4 = 8; CR2 = 4 }
    'R06' = @{ CR1 = 8; CR4 = 8; CR2 = 4 }
    'R04' = @{ CR3 = 13; CR2 = 7 }
    'R05' = @{ CR3 = 12; CR2 = 8 }
}
$pairs = New-Object System.Collections.Generic.List[object]
foreach ($rt in @('R01', 'R02', 'R03', 'R04', 'R05', 'R06')) {
    foreach ($cid in $routeCarrierCounts[$rt].Keys) {
        for ($k = 0; $k -lt $routeCarrierCounts[$rt][$cid]; $k++) {
            $pairs.Add([pscustomobject]@{ RouteID = $rt; CarrierID = $cid })
        }
    }
}
for ($i = $pairs.Count - 1; $i -gt 0; $i--) {
    $j = $rng1.Next(0, $i + 1)
    $tmp = $pairs[$i]; $pairs[$i] = $pairs[$j]; $pairs[$j] = $tmp
}

# Stratified exact on-time counts per carrier -> SkyLink 28/31 (90.3%), SwiftHaul 30/34 (88.2%),
# Oceanic 20/25 (80.0%), TransGlobe 22/30 (73.3%); total 100/120 = 83.3% OTD.
$carrierOtQuotas = @{ 'CR1' = 30; 'CR2' = 28; 'CR3' = 20; 'CR4' = 22 }
$flagCursor = @{ }

$shipmentsOut = New-Object System.Collections.Generic.List[object]
$minShip = [datetime]'2025-07-02'
$maxShip = [datetime]'2026-03-20'
$spanDays = ($maxShip - $minShip).Days

for ($i = 0; $i -lt 120; $i++) {
    $routeId = $pairs[$i].RouteID
    $carrierId = $pairs[$i].CarrierID
    $route = $routeById[$routeId]
    $carrier = $carrierById[$carrierId]
    $stdDays = [int]$route.StandardTransitDays
    $serviceType = $carrier.Mode

    $baseOffset = [int][math]::Round($i * $spanDays / 119.0)
    $offset = [math]::Max(0, [math]::Min($spanDays, $baseOffset + $rng1.Next(-3, 4)))
    $shipDate = $minShip.AddDays($offset)

    if ($serviceType -eq 'Air') { $weight = 20 * $rng1.Next(9, 43) }
    elseif ($serviceType -eq 'Sea') { $weight = 50 * $rng1.Next(24, 91) }
    else { $weight = 10 * $rng1.Next(45, 221) }
    $pieces = [math]::Max(1, [int][math]::Ceiling($weight / 55.0))

    $shipmentsOut.Add([pscustomobject]@{
        ShipmentID           = ('SH{0:D4}' -f ($i + 1))
        ShipmentDate         = $shipDate.ToString('yyyy-MM-dd')
        DeliveryDate         = ''
        CustomerID           = ('C{0:D2}' -f (($i % 8) + 1))
        CarrierID            = $carrierId
        RouteID              = $routeId
        ServiceType          = $serviceType
        WeightKG             = $weight
        Pieces               = $pieces
        FreightCostUSD       = 0
        FuelSurchargeUSD     = 0
        ExpectedDeliveryDate = $shipDate.AddDays($stdDays).ToString('yyyy-MM-dd')
        Status               = 'Delivered'
        StdDays              = $stdDays
        Rate                 = [double]$carrier.ContractRatePerKG_USD
    })
}
$shipmentsOut = @($shipmentsOut | Sort-Object ShipmentDate)

# Assign exact carrier on-time quotas evenly spread across each carrier's chronological timeline
foreach ($cid in @('CR1', 'CR2', 'CR3', 'CR4')) {
    $idxList = @()
    for ($k = 0; $k -lt $shipmentsOut.Count; $k++) { if ($shipmentsOut[$k].CarrierID -eq $cid) { $idxList += $k } }
    $onMap = @{}
    $quota = $carrierOtQuotas[$cid]
    for ($j = 0; $j -lt $quota; $j++) {
        $pos = [int][math]::Floor($j * $idxList.Count / $quota)
        $onMap[$idxList[$pos]] = $true
    }
    foreach ($idxPos in $idxList) {
        $sRow = $shipmentsOut[$idxPos]
        $sdObj = [datetime]$sRow.ShipmentDate
        $stdD = [int]$sRow.StdDays
        if ($onMap.ContainsKey($idxPos)) {
            $actualD = [math]::Max(1, $stdD - $rng1.Next(0, 2))
            $factor = 0.96 + ($rng1.NextDouble() * 0.08)
        } else {
            $extra = 1 + $rng1.Next(0, 3)
            if (($cid -eq 'CR3' -or $cid -eq 'CR4') -and $rng1.NextDouble() -lt 0.35) { $extra += 1 }
            $actualD = $stdD + $extra
            $factor = 1.06 + ($rng1.NextDouble() * 0.14)
        }
        $sRow.DeliveryDate = $sdObj.AddDays($actualD).ToString('yyyy-MM-dd')
        $sRow.FreightCostUSD = [int][math]::Round($sRow.WeightKG * $sRow.Rate * $factor, 0)
        $sRow.FuelSurchargeUSD = [int][math]::Round($sRow.FreightCostUSD * 0.10, 0)
        $sRow.PSObject.Properties.Remove('StdDays')
        $sRow.PSObject.Properties.Remove('Rate')
    }
}
for ($i = 0; $i -lt $shipmentsOut.Count; $i++) { $shipmentsOut[$i].ShipmentID = ('SH{0:D4}' -f ($i + 1)) }Save-Csv -Rows $shipmentsOut -Path (Join-Path $p1Data 'shipments.csv')
New-DateDimension -Start ([datetime]'2025-07-01') -End ([datetime]'2026-03-31') -Path (Join-Path $p1Data 'date_dimension.csv')

# =============================================================================
# PROJECT 2 - YACHT PROCUREMENT (each of 12 parts ordered exactly 3 times)
# =============================================================================
$p2Data = Join-Path (Join-Path $PortfolioRoot 'project-2-yacht-procurement') 'data'
$rng2 = New-Object System.Random(202203)
$suppliers2 = Import-Csv (Join-Path $p2Data 'suppliers.csv')
$inv2 = Import-Csv (Join-Path $p2Data 'parts_inventory.csv')
$supByCat = @{}
foreach ($s in $suppliers2) { $supByCat[$s.Category] = $s }

# Explicit supplier plan: 34 closed POs + 2 open POs (late Jul 2023) = 36 POs.
# On-time PO quota per supplier: 6/7 + 3/6 + 5/6 + 4/6 + 3/3 + 4/6 = 25/34 (73.5%).
$supplierPoPlan = @(
    @{ Sup = 'SUP01'; Closed = 7; OnTime = 6; OnDelta = @(-2, -1, 0); LateDelta = @(2, 3, 4, 5) }
    @{ Sup = 'SUP02'; Closed = 6; OnTime = 3; OnDelta = @(-2, -1, 0); LateDelta = @(4, 5, 7, 9) }
    @{ Sup = 'SUP03'; Closed = 6; OnTime = 5; OnDelta = @(-2, -1, 0); LateDelta = @(1, 2, 3) }
    @{ Sup = 'SUP04'; Closed = 6; OnTime = 4; OnDelta = @(-3, -1, 0); LateDelta = @(3, 4, 6, 8) }
    @{ Sup = 'SUP05'; Closed = 3; OnTime = 3; OnDelta = @(-3, -2, -1, 0); LateDelta = @(1, 2) }
    @{ Sup = 'SUP06'; Closed = 6; OnTime = 4; OnDelta = @(-2, -1, 0); LateDelta = @(4, 6, 8, 10) }
)
$closedTickets = New-Object System.Collections.Generic.List[object]
foreach ($sp in $supplierPoPlan) {
    $sup = $suppliers2 | Where-Object { $_.SupplierID -eq $sp.Sup } | Select-Object -First 1
    $partsForSup = @($inv2 | Where-Object { $_.Category -eq $sup.Category })
    $flags = @()
    for ($k = 0; $k -lt $sp.Closed; $k++) { $flags += ($k -lt $sp.OnTime) }
    for ($i = $flags.Count - 1; $i -gt 0; $i--) {
        $j = $rng2.Next(0, $i + 1)
        $tmp = $flags[$i]; $flags[$i] = $flags[$j]; $flags[$j] = $tmp
    }
    for ($k = 0; $k -lt $sp.Closed; $k++) {
        $closedTickets.Add([pscustomobject]@{
            SupplierID = $sp.Sup
            PartID     = $partsForSup[$k % $partsForSup.Count].PartID
            IsOnTime   = $flags[$k]
            OnDelta    = $sp.OnDelta
            LateDelta  = $sp.LateDelta
        })
    }
}
for ($i = $closedTickets.Count - 1; $i -gt 0; $i--) {
    $j = $rng2.Next(0, $i + 1)
    $tmp = $closedTickets[$i]; $closedTickets[$i] = $closedTickets[$j]; $closedTickets[$j] = $tmp
}

$yachts = @('MY Ocean Pearl', 'MY Desert Star', 'MY Azure Wave', 'MY Royal Dune', 'MY Blue Horizon')
$poPlan = New-Object System.Collections.Generic.List[object]

for ($i = 0; $i -lt 34; $i++) {
    $poNum = 1001 + $i
    $ct = $closedTickets[$i]
    $part = $inv2 | Where-Object { $_.PartID -eq $ct.PartID } | Select-Object -First 1
    $sup = $suppliers2 | Where-Object { $_.SupplierID -eq $ct.SupplierID } | Select-Object -First 1
    $monthIdx = [int][math]::Floor($i / 2)
    $monthStart = ([datetime]'2022-01-01').AddMonths($monthIdx)
    $dayBase = if ($i % 2 -eq 0) { 4 } else { 18 }
    $pod = $monthStart.AddDays($dayBase - 1 + $rng2.Next(0, 5))

    $stdCost = [int]$part.StdUnitCostAED
    $qty = if ($stdCost -ge 90000) { $rng2.Next(1, 4) } elseif ($stdCost -ge 20000) { $rng2.Next(2, 9) } else { $rng2.Next(8, 26) }
    $leadStd = [int]$sup.LeadTimeDaysStd
    $isOn = [bool]$ct.IsOnTime
    $delta = if ($isOn) { $ct.OnDelta[$rng2.Next(0, $ct.OnDelta.Count)] } else { $ct.LateDelta[$rng2.Next(0, $ct.LateDelta.Count)] }
    $recDate = $pod.AddDays($leadStd + $delta)

    $status = 'Received'
    $qtyRec = $qty
    if ($poNum -in @(1007, 1019, 1031) -and $qty -ge 4) {
        $status = 'Partially Received'
        $qtyRec = [math]::Max(1, [int][math]::Floor($qty * 0.75))
    }
    $freight = if ($sup.Country -eq 'UAE') { 10 * [math]::Round((250 + 20 * $qty) / 10.0, 0) } else { 10 * [math]::Round((900 + 75 * $qty) / 10.0, 0) }
    $poPlan.Add([pscustomobject]@{
        POID         = "PO$poNum"
        PODate       = $pod.ToString('yyyy-MM-dd')
        ExpectedDate = $pod.AddDays($leadStd).ToString('yyyy-MM-dd')
        ReceivedDate = $recDate.ToString('yyyy-MM-dd')
        SupplierID   = $sup.SupplierID
        PartID       = $part.PartID
        YachtProject = $yachts[($i * 2) % $yachts.Count]
        QtyOrdered   = $qty
        QtyReceived  = $qtyRec
        UnitCostAED  = $stdCost
        FreightAED   = [int]$freight
        Status       = $status
        Currency     = 'AED'
    })
}
foreach ($openSpec in @(
    @{ Date = [datetime]'2023-07-22'; PartID = 'PRT04'; Qty = 2 },
    @{ Date = [datetime]'2023-07-26'; PartID = 'PRT11'; Qty = 3 }
)) {
    $part = $inv2 | Where-Object { $_.PartID -eq $openSpec.PartID } | Select-Object -First 1
    $sup = $supByCat[$part.Category]
    $leadStd = [int]$sup.LeadTimeDaysStd
    $freight = 10 * [math]::Round((900 + 75 * $openSpec.Qty) / 10.0, 0)
    $poNum = 1001 + $poPlan.Count
    $poPlan.Add([pscustomobject]@{
        POID         = "PO$poNum"
        PODate       = $openSpec.Date.ToString('yyyy-MM-dd')
        ExpectedDate = $openSpec.Date.AddDays($leadStd).ToString('yyyy-MM-dd')
        ReceivedDate = ''
        SupplierID   = $sup.SupplierID
        PartID       = $part.PartID
        YachtProject = $yachts[($poPlan.Count * 2) % $yachts.Count]
        QtyOrdered   = $openSpec.Qty
        QtyReceived  = 0
        UnitCostAED  = [int]$part.StdUnitCostAED
        FreightAED   = [int]$freight
        Status       = 'Open'
        Currency     = 'AED'
    })
}
Save-Csv -Rows $poPlan.ToArray() -Path (Join-Path $p2Data 'purchase_orders.csv')
New-DateDimension -Start ([datetime]'2022-01-01') -End ([datetime]'2023-08-31') -Path (Join-Path $p2Data 'date_dimension.csv')

# =============================================================================
# PROJECT 3 - AMAZON RING SUPPORT (correlated SLA, FCR, escalation & CSAT)
# =============================================================================
$p3Data = Join-Path (Join-Path $PortfolioRoot 'project-3-ring-support-analytics') 'data'
$rng3 = New-Object System.Random(202610)

$agents3 = @(
    [pscustomobject]@{ AgentID = 'A01'; AgentName = 'Deepak R'; Team = 'Tier 1 Voice';       Shift = 'Day';   Location = 'Chennai' }
    [pscustomobject]@{ AgentID = 'A02'; AgentName = 'Meena K';  Team = 'Tier 1 Voice';       Shift = 'Day';   Location = 'Chennai' }
    [pscustomobject]@{ AgentID = 'A03'; AgentName = 'Farah S';  Team = 'Tier 1 Chat';        Shift = 'Day';   Location = 'Chennai' }
    [pscustomobject]@{ AgentID = 'A04'; AgentName = 'Vivek T';  Team = 'Tier 1 Voice';       Shift = 'Night'; Location = 'Chennai' }
    [pscustomobject]@{ AgentID = 'A05'; AgentName = 'Nisha P';  Team = 'Tier 2 Escalations'; Shift = 'Day';   Location = 'Chennai' }
)
Save-Csv -Rows $agents3 -Path (Join-Path $p3Data 'agents.csv')

# Category mix (60 tickets) with realistic Pareto and difficulty profiles
$catSpec = @(
    @{ Name = 'Connectivity/Wi-Fi';     N = 11; FCRProb = 0.64; EscProb = 0.18; Prod = @('Ring Video Doorbell', 'Ring Battery Doorbell Plus', 'Ring Stick Up Cam') }
    @{ Name = 'Setup & Installation';   N = 10; FCRProb = 0.88; EscProb = 0.10; Prod = @('Ring Video Doorbell', 'Ring Indoor Cam', 'Ring Floodlight Cam') }
    @{ Name = 'Device Offline';         N = 8;  FCRProb = 0.35; EscProb = 0.45; Prod = @('Ring Indoor Cam', 'Ring Stick Up Cam', 'Ring Floodlight Cam') }
    @{ Name = 'Subscription/Billing';   N = 7;  FCRProb = 0.45; EscProb = 0.35; Prod = @('Ring Protect Plan') }
    @{ Name = 'Motion Alerts';          N = 6;  FCRProb = 0.85; EscProb = 0.08; Prod = @('Ring Video Doorbell', 'Ring Floodlight Cam') }
    @{ Name = 'Video Quality';          N = 5;  FCRProb = 0.45; EscProb = 0.30; Prod = @('Ring Video Doorbell', 'Ring Indoor Cam') }
    @{ Name = 'Account/Login';          N = 4;  FCRProb = 0.78; EscProb = 0.12; Prod = @('Ring Video Doorbell', 'Ring Protect Plan') }
    @{ Name = 'App Setup';              N = 4;  FCRProb = 0.88; EscProb = 0.05; Prod = @('Ring Video Doorbell', 'Ring Indoor Cam') }
    @{ Name = 'Battery/Power';          N = 3;  FCRProb = 0.60; EscProb = 0.20; Prod = @('Ring Battery Doorbell Plus', 'Ring Stick Up Cam') }
    @{ Name = 'Sensor/Accessory Issue'; N = 2;  FCRProb = 0.30; EscProb = 0.50; Prod = @('Ring Alarm Kit') }
)
$catQueue = New-Object System.Collections.Generic.List[object]
foreach ($c in $catSpec) {
    for ($k = 0; $k -lt $c.N; $k++) { $catQueue.Add($c) }
}
for ($i = $catQueue.Count - 1; $i -gt 0; $i--) {
    $j = $rng3.Next(0, $i + 1)
    $tmp = $catQueue[$i]; $catQueue[$i] = $catQueue[$j]; $catQueue[$j] = $tmp
}

# Priority mix: 2 Critical, 20 High, 25 Medium, 13 Low = 60
$prioQueue = @('Critical', 'Critical') + (1..20 | ForEach-Object { 'High' }) + (1..25 | ForEach-Object { 'Medium' }) + (1..13 | ForEach-Object { 'Low' })
for ($i = $prioQueue.Count - 1; $i -gt 0; $i--) {
    $j = $rng3.Next(0, $i + 1)
    $tmp = $prioQueue[$i]; $prioQueue[$i] = $prioQueue[$j]; $prioQueue[$j] = $tmp
}

# Pre-draw escalation & FCR per ticket index from category difficulty
$escByIdx = @()
$fcrByIdx = @()
for ($i = 0; $i -lt 60; $i++) {
    $cs = $catQueue[$i]
    $isEsc = ($rng3.NextDouble() -lt $cs.EscProb)
    $isFcr = $false
    if (-not $isEsc) { $isFcr = ($rng3.NextDouble() -lt $cs.FCRProb) }
    $escByIdx += $isEsc
    $fcrByIdx += $isFcr
}

# Exact SLA quotas per priority, biased toward non-escalated tickets meeting SLA
$slaMetQuotas = @{ 'Critical' = 1; 'High' = 15; 'Medium' = 23; 'Low' = 12 }
$slaFlagsByIdx = New-Object bool[] 60
foreach ($p in @('Critical', 'High', 'Medium', 'Low')) {
    $indices = New-Object System.Collections.Generic.List[int]
    for ($i = 0; $i -lt 60; $i++) { if ($prioQueue[$i] -eq $p) { $indices.Add($i) } }
    # Sort ascending by score so escalated tickets get lower scores -> assigned SLA miss first
    $scored = $indices | ForEach-Object {
        $score = ($(if ($escByIdx[$_]) { 0 } else { 10 })) + $rng3.NextDouble()
        [pscustomobject]@{ Index = $_; Score = $score }
    } | Sort-Object Score
    $missBudget = $indices.Count - $slaMetQuotas[$p]
    for ($k = 0; $k -lt $scored.Count; $k++) {
        $slaFlagsByIdx[$scored[$k].Index] = ($k -ge $missBudget)
    }
}

$startWin = [datetime]'2026-10-05 08:00'
$spanMinutes = ([datetime]'2026-11-04 19:00' - $startWin).TotalMinutes
$ticketsOut = New-Object System.Collections.Generic.List[object]

for ($i = 0; $i -lt 60; $i++) {
    $cs = $catQueue[$i]
    $prio = $prioQueue[$i]
    $target = if ($prio -eq 'Critical' -or $prio -eq 'High') { 4 } elseif ($prio -eq 'Medium') { 8 } else { 24 }

    $offsetMin = [int][math]::Round($i * $spanMinutes / 59.0 + $rng3.Next(-120, 120))
    $cd = $startWin.AddMinutes($offsetMin)
    # Keep working hours plausible (08:00 - 20:30 IST)
    $h = $cd.Hour
    if ($h -lt 8) { $cd = $cd.Date.AddHours(8).AddMinutes($cd.Minute) }
    elseif ($h -ge 21) { $cd = $cd.Date.AddHours(18).AddMinutes($cd.Minute) }

    $escalated = [bool]$escByIdx[$i]
    $fcr = [bool]$fcrByIdx[$i]

    # SLA met assignment (exact quotas: Critical 1/2, High 15/20, Medium 23/25, Low 12/13 -> 51/60 = 85.0%)
    $slaMet = [bool]$slaFlagsByIdx[$i]
    $hrs = 0.0
    if ($slaMet) {
        $hrs = [math]::Round(0.6 + $rng3.NextDouble() * ($target * 0.78), 2)
    } else {
        $hrs = [math]::Round($target * 1.12 + $rng3.NextDouble() * ($target * 2.4), 2)
    }
    if ($escalated -and $slaMet) { $hrs = [math]::Round([math]::Max($hrs, $target * 0.55), 2) }
    $rd = $cd.AddMinutes([int][math]::Round($hrs * 60, 0))
    $hrs = [math]::Round(($rd - $cd).TotalHours, 2)
    $slaMetActual = ($hrs -le $target)

    # CSAT correlated with SLA outcome and escalation
    $csatDraw = $rng3.NextDouble()
    $csat = 4
    if ($slaMetActual -and -not $escalated) {
        $csat = if ($csatDraw -lt 0.58) { 5 } elseif ($csatDraw -lt 0.92) { 4 } else { 3 }
    } elseif ($slaMetActual -and $escalated) {
        $csat = if ($csatDraw -lt 0.22) { 5 } elseif ($csatDraw -lt 0.68) { 4 } elseif ($csatDraw -lt 0.92) { 3 } else { 2 }
    } else {
        $csat = if ($csatDraw -lt 0.08) { 5 } elseif ($csatDraw -lt 0.32) { 4 } elseif ($csatDraw -lt 0.72) { 3 } elseif ($csatDraw -lt 0.93) { 2 } else { 1 }
    }

    $channelRoll = $rng3.NextDouble()
    $channel = if ($channelRoll -lt 0.58) { 'Phone' } elseif ($channelRoll -lt 0.88) { 'Chat' } else { 'Email' }

    $hour = $cd.Hour
    $isNight = ($hour -lt 6 -or $hour -ge 22)
    if ($escalated -and ($i % 2 -eq 0)) {
        $agentId = 'A05'
    } elseif ($channel -eq 'Chat') {
        $agentId = 'A03'
    } elseif ($isNight) {
        $agentId = 'A04'
    } else {
        $voicePool = @('A01', 'A02', 'A04')
        $agentId = $voicePool[$i % 3]
    }

    $prodList = $cs.Prod
    $ticketsOut.Add([pscustomobject]@{
        TicketID               = ('TCK{0:D4}' -f ($i + 1))
        CreatedDate            = $cd.ToString('yyyy-MM-dd HH:mm')
        ResolvedDate           = $rd.ToString('yyyy-MM-dd HH:mm')
        AgentID                = $agentId
        Channel                = $channel
        Product                = $prodList[$rng3.Next(0, $prodList.Count)]
        IssueCategory          = $cs.Name
        Priority               = $prio
        Status                 = 'Resolved'
        ResolutionHours        = $hrs.ToString('0.00', $inv)
        CSAT                   = $csat
        Escalated              = $(if ($escalated) { 'Yes' } else { 'No' })
        FirstContactResolution = $(if ($fcr) { 'Yes' } else { 'No' })
    })
}
Save-Csv -Rows $ticketsOut.ToArray() -Path (Join-Path $p3Data 'support_tickets.csv')
New-DateDimension -Start ([datetime]'2026-10-01') -End ([datetime]'2026-11-30') -Path (Join-Path $p3Data 'date_dimension.csv')

Write-Output 'Data generation complete.'
