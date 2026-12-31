<#
.SYNOPSIS
    Generates synchronized Power Query (.pq), DAX (measures.dax), SQL, and
    Power BI Project (PBIP: TMDL SemanticModel + PBIR Report skeleton) files
    for all three portfolio projects from one shared definition.

.NOTES
    Pure ASCII PowerShell 5.1+ compatible. UTF-8 without BOM output.
    Visual definitions (visual.json) are authored from real Power BI Desktop
    PBIR templates (see tools/Build-Visuals.ps1) and saved by Power BI Desktop.
#>
param(
    [string]$PortfolioRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $norm = $Content -replace "`r?`n", "`n"
    if (-not $norm.EndsWith("`n")) { $norm += "`n" }
    [System.IO.File]::WriteAllText($Path, $norm, $utf8NoBom)
}

function Write-Json {
    param([string]$Path, $Object, [int]$Depth = 20)
    Write-Utf8NoBom -Path $Path -Content ($Object | ConvertTo-Json -Depth $Depth)
}

function ConvertTo-TmdlExpression {
    param([string]$Expr, [string]$Indent = "`t`t`t")
    $lines = @(($Expr -replace "`r`n", "`n").Split("`n") | Where-Object { $_.Trim().Length -gt 0 })
    return (($lines | ForEach-Object { $Indent + $_.TrimEnd() }) -join "`n")
}

function New-DeterministicGuid {
    param([string]$Seed)
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $bytes = $md5.ComputeHash([System.Text.Encoding]::UTF8.GetBytes("JoshuahPortfolio:" + $Seed))
    $md5.Dispose()
    return ([Guid]::new($bytes)).ToString()
}

# Column descriptor helper: Name, Type (string|int64|double|dateTime), Fmt, Sum, Key, Hidden, SortBy, Expr (for calc col), Src
function Col($name, $type = 'string', $fmt = $null, $sum = 'none', $isKey = $false, $isHidden = $false, $sortBy = $null, $expr = $null) {
    return [pscustomobject]@{
        Name = $name; Type = $type; Fmt = $fmt; Sum = $sum; Key = $isKey
        Hidden = $isHidden; SortBy = $sortBy; Expr = $expr
    }
}

function Write-TmdlTable {
    param([string]$Path, [hashtable]$Table, [string]$TableSeed)
    $tGuid = New-DeterministicGuid ($TableSeed + ":table:" + $Table.Name)
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("table $($Table.Name)")
    [void]$sb.AppendLine("`tlineageTag: $tGuid")
    if ($Table.DataCategory) { [void]$sb.AppendLine("`tdataCategory: $($Table.DataCategory)") }
    [void]$sb.AppendLine("")

    $idx = 0
    foreach ($c in $Table.Columns) {
        $idx++
        $cGuid = New-DeterministicGuid ($TableSeed + ":col:" + $Table.Name + ":" + $c.Name)
        $cName = $c.Name
        if ($c.Name -match '[^A-Za-z0-9_]') { $cName = "'$($c.Name)'" }
        if ($c.Expr) {
            [void]$sb.AppendLine("`tcolumn ${cName} = $($c.Expr)")
        } else {
            [void]$sb.AppendLine("`tcolumn $cName")
        }
        [void]$sb.AppendLine("`t`tdataType: $($c.Type)")
        if ($c.IsHidden -or $c.Hidden) { [void]$sb.AppendLine("`t`tisHidden") }
        if ($c.Fmt) {
            $fEsc = ([string]$c.Fmt).Replace('"', '""')
            [void]$sb.AppendLine("`t`tformatString: `"$fEsc`"")
        }
        if ($c.Key) { [void]$sb.AppendLine("`t`tisKey") }
        if ($c.SortBy) { [void]$sb.AppendLine("`t`tsortByColumn: $($c.SortBy)") }
        [void]$sb.AppendLine("`t`tlineageTag: $cGuid")
        [void]$sb.AppendLine("`t`tsummarizeBy: $($c.Sum)")
        if (-not $c.Expr) {
            $src = if ($c.Src) { $c.Src } else { $c.Name }
            [void]$sb.AppendLine("`t`tsourceColumn: $src")
        }
        [void]$sb.AppendLine("")
    }

    if ($Table.Measures) {
        $mIdx = 0
        foreach ($m in $Table.Measures) {
            $mIdx++
            $mGuid = New-DeterministicGuid ($TableSeed + ":measure:" + $m.Name)
            $mName = $m.Name
            if ($m.Name -match '[^A-Za-z0-9_]') { $mName = "'$($m.Name)'" }
            $exprLines = @(($m.Expr -replace "`r`n", "`n").Split("`n") | Where-Object { $_.Trim().Length -gt 0 })
            if ($exprLines.Count -eq 1) {
                [void]$sb.AppendLine("`tmeasure ${mName} = $($exprLines[0].Trim())")
            } else {
                [void]$sb.AppendLine("`tmeasure ${mName} =")
                foreach ($ln in $exprLines) { [void]$sb.AppendLine("`t`t`t" + $ln.TrimEnd()) }
            }
            $mfEsc = ([string]$m.Format).Replace('"', '""')
            [void]$sb.AppendLine("`t`tformatString: `"$mfEsc`"")
            [void]$sb.AppendLine("`t`tlineageTag: $mGuid")
            [void]$sb.AppendLine("")
        }
    }

    if ($Table.IsMeasureTable) {
        [void]$sb.AppendLine("`tpartition $($Table.Name) = calculated")
        [void]$sb.AppendLine("`t`tmode: import")
        [void]$sb.AppendLine("`t`tsource = { 1 }")
        [void]$sb.AppendLine("")
        [void]$sb.AppendLine("`tannotation PBI_Id = $([Guid]::NewGuid().ToString('N'))")
    } else {
        [void]$sb.AppendLine("`tpartition $($Table.Name) = m")
        [void]$sb.AppendLine("`t`tmode: import")
        [void]$sb.AppendLine("`t`tsource =")
        [void]$sb.AppendLine((ConvertTo-TmdlExpression $Table.M "`t`t`t"))
        [void]$sb.AppendLine("")
        [void]$sb.AppendLine("`tannotation PBI_ResultType = Table")
    }
    Write-Utf8NoBom -Path $Path -Content $sb.ToString()
}

function New-DimDateTable {
    param([string]$CsvRelativePath)
    $m = @"
let
    Source = Csv.Document(File.Contents("$CsvRelativePath"), [Delimiter=",", Columns=8, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {{"Date", type date}, {"Year", Int64.Type}, {"Quarter", type text}, {"MonthName", type text}, {"MonthNumber", Int64.Type}, {"MonthYear", type text}, {"MonthYearSort", Int64.Type}, {"WeekOfYear", Int64.Type}}, "en-US")
in
    Typed
"@
    $cols = @(
        (Col 'Date' 'dateTime' 'yyyy-mm-dd' 'none' $true),
        (Col 'Year' 'int64' '0' 'none'),
        (Col 'Quarter' 'string' $null 'none'),
        (Col 'MonthName' 'string' $null 'none' $false $false 'MonthNumber'),
        (Col 'MonthNumber' 'int64' '0' 'none' $false $true),
        (Col 'MonthYear' 'string' $null 'none' $false $false 'MonthYearSort'),
        (Col 'MonthYearSort' 'int64' '0' 'none' $false $true),
        (Col 'WeekOfYear' 'int64' '0' 'none' $false $true)
    )
    return @{ Name = 'DimDate'; DataCategory = 'Time'; Columns = $cols; M = $m }
}

function ConvertTo-ModelM {
    # Power BI M engine requires absolute paths in File.Contents; use pDataFolder parameter for portability.
    param([string]$M)
    return ($M -replace 'File\.Contents\("data/', 'File.Contents(pDataFolder & "')
}

function Write-SemanticModel {
    param(
        [string]$ModelDir,
        [string]$DisplayName,
        [hashtable[]]$Tables,
        [array]$Relationships,
        [string]$DataFolderPath
    )
    if (Test-Path $ModelDir) { Remove-Item $ModelDir -Recurse -Force }
    New-Item -ItemType Directory -Path (Join-Path $ModelDir 'definition\tables') -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $ModelDir 'definition\cultures') -Force | Out-Null

    Write-Json (Join-Path $ModelDir '.platform') ([ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json'
        metadata = @{ type = 'SemanticModel'; displayName = $DisplayName }
        config = @{ version = '2.0'; logicalId = (New-DeterministicGuid "$DisplayName:sm:platform") }
    })
    Write-Json (Join-Path $ModelDir 'definition.pbism') ([ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/semanticModel/definitionProperties/1.0.0/schema.json'
        version = '4.2'
        settings = @{}
    })
    Write-Utf8NoBom (Join-Path $ModelDir 'definition\database.tmdl') "database`n`tcompatibilityLevel: 1567`n"
    Write-Utf8NoBom (Join-Path $ModelDir 'definition\cultures\en-US.tmdl') "cultureInfo en-US`n"

    $modelSb = New-Object System.Text.StringBuilder
    [void]$modelSb.AppendLine("model Model")
    [void]$modelSb.AppendLine("`tculture: en-US")
    [void]$modelSb.AppendLine("`tdefaultPowerBIDataSourceVersion: powerBI_V3")
    [void]$modelSb.AppendLine("`tsourceQueryCulture: en-US")
    [void]$modelSb.AppendLine("")
    [void]$modelSb.AppendLine("`tannotation PBI_ProTooling = [""DevMode"", ""TMDLView_Desktop""]")
    [void]$modelSb.AppendLine("")
    foreach ($t in $Tables) { [void]$modelSb.AppendLine("ref table $($t.Name)") }
    [void]$modelSb.AppendLine("ref expression pDataFolder")
    [void]$modelSb.AppendLine("ref cultureInfo en-US")
    Write-Utf8NoBom (Join-Path $ModelDir 'definition\model.tmdl') $modelSb.ToString()

    $normFolder = (($DataFolderPath -replace '\\', '/').TrimEnd('/')) + '/'
    $pExpr = @"
expression pDataFolder = "$normFolder" meta [IsParameterQuery=true, Type="Text", IsParameterQueryRequired=true]
	lineageTag: $(New-DeterministicGuid "$DisplayName:expr:pDataFolder")
"@
    Write-Utf8NoBom (Join-Path $ModelDir 'definition\expressions.tmdl') $pExpr

    $relSb = New-Object System.Text.StringBuilder
    $rIdx = 0
    foreach ($r in $Relationships) {
        $rIdx++
        $rGuid = New-DeterministicGuid "$DisplayName:rel:$rIdx"
        [void]$relSb.AppendLine("relationship $rGuid")
        [void]$relSb.AppendLine("`tfromColumn: $($r.From)")
        [void]$relSb.AppendLine("`ttoColumn: $($r.To)")
        [void]$relSb.AppendLine("")
    }
    Write-Utf8NoBom (Join-Path $ModelDir 'definition\relationships.tmdl') $relSb.ToString()

    foreach ($t in $Tables) {
        if ($t.ContainsKey('M') -and $t.M) { $t.M = ConvertTo-ModelM $t.M }
        Write-TmdlTable (Join-Path $ModelDir "definition\tables\$($t.Name).tmdl") $t $DisplayName
    }
}

function Write-MeasureTableTmdl {
    param([string]$TableName, [array]$Measures)
    return @{
        Name = $TableName
        IsMeasureTable = $true
        Columns = @(
            @{ Name = 'Value'; Type = 'int64'; Fmt = '0'; Sum = 'none'; Hidden = $true; Key = $false; SortBy = $null; Expr = $null; Src = '[Value]' }
        )
        Measures = $Measures
    }
}

function Write-MeasuresDaxFile {
    param([string]$Path, [string]$HeaderComment, [array]$Measures)
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine($HeaderComment)
    foreach ($m in $Measures) {
        [void]$sb.AppendLine("")
        $expr = ($m.Expr -replace "`r`n", "`n").Trim()
        [void]$sb.AppendLine("$($m.Name) =")
        [void]$sb.AppendLine($expr)
    }
    Write-Utf8NoBom $Path $sb.ToString()
}

function Write-ReportSkeleton {
    param(
        [string]$ReportDir,
        [string]$DisplayName,
        [string]$SemanticModelDirName,
        [array]$Pages  # array of @{ Name; DisplayName }
    )
    if (Test-Path $ReportDir) { Remove-Item $ReportDir -Recurse -Force }
    New-Item -ItemType Directory -Path (Join-Path $ReportDir 'definition\pages') -Force | Out-Null
    $baseThemesSrc = Join-Path $env:ProgramFiles 'Microsoft Power BI Desktop\bin\WebView2Resources\minerva\sharedresources\BaseThemes'
    if (Test-Path $baseThemesSrc) {
        $btDest = Join-Path $ReportDir 'StaticResources\SharedResources\BaseThemes'
        New-Item -ItemType Directory -Path $btDest -Force | Out-Null
        Copy-Item (Join-Path $baseThemesSrc 'CY24SU06.json') (Join-Path $btDest 'CY24SU06.json') -Force
    }

    Write-Json (Join-Path $ReportDir '.platform') ([ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json'
        metadata = @{ type = 'Report'; displayName = $DisplayName }
        config = @{ version = '2.0'; logicalId = (New-DeterministicGuid "$DisplayName:report:platform") }
    })
    Write-Json (Join-Path $ReportDir 'definition.pbir') ([ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definitionProperties/2.0.0/schema.json'
        version = '4.0'
        datasetReference = @{ byPath = @{ path = "../$SemanticModelDirName" } }
    })
    Write-Json (Join-Path $ReportDir 'definition\version.json') ([ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/versionMetadata/1.0.0/schema.json'
        version = '2.0.0'
    })
    Write-Json (Join-Path $ReportDir 'definition\report.json') ([ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/report/3.1.0/schema.json'
        themeCollection = @{
            baseTheme = @{
                name = 'CY24SU06'
                reportVersionAtImport = @{ page = '1.0.0'; report = '3.1.0'; visual = '2.3.0' }
                type = 'SharedResources'
            }
        }
        resourcePackages = @(
            @{
                name = 'SharedResources'; type = 'SharedResources'
                items = @( @{ name = 'CY24SU06'; path = 'BaseThemes/CY24SU06.json'; type = 'BaseTheme' } )
            }
        )
        settings = @{
            useStylableVisualContainerHeader = $true
            defaultDrillFilterOtherVisuals = $true
            allowChangeFilterTypes = $true
            useEnhancedTooltips = $true
        }
    })
    $pageOrder = @($Pages | ForEach-Object { $_.Name })
    $active = $pageOrder[0]
    Write-Json (Join-Path $ReportDir 'definition\pages\pages.json') ([ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/pagesMetadata/1.0.0/schema.json'
        pageOrder = $pageOrder
        activePageName = $active
    })
    foreach ($p in $Pages) {
        $pDir = Join-Path $ReportDir "definition\pages\$($p.Name)"
        New-Item -ItemType Directory -Path $pDir -Force | Out-Null
        Write-Json (Join-Path $pDir 'page.json') ([ordered]@{
            '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/page/1.0.0/schema.json'
            name = $p.Name
            displayName = $p.DisplayName
            displayOption = 'FitToPage'
            height = 810
            width = 1440
        })
    }
}

# =============================================================================
# PROJECT 1 - FREIGHT FORWARDING
# =============================================================================
$p1Root = Join-Path $PortfolioRoot 'project-1-logistics-performance'

$p1FactM = @'
let
    Source = Csv.Document(File.Contents("data/shipments.csv"), [Delimiter=",", Columns=13, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {{"ShipmentID", type text}, {"ShipmentDate", type date}, {"DeliveryDate", type date}, {"CustomerID", type text}, {"CarrierID", type text}, {"RouteID", type text}, {"ServiceType", type text}, {"WeightKG", type number}, {"Pieces", Int64.Type}, {"FreightCostUSD", type number}, {"FuelSurchargeUSD", type number}, {"ExpectedDeliveryDate", type date}, {"Status", type text}}, "en-US"),
    AddTotalCost = Table.AddColumn(Typed, "TotalCostUSD", each [FreightCostUSD] + [FuelSurchargeUSD], type number),
    AddTransitDays = Table.AddColumn(AddTotalCost, "TransitDays", each Duration.Days([DeliveryDate] - [ShipmentDate]), Int64.Type),
    AddOnTime = Table.AddColumn(AddTransitDays, "OnTimeFlag", each if [DeliveryDate] <= [ExpectedDeliveryDate] then 1 else 0, Int64.Type),
    AddDelayDays = Table.AddColumn(AddOnTime, "DelayDays", each List.Max({Duration.Days([DeliveryDate] - [ExpectedDeliveryDate]), 0}), Int64.Type),
    AddMonth = Table.AddColumn(AddDelayDays, "ShipmentMonth", each Date.StartOfMonth([ShipmentDate]), type date)
in
    AddMonth
'@

$p1FactCols = @(
    (Col 'ShipmentID' 'string' $null 'none' $true),
    (Col 'ShipmentDate' 'dateTime' 'yyyy-mm-dd' 'none'),
    (Col 'DeliveryDate' 'dateTime' 'yyyy-mm-dd' 'none'),
    (Col 'CustomerID' 'string' $null 'none' $false $true),
    (Col 'CarrierID' 'string' $null 'none' $false $true),
    (Col 'RouteID' 'string' $null 'none' $false $true),
    (Col 'ServiceType' 'string' $null 'none'),
    (Col 'WeightKG' 'double' '#,0' 'sum'),
    (Col 'Pieces' 'int64' '#,0' 'sum'),
    (Col 'FreightCostUSD' 'double' '$#,0' 'sum'),
    (Col 'FuelSurchargeUSD' 'double' '$#,0' 'sum'),
    (Col 'ExpectedDeliveryDate' 'dateTime' 'yyyy-mm-dd' 'none'),
    (Col 'Status' 'string' $null 'none'),
    (Col 'TotalCostUSD' 'double' '$#,0' 'sum'),
    (Col 'TransitDays' 'int64' '0' 'none'),
    (Col 'OnTimeFlag' 'int64' '0' 'sum' $false $true),
    (Col 'DelayDays' 'int64' '0' 'none'),
    (Col 'ShipmentMonth' 'dateTime' 'mmm yyyy' 'none')
)

$p1Measures = @(
    @{ Name = 'Total Shipments'; Format = '#,0'; Expr = 'COUNTROWS ( FactShipments )' },
    @{ Name = 'On-Time Shipments'; Format = '#,0'; Expr = 'CALCULATE ( [Total Shipments], FactShipments[OnTimeFlag] = 1 )' },
    @{ Name = 'Delayed Shipments'; Format = '#,0'; Expr = 'CALCULATE ( [Total Shipments], FactShipments[OnTimeFlag] = 0 )' },
    @{ Name = 'On-Time Delivery %'; Format = '0.0%'; Expr = 'DIVIDE ( [On-Time Shipments], [Total Shipments], 0 )' },
    @{ Name = 'Total Freight Cost (USD)'; Format = '$#,0'; Expr = 'SUM ( FactShipments[FreightCostUSD] )' },
    @{ Name = 'Total Fuel Surcharge (USD)'; Format = '$#,0'; Expr = 'SUM ( FactShipments[FuelSurchargeUSD] )' },
    @{ Name = 'Total Logistics Cost (USD)'; Format = '$#,0'; Expr = 'SUM ( FactShipments[TotalCostUSD] )' },
    @{ Name = 'Expected Cost (USD)'; Format = '$#,0'; Expr = @'
SUMX (
    FactShipments,
    FactShipments[WeightKG] * RELATED ( DimCarrier[ContractRatePerKG_USD] ) * 1.10
)
'@ },
    @{ Name = 'Cost Variance (USD)'; Format = '$#,0'; Expr = '[Total Logistics Cost (USD)] - [Expected Cost (USD)]' },
    @{ Name = 'Cost Variance %'; Format = '0.00%'; Expr = 'DIVIDE ( [Cost Variance (USD)], [Expected Cost (USD)], 0 )' },
    @{ Name = 'Avg Transit Days'; Format = '0.00'; Expr = 'AVERAGE ( FactShipments[TransitDays] )' },
    @{ Name = 'Avg Delay Days (Delayed Only)'; Format = '0.00'; Expr = 'CALCULATE ( AVERAGE ( FactShipments[DelayDays] ), FactShipments[OnTimeFlag] = 0 )' },
    @{ Name = 'Total Weight (KG)'; Format = '#,0'; Expr = 'SUM ( FactShipments[WeightKG] )' },
    @{ Name = 'Cost per KG (USD)'; Format = '$#,0.00'; Expr = 'DIVIDE ( [Total Logistics Cost (USD)], [Total Weight (KG)], 0 )' },
    @{ Name = 'Avg Cost per Shipment (USD)'; Format = '$#,0.00'; Expr = 'DIVIDE ( [Total Logistics Cost (USD)], [Total Shipments], 0 )' },
    @{ Name = 'OTD Target %'; Format = '0.0%'; Expr = '0.90' },
    @{ Name = 'Cost per KG Target'; Format = '$#,0.00'; Expr = 'DIVIDE ( [Expected Cost (USD)], [Total Weight (KG)], 0 )' }
)

Write-Utf8NoBom (Join-Path $p1Root 'power-query\Shipments_Clean.pq') @"
/* Power Query (M) - Shipments Clean & Enrich (matches FactShipments partition in PBIP)
   Uses parameter pDataFolder (folder path ending in / or \ pointing to the project's data folder).
   Benchmark expected cost (in DAX Expected Cost (USD)) = WeightKG * ContractRatePerKG_USD * 1.10
*/
$(ConvertTo-ModelM $p1FactM)
"@

$p1Tables = @(
    @{ Name = 'DimDate'; DataCategory = 'Time'; Columns = (New-DimDateTable 'data/date_dimension.csv').Columns; M = (New-DimDateTable 'data/date_dimension.csv').M },
    @{
        Name = 'DimCustomer'; DataCategory = $null
        Columns = @(
            (Col 'CustomerID' 'string' $null 'none' $true), (Col 'CustomerName' 'string'), (Col 'Industry' 'string'),
            (Col 'City' 'string'), (Col 'Country' 'string'), (Col 'AccountManager' 'string')
        )
        M = @'
let
    Source = Csv.Document(File.Contents("data/customers.csv"), [Delimiter=",", Columns=6, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {{"CustomerID", type text}, {"CustomerName", type text}, {"Industry", type text}, {"City", type text}, {"Country", type text}, {"AccountManager", type text}}, "en-US")
in
    Typed
'@
    },
    @{
        Name = 'DimCarrier'; DataCategory = $null
        Columns = @(
            (Col 'CarrierID' 'string' $null 'none' $true), (Col 'CarrierName' 'string'), (Col 'Mode' 'string'),
            (Col 'ContractRatePerKG_USD' 'double' '$#,0.00' 'none'), (Col 'Region' 'string')
        )
        M = @'
let
    Source = Csv.Document(File.Contents("data/carriers.csv"), [Delimiter=",", Columns=5, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {{"CarrierID", type text}, {"CarrierName", type text}, {"Mode", type text}, {"ContractRatePerKG_USD", type number}, {"Region", type text}}, "en-US")
in
    Typed
'@
    },
    @{
        Name = 'DimRoute'; DataCategory = $null
        Columns = @(
            (Col 'RouteID' 'string' $null 'none' $true), (Col 'Origin' 'string'), (Col 'Destination' 'string'),
            (Col 'DistanceKM' 'int64' '#,0' 'none'), (Col 'StandardTransitDays' 'int64' '0' 'none'), (Col 'Lane' 'string'),
            (Col 'RouteLabel' 'string' $null 'none' $false $false $null 'DimRoute[Origin] & " - " & DimRoute[Destination]')
        )
        M = @'
let
    Source = Csv.Document(File.Contents("data/routes.csv"), [Delimiter=",", Columns=6, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {{"RouteID", type text}, {"Origin", type text}, {"Destination", type text}, {"DistanceKM", Int64.Type}, {"StandardTransitDays", Int64.Type}, {"Lane", type text}}, "en-US")
in
    Typed
'@
    },
    @{ Name = 'FactShipments'; DataCategory = $null; Columns = $p1FactCols; M = $p1FactM },
    (Write-MeasureTableTmdl '_Measures' $p1Measures)
)

Write-SemanticModel (Join-Path $p1Root 'FreightForwarding.SemanticModel') 'FreightForwarding' $p1Tables @(
    @{ From = 'FactShipments.ShipmentDate'; To = 'DimDate.Date' },
    @{ From = 'FactShipments.CustomerID'; To = 'DimCustomer.CustomerID' },
    @{ From = 'FactShipments.CarrierID'; To = 'DimCarrier.CarrierID' },
    @{ From = 'FactShipments.RouteID'; To = 'DimRoute.RouteID' }
) (Join-Path $p1Root 'data')
$p1Pages = @(
    @{ Name = 'Overview'; DisplayName = 'Executive Overview' },
    @{ Name = 'CarrierLanes'; DisplayName = 'Carrier & Lane Performance' },
    @{ Name = 'CostAnalysis'; DisplayName = 'Cost & Variance Analysis' }
)
Write-ReportSkeleton (Join-Path $p1Root 'FreightForwarding.Report') 'FreightForwarding' 'FreightForwarding.SemanticModel' $p1Pages
Write-Json (Join-Path $p1Root 'FreightForwarding.pbip') ([ordered]@{
    '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/pbip/pbipProperties/1.0.0/schema.json'
    version = '1.0'
    artifacts = @( @{ report = @{ path = 'FreightForwarding.Report' } } )
    settings = @{ enableAutoRecovery = $false }
})
Write-MeasuresDaxFile (Join-Path $p1Root 'dax\measures.dax') "-- DAX Measures: Freight Forwarding Operations & Delivery Performance`n-- Identical to FreightForwarding.SemanticModel/definition/tables/_Measures.tmdl`n-- Benchmark: Expected Cost = WeightKG * ContractRatePerKG_USD * 1.10 (freight + 10% fuel benchmark)" $p1Measures

# =============================================================================
# PROJECT 2 - YACHT PROCUREMENT
# =============================================================================
$p2Root = Join-Path $PortfolioRoot 'project-2-yacht-procurement'
$p2FactM = @'
let
    Source = Csv.Document(File.Contents("data/purchase_orders.csv"), [Delimiter=",", Columns=13, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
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
'@

$p2FactCols = @(
    (Col 'POID' 'string' $null 'none' $true),
    (Col 'PODate' 'dateTime' 'yyyy-mm-dd' 'none'),
    (Col 'ExpectedDate' 'dateTime' 'yyyy-mm-dd' 'none'),
    (Col 'ReceivedDate' 'dateTime' 'yyyy-mm-dd' 'none'),
    (Col 'SupplierID' 'string' $null 'none' $false $true),
    (Col 'PartID' 'string' $null 'none' $false $true),
    (Col 'YachtProject' 'string' $null 'none'),
    (Col 'QtyOrdered' 'int64' '#,0' 'sum'),
    (Col 'QtyReceived' 'int64' '#,0' 'sum'),
    (Col 'UnitCostAED' 'double' '#,0' 'sum'),
    (Col 'FreightAED' 'double' '#,0' 'sum'),
    (Col 'Status' 'string' $null 'none'),
    (Col 'Currency' 'string' $null 'none'),
    (Col 'TotalPOValueAED' 'double' '#,0' 'sum'),
    (Col 'ActualLeadTimeDays' 'int64' '0.0' 'none'),
    (Col 'PlannedLeadTimeDays' 'int64' '0.0' 'none'),
    (Col 'ReceivedPOFlag' 'int64' '0' 'sum' $false $true),
    (Col 'OnTimeFlag' 'int64' '0' 'sum' $false $true),
    (Col 'ShortReceiptFlag' 'int64' '0' 'sum' $false $true),
    (Col 'POMonth' 'dateTime' 'mmm yyyy' 'none')
)

$p2Measures = @(
    @{ Name = 'Total POs'; Format = '#,0'; Expr = 'COUNTROWS ( FactPO )' },
    @{ Name = 'Received POs'; Format = '#,0'; Expr = 'CALCULATE ( [Total POs], FactPO[ReceivedPOFlag] = 1 )' },
    @{ Name = 'Open POs'; Format = '#,0'; Expr = '[Total POs] - [Received POs]' },
    @{ Name = 'Total Spend (AED)'; Format = '#,0'; Expr = 'SUM ( FactPO[TotalPOValueAED] )' },
    @{ Name = 'Total Freight (AED)'; Format = '#,0'; Expr = 'SUM ( FactPO[FreightAED] )' },
    @{ Name = 'Avg PO Value (AED)'; Format = '#,0'; Expr = 'DIVIDE ( [Total Spend (AED)], [Total POs], 0 )' },
    @{ Name = 'On-Time POs'; Format = '#,0'; Expr = 'CALCULATE ( [Total POs], FactPO[OnTimeFlag] = 1 )' },
    @{ Name = 'On-Time PO %'; Format = '0.0%'; Expr = 'DIVIDE ( [On-Time POs], [Received POs], 0 )' },
    @{ Name = 'Short Receipts'; Format = '#,0'; Expr = 'CALCULATE ( [Total POs], FactPO[ShortReceiptFlag] = 1 )' },
    @{ Name = 'Short Receipt %'; Format = '0.0%'; Expr = 'DIVIDE ( [Short Receipts], [Received POs], 0 )' },
    @{ Name = 'Avg Actual Lead Time (Days)'; Format = '0.0'; Expr = 'AVERAGEX ( FactPO, FactPO[ActualLeadTimeDays] )' },
    @{ Name = 'Avg Planned Lead Time (Days)'; Format = '0.0'; Expr = 'CALCULATE ( AVERAGEX ( FactPO, FactPO[PlannedLeadTimeDays] ), FactPO[ReceivedPOFlag] = 1 )' },
    @{ Name = 'Lead Time Variance (Days)'; Format = '+0.00;-0.00;0.00'; Expr = '[Avg Actual Lead Time (Days)] - [Avg Planned Lead Time (Days)]' },
    @{ Name = 'Inventory Value (AED)'; Format = '#,0'; Expr = 'SUMX ( DimPart, DimPart[StockOnHand] * DimPart[StdUnitCostAED] )' },
    @{ Name = 'Stock-Out Parts'; Format = '#,0'; Expr = 'CALCULATE ( COUNTROWS ( DimPart ), DimPart[StockOnHand] = 0 )' },
    @{ Name = 'Below Reorder Parts'; Format = '#,0'; Expr = 'CALCULATE ( COUNTROWS ( DimPart ), DimPart[StockOnHand] <= DimPart[ReorderPoint] )' },
    @{ Name = 'Stocked Parts'; Format = '#,0'; Expr = 'COUNTROWS ( DimPart )' },
    @{ Name = 'Stock On Hand'; Format = '#,0'; Expr = 'SUM ( DimPart[StockOnHand] )' },
    @{ Name = 'Reorder Point'; Format = '#,0'; Expr = 'SUM ( DimPart[ReorderPoint] )' },
    @{ Name = 'OTD Target %'; Format = '0.0%'; Expr = '0.90' }
)

Write-Utf8NoBom (Join-Path $p2Root 'power-query\PurchaseOrders_Clean.pq') @"
/* Power Query (M) - Purchase Orders Clean & Enrich (matches FactPO partition in PBIP)
   Uses parameter pDataFolder (folder path ending in / or \ pointing to the project's data folder).
   Open POs (ReceivedDate = null) are excluded from On-Time % and Short Receipt % denominators.
*/
$(ConvertTo-ModelM $p2FactM)
"@

$p2Tables = @(
    @{ Name = 'DimDate'; DataCategory = 'Time'; Columns = (New-DimDateTable 'data/date_dimension.csv').Columns; M = (New-DimDateTable 'data/date_dimension.csv').M },
    @{
        Name = 'DimSupplier'; DataCategory = $null
        Columns = @(
            (Col 'SupplierID' 'string' $null 'none' $true), (Col 'SupplierName' 'string'), (Col 'Country' 'string'),
            (Col 'Category' 'string'), (Col 'LeadTimeDaysStd' 'int64' '0' 'none'), (Col 'ContactEmail' 'string')
        )
        M = @'
let
    Source = Csv.Document(File.Contents("data/suppliers.csv"), [Delimiter=",", Columns=6, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {{"SupplierID", type text}, {"SupplierName", type text}, {"Country", type text}, {"Category", type text}, {"LeadTimeDaysStd", Int64.Type}, {"ContactEmail", type text}}, "en-US")
in
    Typed
'@
    },
    @{
        Name = 'DimPart'; DataCategory = $null
        Columns = @(
            (Col 'PartID' 'string' $null 'none' $true), (Col 'PartName' 'string'), (Col 'Category' 'string'),
            (Col 'UOM' 'string'), (Col 'StdUnitCostAED' 'double' '#,0' 'sum'), (Col 'ReorderPoint' 'int64' '#,0' 'sum'),
            (Col 'StockOnHand' 'int64' '#,0' 'sum'), (Col 'StockOnOrder' 'int64' '#,0' 'sum'),
            (Col 'InventoryRisk' 'string' $null 'none' $false $false $null 'IF ( DimPart[StockOnHand] = 0, "Stock-Out", IF ( DimPart[StockOnHand] <= DimPart[ReorderPoint], "Below Reorder Point", "Healthy" ) )')
        )
        M = @'
let
    Source = Csv.Document(File.Contents("data/parts_inventory.csv"), [Delimiter=",", Columns=8, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {{"PartID", type text}, {"PartName", type text}, {"Category", type text}, {"UOM", type text}, {"StdUnitCostAED", type number}, {"ReorderPoint", Int64.Type}, {"StockOnHand", Int64.Type}, {"StockOnOrder", Int64.Type}}, "en-US")
in
    Typed
'@
    },
    @{ Name = 'FactPO'; DataCategory = $null; Columns = $p2FactCols; M = $p2FactM },
    (Write-MeasureTableTmdl '_Measures' $p2Measures)
)
# Keep DimPart.InventoryRisk simple ASCII IF formula - rewrite column cleanly below after generation fix
$p2Tables[2].Columns[8] = (Col 'InventoryRisk' 'string' $null 'none' $false $false $null 'IF ( DimPart[StockOnHand] = 0, "Stock-Out", IF ( DimPart[StockOnHand] <= DimPart[ReorderPoint], "Below Reorder Point", "Healthy" ) )')

Write-SemanticModel (Join-Path $p2Root 'YachtProcurement.SemanticModel') 'YachtProcurement' $p2Tables @(
    @{ From = 'FactPO.PODate'; To = 'DimDate.Date' },
    @{ From = 'FactPO.SupplierID'; To = 'DimSupplier.SupplierID' },
    @{ From = 'FactPO.PartID'; To = 'DimPart.PartID' }
) (Join-Path $p2Root 'data')
$p2Pages = @(
    @{ Name = 'Overview'; DisplayName = 'Procurement Overview' },
    @{ Name = 'SupplierScorecard'; DisplayName = 'Supplier Scorecard' },
    @{ Name = 'InventoryRisk'; DisplayName = 'Inventory Risk & Stock' }
)
Write-ReportSkeleton (Join-Path $p2Root 'YachtProcurement.Report') 'YachtProcurement' 'YachtProcurement.SemanticModel' $p2Pages
Write-Json (Join-Path $p2Root 'YachtProcurement.pbip') ([ordered]@{
    '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/pbip/pbipProperties/1.0.0/schema.json'
    version = '1.0'
    artifacts = @( @{ report = @{ path = 'YachtProcurement.Report' } } )
    settings = @{ enableAutoRecovery = $false }
})
Write-MeasuresDaxFile (Join-Path $p2Root 'dax\measures.dax') "-- DAX Measures: Yacht Export & Import Procurement and Supply Chain Analytics`n-- Identical to YachtProcurement.SemanticModel/definition/tables/_Measures.tmdl`n-- On-Time PO % and Short Receipt % denominators use Received POs (excludes Open POs)" $p2Measures

# =============================================================================
# PROJECT 3 - RING SUPPORT ANALYTICS
# =============================================================================
$p3Root = Join-Path $PortfolioRoot 'project-3-ring-support-analytics'
$p3FactM = @'
let
    Source = Csv.Document(File.Contents("data/support_tickets.csv"), [Delimiter=",", Columns=13, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {{"TicketID", type text}, {"CreatedDate", type datetime}, {"ResolvedDate", type datetime}, {"AgentID", type text}, {"Channel", type text}, {"Product", type text}, {"IssueCategory", type text}, {"Priority", type text}, {"Status", type text}, {"ResolutionHours", type number}, {"CSAT", Int64.Type}, {"Escalated", type text}, {"FirstContactResolution", type text}}, "en-US"),
    AddCreatedDateOnly = Table.AddColumn(Typed, "CreatedDateOnly", each Date.From([CreatedDate]), type date),
    AddCreatedHour = Table.AddColumn(AddCreatedDateOnly, "CreatedHour", each Time.Hour(Time.From([CreatedDate])), Int64.Type),
    AddCSATFlag = Table.AddColumn(AddCreatedHour, "CSATFlag", each if [CSAT] >= 4 then 1 else 0, Int64.Type),
    AddEscFlag = Table.AddColumn(AddCSATFlag, "EscalatedFlag", each if [Escalated] = "Yes" then 1 else 0, Int64.Type),
    AddFCRFlag = Table.AddColumn(AddEscFlag, "FCRFlag", each if [FirstContactResolution] = "Yes" then 1 else 0, Int64.Type),
    AddSLATargetHours = Table.AddColumn(AddFCRFlag, "SLATargetHours", each if [Priority] = "Critical" or [Priority] = "High" then 4 else if [Priority] = "Medium" then 8 else 24, Int64.Type),
    AddSLAMetFlag = Table.AddColumn(AddSLATargetHours, "SLAMetFlag", each if [ResolutionHours] <= [SLATargetHours] then 1 else 0, Int64.Type)
in
    AddSLAMetFlag
'@

$p3FactCols = @(
    (Col 'TicketID' 'string' $null 'none' $true),
    (Col 'CreatedDate' 'dateTime' 'yyyy-mm-dd hh:nn' 'none'),
    (Col 'ResolvedDate' 'dateTime' 'yyyy-mm-dd hh:nn' 'none'),
    (Col 'AgentID' 'string' $null 'none' $false $true),
    (Col 'Channel' 'string' $null 'none'),
    (Col 'Product' 'string' $null 'none'),
    (Col 'IssueCategory' 'string' $null 'none'),
    (Col 'Priority' 'string' $null 'none'),
    (Col 'Status' 'string' $null 'none'),
    (Col 'ResolutionHours' 'double' '0.00' 'sum'),
    (Col 'CSAT' 'int64' '0' 'sum'),
    (Col 'Escalated' 'string' $null 'none'),
    (Col 'FirstContactResolution' 'string' $null 'none'),
    (Col 'CreatedDateOnly' 'dateTime' 'yyyy-mm-dd' 'none' $false $true),
    (Col 'CreatedHour' 'int64' '0' 'none'),
    (Col 'CSATFlag' 'int64' '0' 'sum' $false $true),
    (Col 'EscalatedFlag' 'int64' '0' 'sum' $false $true),
    (Col 'FCRFlag' 'int64' '0' 'sum' $false $true),
    (Col 'SLATargetHours' 'int64' '0' 'none'),
    (Col 'SLAMetFlag' 'int64' '0' 'sum' $false $true)
)

$p3Measures = @(
    @{ Name = 'Total Tickets'; Format = '#,0'; Expr = 'COUNTROWS ( FactTickets )' },
    @{ Name = 'Resolved Tickets'; Format = '#,0'; Expr = 'CALCULATE ( [Total Tickets], FactTickets[Status] = "Resolved" )' },
    @{ Name = 'SLA Met Tickets'; Format = '#,0'; Expr = 'CALCULATE ( [Total Tickets], FactTickets[SLAMetFlag] = 1 )' },
    @{ Name = 'SLA Breached Tickets'; Format = '#,0'; Expr = '[Total Tickets] - [SLA Met Tickets]' },
    @{ Name = 'SLA Compliance %'; Format = '0.0%'; Expr = 'DIVIDE ( [SLA Met Tickets], [Total Tickets], 0 )' },
    @{ Name = 'Avg Resolution Hours'; Format = '0.00'; Expr = 'AVERAGE ( FactTickets[ResolutionHours] )' },
    @{ Name = 'Escalated Tickets'; Format = '#,0'; Expr = 'CALCULATE ( [Total Tickets], FactTickets[EscalatedFlag] = 1 )' },
    @{ Name = 'Escalation Rate %'; Format = '0.0%'; Expr = 'DIVIDE ( [Escalated Tickets], [Total Tickets], 0 )' },
    @{ Name = 'FCR Tickets'; Format = '#,0'; Expr = 'CALCULATE ( [Total Tickets], FactTickets[FCRFlag] = 1 )' },
    @{ Name = 'First Contact Resolution %'; Format = '0.0%'; Expr = 'DIVIDE ( [FCR Tickets], [Total Tickets], 0 )' },
    @{ Name = 'Avg CSAT'; Format = '0.00'; Expr = 'AVERAGE ( FactTickets[CSAT] )' },
    @{ Name = 'CSAT Top Box % (4-5)'; Format = '0.0%'; Expr = 'DIVIDE ( CALCULATE ( [Total Tickets], FactTickets[CSATFlag] = 1 ), [Total Tickets], 0 )' },
    @{ Name = 'Avg CSAT When SLA Met'; Format = '0.00'; Expr = 'CALCULATE ( [Avg CSAT], FactTickets[SLAMetFlag] = 1 )' },
    @{ Name = 'Avg CSAT When SLA Missed'; Format = '0.00'; Expr = 'CALCULATE ( [Avg CSAT], FactTickets[SLAMetFlag] = 0 )' },
    @{ Name = 'Tickets per Active Day'; Format = '0.00'; Expr = 'DIVIDE ( [Total Tickets], DISTINCTCOUNT ( FactTickets[CreatedDateOnly] ), 0 )' },
    @{ Name = 'SLA Target %'; Format = '0.0%'; Expr = '0.90' }
)

Write-Utf8NoBom (Join-Path $p3Root 'power-query\SupportTickets_Clean.pq') @"
/* Power Query (M) - Ring Support Tickets Clean & Enrich (matches FactTickets partition in PBIP)
   Uses parameter pDataFolder (folder path ending in / or \ pointing to the project's data folder).
   SLA targets: Critical/High = 4h, Medium = 8h, Low = 24h.
   Escalated = Yes => FirstContactResolution = No (enforced in generator and verified in tests).
*/
$(ConvertTo-ModelM $p3FactM)
"@

$p3Tables = @(
    @{ Name = 'DimDate'; DataCategory = 'Time'; Columns = (New-DimDateTable 'data/date_dimension.csv').Columns; M = (New-DimDateTable 'data/date_dimension.csv').M },
    @{
        Name = 'DimAgent'; DataCategory = $null
        Columns = @(
            (Col 'AgentID' 'string' $null 'none' $true), (Col 'AgentName' 'string'), (Col 'Team' 'string'),
            (Col 'Shift' 'string'), (Col 'Location' 'string')
        )
        M = @'
let
    Source = Csv.Document(File.Contents("data/agents.csv"), [Delimiter=",", Columns=5, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {{"AgentID", type text}, {"AgentName", type text}, {"Team", type text}, {"Shift", type text}, {"Location", type text}}, "en-US")
in
    Typed
'@
    },
    @{ Name = 'FactTickets'; DataCategory = $null; Columns = $p3FactCols; M = $p3FactM },
    (Write-MeasureTableTmdl '_Measures' $p3Measures)
)

Write-SemanticModel (Join-Path $p3Root 'RingSupportAnalytics.SemanticModel') 'RingSupportAnalytics' $p3Tables @(
    @{ From = 'FactTickets.CreatedDateOnly'; To = 'DimDate.Date' },
    @{ From = 'FactTickets.AgentID'; To = 'DimAgent.AgentID' }
) (Join-Path $p3Root 'data')
$p3Pages = @(
    @{ Name = 'Overview'; DisplayName = 'Support Operations Overview' },
    @{ Name = 'IssueDrivers'; DisplayName = 'Issue Drivers & Pareto' },
    @{ Name = 'AgentPerformance'; DisplayName = 'Agent & Channel Performance' }
)
Write-ReportSkeleton (Join-Path $p3Root 'RingSupportAnalytics.Report') 'RingSupportAnalytics' 'RingSupportAnalytics.SemanticModel' $p3Pages
Write-Json (Join-Path $p3Root 'RingSupportAnalytics.pbip') ([ordered]@{
    '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/pbip/pbipProperties/1.0.0/schema.json'
    version = '1.0'
    artifacts = @( @{ report = @{ path = 'RingSupportAnalytics.Report' } } )
    settings = @{ enableAutoRecovery = $false }
})
Write-MeasuresDaxFile (Join-Path $p3Root 'dax\measures.dax') "-- DAX Measures: Amazon Ring Customer Support Operations Analytics`n-- Identical to RingSupportAnalytics.SemanticModel/definition/tables/_Measures.tmdl" $p3Measures

Write-Output 'Generated .pq, measures.dax, TMDL semantic models and PBIP skeletons for all 3 projects.'
