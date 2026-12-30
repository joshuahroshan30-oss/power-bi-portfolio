<#
.SYNOPSIS
    Validates the Power BI portfolio repository: CSVs, KPI math, PBIP/TMDL/PBIR
    artefacts, documentation consistency and repository hygiene.

.DESCRIPTION
    Used locally and by the GitHub Actions workflow in .github/workflows/validate.yml.
    Exit code 0 means every check passed. Exit code 1 means at least one check failed.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\tools\Test-Portfolio.ps1
#>
param(
    [string]$PortfolioRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$script:FailureCount = 0
$script:CheckCount = 0

function Write-Section([string]$Title) {
    Write-Host ''
    Write-Host ('== ' + $Title + ' ==')
}

function Check([string]$Name, [bool]$Condition, [string]$Detail = '') {
    $script:CheckCount++
    if ($Condition) {
        Write-Host ('  PASS  ' + $Name)
    } else {
        $script:FailureCount++
        if ($Detail) {
            Write-Host ('  FAIL  ' + $Name + ' :: ' + $Detail)
        } else {
            Write-Host ('  FAIL  ' + $Name)
        }
    }
}

function R1([double]$v) { return [math]::Round($v, 1) }
function R2([double]$v) { return [math]::Round($v, 2) }
function R0([double]$v) { return [math]::Round($v, 0) }

function Is-Close([double]$A, [double]$B, [double]$Tolerance = 0.001) {
    return ([math]::Abs($A - $B) -le $Tolerance)
}

function Get-Utf8Text([string]$Path) {
    $text = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    if ($text.Length -gt 0 -and [int]$text[0] -eq 0xFEFF) {
        $text = $text.Substring(1)
    }
    return $text
}

function Read-JsonFile([string]$Path) {
    return ((Get-Utf8Text $Path) | ConvertFrom-Json)
}

function Get-CsvHeader([string]$Path) {
    $first = (Get-Content -LiteralPath $Path -TotalCount 1 -Encoding UTF8)
    return ($first -replace '"', '').Trim()
}

function Parse-IsoDate([string]$s) {
    return [datetime]::ParseExact($s, 'yyyy-MM-dd', $inv)
}

function Get-MissingStrings([string]$Text, [string[]]$Needles) {
    $missing = @()
    foreach ($n in $Needles) {
        if ($Text.IndexOf($n, [System.StringComparison]::OrdinalIgnoreCase) -lt 0) {
            $missing += $n
        }
    }
    return $missing
}

function Get-BrokenLocalLinks([string]$DocPath) {
    $text = Get-Utf8Text $DocPath
    $dir = Split-Path -Parent $DocPath
    $broken = @()
    $matches = [regex]::Matches($text, '\]\(([^)\s]+)\)')
    foreach ($m in $matches) {
        $target = $m.Groups[1].Value
        if ($target -match '^(https?:|mailto:|#)') { continue }
        $clean = $target.Split('#')[0]
        if ([string]::IsNullOrWhiteSpace($clean)) { continue }
        $full = Join-Path $dir ($clean -replace '/', '\')
        if (-not (Test-Path -LiteralPath $full)) {
            $broken += $target
        }
    }
    return $broken
}

function Test-AsciiFile([string]$Path) {
    $text = Get-Utf8Text $Path
    return (-not [regex]::IsMatch($text, '[^\x00-\x7F]'))
}

function Get-PlatformType([string]$Path) {
    $j = Read-JsonFile $Path
    return [string]$j.metadata.type
}

function Test-ContinuousDates($Dates, [string]$First, [string]$Last) {
    if ($Dates.Count -eq 0) { return $false }
    if ($Dates[0] -ne (Parse-IsoDate $First)) { return $false }
    if ($Dates[$Dates.Count - 1] -ne (Parse-IsoDate $Last)) { return $false }
    for ($i = 1; $i -lt $Dates.Count; $i++) {
        if (($Dates[$i] - $Dates[$i - 1]).Days -ne 1) { return $false }
    }
    return $true
}

$projects = @(
    @{
        Key = 'p1'
        Label = 'Project 1 - Freight Forwarding'
        Folder = 'project-1-logistics-performance'
        Pbix = 'FreightForwarding.pbix'
        Pbip = 'FreightForwarding.pbip'
        Report = 'FreightForwarding.Report'
        Model = 'FreightForwarding.SemanticModel'
        Pages = @('Overview', 'CarrierLanes', 'CostAnalysis')
        Shots = @('dashboard-preview.png', 'carrier-lanes.png', 'cost-analysis.png')
        Pq = 'power-query\Shipments_Clean.pq'
        Sql = 'sql\logistics_analysis.sql'
        Measures = 17
        MeasureNames = @(
            'Total Shipments', 'On-Time Shipments', 'Delayed Shipments', 'On-Time Delivery %',
            'Total Freight Cost (USD)', 'Total Fuel Surcharge (USD)', 'Total Logistics Cost (USD)',
            'Expected Cost (USD)', 'Cost Variance (USD)', 'Cost Variance %', 'Avg Transit Days',
            'Avg Delay Days (Delayed Only)', 'Total Weight (KG)', 'Cost per KG (USD)',
            'Avg Cost per Shipment (USD)', 'OTD Target %', 'Cost per KG Target'
        )
        Relationships = @(
            @('FactShipments.ShipmentDate', 'DimDate.Date'),
            @('FactShipments.CustomerID', 'DimCustomer.CustomerID'),
            @('FactShipments.CarrierID', 'DimCarrier.CarrierID'),
            @('FactShipments.RouteID', 'DimRoute.RouteID')
        )
    },
    @{
        Key = 'p2'
        Label = 'Project 2 - Yacht Procurement'
        Folder = 'project-2-yacht-procurement'
        Pbix = 'YachtProcurement.pbix'
        Pbip = 'YachtProcurement.pbip'
        Report = 'YachtProcurement.Report'
        Model = 'YachtProcurement.SemanticModel'
        Pages = @('Overview', 'SupplierScorecard', 'InventoryRisk')
        Shots = @('dashboard-preview.png', 'supplier-scorecard.png', 'inventory-risk.png')
        Pq = 'power-query\PurchaseOrders_Clean.pq'
        Sql = 'sql\procurement_analysis.sql'
        Measures = 20
        MeasureNames = @(
            'Total POs', 'Received POs', 'Open POs', 'Total Spend (AED)', 'Total Freight (AED)',
            'Avg PO Value (AED)', 'On-Time POs', 'On-Time PO %', 'Short Receipts', 'Short Receipt %',
            'Avg Actual Lead Time (Days)', 'Avg Planned Lead Time (Days)', 'Lead Time Variance (Days)',
            'Inventory Value (AED)', 'Stock-Out Parts', 'Below Reorder Parts', 'Stocked Parts',
            'Stock On Hand', 'Reorder Point', 'OTD Target %'
        )
        Relationships = @(
            @('FactPO.PODate', 'DimDate.Date'),
            @('FactPO.SupplierID', 'DimSupplier.SupplierID'),
            @('FactPO.PartID', 'DimPart.PartID')
        )
    },
    @{
        Key = 'p3'
        Label = 'Project 3 - Ring Support'
        Folder = 'project-3-ring-support-analytics'
        Pbix = 'RingSupportAnalytics.pbix'
        Pbip = 'RingSupportAnalytics.pbip'
        Report = 'RingSupportAnalytics.Report'
        Model = 'RingSupportAnalytics.SemanticModel'
        Pages = @('Overview', 'IssueDrivers', 'AgentPerformance')
        Shots = @('dashboard-preview.png', 'issue-drivers.png', 'agent-performance.png')
        Pq = 'power-query\SupportTickets_Clean.pq'
        Sql = 'sql\support_analysis.sql'
        Measures = 16
        MeasureNames = @(
            'Total Tickets', 'Resolved Tickets', 'SLA Met Tickets', 'SLA Breached Tickets',
            'SLA Compliance %', 'Avg Resolution Hours', 'Escalated Tickets', 'Escalation Rate %',
            'FCR Tickets', 'First Contact Resolution %', 'Avg CSAT', 'CSAT Top Box % (4-5)',
            'Avg CSAT When SLA Met', 'Avg CSAT When SLA Missed', 'Tickets per Active Day', 'SLA Target %'
        )
        Relationships = @(
            @('FactTickets.CreatedDateOnly', 'DimDate.Date'),
            @('FactTickets.AgentID', 'DimAgent.AgentID')
        )
    }
)

try {
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    # =========================================================================
    Write-Section 'Repository layout and CI workflow'

    $requiredRootFiles = @(
        'README.md', 'LICENSE', '.gitignore', 'assets\JoshuahRoshanTheme.json',
        'tools\Measure-KPIs.ps1', 'tools\Test-Portfolio.ps1', 'tools\Generate-Data.ps1',
        'tools\Build-Models.ps1', 'tools\Build-Reports.ps1',
        '.github\workflows\validate.yml'
    )
    $missingRoot = @()
    foreach ($rel in $requiredRootFiles) {
        if (-not (Test-Path -LiteralPath (Join-Path $PortfolioRoot $rel))) { $missingRoot += $rel }
    }
    Check 'Root files, tools and CI workflow exist' ($missingRoot.Count -eq 0) ($missingRoot -join ', ')

    $workflowPath = Join-Path $PortfolioRoot '.github\workflows\validate.yml'
    if (Test-Path -LiteralPath $workflowPath) {
        $wf = Get-Utf8Text $workflowPath
        $wfMissing = @(Get-MissingStrings $wf @('windows-latest', 'pwsh', 'Test-Portfolio.ps1', 'push', 'pull_request', 'workflow_dispatch'))
        Check 'Workflow runs Test-Portfolio.ps1 on windows-latest for push, pull request and manual dispatch' ($wfMissing.Count -eq 0) ($wfMissing -join ', ')
    }

    # =========================================================================
    Write-Section 'Project folders, .pbix archives and PBIP/TMDL/PBIR structure'

    foreach ($p in $projects) {
        $dir = Join-Path $PortfolioRoot $p.Folder
        $issues = @()

        foreach ($rel in @('README.md', 'documentation\case-study.md', 'documentation\kpi-summary.json', $p.Pbix, $p.Pbip, $p.Pq, 'dax\measures.dax', $p.Sql)) {
            if (-not (Test-Path -LiteralPath (Join-Path $dir $rel))) { $issues += ('missing ' + $rel) }
        }
        foreach ($shot in $p.Shots) {
            $shotPath = Join-Path $dir ('documentation\' + $shot)
            if (-not (Test-Path -LiteralPath $shotPath)) {
                $issues += ('missing screenshot ' + $shot)
            } else {
                $len = (Get-Item -LiteralPath $shotPath).Length
                if ($len -lt 20000) { $issues += ('screenshot too small ' + $shot) }
                $bytes = [System.IO.File]::ReadAllBytes($shotPath)
                if ($bytes.Length -lt 8 -or $bytes[0] -ne 0x89 -or $bytes[1] -ne 0x50 -or $bytes[2] -ne 0x4E -or $bytes[3] -ne 0x47) {
                    $issues += ('not a PNG ' + $shot)
                }
            }
        }
        if (Test-Path -LiteralPath (Join-Path $dir 'documentation\dashboard.html')) { $issues += 'stale dashboard.html present' }
        if (Test-Path -LiteralPath (Join-Path $dir 'documentation\dashboard.html')) { $issues += 'stale dashboard.html present' }
        Check ($p.Label + ': required files and screenshots exist') ($issues.Count -eq 0) ($issues -join '; ')

        # .pbix is a real zip archive with a DataModel
        $pbixPath = Join-Path $dir $p.Pbix
        $pbixOk = $false
        $pbixDetail = ''
        if (Test-Path -LiteralPath $pbixPath) {
            $size = (Get-Item -LiteralPath $pbixPath).Length
            if ($size -lt 50000) { $pbixDetail = 'file smaller than 50 KB' }
            $zip = $null
            try {
                $zip = [System.IO.Compression.ZipFile]::OpenRead($pbixPath)
                $entry = $zip.Entries | Where-Object { $_.FullName -eq 'DataModel' } | Select-Object -First 1
                if ($null -eq $entry) {
                    $pbixDetail = 'DataModel entry not found'
                } elseif ($entry.Length -lt 50000) {
                    $pbixDetail = 'DataModel entry smaller than 50 KB'
                } else {
                    $pbixOk = ($zip.Entries.Count -ge 40)
                    if (-not $pbixOk) { $pbixDetail = 'fewer than 40 archive entries' }
                }
            } catch {
                $pbixDetail = $_.Exception.Message
            } finally {
                if ($null -ne $zip) { $zip.Dispose() }
            }
        } else {
            $pbixDetail = 'missing'
        }
        Check ($p.Label + ': .pbix is a real Power BI archive with a DataModel') $pbixOk $pbixDetail

        # PBIP / PBIR / TMDL structure
        $structIssues = @()
        $pbipPath = Join-Path $dir $p.Pbip
        if (Test-Path -LiteralPath $pbipPath) {
            $pbip = Read-JsonFile $pbipPath
            if ([string]$pbip.artifacts[0].report.path -ne $p.Report) { $structIssues += 'pbip report path mismatch' }
        }
        $pbirPath = Join-Path $dir ($p.Report + '\definition.pbir')
        if (-not (Test-Path -LiteralPath $pbirPath)) {
            $structIssues += 'missing definition.pbir'
        } else {
            $pbir = Read-JsonFile $pbirPath
            if ([string]$pbir.datasetReference.byPath.path -ne ('../' + $p.Model)) { $structIssues += 'pbir model reference mismatch' }
        }
        $pagesPath = Join-Path $dir ($p.Report + '\definition\pages\pages.json')
        if (-not (Test-Path -LiteralPath $pagesPath)) {
            $structIssues += 'missing pages.json'
        } else {
            $pages = Read-JsonFile $pagesPath
            if ((@($pages.pageOrder) -join ',') -ne ($p.Pages -join ',')) { $structIssues += 'page order mismatch' }
            if ([string]$pages.activePageName -ne $p.Pages[0]) { $structIssues += 'active page is not Overview' }
        }
        foreach ($pageName in $p.Pages) {
            $visDir = Join-Path $dir ($p.Report + '\definition\pages\' + $pageName + '\visuals')
            if (-not (Test-Path -LiteralPath $visDir)) {
                $structIssues += ('missing visuals folder ' + $pageName)
                continue
            }
            $visFiles = @(Get-ChildItem -LiteralPath $visDir -Directory | ForEach-Object { Join-Path $_.FullName 'visual.json' } | Where-Object { Test-Path -LiteralPath $_ })
            if ($visFiles.Count -ne 15) { $structIssues += ($pageName + ' has ' + $visFiles.Count + ' visuals, expected 15') }
            foreach ($vf in $visFiles) {
                $raw = Get-Utf8Text $vf
                try {
                    $null = $raw | ConvertFrom-Json
                } catch {
                    $structIssues += ('invalid JSON in ' + $vf)
                }
                if ($raw.IndexOf('filterConfig', [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
                    $structIssues += ('filterConfig found in ' + $vf)
                }
            }
        }
        foreach ($kind in @('Report', 'SemanticModel')) {
            $platPath = Join-Path $dir ($p.Report + '\.platform')
            if ($kind -eq 'SemanticModel') { $platPath = Join-Path $dir ($p.Model + '\.platform') }
            if (-not (Test-Path -LiteralPath $platPath)) {
                $structIssues += ('missing ' + $kind + ' .platform')
            } else {
                $pt = Get-PlatformType $platPath
                if ($pt -ne $kind) { $structIssues += ($kind + ' .platform type is ' + $pt) }
            }
        }
        $modelDir = Join-Path $dir ($p.Model + '\definition')
        foreach ($rel in @('model.tmdl', 'relationships.tmdl', 'expressions.tmdl', 'database.tmdl', 'cultures\en-US.tmdl', 'tables\_Measures.tmdl')) {
            if (-not (Test-Path -LiteralPath (Join-Path $modelDir $rel))) { $structIssues += ('missing model file ' + $rel) }
        }
        $tableFiles = @(Get-ChildItem -LiteralPath (Join-Path $modelDir 'tables') -Filter '*.tmdl' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
        if (@($tableFiles | Where-Object { $_ -like 'LocalDateTable_*.tmdl' }).Count -lt 1) { $structIssues += 'no LocalDateTable TMDL present' }
        if (@($tableFiles | Where-Object { $_ -like 'DateTableTemplate_*.tmdl' }).Count -lt 1) { $structIssues += 'no DateTableTemplate TMDL present' }

        $measureTmdl = Join-Path $modelDir 'tables\_Measures.tmdl'
        if (Test-Path -LiteralPath $measureTmdl) {
            $mt = Get-Utf8Text $measureTmdl
            $count = ([regex]::Matches($mt, '(?m)^\s+measure\s+')).Count
            if ($count -ne $p.Measures) { $structIssues += ('measure count is ' + $count + ', expected ' + $p.Measures) }
        }
        $relTmdl = Join-Path $modelDir 'relationships.tmdl'
        if (Test-Path -LiteralPath $relTmdl) {
            $rt = Get-Utf8Text $relTmdl
            foreach ($pair in $p.Relationships) {
                $from = [regex]::Escape($pair[0])
                $to = [regex]::Escape($pair[1])
                if (-not [regex]::IsMatch($rt, ('fromColumn:\s*' + $from + '\s*\r?\n\s*toColumn:\s*' + $to))) {
                    $structIssues += ('missing relationship ' + $pair[0] + ' -> ' + $pair[1])
                }
            }
        }
        $exprPath = Join-Path $modelDir 'expressions.tmdl'
        if (Test-Path -LiteralPath $exprPath) {
            $et = Get-Utf8Text $exprPath
            if ($et -notmatch 'expression\s+pDataFolder\s*=\s*"') { $structIssues += 'pDataFolder expression missing' }
            if ($et.IndexOf('/' + $p.Folder + '/data/', [System.StringComparison]::OrdinalIgnoreCase) -lt 0) { $structIssues += 'pDataFolder does not end with this project data folder' }
        }
        Check ($p.Label + ': PBIP report pages (15 visuals each), TMDL model, relationships and pDataFolder are intact') ($structIssues.Count -eq 0) ($structIssues -join '; ')

        # DAX and Power Query presence
        $daxPath = Join-Path $dir 'dax\measures.dax'
        $pqPath = Join-Path $dir $p.Pq
        $codeIssues = @()
        if (Test-Path -LiteralPath $daxPath) {
            $daxText = Get-Utf8Text $daxPath
            foreach ($mn in $p.MeasureNames) {
                if ($daxText.IndexOf($mn, [System.StringComparison]::OrdinalIgnoreCase) -lt 0) { $codeIssues += ('dax file missing ' + $mn) }
            }
        }
        if (Test-Path -LiteralPath $measureTmdl) {
            $mtText = Get-Utf8Text $measureTmdl
            foreach ($mn in $p.MeasureNames) {
                if ($mtText.IndexOf($mn, [System.StringComparison]::OrdinalIgnoreCase) -lt 0) { $codeIssues += ('TMDL missing ' + $mn) }
            }
        }
        if (Test-Path -LiteralPath $pqPath) {
            $pqText = Get-Utf8Text $pqPath
            if ($pqText.IndexOf('pDataFolder', [System.StringComparison]::OrdinalIgnoreCase) -lt 0) { $codeIssues += 'Power Query does not use pDataFolder' }
        }
        $sqlText = ''
        $sqlPath = Join-Path $dir $p.Sql
        if (Test-Path -LiteralPath $sqlPath) {
            $sqlText = Get-Utf8Text $sqlPath
            if ($sqlText -notmatch '(?i)\bSELECT\b') { $codeIssues += 'SQL file has no SELECT statement' }
        }
        Check ($p.Label + ': all measures are present in DAX + TMDL and the Power Query / SQL files are in place') ($codeIssues.Count -eq 0) ($codeIssues -join '; ')
    }

    # =========================================================================
    Write-Section 'Project 1 - Freight Forwarding: CSV rules and KPI recomputation'

    $p1Dir = Join-Path $PortfolioRoot 'project-1-logistics-performance'
    $p1k = Read-JsonFile (Join-Path $p1Dir 'documentation\kpi-summary.json')
    $s = @(Import-Csv (Join-Path $p1Dir 'data\shipments.csv'))
    $carr = @(Import-Csv (Join-Path $p1Dir 'data\carriers.csv'))
    $routes = @(Import-Csv (Join-Path $p1Dir 'data\routes.csv'))
    $cust = @(Import-Csv (Join-Path $p1Dir 'data\customers.csv'))
    $dd = @(Import-Csv (Join-Path $p1Dir 'data\date_dimension.csv'))

    $hdrIssues = @()
    if ((Get-CsvHeader (Join-Path $p1Dir 'data\shipments.csv')) -ne 'ShipmentID,ShipmentDate,DeliveryDate,CustomerID,CarrierID,RouteID,ServiceType,WeightKG,Pieces,FreightCostUSD,FuelSurchargeUSD,ExpectedDeliveryDate,Status') { $hdrIssues += 'shipments.csv header' }
    if ((Get-CsvHeader (Join-Path $p1Dir 'data\date_dimension.csv')) -ne 'Date,Year,Quarter,MonthName,MonthNumber,MonthYear,MonthYearSort,WeekOfYear') { $hdrIssues += 'date_dimension.csv header' }
    Check 'P1 CSV headers match the generated schema' ($hdrIssues.Count -eq 0) ($hdrIssues -join '; ')
    Check 'P1 row counts: 120 shipments, 4 carriers, 6 routes, 8 customers, 274 dates' ($s.Count -eq 120 -and $carr.Count -eq 4 -and $routes.Count -eq 6 -and $cust.Count -eq 8 -and $dd.Count -eq 274) ("counts: $($s.Count)/$($carr.Count)/$($routes.Count)/$($cust.Count)/$($dd.Count)")
    Check 'P1 primary keys are unique' ((@($s | ForEach-Object { $_.ShipmentID } | Sort-Object -Unique).Count -eq 120) -and (@($carr | ForEach-Object { $_.CarrierID } | Sort-Object -Unique).Count -eq 4) -and (@($routes | ForEach-Object { $_.RouteID } | Sort-Object -Unique).Count -eq 6) -and (@($cust | ForEach-Object { $_.CustomerID } | Sort-Object -Unique).Count -eq 8) -and (@($dd | ForEach-Object { $_.Date } | Sort-Object -Unique).Count -eq 274))

    $ddDates1 = @($dd | ForEach-Object { Parse-IsoDate $_.Date })
    Check 'P1 date dimension covers 1 Jul 2025 - 31 Mar 2026 continuously' (Test-ContinuousDates $ddDates1 '2025-07-01' '2026-03-31')

    $carrierMap = @{}
    foreach ($c in $carr) { $carrierMap[$c.CarrierID] = $c }
    $routeMap = @{}
    foreach ($r in $routes) { $routeMap[$r.RouteID] = $r }
    $custMap = @{}
    foreach ($c in $cust) { $custMap[$c.CustomerID] = $c }

    $p1BadRefs = @()
    $p1BadRules = @()
    foreach ($r in $s) {
        if (-not $carrierMap.ContainsKey($r.CarrierID)) { $p1BadRefs += ($r.ShipmentID + ' carrier'); continue }
        if (-not $routeMap.ContainsKey($r.RouteID)) { $p1BadRefs += ($r.ShipmentID + ' route'); continue }
        if (-not $custMap.ContainsKey($r.CustomerID)) { $p1BadRefs += ($r.ShipmentID + ' customer'); continue }
        $c = $carrierMap[$r.CarrierID]
        $rt = $routeMap[$r.RouteID]
        $sd = Parse-IsoDate $r.ShipmentDate
        $ddt = Parse-IsoDate $r.DeliveryDate
        $ed = Parse-IsoDate $r.ExpectedDeliveryDate
        if ($r.ServiceType -ne $c.Mode) { $p1BadRules += ($r.ShipmentID + ' ServiceType') }
        if ($ed -ne $sd.AddDays([double]$rt.StandardTransitDays)) { $p1BadRules += ($r.ShipmentID + ' ExpectedDeliveryDate') }
        if ($ddt -lt $sd) { $p1BadRules += ($r.ShipmentID + ' DeliveryDate before ShipmentDate') }
        if ([math]::Abs([double]$r.FuelSurchargeUSD - (0.10 * [double]$r.FreightCostUSD)) -gt 0.501) { $p1BadRules += ($r.ShipmentID + ' fuel not 10% of freight') }
        if ($r.Status -ne 'Delivered') { $p1BadRules += ($r.ShipmentID + ' status') }
        if ([double]$r.WeightKG -le 0 -or [int]$r.Pieces -le 0 -or [double]$r.FreightCostUSD -le 0) { $p1BadRules += ($r.ShipmentID + ' non-positive measure') }
    }
    Check 'P1 every shipment resolves to a carrier, route and customer' ($p1BadRefs.Count -eq 0) (($p1BadRefs | Select-Object -First 3) -join '; ')
    Check 'P1 row rules: ServiceType = carrier mode, expected date = ship date + standard transit, delivery >= ship, fuel = 10% of freight (rounded), all Delivered' ($p1BadRules.Count -eq 0) (($p1BadRules | Select-Object -First 3) -join '; ')

    $p1Rows = foreach ($r in $s) {
        $c = $carrierMap[$r.CarrierID]
        $rt = $routeMap[$r.RouteID]
        $sd = Parse-IsoDate $r.ShipmentDate
        $ddt = Parse-IsoDate $r.DeliveryDate
        $ed = Parse-IsoDate $r.ExpectedDeliveryDate
        $cost = [double]$r.FreightCostUSD + [double]$r.FuelSurchargeUSD
        $exp = [double]$r.WeightKG * [double]$c.ContractRatePerKG_USD * 1.10
        [pscustomobject]@{
            ShipmentID = $r.ShipmentID
            Carrier = $c.CarrierName
            Mode = $c.Mode
            Route = ($rt.Origin + ' - ' + $rt.Destination)
            Lane = $rt.Lane
            MonthSort = $sd.ToString('yyyy-MM', $inv)
            Month = $sd.ToString('MMM yyyy', $inv)
            Cost = $cost
            ExpCost = $exp
            Days = ($ddt - $sd).TotalDays
            OnTime = ($ddt -le $ed)
            Weight = [double]$r.WeightKG
            DelayDays = [math]::Max(0.0, ($ddt - $ed).TotalDays)
        }
    }

    function Compare-KpiNumbers($JsonObject, [hashtable]$Expected, [string]$Prefix) {
        $errs = @()
        foreach ($k in ($Expected.Keys | Sort-Object)) {
            $actual = [double]$JsonObject.$k
            $exp = [double]$Expected[$k]
            if (-not (Is-Close $actual $exp 0.001)) {
                $errs += ($Prefix + '.' + $k + ' = ' + $actual.ToString($inv) + ', expected ' + $exp.ToString($inv))
            }
        }
        return $errs
    }

    $ot1 = @($p1Rows | Where-Object { $_.OnTime }).Count
    $del1 = @($p1Rows | Where-Object { -not $_.OnTime })
    $totCost1 = ($p1Rows | Measure-Object Cost -Sum).Sum
    $totExp1 = ($p1Rows | Measure-Object ExpCost -Sum).Sum
    $totFreight1 = ($s | ForEach-Object { [double]$_.FreightCostUSD } | Measure-Object -Sum).Sum
    $avgTransit1 = R2 (($p1Rows | Measure-Object Days -Average).Average)
    $totWeight1 = ($p1Rows | Measure-Object Weight -Sum).Sum
    $minShip1 = ($s | ForEach-Object { $_.ShipmentDate } | Sort-Object | Select-Object -First 1)
    $maxShip1 = ($s | ForEach-Object { $_.ShipmentDate } | Sort-Object | Select-Object -Last 1)
    $avgDelay1 = R2 (($del1 | Measure-Object DelayDays -Average).Average)
    $maxDelay1 = R2 (($del1 | Measure-Object DelayDays -Maximum).Maximum)

    $p1Calc = @{
        TotalShipments = $p1Rows.Count
        OnTimeShipments = $ot1
        DelayedShipments = $del1.Count
        OnTimeDeliveryPct = R1 (100.0 * $ot1 / $p1Rows.Count)
        TotalFreightCostUSD = [math]::Round($totFreight1, 0)
        TotalLogisticsCostUSD = [math]::Round($totCost1, 0)
        ExpectedCostUSD = [math]::Round($totExp1, 0)
        CostVarianceUSD = [math]::Round($totCost1 - $totExp1, 0)
        CostVariancePct = R2 (100.0 * ($totCost1 - $totExp1) / $totExp1)
        AvgTransitDays = $avgTransit1
        TotalWeightKG = $totWeight1
    }
    $p1Literal = @{
        TotalShipments = 120; OnTimeShipments = 100; DelayedShipments = 20; OnTimeDeliveryPct = 83.3
        TotalFreightCostUSD = 223155; TotalLogisticsCostUSD = 245476; ExpectedCostUSD = 239806
        CostVarianceUSD = 5670; CostVariancePct = 2.36; AvgTransitDays = 4.40; TotalWeightKG = 169780
    }
    $p1KpiIssues = @()
    $p1KpiIssues += Compare-KpiNumbers $p1k $p1Calc 'p1'
    $p1KpiIssues += Compare-KpiNumbers $p1k $p1Literal 'p1 headline'
    if ([string]$p1k.MinShipmentDate -ne $minShip1) { $p1KpiIssues += 'p1 MinShipmentDate mismatch' }
    if ([string]$p1k.MaxShipmentDate -ne $maxShip1) { $p1KpiIssues += 'p1 MaxShipmentDate mismatch' }
    if ($minShip1 -ne '2025-07-02' -or $maxShip1 -ne '2026-03-19') { $p1KpiIssues += ("p1 reported period is $minShip1 to $maxShip1") }
    if (-not (Is-Close ([double]$p1k.DimensionRows.Carriers) $carr.Count)) { $p1KpiIssues += 'p1 DimensionRows.Carriers mismatch' }
    if (-not (Is-Close ([double]$p1k.DimensionRows.Routes) $routes.Count)) { $p1KpiIssues += 'p1 DimensionRows.Routes mismatch' }
    if (-not (Is-Close ([double]$p1k.DimensionRows.Customers) $cust.Count)) { $p1KpiIssues += 'p1 DimensionRows.Customers mismatch' }
    if (-not (Is-Close ([double]$p1k.DimensionRows.Dates) $dd.Count)) { $p1KpiIssues += 'p1 DimensionRows.Dates mismatch' }
    Check 'P1 headline KPI values recomputed from shipments.csv match kpi-summary.json and the documented figures' ($p1KpiIssues.Count -eq 0) (($p1KpiIssues | Select-Object -First 4) -join '; ')
    Check 'P1 delayed shipments: 20 late by 2.00 days on average and 4.00 days at worst' ($del1.Count -eq 20 -and (Is-Close $avgDelay1 2.00) -and (Is-Close $maxDelay1 4.00)) ("n=$($del1.Count), avg=$avgDelay1, max=$maxDelay1")

    $p1Carriers = @($p1Rows | Group-Object Carrier | ForEach-Object {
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
    })
    $p1Months = @($p1Rows | Group-Object MonthSort | Sort-Object Name | ForEach-Object {
        $g = $_.Group
        [pscustomobject]@{
            Month = $g[0].Month; Shipments = $g.Count
            OnTimePct = R1 (100.0 * @($g | Where-Object { $_.OnTime }).Count / $g.Count)
            LogisticsCostUSD = [math]::Round(($g | Measure-Object Cost -Sum).Sum, 0)
        }
    })
    $p1Routes = @($p1Rows | Group-Object Route | ForEach-Object {
        $g = $_.Group
        $cst = ($g | Measure-Object Cost -Sum).Sum
        $ex = ($g | Measure-Object ExpCost -Sum).Sum
        [pscustomobject]@{
            Route = $_.Name; Lane = $g[0].Lane; Shipments = $g.Count
            OnTimePct = R1 (100.0 * @($g | Where-Object { $_.OnTime }).Count / $g.Count)
            LogisticsCostUSD = [math]::Round($cst, 0)
            CostVariancePct = R1 (100.0 * ($cst - $ex) / $ex)
        }
    })
    $p1BreakIssues = @()
    if (@($p1k.ByCarrier).Count -ne 4) { $p1BreakIssues += 'ByCarrier count' }
    foreach ($jc in @($p1k.ByCarrier)) {
        $c = $p1Carriers | Where-Object { $_.Carrier -eq [string]$jc.Carrier } | Select-Object -First 1
        if ($null -eq $c) { $p1BreakIssues += ('unknown carrier ' + $jc.Carrier); continue }
        if ($c.Mode -ne [string]$jc.Mode) { $p1BreakIssues += ('carrier mode ' + $c.Carrier) }
        if (-not (Is-Close ([double]$jc.Shipments) $c.Shipments) -or -not (Is-Close ([double]$jc.OnTimePct) $c.OnTimePct) -or -not (Is-Close ([double]$jc.LogisticsCostUSD) $c.LogisticsCostUSD) -or -not (Is-Close ([double]$jc.CostVariancePct) $c.CostVariancePct) -or -not (Is-Close ([double]$jc.AvgTransitDays) $c.AvgTransitDays)) { $p1BreakIssues += ('carrier ' + $c.Carrier) }
    }
    if (@($p1k.ByMonth).Count -ne 9) { $p1BreakIssues += 'ByMonth count' }
    foreach ($jm in @($p1k.ByMonth)) {
        $m = $p1Months | Where-Object { $_.Month -eq [string]$jm.Month } | Select-Object -First 1
        if ($null -eq $m) { $p1BreakIssues += ('unknown month ' + $jm.Month); continue }
        if (-not (Is-Close ([double]$jm.Shipments) $m.Shipments) -or -not (Is-Close ([double]$jm.OnTimePct) $m.OnTimePct) -or -not (Is-Close ([double]$jm.LogisticsCostUSD) $m.LogisticsCostUSD)) { $p1BreakIssues += ('month ' + $m.Month) }
    }
    if (@($p1k.ByRoute).Count -ne 6) { $p1BreakIssues += 'ByRoute count' }
    foreach ($jr in @($p1k.ByRoute)) {
        $rt = $p1Routes | Where-Object { $_.Route -eq [string]$jr.Route } | Select-Object -First 1
        if ($null -eq $rt) { $p1BreakIssues += ('unknown route ' + $jr.Route); continue }
        if ($rt.Lane -ne [string]$jr.Lane) { $p1BreakIssues += ('route lane ' + $rt.Route) }
        if (-not (Is-Close ([double]$jr.Shipments) $rt.Shipments) -or -not (Is-Close ([double]$jr.OnTimePct) $rt.OnTimePct) -or -not (Is-Close ([double]$jr.LogisticsCostUSD) $rt.LogisticsCostUSD) -or -not (Is-Close ([double]$jr.CostVariancePct) $rt.CostVariancePct)) { $p1BreakIssues += ('route ' + $rt.Route) }
    }
    Check 'P1 carrier, month and route breakdowns match kpi-summary.json' ($p1BreakIssues.Count -eq 0) (($p1BreakIssues | Select-Object -First 4) -join '; ')

    $p1Readme = Get-Utf8Text (Join-Path $p1Dir 'README.md')
    $p1Case = Get-Utf8Text (Join-Path $p1Dir 'documentation\case-study.md')
    $p1DocIssues = @()
    $p1DocIssues += Get-MissingStrings $p1Readme @('83.3%', '$245,476', '$239,806', '$5,670', '2.36%', '4.40', '169,780', '17 measures', 'Data Analyst / Power BI Developer', 'Lavinstar Logistics', 'simulated')
    $p1DocIssues += Get-MissingStrings $p1Case @('83.3%', '100 of 120', '$239,806', '$5,670', '2.36%', 'Data Analyst / Power BI Developer', 'Lavinstar Logistics', 'simulated')
    Check 'P1 README and case study contain the headline figures, measure count and role title' ($p1DocIssues.Count -eq 0) (($p1DocIssues | Select-Object -Unique) -join ', ')

    # =========================================================================
    Write-Section 'Project 2 - Yacht Procurement: CSV rules and KPI recomputation'

    $p2Dir = Join-Path $PortfolioRoot 'project-2-yacht-procurement'
    $p2k = Read-JsonFile (Join-Path $p2Dir 'documentation\kpi-summary.json')
    $po = @(Import-Csv (Join-Path $p2Dir 'data\purchase_orders.csv'))
    $sup = @(Import-Csv (Join-Path $p2Dir 'data\suppliers.csv'))
    $parts = @(Import-Csv (Join-Path $p2Dir 'data\parts_inventory.csv'))
    $dd2 = @(Import-Csv (Join-Path $p2Dir 'data\date_dimension.csv'))

    $hdr2 = @()
    if ((Get-CsvHeader (Join-Path $p2Dir 'data\purchase_orders.csv')) -ne 'POID,PODate,ExpectedDate,ReceivedDate,SupplierID,PartID,YachtProject,QtyOrdered,QtyReceived,UnitCostAED,FreightAED,Status,Currency') { $hdr2 += 'purchase_orders.csv header' }
    if ((Get-CsvHeader (Join-Path $p2Dir 'data\suppliers.csv')) -ne 'SupplierID,SupplierName,Country,Category,LeadTimeDaysStd,ContactEmail') { $hdr2 += 'suppliers.csv header' }
    if ((Get-CsvHeader (Join-Path $p2Dir 'data\parts_inventory.csv')) -ne 'PartID,PartName,Category,UOM,StdUnitCostAED,ReorderPoint,StockOnHand,StockOnOrder') { $hdr2 += 'parts_inventory.csv header' }
    if ((Get-CsvHeader (Join-Path $p2Dir 'data\date_dimension.csv')) -ne 'Date,Year,Quarter,MonthName,MonthNumber,MonthYear,MonthYearSort,WeekOfYear') { $hdr2 += 'date_dimension.csv header' }
    Check 'P2 CSV headers match the generated schema' ($hdr2.Count -eq 0) ($hdr2 -join '; ')
    Check 'P2 row counts: 36 POs, 6 suppliers, 14 parts, 608 dates' ($po.Count -eq 36 -and $sup.Count -eq 6 -and $parts.Count -eq 14 -and $dd2.Count -eq 608) ("counts: $($po.Count)/$($sup.Count)/$($parts.Count)/$($dd2.Count)")
    Check 'P2 primary keys are unique' ((@($po | ForEach-Object { $_.POID } | Sort-Object -Unique).Count -eq 36) -and (@($sup | ForEach-Object { $_.SupplierID } | Sort-Object -Unique).Count -eq 6) -and (@($parts | ForEach-Object { $_.PartID } | Sort-Object -Unique).Count -eq 14) -and (@($dd2 | ForEach-Object { $_.Date } | Sort-Object -Unique).Count -eq 608))
    $ddDates2 = @($dd2 | ForEach-Object { Parse-IsoDate $_.Date })
    Check 'P2 date dimension covers 1 Jan 2022 - 31 Aug 2023 continuously' (Test-ContinuousDates $ddDates2 '2022-01-01' '2023-08-31')

    $supMap2 = @{}
    foreach ($x in $sup) { $supMap2[$x.SupplierID] = $x }
    $partMap2 = @{}
    foreach ($x in $parts) { $partMap2[$x.PartID] = $x }

    $p2BadRefs = @()
    $p2BadRules = @()
    foreach ($r in $po) {
        if (-not $supMap2.ContainsKey($r.SupplierID)) { $p2BadRefs += ($r.POID + ' supplier'); continue }
        if (-not $partMap2.ContainsKey($r.PartID)) { $p2BadRefs += ($r.POID + ' part'); continue }
        $sp = $supMap2[$r.SupplierID]
        $pod = Parse-IsoDate $r.PODate
        $exp = Parse-IsoDate $r.ExpectedDate
        if ($r.Status -notin @('Received', 'Partially Received', 'Open')) { $p2BadRules += ($r.POID + ' status') }
        if ($r.Currency -ne 'AED') { $p2BadRules += ($r.POID + ' currency') }
        if ($exp -ne $pod.AddDays([double]$sp.LeadTimeDaysStd)) { $p2BadRules += ($r.POID + ' ExpectedDate') }
        if ([int]$r.QtyOrdered -le 0 -or [double]$r.UnitCostAED -le 0 -or [double]$r.FreightAED -lt 0) { $p2BadRules += ($r.POID + ' non-positive amount') }
        if ([string]::IsNullOrWhiteSpace($r.ReceivedDate)) {
            if ($r.Status -ne 'Open') { $p2BadRules += ($r.POID + ' status/open mismatch') }
            if ([int]$r.QtyReceived -ne 0) { $p2BadRules += ($r.POID + ' open PO has received quantity') }
        } else {
            $rec = Parse-IsoDate $r.ReceivedDate
            if ($r.Status -eq 'Open') { $p2BadRules += ($r.POID + ' open PO has ReceivedDate') }
            if ($rec -lt $pod) { $p2BadRules += ($r.POID + ' received before PO date') }
            if ($r.Status -eq 'Received' -and [int]$r.QtyReceived -ne [int]$r.QtyOrdered) { $p2BadRules += ($r.POID + ' Received status with short quantity') }
            if ($r.Status -eq 'Partially Received' -and [int]$r.QtyReceived -ge [int]$r.QtyOrdered) { $p2BadRules += ($r.POID + ' Partially Received without short quantity') }
        }
    }
    Check 'P2 every PO resolves to a supplier and a part' ($p2BadRefs.Count -eq 0) (($p2BadRefs | Select-Object -First 3) -join '; ')
    Check 'P2 row rules: expected date = PO date + supplier standard lead time, status/receipt consistency, AED currency, positive amounts' ($p2BadRules.Count -eq 0) (($p2BadRules | Select-Object -First 4) -join '; ')

    $p2Rows = foreach ($r in $po) {
        $sp = $supMap2[$r.SupplierID]
        $pt = $partMap2[$r.PartID]
        $pod = Parse-IsoDate $r.PODate
        $exp = Parse-IsoDate $r.ExpectedDate
        $hasRec = -not [string]::IsNullOrWhiteSpace($r.ReceivedDate)
        $rec = $null
        if ($hasRec) { $rec = Parse-IsoDate $r.ReceivedDate }
        [pscustomobject]@{
            POID = $r.POID
            Supplier = $sp.SupplierName
            Category = $pt.Category
            Status = $r.Status
            Spend = ([double]$r.QtyOrdered * [double]$r.UnitCostAED) + [double]$r.FreightAED
            Received = $hasRec
            OnTime = ($hasRec -and $rec -le $exp)
            Short = ($hasRec -and [int]$r.QtyReceived -lt [int]$r.QtyOrdered)
            ActLead = if ($hasRec) { ($rec - $pod).TotalDays } else { $null }
            PlanLead = ($exp - $pod).TotalDays
            Year = $pod.Year
        }
    }
    $recPO = @($p2Rows | Where-Object { $_.Received })
    $shortPO = @($p2Rows | Where-Object { $_.Short })
    $openPO = @($p2Rows | Where-Object { -not $_.Received })
    $otPO = @($recPO | Where-Object { $_.OnTime }).Count
    $totSpend2 = ($p2Rows | Measure-Object Spend -Sum).Sum
    $invVal2 = ($parts | ForEach-Object { [double]$_.StockOnHand * [double]$_.StdUnitCostAED } | Measure-Object -Sum).Sum

    $p2Calc = @{
        TotalPOs = $p2Rows.Count
        ReceivedPOs = $recPO.Count
        OpenPOs = $openPO.Count
        TotalSpendAED = [math]::Round($totSpend2, 0)
        OnTimePOs = $otPO
        OnTimePOPct = R1 (100.0 * $otPO / $recPO.Count)
        ShortReceipts = $shortPO.Count
        ShortReceiptPct = R1 (100.0 * $shortPO.Count / $recPO.Count)
        AvgActualLeadTimeDays = R1 (($recPO | Measure-Object ActLead -Average).Average)
        AvgPlannedLeadTimeDays = R1 (($recPO | Measure-Object PlanLead -Average).Average)
        LeadTimeVarianceDays = R2 (($recPO | Measure-Object ActLead -Average).Average - ($recPO | Measure-Object PlanLead -Average).Average)
        InventoryValueAED = [math]::Round($invVal2, 0)
        StockOutParts = @($parts | Where-Object { [int]$_.StockOnHand -eq 0 }).Count
        BelowReorderParts = @($parts | Where-Object { [int]$_.StockOnHand -le [int]$_.ReorderPoint }).Count
        Suppliers = $sup.Count
        Parts = $parts.Count
        Spend2022AED = [math]::Round(($p2Rows | Where-Object { $_.Year -eq 2022 } | Measure-Object Spend -Sum).Sum, 0)
        Spend2023YTD_AED = [math]::Round(($p2Rows | Where-Object { $_.Year -eq 2023 } | Measure-Object Spend -Sum).Sum, 0)
    }
    $p2Literal = @{
        TotalPOs = 36; ReceivedPOs = 34; OpenPOs = 2; TotalSpendAED = 6425890; OnTimePOs = 25; OnTimePOPct = 73.5
        ShortReceipts = 3; ShortReceiptPct = 8.8; AvgActualLeadTimeDays = 24.3; AvgPlannedLeadTimeDays = 24.1
        LeadTimeVarianceDays = 0.21; InventoryValueAED = 1058600; StockOutParts = 1; BelowReorderParts = 9
        Suppliers = 6; Parts = 14; Spend2022AED = 4435020; Spend2023YTD_AED = 1990870
    }
    $p2KpiIssues = @()
    $p2KpiIssues += Compare-KpiNumbers $p2k $p2Calc 'p2'
    $p2KpiIssues += Compare-KpiNumbers $p2k $p2Literal 'p2 headline'
    Check 'P2 headline KPI values recomputed from purchase_orders.csv and parts_inventory.csv match kpi-summary.json and the documented figures' ($p2KpiIssues.Count -eq 0) (($p2KpiIssues | Select-Object -First 4) -join '; ')

    $openIds = (@($openPO | ForEach-Object { $_.POID } | Sort-Object) -join ',')
    $shortIds = (@($shortPO | ForEach-Object { $_.POID } | Sort-Object) -join ',')
    $partialIds = (@($po | Where-Object { $_.Status -eq 'Partially Received' } | ForEach-Object { $_.POID } | Sort-Object) -join ',')
    Check 'P2 open POs are PO1035 and PO1036, due 19 and 20 Aug 2023' ($openIds -eq 'PO1035,PO1036' -and ((@($po | Where-Object { $_.POID -eq 'PO1035' })[0].ExpectedDate) -eq '2023-08-19') -and ((@($po | Where-Object { $_.POID -eq 'PO1036' })[0].ExpectedDate) -eq '2023-08-20'))
    Check 'P2 short receipts are PO1007, PO1019 and PO1031, the same three Partially Received POs' ($shortIds -eq 'PO1007,PO1019,PO1031' -and $shortIds -eq $partialIds) ("short=$shortIds partial=$partialIds")
    Check 'P2 PO dates (4 Jan 2022 - 26 Jul 2023) and receipt dates sit inside the Cigisped role period; the open POs are due Aug 2023' (((@($po | ForEach-Object { $_.PODate } | Sort-Object | Select-Object -First 1))[0]) -eq '2022-01-04') -and (((@($po | ForEach-Object { $_.PODate } | Sort-Object | Select-Object -Last 1))[0]) -eq '2023-07-26') -and (((@($po | Where-Object { $_.ReceivedDate } | ForEach-Object { $_.ReceivedDate } | Sort-Object | Select-Object -Last 1))[0]) -eq '2023-06-24')

    $p2Sup = @($p2Rows | Group-Object Supplier | ForEach-Object {
        $g = $_.Group
        $rg = @($g | Where-Object { $_.Received })
        [pscustomobject]@{
            Supplier = $_.Name; POs = $g.Count
            SpendAED = [math]::Round(($g | Measure-Object Spend -Sum).Sum, 0)
            OnTimePOPct = if ($rg.Count -gt 0) { R1 (100.0 * @($rg | Where-Object { $_.OnTime }).Count / $rg.Count) } else { 0 }
            AvgLeadTimeDays = if ($rg.Count -gt 0) { R1 (($rg | Measure-Object ActLead -Average).Average) } else { 0 }
        }
    })
    $p2Cat = @($p2Rows | Group-Object Category | ForEach-Object {
        $spd = ($_.Group | Measure-Object Spend -Sum).Sum
        [pscustomobject]@{ Category = $_.Name; SpendAED = [math]::Round($spd, 0); SharePct = R1 (100.0 * $spd / $totSpend2) }
    })
    $p2BreakIssues = @()
    if (@($p2k.BySupplier).Count -ne 6) { $p2BreakIssues += 'BySupplier count' }
    foreach ($js in @($p2k.BySupplier)) {
        $c = $p2Sup | Where-Object { $_.Supplier -eq [string]$js.Supplier } | Select-Object -First 1
        if ($null -eq $c) { $p2BreakIssues += ('unknown supplier ' + $js.Supplier); continue }
        if (-not (Is-Close ([double]$js.POs) $c.POs) -or -not (Is-Close ([double]$js.SpendAED) $c.SpendAED) -or -not (Is-Close ([double]$js.OnTimePOPct) $c.OnTimePOPct) -or -not (Is-Close ([double]$js.AvgLeadTimeDays) $c.AvgLeadTimeDays)) { $p2BreakIssues += ('supplier ' + $c.Supplier) }
    }
    if (@($p2k.ByCategory).Count -ne 6) { $p2BreakIssues += 'ByCategory count' }
    foreach ($jc in @($p2k.ByCategory)) {
        $c = $p2Cat | Where-Object { $_.Category -eq [string]$jc.Category } | Select-Object -First 1
        if ($null -eq $c) { $p2BreakIssues += ('unknown category ' + $jc.Category); continue }
        if (-not (Is-Close ([double]$jc.SpendAED) $c.SpendAED) -or -not (Is-Close ([double]$jc.SharePct) $c.SharePct)) { $p2BreakIssues += ('category ' + $c.Category) }
    }
    $p2InvCalc = @($parts | ForEach-Object {
        $soh = [int]$_.StockOnHand; $rop = [int]$_.ReorderPoint
        $risk = if ($soh -eq 0) { 'Stock-Out' } elseif ($soh -le $rop) { 'Below Reorder Point' } else { 'Healthy' }
        [pscustomobject]@{
            PartID = $_.PartID; PartName = $_.PartName; Category = $_.Category; StockOnHand = $soh; ReorderPoint = $rop
            StockOnOrder = [int]$_.StockOnOrder; InventoryValueAED = $soh * [double]$_.StdUnitCostAED; InventoryRisk = $risk
        }
    })
    if (@($p2k.InventoryRiskTable).Count -ne 14) { $p2BreakIssues += 'InventoryRiskTable count' }
    foreach ($ji in @($p2k.InventoryRiskTable)) {
        $c = $p2InvCalc | Where-Object { $_.PartID -eq [string]$ji.PartID } | Select-Object -First 1
        if ($null -eq $c) { $p2BreakIssues += ('unknown part ' + $ji.PartID); continue }
        if ([string]$ji.InventoryRisk -ne $c.InventoryRisk -or -not (Is-Close ([double]$ji.StockOnHand) $c.StockOnHand) -or -not (Is-Close ([double]$ji.ReorderPoint) $c.ReorderPoint) -or -not (Is-Close ([double]$ji.StockOnOrder) $c.StockOnOrder) -or -not (Is-Close ([double]$ji.InventoryValueAED) $c.InventoryValueAED) -or [string]$ji.PartName -ne $c.PartName -or [string]$ji.Category -ne $c.Category) { $p2BreakIssues += ('part ' + $c.PartID) }
    }
    $healthCount = @($p2InvCalc | Where-Object { $_.InventoryRisk -eq 'Healthy' }).Count
    $belowRiskCount = @($p2InvCalc | Where-Object { $_.InventoryRisk -eq 'Below Reorder Point' }).Count
    $stockOutCount = @($p2InvCalc | Where-Object { $_.InventoryRisk -eq 'Stock-Out' }).Count
    if ($healthCount -ne 5 -or $belowRiskCount -ne 8 -or $stockOutCount -ne 1) { $p2BreakIssues += ("inventory risk groups healthy=$healthCount below=$belowRiskCount stockout=$stockOutCount") }
    Check 'P2 supplier, category and inventory risk breakdowns match kpi-summary.json (5 healthy, 8 below reorder, 1 stock-out)' ($p2BreakIssues.Count -eq 0) (($p2BreakIssues | Select-Object -First 4) -join '; ')

    $p2Readme = Get-Utf8Text (Join-Path $p2Dir 'README.md')
    $p2Case = Get-Utf8Text (Join-Path $p2Dir 'documentation\case-study.md')
    $p2DocIssues = @()
    $p2DocIssues += Get-MissingStrings $p2Readme @('36 POs (34 received, 2 open)', 'AED 6,425,890', '73.5%', '25 of 34', '3 of 34 (8.8%)', '24.3', '24.1', '+0.21', 'AED 1,058,600', '20 measures', 'Data Analyst / Power BI Developer', 'Cigisped Middle East', 'simulated')
    $p2DocIssues += Get-MissingStrings $p2Case @('AED 6,425,890', '73.5%', '25 of 34', '8.8%', 'AED 1,058,600', 'Data Analyst / Power BI Developer', 'Cigisped Middle East', 'simulated')
    Check 'P2 README and case study contain the headline figures, received-PO basis and role title' ($p2DocIssues.Count -eq 0) (($p2DocIssues | Select-Object -Unique) -join ', ')

    # =========================================================================
    Write-Section 'Project 3 - Ring Support: CSV rules and KPI recomputation'

    $p3Dir = Join-Path $PortfolioRoot 'project-3-ring-support-analytics'
    $p3k = Read-JsonFile (Join-Path $p3Dir 'documentation\kpi-summary.json')
    $tickets = @(Import-Csv (Join-Path $p3Dir 'data\support_tickets.csv'))
    $agents = @(Import-Csv (Join-Path $p3Dir 'data\agents.csv'))
    $dd3 = @(Import-Csv (Join-Path $p3Dir 'data\date_dimension.csv'))

    $hdr3 = @()
    if ((Get-CsvHeader (Join-Path $p3Dir 'data\support_tickets.csv')) -ne 'TicketID,CreatedDate,ResolvedDate,AgentID,Channel,Product,IssueCategory,Priority,Status,ResolutionHours,CSAT,Escalated,FirstContactResolution') { $hdr3 += 'support_tickets.csv header' }
    if ((Get-CsvHeader (Join-Path $p3Dir 'data\agents.csv')) -ne 'AgentID,AgentName,Team,Shift,Location') { $hdr3 += 'agents.csv header' }
    if ((Get-CsvHeader (Join-Path $p3Dir 'data\date_dimension.csv')) -ne 'Date,Year,Quarter,MonthName,MonthNumber,MonthYear,MonthYearSort,WeekOfYear') { $hdr3 += 'date_dimension.csv header' }
    Check 'P3 CSV headers match the generated schema' ($hdr3.Count -eq 0) ($hdr3 -join '; ')
    Check 'P3 row counts: 60 tickets, 5 agents, 61 dates' ($tickets.Count -eq 60 -and $agents.Count -eq 5 -and $dd3.Count -eq 61) ("counts: $($tickets.Count)/$($agents.Count)/$($dd3.Count)")
    Check 'P3 primary keys are unique' ((@($tickets | ForEach-Object { $_.TicketID } | Sort-Object -Unique).Count -eq 60) -and (@($agents | ForEach-Object { $_.AgentID } | Sort-Object -Unique).Count -eq 5) -and (@($dd3 | ForEach-Object { $_.Date } | Sort-Object -Unique).Count -eq 61))
    $ddDates3 = @($dd3 | ForEach-Object { Parse-IsoDate $_.Date })
    Check 'P3 date dimension covers 1 Oct 2026 - 30 Nov 2026 continuously' (Test-ContinuousDates $ddDates3 '2026-10-01' '2026-11-30')

    $agentMap = @{}
    foreach ($a in $agents) { $agentMap[$a.AgentID] = $a }
    $dateSet3 = @{}
    foreach ($d in $dd3) { $dateSet3[$d.Date] = $true }
    $validPriorities = @('Critical', 'High', 'Medium', 'Low')
    $validChannels = @('Phone', 'Chat', 'Email')

    $p3BadRefs = @()
    $p3BadRules = @()
    $p3EscFcr = @()
    foreach ($r in $tickets) {
        if (-not $agentMap.ContainsKey($r.AgentID)) { $p3BadRefs += ($r.TicketID + ' agent'); continue }
        try {
            $cd = [datetime]::ParseExact($r.CreatedDate, 'yyyy-MM-dd HH:mm', $inv)
            $rd = [datetime]::ParseExact($r.ResolvedDate, 'yyyy-MM-dd HH:mm', $inv)
        } catch {
            $p3BadRules += ($r.TicketID + ' timestamp format')
            continue
        }
        $dateOnly = $cd.ToString('yyyy-MM-dd', $inv)
        if (-not $dateSet3.ContainsKey($dateOnly)) { $p3BadRefs += ($r.TicketID + ' CreatedDateOnly not in DimDate') }
        if ($r.Priority -notin $validPriorities) { $p3BadRules += ($r.TicketID + ' priority') }
        if ($r.Channel -notin $validChannels) { $p3BadRules += ($r.TicketID + ' channel') }
        if ($r.Status -ne 'Resolved') { $p3BadRules += ($r.TicketID + ' status') }
        if ($rd -lt $cd) { $p3BadRules += ($r.TicketID + ' ResolvedDate before CreatedDate') }
        if ([math]::Abs((($rd - $cd).TotalHours) - [double]$r.ResolutionHours) -gt 0.011) { $p3BadRules += ($r.TicketID + ' ResolutionHours') }
        if ([double]$r.ResolutionHours -le 0) { $p3BadRules += ($r.TicketID + ' non-positive resolution hours') }
        if ($r.Escalated -notin @('Yes', 'No') -or $r.FirstContactResolution -notin @('Yes', 'No')) { $p3BadRules += ($r.TicketID + ' yes/no flag') }
        if ($r.Escalated -eq 'Yes' -and $r.FirstContactResolution -eq 'Yes') { $p3EscFcr += $r.TicketID }
        $csat = [double]$r.CSAT
        if ($csat -lt 1 -or $csat -gt 5 -or $csat -ne [math]::Floor($csat)) { $p3BadRules += ($r.TicketID + ' CSAT') }
    }
    Check 'P3 every ticket resolves to an agent and its created date exists in DimDate' ($p3BadRefs.Count -eq 0) (($p3BadRefs | Select-Object -First 3) -join '; ')
    Check 'P3 row rules: resolved timestamps after created, ResolutionHours matches timestamps, valid priority/channel/status/CSAT' ($p3BadRules.Count -eq 0) (($p3BadRules | Select-Object -First 4) -join '; ')
    Check 'P3 no ticket is both escalated and resolved on first contact (Escalated = Yes => FCR = No)' ($p3EscFcr.Count -eq 0) (($p3EscFcr | Select-Object -First 5) -join ', ')

    $p3Rows = foreach ($r in $tickets) {
        $cd = [datetime]::ParseExact($r.CreatedDate, 'yyyy-MM-dd HH:mm', $inv)
        $target = if ($r.Priority -in @('Critical', 'High')) { 4 } elseif ($r.Priority -eq 'Medium') { 8 } else { 24 }
        [pscustomobject]@{
            TicketID = $r.TicketID; Priority = $r.Priority; Category = $r.IssueCategory; Channel = $r.Channel
            AgentID = $r.AgentID; Product = $r.Product; Date = $cd.ToString('yyyy-MM-dd', $inv)
            DayLabel = $cd.ToString('MMM dd', $inv); Hrs = [double]$r.ResolutionHours
            Target = $target; SLA = ([double]$r.ResolutionHours -le $target)
            Esc = ($r.Escalated -eq 'Yes'); FCR = ($r.FirstContactResolution -eq 'Yes'); CSAT = [double]$r.CSAT
        }
    }
    $slaMet3 = @($p3Rows | Where-Object { $_.SLA }).Count
    $esc3 = @($p3Rows | Where-Object { $_.Esc }).Count
    $fcr3 = @($p3Rows | Where-Object { $_.FCR }).Count
    $topBox3 = @($p3Rows | Where-Object { $_.CSAT -ge 4 }).Count
    $minDate3 = (@($p3Rows | ForEach-Object { $_.Date } | Sort-Object | Select-Object -First 1))[0]
    $maxDate3 = (@($p3Rows | ForEach-Object { $_.Date } | Sort-Object | Select-Object -Last 1))[0]

    $p3Calc = @{
        TotalTickets = $p3Rows.Count
        SLAMetTickets = $slaMet3
        SLABreachedTickets = $p3Rows.Count - $slaMet3
        SLACompliancePct = R1 (100.0 * $slaMet3 / $p3Rows.Count)
        AvgResolutionHours = R2 (($p3Rows | Measure-Object Hrs -Average).Average)
        EscalatedTickets = $esc3
        EscalationRatePct = R1 (100.0 * $esc3 / $p3Rows.Count)
        FirstContactResolutionPct = R1 (100.0 * $fcr3 / $p3Rows.Count)
        AvgCSAT = R2 (($p3Rows | Measure-Object CSAT -Average).Average)
        CSATTopBoxPct = R1 (100.0 * $topBox3 / $p3Rows.Count)
        AvgCSATWhenSLAMet = R2 (($p3Rows | Where-Object { $_.SLA } | Measure-Object CSAT -Average).Average)
        AvgCSATWhenSLAMissed = R2 (($p3Rows | Where-Object { -not $_.SLA } | Measure-Object CSAT -Average).Average)
        Agents = $agents.Count
    }
    $p3Literal = @{
        TotalTickets = 60; SLAMetTickets = 51; SLABreachedTickets = 9; SLACompliancePct = 85.0; AvgResolutionHours = 6.16
        EscalatedTickets = 11; EscalationRatePct = 18.3; FirstContactResolutionPct = 53.3; AvgCSAT = 4.23
        CSATTopBoxPct = 80.0; AvgCSATWhenSLAMet = 4.45; AvgCSATWhenSLAMissed = 3.00; Agents = 5
    }
    $p3KpiIssues = @()
    $p3KpiIssues += Compare-KpiNumbers $p3k $p3Calc 'p3'
    $p3KpiIssues += Compare-KpiNumbers $p3k $p3Literal 'p3 headline'
    if ([string]$p3k.MinTicketDate -ne $minDate3 -or [string]$p3k.MaxTicketDate -ne $maxDate3) { $p3KpiIssues += 'p3 ticket date range mismatch' }
    Check 'P3 headline KPI values recomputed from support_tickets.csv match kpi-summary.json and the documented figures' ($p3KpiIssues.Count -eq 0) (($p3KpiIssues | Select-Object -First 4) -join '; ')

    $targetsSeen = @{}
    foreach ($row in $p3Rows) { $targetsSeen[($row.Priority + '=' + $row.Target)] = $true }
    Check 'P3 SLA targets are Critical/High 4h, Medium 8h, Low 24h' ($targetsSeen.ContainsKey('Critical=4') -and $targetsSeen.ContainsKey('High=4') -and $targetsSeen.ContainsKey('Medium=8') -and $targetsSeen.ContainsKey('Low=24'))
    Check 'P3 ticket dates cover 5 Oct - 4 Nov 2026 (inside the Sutherland role period from Aug 2026) and every ticket date is present in DimDate' ($minDate3 -eq '2026-10-05' -and $maxDate3 -eq '2026-11-04' -and $dateSet3.ContainsKey($minDate3) -and $dateSet3.ContainsKey($maxDate3) -and @($p3Rows | Where-Object { $_.Date -lt '2026-08-01' }).Count -eq 0)

    $p3Prio = @($p3Rows | Group-Object Priority | ForEach-Object {
        $g = $_.Group
        [pscustomobject]@{
            Priority = $_.Name; Tickets = $g.Count
            SLACompliancePct = R1 (100.0 * @($g | Where-Object { $_.SLA }).Count / $g.Count)
            AvgResolutionHours = R2 (($g | Measure-Object Hrs -Average).Average)
            AvgCSAT = R2 (($g | Measure-Object CSAT -Average).Average)
        }
    })
    $p3Cat = @($p3Rows | Group-Object Category | ForEach-Object {
        $g = $_.Group
        [pscustomobject]@{
            Category = $_.Name; Tickets = $g.Count; SharePct = R1 (100.0 * $g.Count / $p3Rows.Count)
            SLACompliancePct = R1 (100.0 * @($g | Where-Object { $_.SLA }).Count / $g.Count)
            FCRPct = R1 (100.0 * @($g | Where-Object { $_.FCR }).Count / $g.Count)
            EscalationPct = R1 (100.0 * @($g | Where-Object { $_.Esc }).Count / $g.Count)
            AvgResolutionHours = R2 (($g | Measure-Object Hrs -Average).Average)
            AvgCSAT = R2 (($g | Measure-Object CSAT -Average).Average)
        }
    })
    $p3Chan = @($p3Rows | Group-Object Channel | ForEach-Object {
        $g = $_.Group
        [pscustomobject]@{
            Channel = $_.Name; Tickets = $g.Count; SharePct = R1 (100.0 * $g.Count / $p3Rows.Count)
            SLACompliancePct = R1 (100.0 * @($g | Where-Object { $_.SLA }).Count / $g.Count)
        }
    })
    $p3Day = @($p3Rows | Group-Object Date | Sort-Object Name | ForEach-Object {
        [pscustomobject]@{ Date = $_.Name; DayLabel = $_.Group[0].DayLabel; Tickets = $_.Group.Count; Escalations = @($_.Group | Where-Object { $_.Esc }).Count }
    })
    $p3BreakIssues = @()
    if (@($p3k.ByPriority).Count -ne 4) { $p3BreakIssues += 'ByPriority count' }
    foreach ($jp in @($p3k.ByPriority)) {
        $c = $p3Prio | Where-Object { $_.Priority -eq [string]$jp.Priority } | Select-Object -First 1
        if ($null -eq $c) { $p3BreakIssues += ('unknown priority ' + $jp.Priority); continue }
        if (-not (Is-Close ([double]$jp.Tickets) $c.Tickets) -or -not (Is-Close ([double]$jp.SLACompliancePct) $c.SLACompliancePct) -or -not (Is-Close ([double]$jp.AvgResolutionHours) $c.AvgResolutionHours) -or -not (Is-Close ([double]$jp.AvgCSAT) $c.AvgCSAT)) { $p3BreakIssues += ('priority ' + $c.Priority) }
    }
    if (@($p3k.ByCategory).Count -ne 10) { $p3BreakIssues += 'ByCategory count' }
    foreach ($jc in @($p3k.ByCategory)) {
        $c = $p3Cat | Where-Object { $_.Category -eq [string]$jc.Category } | Select-Object -First 1
        if ($null -eq $c) { $p3BreakIssues += ('unknown category ' + $jc.Category); continue }
        if (-not (Is-Close ([double]$jc.Tickets) $c.Tickets) -or -not (Is-Close ([double]$jc.SharePct) $c.SharePct) -or -not (Is-Close ([double]$jc.SLACompliancePct) $c.SLACompliancePct) -or -not (Is-Close ([double]$jc.FCRPct) $c.FCRPct) -or -not (Is-Close ([double]$jc.EscalationPct) $c.EscalationPct) -or -not (Is-Close ([double]$jc.AvgResolutionHours) $c.AvgResolutionHours) -or -not (Is-Close ([double]$jc.AvgCSAT) $c.AvgCSAT)) { $p3BreakIssues += ('category ' + $c.Category) }
    }
    if (@($p3k.ByChannel).Count -ne 3) { $p3BreakIssues += 'ByChannel count' }
    foreach ($jch in @($p3k.ByChannel)) {
        $c = $p3Chan | Where-Object { $_.Channel -eq [string]$jch.Channel } | Select-Object -First 1
        if ($null -eq $c) { $p3BreakIssues += ('unknown channel ' + $jch.Channel); continue }
        if (-not (Is-Close ([double]$jch.Tickets) $c.Tickets) -or -not (Is-Close ([double]$jch.SharePct) $c.SharePct) -or -not (Is-Close ([double]$jch.SLACompliancePct) $c.SLACompliancePct)) { $p3BreakIssues += ('channel ' + $c.Channel) }
    }
    if (@($p3k.ByDay).Count -ne 31) { $p3BreakIssues += 'ByDay count' }
    foreach ($jd in @($p3k.ByDay)) {
        $c = $p3Day | Where-Object { $_.Date -eq [string]$jd.Date } | Select-Object -First 1
        if ($null -eq $c) { $p3BreakIssues += ('unknown day ' + $jd.Date); continue }
        if ([string]$jd.DayLabel -ne $c.DayLabel -or -not (Is-Close ([double]$jd.Tickets) $c.Tickets) -or -not (Is-Close ([double]$jd.Escalations) $c.Escalations)) { $p3BreakIssues += ('day ' + $c.Date) }
    }
    Check 'P3 priority, issue category, channel and daily breakdowns match kpi-summary.json' ($p3BreakIssues.Count -eq 0) (($p3BreakIssues | Select-Object -First 4) -join '; ')

    $p3Readme = Get-Utf8Text (Join-Path $p3Dir 'README.md')
    $p3Case = Get-Utf8Text (Join-Path $p3Dir 'documentation\case-study.md')
    $p3DocIssues = @()
    $p3DocIssues += Get-MissingStrings $p3Readme @('85.0%', '51 of 60', '53.3%', '4.23', '18.3%', '16 measures', 'Customer Support', 'Sutherland Global Services', 'Amazon Ring', 'simulated')
    $p3DocIssues += Get-MissingStrings $p3Case @('85.0%', '51 of 60', '53.3%', '4.23', '18.3%', 'Customer Support', 'Amazon Ring', 'simulated')
    Check 'P3 README and case study contain the headline figures, support-only scope and role title' ($p3DocIssues.Count -eq 0) (($p3DocIssues | Select-Object -Unique) -join ', ')

    # =========================================================================
    Write-Section 'Documentation, repository hygiene and cross-checks'

    $rootReadmePath = Join-Path $PortfolioRoot 'README.md'
    $rootReadme = Get-Utf8Text $rootReadmePath
    $rootMissing = @(Get-MissingStrings $rootReadme @(
        '# R. Joshuah Roshan', 'actions/workflows/validate.yml/badge.svg?branch=main',
        '83.3%', '100 of 120', '$245,476', '$239,806', '+$5,670', '2.36%',
        'AED 6,425,890', '73.5%', '25 of 34', '8.8%', 'AED 1,058,600',
        '85.0%', '51 of 60', '53.3%', '4.23', '18.3%',
        'Power BI Desktop', 'Power Query', 'DAX', 'SQL Server', 'simulated', 'Test-Portfolio.ps1',
        'Data Analyst / Power BI Developer', 'Customer Support', 'Lavinstar Logistics', 'Cigisped Middle East', 'Sutherland Global Services'
    ))
    Check 'Root README has the CI badge, project headline numbers, role titles, ATS keywords and simulated-data disclosure' ($rootMissing.Count -eq 0) (($rootMissing | Select-Object -Unique) -join ', ')

    $docFiles = @(
        'README.md',
        'project-1-logistics-performance\README.md',
        'project-1-logistics-performance\documentation\case-study.md',
        'project-2-yacht-procurement\README.md',
        'project-2-yacht-procurement\documentation\case-study.md',
        'project-3-ring-support-analytics\README.md',
        'project-3-ring-support-analytics\documentation\case-study.md'
    )
    $asciiIssues = @()
    $linkIssues = @()
    foreach ($rel in $docFiles) {
        $full = Join-Path $PortfolioRoot $rel
        if (-not (Test-Path -LiteralPath $full)) { $asciiIssues += ('missing ' + $rel); continue }
        if (-not (Test-AsciiFile $full)) { $asciiIssues += $rel }
        foreach ($broken in @(Get-BrokenLocalLinks $full)) { $linkIssues += ($rel + ' -> ' + $broken) }
    }
    Check 'All READMEs and case studies are plain ASCII' ($asciiIssues.Count -eq 0) ($asciiIssues -join ', ')
    Check 'All relative Markdown links in READMEs and case studies resolve to files in the repository' ($linkIssues.Count -eq 0) (($linkIssues | Select-Object -First 5) -join '; ')

    $codeAsciiFiles = @(
        'tools\Measure-KPIs.ps1', 'tools\Test-Portfolio.ps1', 'tools\Generate-Data.ps1',
        'tools\Build-Models.ps1', 'tools\Build-Reports.ps1', '.github\workflows\validate.yml',
        'project-1-logistics-performance\power-query\Shipments_Clean.pq',
        'project-1-logistics-performance\dax\measures.dax', 'project-1-logistics-performance\sql\logistics_analysis.sql',
        'project-2-yacht-procurement\power-query\PurchaseOrders_Clean.pq',
        'project-2-yacht-procurement\dax\measures.dax', 'project-2-yacht-procurement\sql\procurement_analysis.sql',
        'project-3-ring-support-analytics\power-query\SupportTickets_Clean.pq',
        'project-3-ring-support-analytics\dax\measures.dax', 'project-3-ring-support-analytics\sql\support_analysis.sql'
    )
    $codeNonAscii = @()
    foreach ($rel in $codeAsciiFiles) {
        $full = Join-Path $PortfolioRoot $rel
        if (-not (Test-Path -LiteralPath $full)) { $codeNonAscii += ('missing ' + $rel); continue }
        if (-not (Test-AsciiFile $full)) { $codeNonAscii += $rel }
    }
    Check 'Tools, workflow, Power Query, DAX and SQL files are plain ASCII' ($codeNonAscii.Count -eq 0) ($codeNonAscii -join ', ')

    $staleHtml = @(Get-ChildItem -LiteralPath $PortfolioRoot -Recurse -File -Filter 'dashboard.html' -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\\.git\\' })
    Check 'Stale v1 dashboard.html files are not present' ($staleHtml.Count -eq 0) (($staleHtml | ForEach-Object { $_.FullName }) -join '; ')

    $ignorePath = Join-Path $PortfolioRoot '.gitignore'
    $ignoreText = ''
    $ignoreIssues = @()
    if (Test-Path -LiteralPath $ignorePath) { $ignoreText = Get-Utf8Text $ignorePath } else { $ignoreIssues += 'missing .gitignore' }
    if ($ignoreText -notmatch '(?m)^\s*\*\*/\.pbi/\s*$') { $ignoreIssues += 'missing **/.pbi/ rule' }
    if ($ignoreText -match '(?m)^\s*[^#\r\n]*(\.pbix|\.pbip|\.platform)\b') { $ignoreIssues += 'repo ignores .pbix/.pbip/.platform files' }
    Check '.gitignore ignores only local .pbi cache/editor folders and does not ignore .pbix, .pbip or .platform files' ($ignoreIssues.Count -eq 0) ($ignoreIssues -join '; ')

    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    $gitTrackedCheck = 'git not available - skipped'
    $gitTrackedPass = $true
    if ($null -ne $gitCmd) {
        $tracked = @(& git -C $PortfolioRoot ls-files 2>$null)
        if ($LASTEXITCODE -eq 0) {
            $trackedPbi = @($tracked | Where-Object { $_ -match '(^|/)\.pbi/' })
            $gitTrackedPass = ($trackedPbi.Count -eq 0)
            $gitTrackedCheck = ($trackedPbi -join ', ')
        }
    }
    Check 'No .pbi cache or editor files are tracked in git' $gitTrackedPass $gitTrackedCheck

    $measureScript = Join-Path $PortfolioRoot 'tools\Measure-KPIs.ps1'
    $shellExe = 'powershell'
    if ($null -ne (Get-Command pwsh -ErrorAction SilentlyContinue)) { $shellExe = 'pwsh' }
    $measureOutput = @(& $shellExe -NoProfile -ExecutionPolicy Bypass -File $measureScript -PortfolioRoot $PortfolioRoot -Check 2>&1)
    $measureExit = $LASTEXITCODE
    $measureDetail = (($measureOutput | ForEach-Object { [string]$_ }) | Select-Object -Last 4) -join ' | '
    Check 'tools/Measure-KPIs.ps1 -Check exits 0 (all kpi-summary.json files are current)' ($measureExit -eq 0) $measureDetail

    # =========================================================================
    Write-Section 'Summary'
    if ($script:FailureCount -eq 0) {
        Write-Host ('All ' + $script:CheckCount + ' checks passed.')
    } else {
        Write-Host ('' + $script:FailureCount + ' of ' + $script:CheckCount + ' checks failed.')
    }
} catch {
    Write-Host ''
    Write-Host ('ERROR: ' + $_.Exception.Message)
    Write-Host ($_.ScriptStackTrace)
    exit 1
}

if ($script:FailureCount -gt 0) { exit 1 }
exit 0
