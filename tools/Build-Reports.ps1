<#
.SYNOPSIS
    Builds native PBIR report pages (visual.json) and brand theme overrides
    for all three portfolio projects after Build-Models.ps1 creates the skeletons.

.NOTES
    Pure ASCII, Windows PowerShell 5.1 compatible.
    Writes UTF-8 JSON without BOM. Does not emit filterConfig on visuals.
    Canvas: 1440 x 810 (FitToPage), margin 16px, 12-16px gutters.
    Brand palette: navy #1F4E79, blue #2E75B6, teal #00A3A3, amber #F2A900, orange #E46C0A.
#>
param(
    [string]$PortfolioRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$script:utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$script:schemaVis = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/visualContainer/2.16.0/schema.json'
$script:schemaPage = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/page/1.0.0/schema.json'

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $norm = $Content -replace "`r?`n", "`n"
    if (-not $norm.EndsWith("`n")) { $norm += "`n" }
    [System.IO.File]::WriteAllText($Path, $norm, $script:utf8NoBom)
}

function Write-JsonFile {
    param([string]$Path, $Obj)
    Write-Utf8NoBom -Path $Path -Content ($Obj | ConvertTo-Json -Depth 40)
}

# ---------- Literal expression helpers (PBIR DataView format values) ----------
function New-LitExpr {
    param([string]$Value)
    return @{ expr = @{ Literal = @{ Value = $Value } } }
}
function LitBool {
    param([bool]$B)
    if ($B) { return (New-LitExpr 'true') }
    return (New-LitExpr 'false')
}
function LitNum {
    param([double]$N)
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    return (New-LitExpr ($N.ToString($inv) + 'D'))
}
function LitText {
    param([string]$Text)
    $esc = $Text.Replace("'", "''")
    return (New-LitExpr ("'" + $esc + "'"))
}
function SolidColor {
    param([string]$Hex)
    return @{ solid = @{ color = (New-LitExpr ("'" + $Hex + "'")) } }
}

# ---------- Field projections ----------
function MeasureProj {
    param([string]$Name, [string]$Label = $null)
    $p = [ordered]@{
        field = [ordered]@{
            Measure = [ordered]@{
                Expression = [ordered]@{ SourceRef = [ordered]@{ Entity = '_Measures' } }
                Property = $Name
            }
        }
        queryRef = "_Measures.$Name"
        nativeQueryRef = $Name
    }
    if ($Label) { $p['displayName'] = $Label }
    return $p
}

function MeasureFieldExpr {
    param([string]$Name)
    return [ordered]@{
        Measure = [ordered]@{
            Expression = [ordered]@{ SourceRef = [ordered]@{ Entity = '_Measures' } }
            Property = $Name
        }
    }
}

function ColumnProj {
    param([string]$Table, [string]$Col, [string]$Label = $null, [bool]$SetActive = $false, [bool]$Active = $true)
    $p = [ordered]@{
        field = [ordered]@{
            Column = [ordered]@{
                Expression = [ordered]@{ SourceRef = [ordered]@{ Entity = $Table } }
                Property = $Col
            }
        }
        queryRef = "$Table.$Col"
        nativeQueryRef = $Col
    }
    if ($SetActive) { $p['active'] = $Active }
    if ($Label) { $p['displayName'] = $Label }
    return $p
}

function New-VisualId {
    param([string]$Seed)
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $bytes = $md5.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Seed))
    $md5.Dispose()
    $hex = -join ($bytes | ForEach-Object { $_.ToString('x2') })
    return $hex.Substring(0, 20)
}

# ---------- Panel chrome (title / background / border on visualContainerObjects) ----------
function Get-PanelChrome {
    param([string]$Title, [bool]$ShowTitle = $true)
    $titleProps = [ordered]@{ show = (LitBool $ShowTitle) }
    if ($ShowTitle) {
        $titleProps['text'] = (LitText $Title)
        $titleProps['alignment'] = (LitText 'left')
        $titleProps['bold'] = (LitBool $true)
        $titleProps['fontSize'] = (LitNum 12)
        $titleProps['fontColor'] = (SolidColor '#1F4E79')
    }
    return [ordered]@{
        title = @(@{ properties = $titleProps })
        background = @(@{ properties = [ordered]@{
            show = (LitBool $true)
            color = (SolidColor '#FFFFFF')
            transparency = (LitNum 0)
        } })
        border = @(@{ properties = [ordered]@{
            show = (LitBool $true)
            color = (SolidColor '#D6DCE4')
            width = (LitNum 1)
            radius = (LitNum 8)
        } })
    }
}

function New-VisualShell {
    param([string]$Seed, [string]$Type, [int]$X, [int]$Y, [int]$W, [int]$H, [int]$Z)
    return [ordered]@{
        '$schema' = $script:schemaVis
        name = (New-VisualId $Seed)
        position = [ordered]@{
            x = $X
            y = $Y
            z = $Z
            width = $W
            height = $H
            tabOrder = $Z
        }
        visual = [ordered]@{
            visualType = $Type
            drillFilterOtherVisuals = $true
        }
    }
}

# ---------- Visual builders ----------
function New-CardVisual {
    param([string]$Seed, [int]$X, [int]$Y, [int]$W, [int]$H, [int]$Z, [string]$MeasureName, [string]$AccentHex = '#1F4E79')
    $v = New-VisualShell -Seed $Seed -Type 'cardVisual' -X $X -Y $Y -W $W -H $H -Z $Z
    $v.visual['query'] = [ordered]@{
        queryState = [ordered]@{
            Data = [ordered]@{ projections = @((MeasureProj $MeasureName)) }
        }
    }
    $sel = @{ id = 'default' }
    $v.visual['objects'] = [ordered]@{
        divider = @(@{ properties = @{ show = (LitBool $false) }; selector = $sel })
        value = @(@{ properties = [ordered]@{
            fontSize = (LitNum 22)
            bold = (LitBool $true)
            fontColor = (SolidColor $AccentHex)
            labelDisplayUnits = (LitNum 1)
        }; selector = $sel })
        label = @(@{ properties = [ordered]@{
            fontSize = (LitNum 11)
            fontColor = (SolidColor '#595959')
            textWrap = (LitBool $true)
        }; selector = $sel })
    }
    $v.visual['visualContainerObjects'] = (Get-PanelChrome -Title $MeasureName -ShowTitle $false)
    return $v
}

function New-ChartVisual {
    param(
        [string]$Seed,
        [ValidateSet('clusteredBarChart','clusteredColumnChart','lineChart','donutChart')]
        [string]$Type,
        [int]$X, [int]$Y, [int]$W, [int]$H, [int]$Z,
        [string]$Title,
        [hashtable]$CatProj,
        [string]$MeasureName,
        [bool]$ShowLabels = $true,
        [int]$LabelSize = 10,
        [bool]$StartZero = $true,
        [Nullable[double]]$ValueEnd = $null,
        [string]$BarColor = $null,
        [string]$SortByMeasure = $null,
        [ValidateSet('Descending','Ascending')]
        [string]$SortDir = 'Descending'
    )
    $v = New-VisualShell -Seed $Seed -Type $Type -X $X -Y $Y -W $W -H $H -Z $Z

    $catRole = 'Category'
    $catProjFull = ColumnProj -Table $CatProj.t -Col $CatProj.f -Label $null -SetActive $true -Active $true
    $qs = [ordered]@{}
    $qs[$catRole] = [ordered]@{ projections = @($catProjFull) }
    $qs['Y'] = [ordered]@{ projections = @((MeasureProj $MeasureName)) }
    $query = [ordered]@{ queryState = $qs }
    if ($SortByMeasure) {
        $query['sortDefinition'] = [ordered]@{
            sort = @(@{
                field = (MeasureFieldExpr $SortByMeasure)
                direction = $SortDir
            })
            isDefaultSort = $true
        }
    }
    $v.visual['query'] = $query

    $objs = [ordered]@{}
    $isDonut = ($Type -eq 'donutChart')
    $showLegend = $isDonut
    if (-not $isDonut) {
        $objs['categoryAxis'] = @(@{ properties = [ordered]@{
            show = (LitBool $true)
            fontSize = (LitNum 10)
            showAxisTitle = (LitBool $false)
        } })
        $vaProps = [ordered]@{
            show = (LitBool $true)
            fontSize = (LitNum 10)
            showAxisTitle = (LitBool $false)
        }
        if ($StartZero) { $vaProps['start'] = (LitNum 0) }
        if ($null -ne $ValueEnd) { $vaProps['end'] = (LitNum $ValueEnd) }
        $objs['valueAxis'] = @(@{ properties = $vaProps })
    }
    $legProps = [ordered]@{
        show = (LitBool $showLegend)
        fontSize = (LitNum 10)
        showTitle = (LitBool $false)
    }
    if ($isDonut) { $legProps['position'] = (LitText 'BottomCenter') }
    $objs['legend'] = @(@{ properties = $legProps })
    if ($isDonut) {
        $objs['labels'] = @(@{ properties = [ordered]@{
            show = (LitBool $ShowLabels)
            fontSize = (LitNum $LabelSize)
            color = (SolidColor '#333333')
            labelStyle = (LitText 'Percent of total')
            percentageLabelPrecision = (LitNum 1)
            labelDisplayUnits = (LitNum 1)
        } })
    } else {
        $objs['labels'] = @(@{ properties = [ordered]@{
            show = (LitBool $ShowLabels)
            fontSize = (LitNum $LabelSize)
            color = (SolidColor '#333333')
            labelDisplayUnits = (LitNum 1)
        } })
    }
    if ($BarColor) {
        $objs['dataPoint'] = @(@{ properties = @{ fill = (SolidColor $BarColor) } })
    }
    $v.visual['objects'] = $objs
    $v.visual['visualContainerObjects'] = (Get-PanelChrome -Title $Title -ShowTitle $true)
    return $v
}

function New-TableVisual {
    param(
        [string]$Seed,
        [int]$X, [int]$Y, [int]$W, [int]$H, [int]$Z,
        [string]$Title,
        [array]$Projections,
        [string]$SortByMeasure = $null,
        [ValidateSet('Descending','Ascending')]
        [string]$SortDir = 'Descending'
    )
    $v = New-VisualShell -Seed $Seed -Type 'tableEx' -X $X -Y $Y -W $W -H $H -Z $Z
    $query = [ordered]@{
        queryState = [ordered]@{
            Values = [ordered]@{ projections = $Projections }
        }
    }
    if ($SortByMeasure) {
        $query['sortDefinition'] = [ordered]@{
            sort = @(@{
                field = (MeasureFieldExpr $SortByMeasure)
                direction = $SortDir
            })
            isDefaultSort = $true
        }
    }
    $v.visual['query'] = $query
    $v.visual['visualContainerObjects'] = (Get-PanelChrome -Title $Title -ShowTitle $true)
    return $v
}

function New-SlicerVisual {
    param(
        [string]$Seed,
        [int]$X, [int]$Y, [int]$W, [int]$H, [int]$Z,
        [string]$Title,
        [string]$Table, [string]$Col,
        [string]$Mode = 'Basic'
    )
    $v = New-VisualShell -Seed $Seed -Type 'slicer' -X $X -Y $Y -W $W -H $H -Z $Z
    $v.visual['query'] = [ordered]@{
        queryState = [ordered]@{
            Values = [ordered]@{ projections = @((ColumnProj -Table $Table -Col $Col -SetActive $true -Active $true)) }
        }
    }
    $v.visual['objects'] = [ordered]@{
        data = @(@{ properties = @{ mode = (LitText $Mode) } })
        header = @(@{ properties = [ordered]@{
            show = (LitBool $false)
            showRestatement = (LitBool $false)
        } })
        items = @(@{ properties = @{ textSize = (LitNum 10) } })
    }
    $chrome = Get-PanelChrome -Title $Title -ShowTitle $true
    $chrome['title'][0]['properties']['fontSize'] = (LitNum 11)
    $v.visual['visualContainerObjects'] = $chrome
    return $v
}

function New-TextboxVisual {
    param(
        [string]$Seed,
        [int]$X, [int]$Y, [int]$W, [int]$H, [int]$Z,
        [array]$Paragraphs,
        [string]$Align = 'left'
    )
    $v = New-VisualShell -Seed $Seed -Type 'textbox' -X $X -Y $Y -W $W -H $H -Z $Z
    $pObjs = @()
    foreach ($p in $Paragraphs) {
        $pObjs += [ordered]@{
            textRuns = @(@{
                value = $p.text
                textStyle = [ordered]@{
                    fontSize = $p.size
                    fontWeight = $p.weight
                    color = $p.color
                }
            })
            horizontalTextAlignment = $Align
        }
    }
    $v.visual['objects'] = [ordered]@{
        general = @(@{ properties = @{ paragraphs = $pObjs } })
    }
    $v.visual['visualContainerObjects'] = [ordered]@{
        title = @(@{ properties = @{ show = (LitBool $false) } })
        background = @(@{ properties = @{ show = (LitBool $false) } })
        border = @(@{ properties = @{ show = (LitBool $false) } })
    }
    return $v
}

# ---------- Page assembly helpers (return List of visuals) ----------
function Add-HeaderAndRail {
    param(
        [System.Collections.ArrayList]$List,
        [string]$ProjectKey, [string]$PageKey,
        [string]$Title, [string]$Subtitle,
        [string]$BadgeLine1, [string]$BadgeLine2,
        [array]$Slicers,   # each @{ t=...; f=...; title=...; mode='Basic'|'Dropdown' }
        [string]$Note
    )
    $z = $List.Count
    [void]$List.Add((New-TextboxVisual -Seed "$ProjectKey|$PageKey|hdr" -X 16 -Y 10 -W 1060 -H 68 -Z $z -Paragraphs @(
        @{ text = $Title; size = '22px'; weight = 'bold'; color = '#1F4E79' },
        @{ text = $Subtitle; size = '12px'; weight = 'normal'; color = '#595959' }
    )))

    $z = $List.Count
    [void]$List.Add((New-TextboxVisual -Seed "$ProjectKey|$PageKey|badge" -X 1092 -Y 10 -W 332 -H 68 -Z $z -Align 'right' -Paragraphs @(
        @{ text = $BadgeLine1; size = '13px'; weight = 'bold'; color = '#2E75B6' },
        @{ text = $BadgeLine2; size = '11px'; weight = 'normal'; color = '#595959' }
    )))

    # Lay out 3 slicers between y=86 and y=670 with exact 12px gutters.
    # Dropdown slicers get compact height (96px); Basic slicers share remaining space evenly.
    $nDrop = 0
    foreach ($s in $Slicers) { if ($s.mode -eq 'Dropdown') { $nDrop++ } }
    $nBasic = 3 - $nDrop
    $dropH = 96
    $totalBasicH = 584 - ($nDrop * $dropH) - (2 * 12)
    $heights = @()
    $remBasicH = $totalBasicH
    $remBasicCount = $nBasic
    for ($i = 0; $i -lt $Slicers.Count; $i++) {
        if ($Slicers[$i].mode -eq 'Dropdown') {
            $heights += $dropH
        } else {
            $h = [int][math]::Floor($remBasicH / $remBasicCount)
            $heights += $h
            $remBasicH -= $h
            $remBasicCount--
        }
    }
    $cy = 86
    for ($i = 0; $i -lt $Slicers.Count; $i++) {
        $s = $Slicers[$i]
        $h = $heights[$i]
        $z = $List.Count
        [void]$List.Add((New-SlicerVisual -Seed "$ProjectKey|$PageKey|slicer|$($s.f)" -X 16 -Y $cy -W 196 -H $h -Z $z -Title $s.title -Table $s.t -Col $s.f -Mode $s.mode))
        $cy += ($h + 12)
    }

    $z = $List.Count
    [void]$List.Add((New-TextboxVisual -Seed "$ProjectKey|$PageKey|note" -X 16 -Y 680 -W 196 -H 116 -Z $z -Paragraphs @(
        @{ text = 'Notes & definitions'; size = '10px'; weight = 'bold'; color = '#1F4E79' },
        @{ text = $Note; size = '10px'; weight = 'normal'; color = '#595959' }
    )))
}

function Add-KpiRow {
    param([System.Collections.ArrayList]$List, [string]$ProjectKey, [string]$PageKey, [string[]]$Measures, [string]$AccentHex = '#1F4E79')
    $xs = @(228, 470, 712, 954, 1196)
    for ($i = 0; $i -lt 5; $i++) {
        $z = $List.Count
        [void]$List.Add((New-CardVisual -Seed "$ProjectKey|$PageKey|kpi$i" -X $xs[$i] -Y 86 -W 228 -H 108 -Z $z -MeasureName $Measures[$i] -AccentHex $AccentHex))
    }
}

function Set-BrandTheme {
    param([string]$ReportDir)
    $themePath = Join-Path $ReportDir 'StaticResources\SharedResources\BaseThemes\CY24SU06.json'
    if (-not (Test-Path $themePath)) { throw "Theme not found: $themePath" }
    $theme = Get-Content $themePath -Raw | ConvertFrom-Json
    $theme.dataColors = @('#1F4E79', '#2E75B6', '#5B9BD5', '#00A3A3', '#F2A900', '#E46C0A', '#70AD47', '#8C5BA8', '#7F7F7F', '#12239E')
    $theme.tableAccent = '#1F4E79'
    $wc = $theme.visualStyles.'*'.'*'[0]
    if ($wc -and $wc.categoryAxis) { $wc.categoryAxis[0].showAxisTitle = $false }
    if ($wc -and $wc.valueAxis) { $wc.valueAxis[0].showAxisTitle = $false }
    Write-JsonFile -Path $themePath -Obj $theme
}

function Write-ProjectPages {
    param(
        [string]$ReportDir,
        [string]$ProjectKey,
        [hashtable]$PageSpecs  # folderName -> scriptblock that takes ($list)
    )
    Set-BrandTheme -ReportDir $ReportDir
    $pagesDir = Join-Path $ReportDir 'definition\pages'
    $pjPath = Join-Path $pagesDir 'pages.json'
    $pj = Get-Content $pjPath -Raw | ConvertFrom-Json
    $firstFolder = [string]$pj.pageOrder[0]

    foreach ($folder in @($pj.pageOrder)) {
        if (-not $PageSpecs.ContainsKey($folder)) { throw "Missing page spec for $ProjectKey / $folder" }
        $pageFolder = Join-Path $pagesDir $folder
        $pageJsonPath = Join-Path $pageFolder 'page.json'
        $pageMeta = Get-Content $pageJsonPath -Raw | ConvertFrom-Json

        # Re-write page.json cleanly with subtle off-white canvas (#F4F6F9)
        $pageOut = [ordered]@{
            '$schema' = $script:schemaPage
            name = [string]$pageMeta.name
            displayName = [string]$pageMeta.displayName
            displayOption = 'FitToPage'
            height = 810
            width = 1440
            objects = [ordered]@{
                background = @(@{ properties = [ordered]@{
                    color = (SolidColor '#F4F6F9')
                    transparency = (LitNum 0)
                } })
            }
        }
        Write-JsonFile -Path $pageJsonPath -Obj $pageOut

        $list = New-Object System.Collections.ArrayList
        & $PageSpecs[$folder] $list

        # Validate uniqueness and absence of filterConfig before writing
        $seen = @{}
        foreach ($v in $list) {
            if ($seen.ContainsKey($v.name)) { throw "Duplicate visual id $($v.name) on $ProjectKey/$folder" }
            $seen[$v.name] = $true
            if ($v.Contains('filterConfig')) { throw "filterConfig must not be present on $($v.name)" }
        }

        $visDir = Join-Path $pageFolder 'visuals'
        if (Test-Path $visDir) { Remove-Item $visDir -Recurse -Force }
        foreach ($v in $list) {
            $vd = Join-Path $visDir $v.name
            New-Item -ItemType Directory -Path $vd -Force | Out-Null
            Write-JsonFile -Path (Join-Path $vd 'visual.json') -Obj $v
        }

        # Ensure active page is the first page for clean initial Desktop open
        if ($folder -eq $firstFolder) {
            Write-JsonFile -Path $pjPath -Obj ([ordered]@{
                '$schema' = 'https://developer.microsoft.com/json-schemas/fabric/item/report/definition/pagesMetadata/1.0.0/schema.json'
                pageOrder = @($pj.pageOrder)
                activePageName = $firstFolder
            })
        }
        Write-Output ("Built $ProjectKey / $folder ($($list.Count) visuals)")
    }
}

# =============================================================================
# PROJECT 1 - FREIGHT FORWARDING
# =============================================================================
$p1Report = Join-Path $PortfolioRoot 'project-1-logistics-performance\FreightForwarding.Report'
$p1Specs = @{}

$p1Specs['Overview'] = {
    param($L)
    Add-HeaderAndRail -List $L -ProjectKey 'P1' -PageKey 'Overview' `
        -Title 'Freight Forwarding Performance Overview' `
        -Subtitle 'Delivery reliability, transit time and logistics spend | 2 Jul 2025 - 19 Mar 2026 | Simulated data' `
        -BadgeLine1 'Logistics & Supply Chain Analytics' `
        -BadgeLine2 'Jul 2025 - Mar 2026 | Page 1 of 3' `
        -Slicers @(
            @{ t = 'DimCarrier'; f = 'CarrierName'; title = 'Carrier'; mode = 'Basic' },
            @{ t = 'FactShipments'; f = 'ServiceType'; title = 'Transport Mode'; mode = 'Basic' },
            @{ t = 'DimDate'; f = 'MonthYear'; title = 'Shipment Month'; mode = 'Dropdown' }
        ) `
        -Note 'On-time means delivered on or before Expected Delivery Date (ship date + standard transit). Benchmark cost adds 10% fuel to contract rate/kg.'
    Add-KpiRow -List $L -ProjectKey 'P1' -PageKey 'Overview' -Measures @(
        'On-Time Delivery %', 'Total Shipments', 'Total Logistics Cost (USD)', 'Avg Transit Days', 'Cost Variance %'
    )
    [void]$L.Add((New-ChartVisual -Seed 'P1|Overview|c1' -Type 'lineChart' -X 228 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'Monthly On-Time Delivery % Trend' -CatProj @{ t = 'DimDate'; f = 'MonthYear' } -MeasureName 'On-Time Delivery %' `
        -ShowLabels $true -LabelSize 10 -StartZero $true -ValueEnd 1 -SortByMeasure $null))
    [void]$L.Add((New-ChartVisual -Seed 'P1|Overview|c2' -Type 'clusteredBarChart' -X 834 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'On-Time Delivery % by Carrier (Target 90%)' -CatProj @{ t = 'DimCarrier'; f = 'CarrierName' } -MeasureName 'On-Time Delivery %' `
        -ShowLabels $true -StartZero $true -ValueEnd 1 -BarColor '#2E75B6' -SortByMeasure 'On-Time Delivery %' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P1|Overview|c3' -Type 'clusteredBarChart' -X 228 -Y 504 -W 590 -H 292 -Z $L.Count `
        -Title 'Logistics Spend (USD) by Trade Lane' -CatProj @{ t = 'DimRoute'; f = 'RouteLabel' } -MeasureName 'Total Logistics Cost (USD)' `
        -ShowLabels $true -StartZero $true -BarColor '#1F4E79' -SortByMeasure 'Total Logistics Cost (USD)' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P1|Overview|c4' -Type 'donutChart' -X 834 -Y 504 -W 590 -H 292 -Z $L.Count `
        -Title 'Spend Share by Transport Mode' -CatProj @{ t = 'FactShipments'; f = 'ServiceType' } -MeasureName 'Total Logistics Cost (USD)' `
        -ShowLabels $true -LabelSize 10 -BarColor $null -SortByMeasure 'Total Logistics Cost (USD)' -SortDir 'Descending'))
}

$p1Specs['CarrierLanes'] = {
    param($L)
    Add-HeaderAndRail -List $L -ProjectKey 'P1' -PageKey 'CarrierLanes' `
        -Title 'Carrier and Trade Lane Performance' `
        -Subtitle 'Carrier scorecards, lane delays and shipment mix | Jul 2025 - Mar 2026 | Simulated data' `
        -BadgeLine1 'Logistics & Supply Chain Analytics' `
        -BadgeLine2 'Jul 2025 - Mar 2026 | Page 2 of 3' `
        -Slicers @(
            @{ t = 'DimCarrier'; f = 'Mode'; title = 'Carrier Mode'; mode = 'Basic' },
            @{ t = 'DimRoute'; f = 'Lane'; title = 'Lane Group'; mode = 'Basic' },
            @{ t = 'DimRoute'; f = 'Origin'; title = 'Origin City'; mode = 'Basic' }
        ) `
        -Note 'SkyLink leads OTD at 90.3% (28 of 31); TransGlobe trails at 73.3% (22 of 30). Chennai-Mumbai and Chennai-Delhi lanes both sit at 75.0% OTD.'
    Add-KpiRow -List $L -ProjectKey 'P1' -PageKey 'CarrierLanes' -Measures @(
        'Delayed Shipments', 'Avg Delay Days (Delayed Only)', 'On-Time Shipments', 'Total Weight (KG)', 'Cost per KG (USD)'
    ) -AccentHex '#2E75B6'
    $proj1 = @(
        (ColumnProj 'DimCarrier' 'CarrierName' 'Carrier'),
        (MeasureProj 'Total Shipments' 'Shipments'),
        (MeasureProj 'On-Time Delivery %' 'OTD %'),
        (MeasureProj 'Avg Transit Days' 'Avg Transit (d)'),
        (MeasureProj 'Total Logistics Cost (USD)' 'Spend (USD)')
    )
    [void]$L.Add((New-TableVisual -Seed 'P1|CL|t1' -X 228 -Y 206 -W 590 -H 286 -Z $L.Count -Title 'Carrier Scorecard' `
        -Projections $proj1 -SortByMeasure 'Total Logistics Cost (USD)' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P1|CL|c1' -Type 'clusteredBarChart' -X 834 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'On-Time Delivery % by Trade Lane' -CatProj @{ t = 'DimRoute'; f = 'RouteLabel' } -MeasureName 'On-Time Delivery %' `
        -ShowLabels $true -StartZero $true -ValueEnd 1 -BarColor '#00A3A3' -SortByMeasure 'On-Time Delivery %' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P1|CL|c2' -Type 'donutChart' -X 228 -Y 504 -W 590 -H 292 -Z $L.Count `
        -Title 'Shipment Volume by Mode' -CatProj @{ t = 'DimCarrier'; f = 'Mode' } -MeasureName 'Total Shipments' `
        -ShowLabels $true -BarColor $null -SortByMeasure 'Total Shipments' -SortDir 'Descending'))
    $proj2 = @(
        (ColumnProj 'DimCustomer' 'CustomerName' 'Customer'),
        (MeasureProj 'Total Shipments' 'Shipments'),
        (MeasureProj 'On-Time Delivery %' 'OTD %'),
        (MeasureProj 'Cost Variance %' 'Var %'),
        (MeasureProj 'Total Logistics Cost (USD)' 'Spend (USD)')
    )
    [void]$L.Add((New-TableVisual -Seed 'P1|CL|t2' -X 834 -Y 504 -W 590 -H 292 -Z $L.Count -Title 'Customer Delivery & Spend Summary' `
        -Projections $proj2 -SortByMeasure 'Total Logistics Cost (USD)' -SortDir 'Descending'))
}

$p1Specs['CostAnalysis'] = {
    param($L)
    Add-HeaderAndRail -List $L -ProjectKey 'P1' -PageKey 'CostAnalysis' `
        -Title 'Freight Cost and Variance Analysis' `
        -Subtitle 'Actual spend vs. contract benchmark and fuel surcharge | Jul 2025 - Mar 2026 | Simulated data' `
        -BadgeLine1 'Logistics & Supply Chain Analytics' `
        -BadgeLine2 'Jul 2025 - Mar 2026 | Page 3 of 3' `
        -Slicers @(
            @{ t = 'DimCustomer'; f = 'CustomerName'; title = 'Customer'; mode = 'Dropdown' },
            @{ t = 'FactShipments'; f = 'ServiceType'; title = 'Transport Mode'; mode = 'Basic' },
            @{ t = 'DimDate'; f = 'MonthYear'; title = 'Month'; mode = 'Dropdown' }
        ) `
        -Note 'Spend is $5,670 (2.36%) over benchmark. March 2026 has the widest variance (+6.29%) and lowest OTD (60.0%); December 2025 hit 100% OTD.'
    Add-KpiRow -List $L -ProjectKey 'P1' -PageKey 'CostAnalysis' -Measures @(
        'Total Freight Cost (USD)', 'Total Fuel Surcharge (USD)', 'Expected Cost (USD)', 'Cost Variance (USD)', 'Avg Cost per Shipment (USD)'
    )
    [void]$L.Add((New-ChartVisual -Seed 'P1|CA|c1' -Type 'clusteredColumnChart' -X 228 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'Monthly Cost Variance vs. Benchmark (%)' -CatProj @{ t = 'DimDate'; f = 'MonthYear' } -MeasureName 'Cost Variance %' `
        -ShowLabels $true -LabelSize 10 -StartZero $true -ValueEnd $null -BarColor '#E46C0A' -SortByMeasure $null))
    [void]$L.Add((New-ChartVisual -Seed 'P1|CA|c2' -Type 'clusteredBarChart' -X 834 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'Logistics Cost per KG by Carrier (USD)' -CatProj @{ t = 'DimCarrier'; f = 'CarrierName' } -MeasureName 'Cost per KG (USD)' `
        -ShowLabels $true -StartZero $true -BarColor '#2E75B6' -SortByMeasure 'Cost per KG (USD)' -SortDir 'Descending'))
    $proj = @(
        (ColumnProj 'DimCarrier' 'CarrierName' 'Carrier'),
        (MeasureProj 'Total Freight Cost (USD)' 'Freight'),
        (MeasureProj 'Total Fuel Surcharge (USD)' 'Fuel Surcharge'),
        (MeasureProj 'Total Logistics Cost (USD)' 'Total Cost'),
        (MeasureProj 'Expected Cost (USD)' 'Benchmark'),
        (MeasureProj 'Cost Variance (USD)' 'Variance')
    )
    [void]$L.Add((New-TableVisual -Seed 'P1|CA|t1' -X 228 -Y 504 -W 788 -H 292 -Z $L.Count -Title 'Cost Breakdown by Carrier (USD)' `
        -Projections $proj -SortByMeasure 'Total Logistics Cost (USD)' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P1|CA|c3' -Type 'donutChart' -X 1032 -Y 504 -W 392 -H 292 -Z $L.Count `
        -Title 'Variance Share by Lane Group' -CatProj @{ t = 'DimRoute'; f = 'Lane' } -MeasureName 'Cost Variance (USD)' `
        -ShowLabels $true -LabelSize 10 -BarColor $null -SortByMeasure 'Cost Variance (USD)' -SortDir 'Descending'))
}

Write-ProjectPages -ReportDir $p1Report -ProjectKey 'FreightForwarding' -PageSpecs $p1Specs

# =============================================================================
# PROJECT 2 - YACHT PROCUREMENT
# =============================================================================
$p2Report = Join-Path $PortfolioRoot 'project-2-yacht-procurement\YachtProcurement.Report'
$p2Specs = @{}

$p2Specs['Overview'] = {
    param($L)
    Add-HeaderAndRail -List $L -ProjectKey 'P2' -PageKey 'Overview' `
        -Title 'Yacht Procurement Overview' `
        -Subtitle 'PO spend, supplier delivery and lead times | PO dates 4 Jan 2022 - 26 Jul 2023 | Simulated data' `
        -BadgeLine1 'Procurement & Supply Chain' `
        -BadgeLine2 'Jan 2022 - Jul 2023 | Page 1 of 3' `
        -Slicers @(
            @{ t = 'DimSupplier'; f = 'SupplierName'; title = 'Supplier'; mode = 'Basic' },
            @{ t = 'FactPO'; f = 'YachtProject'; title = 'Yacht Project'; mode = 'Basic' },
            @{ t = 'DimDate'; f = 'MonthYear'; title = 'PO Month'; mode = 'Dropdown' }
        ) `
        -Note 'Spend covers all 36 POs (AED 6,425,890). On-Time PO %, Short Receipt % and lead-time averages use the 34 received POs only (excludes 2 open POs).'
    Add-KpiRow -List $L -ProjectKey 'P2' -PageKey 'Overview' -Measures @(
        'Total Spend (AED)', 'Total POs', 'On-Time PO %', 'Avg Actual Lead Time (Days)', 'Open POs'
    )
    [void]$L.Add((New-ChartVisual -Seed 'P2|Overview|c1' -Type 'clusteredColumnChart' -X 228 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'Monthly PO Commitment Spend (AED)' -CatProj @{ t = 'DimDate'; f = 'MonthYear' } -MeasureName 'Total Spend (AED)' `
        -ShowLabels $false -StartZero $true -BarColor '#1F4E79' -SortByMeasure $null))
    [void]$L.Add((New-ChartVisual -Seed 'P2|Overview|c2' -Type 'clusteredBarChart' -X 834 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'On-Time PO % by Supplier (Received POs)' -CatProj @{ t = 'DimSupplier'; f = 'SupplierName' } -MeasureName 'On-Time PO %' `
        -ShowLabels $true -StartZero $true -ValueEnd 1 -BarColor '#2E75B6' -SortByMeasure 'On-Time PO %' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P2|Overview|c3' -Type 'donutChart' -X 228 -Y 504 -W 590 -H 292 -Z $L.Count `
        -Title 'Spend Share by Yacht Project' -CatProj @{ t = 'FactPO'; f = 'YachtProject' } -MeasureName 'Total Spend (AED)' `
        -ShowLabels $true -LabelSize 9 -BarColor $null -SortByMeasure 'Total Spend (AED)' -SortDir 'Descending'))
    $proj = @(
        (ColumnProj 'DimSupplier' 'SupplierName' 'Supplier'),
        (MeasureProj 'Total Spend (AED)' 'Spend (AED)'),
        (MeasureProj 'Total POs' 'POs'),
        (MeasureProj 'On-Time PO %' 'OTD %'),
        (MeasureProj 'Avg Actual Lead Time (Days)' 'Avg Lead (d)')
    )
    [void]$L.Add((New-TableVisual -Seed 'P2|Overview|t1' -X 834 -Y 504 -W 590 -H 292 -Z $L.Count -Title 'Supplier Summary' `
        -Projections $proj -SortByMeasure 'Total Spend (AED)' -SortDir 'Descending'))
}

$p2Specs['SupplierScorecard'] = {
    param($L)
    Add-HeaderAndRail -List $L -ProjectKey 'P2' -PageKey 'SupplierScorecard' `
        -Title 'Supplier Scorecard and Lead-Time Reliability' `
        -Subtitle 'On-time delivery, lead-time variance, freight charges and short receipts | Simulated data' `
        -BadgeLine1 'Procurement & Supply Chain' `
        -BadgeLine2 'Jan 2022 - Jul 2023 | Page 2 of 3' `
        -Slicers @(
            @{ t = 'DimSupplier'; f = 'Country'; title = 'Country'; mode = 'Basic' },
            @{ t = 'DimSupplier'; f = 'Category'; title = 'Category'; mode = 'Dropdown' },
            @{ t = 'FactPO'; f = 'Status'; title = 'PO Status'; mode = 'Basic' }
        ) `
        -Note 'MedYacht has the lowest OTD at 50.0% (3 of 6). HarborFast and Portside beat planned lead times by 1.0 day on average. Short receipts: 3 POs (8.8%).'
    Add-KpiRow -List $L -ProjectKey 'P2' -PageKey 'SupplierScorecard' -Measures @(
        'On-Time POs', 'On-Time PO %', 'Lead Time Variance (Days)', 'Short Receipts', 'Short Receipt %'
    ) -AccentHex '#2E75B6'
    [void]$L.Add((New-ChartVisual -Seed 'P2|SS|c1' -Type 'clusteredBarChart' -X 228 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'Lead-Time Variance vs. Planned (Days)' -CatProj @{ t = 'DimSupplier'; f = 'SupplierName' } -MeasureName 'Lead Time Variance (Days)' `
        -ShowLabels $true -StartZero $false -BarColor '#E46C0A' -SortByMeasure 'Lead Time Variance (Days)' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P2|SS|c2' -Type 'clusteredBarChart' -X 834 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'Inbound Freight Charges by Supplier (AED)' -CatProj @{ t = 'DimSupplier'; f = 'SupplierName' } -MeasureName 'Total Freight (AED)' `
        -ShowLabels $true -StartZero $true -BarColor '#00A3A3' -SortByMeasure 'Total Freight (AED)' -SortDir 'Descending'))
    $proj = @(
        (ColumnProj 'DimSupplier' 'Country' 'Country'),
        (ColumnProj 'DimSupplier' 'SupplierName' 'Supplier'),
        (MeasureProj 'Total Spend (AED)' 'Spend (AED)'),
        (MeasureProj 'On-Time PO %' 'OTD %'),
        (MeasureProj 'Avg Planned Lead Time (Days)' 'Plan (d)'),
        (MeasureProj 'Avg Actual Lead Time (Days)' 'Actual (d)')
    )
    [void]$L.Add((New-TableVisual -Seed 'P2|SS|t1' -X 228 -Y 504 -W 788 -H 292 -Z $L.Count -Title 'Country and Supplier Performance' `
        -Projections $proj -SortByMeasure 'Total Spend (AED)' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P2|SS|c3' -Type 'donutChart' -X 1032 -Y 504 -W 392 -H 292 -Z $L.Count `
        -Title 'PO Status Mix' -CatProj @{ t = 'FactPO'; f = 'Status' } -MeasureName 'Total POs' `
        -ShowLabels $true -LabelSize 10 -BarColor $null -SortByMeasure 'Total POs' -SortDir 'Descending'))
}

$p2Specs['InventoryRisk'] = {
    param($L)
    Add-HeaderAndRail -List $L -ProjectKey 'P2' -PageKey 'InventoryRisk' `
        -Title 'Inventory Risk and Replenishment' `
        -Subtitle 'Stock on hand vs. reorder points and inventory value | Snapshot stock position | Simulated data' `
        -BadgeLine1 'Procurement & Supply Chain' `
        -BadgeLine2 'Jan 2022 - Jul 2023 | Page 3 of 3' `
        -Slicers @(
            @{ t = 'DimPart'; f = 'Category'; title = 'Part Category'; mode = 'Dropdown' },
            @{ t = 'DimPart'; f = 'InventoryRisk'; title = 'Risk Status'; mode = 'Basic' },
            @{ t = 'DimPart'; f = 'PartName'; title = 'Part'; mode = 'Dropdown' }
        ) `
        -Note '9 parts sit at or below reorder point (including 1 stock-out: Thruster Control Unit). Below Reorder Parts counts stock at or below reorder point.'
    Add-KpiRow -List $L -ProjectKey 'P2' -PageKey 'InventoryRisk' -Measures @(
        'Inventory Value (AED)', 'Stocked Parts', 'Stock-Out Parts', 'Below Reorder Parts', 'Open POs'
    )
    $proj = @(
        (ColumnProj 'DimPart' 'PartName' 'Part'),
        (ColumnProj 'DimPart' 'InventoryRisk' 'Risk Status'),
        (MeasureProj 'Stock On Hand' 'On Hand'),
        (MeasureProj 'Reorder Point' 'Reorder Pt'),
        (MeasureProj 'Inventory Value (AED)' 'Stock Value (AED)')
    )
    [void]$L.Add((New-TableVisual -Seed 'P2|IR|t1' -X 228 -Y 206 -W 788 -H 286 -Z $L.Count -Title 'Part Stock Position (sorted by lowest stock)' `
        -Projections $proj -SortByMeasure 'Stock On Hand' -SortDir 'Ascending'))
    [void]$L.Add((New-ChartVisual -Seed 'P2|IR|c1' -Type 'donutChart' -X 1032 -Y 206 -W 392 -H 286 -Z $L.Count `
        -Title 'Part Count by Risk Status' -CatProj @{ t = 'DimPart'; f = 'InventoryRisk' } -MeasureName 'Stocked Parts' `
        -ShowLabels $true -LabelSize 10 -BarColor $null -SortByMeasure 'Stocked Parts' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P2|IR|c2' -Type 'clusteredBarChart' -X 228 -Y 504 -W 590 -H 292 -Z $L.Count `
        -Title 'Stock Value by Part Category (AED)' -CatProj @{ t = 'DimPart'; f = 'Category' } -MeasureName 'Inventory Value (AED)' `
        -ShowLabels $true -StartZero $true -BarColor '#2E75B6' -SortByMeasure 'Inventory Value (AED)' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P2|IR|c3' -Type 'clusteredColumnChart' -X 834 -Y 504 -W 590 -H 292 -Z $L.Count `
        -Title 'Stock Value by Risk Status (AED)' -CatProj @{ t = 'DimPart'; f = 'InventoryRisk' } -MeasureName 'Inventory Value (AED)' `
        -ShowLabels $true -StartZero $true -BarColor '#1F4E79' -SortByMeasure 'Inventory Value (AED)' -SortDir 'Descending'))
}

Write-ProjectPages -ReportDir $p2Report -ProjectKey 'YachtProcurement' -PageSpecs $p2Specs

# =============================================================================
# PROJECT 3 - RING SUPPORT ANALYTICS
# =============================================================================
$p3Report = Join-Path $PortfolioRoot 'project-3-ring-support-analytics\RingSupportAnalytics.Report'
$p3Specs = @{}

$p3Specs['Overview'] = {
    param($L)
    Add-HeaderAndRail -List $L -ProjectKey 'P3' -PageKey 'Overview' `
        -Title 'Customer Support Operations Overview' `
        -Subtitle 'SLA compliance, resolution speed and CSAT | 5 Oct - 4 Nov 2026 | Simulated support analytics' `
        -BadgeLine1 'Customer Support Analytics' `
        -BadgeLine2 'Oct - Nov 2026 | Page 1 of 3' `
        -Slicers @(
            @{ t = 'FactTickets'; f = 'Priority'; title = 'Priority'; mode = 'Basic' },
            @{ t = 'FactTickets'; f = 'Channel'; title = 'Channel'; mode = 'Basic' },
            @{ t = 'DimAgent'; f = 'AgentName'; title = 'Agent'; mode = 'Basic' }
        ) `
        -Note 'SLA targets: Critical & High 4h, Medium 8h, Low 24h. Escalated tickets never count toward first contact resolution (FCR). SLA 85.0% vs 90% target.'
    Add-KpiRow -List $L -ProjectKey 'P3' -PageKey 'Overview' -Measures @(
        'SLA Compliance %', 'Total Tickets', 'Avg Resolution Hours', 'First Contact Resolution %', 'Avg CSAT'
    )
    [void]$L.Add((New-ChartVisual -Seed 'P3|Overview|c1' -Type 'clusteredColumnChart' -X 228 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'SLA Compliance % by Priority (Target 90%)' -CatProj @{ t = 'FactTickets'; f = 'Priority' } -MeasureName 'SLA Compliance %' `
        -ShowLabels $true -StartZero $true -ValueEnd 1 -BarColor '#2E75B6' -SortByMeasure 'SLA Compliance %' -SortDir 'Ascending'))
    [void]$L.Add((New-ChartVisual -Seed 'P3|Overview|c2' -Type 'clusteredColumnChart' -X 834 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'Daily Ticket Volume' -CatProj @{ t = 'DimDate'; f = 'Date' } -MeasureName 'Total Tickets' `
        -ShowLabels $false -StartZero $true -BarColor '#1F4E79' -SortByMeasure $null))
    [void]$L.Add((New-ChartVisual -Seed 'P3|Overview|c3' -Type 'donutChart' -X 228 -Y 504 -W 590 -H 292 -Z $L.Count `
        -Title 'Ticket Volume Share by Channel' -CatProj @{ t = 'FactTickets'; f = 'Channel' } -MeasureName 'Total Tickets' `
        -ShowLabels $true -BarColor $null -SortByMeasure 'Total Tickets' -SortDir 'Descending'))
    $proj = @(
        (ColumnProj 'FactTickets' 'Channel' 'Channel'),
        (MeasureProj 'Total Tickets' 'Tickets'),
        (MeasureProj 'SLA Compliance %' 'SLA %'),
        (MeasureProj 'First Contact Resolution %' 'FCR %'),
        (MeasureProj 'Avg CSAT' 'CSAT'),
        (MeasureProj 'Avg Resolution Hours' 'Avg Res (h)')
    )
    [void]$L.Add((New-TableVisual -Seed 'P3|Overview|t1' -X 834 -Y 504 -W 590 -H 292 -Z $L.Count -Title 'Channel Performance' `
        -Projections $proj -SortByMeasure 'Total Tickets' -SortDir 'Descending'))
}

$p3Specs['IssueDrivers'] = {
    param($L)
    Add-HeaderAndRail -List $L -ProjectKey 'P3' -PageKey 'IssueDrivers' `
        -Title 'Issue Drivers, SLA Gaps and Escalations' `
        -Subtitle 'Ticket categories, product support load and escalation impact on CSAT | Simulated data' `
        -BadgeLine1 'Customer Support Analytics' `
        -BadgeLine2 'Oct - Nov 2026 | Page 2 of 3' `
        -Slicers @(
            @{ t = 'FactTickets'; f = 'Product'; title = 'Product'; mode = 'Basic' },
            @{ t = 'FactTickets'; f = 'IssueCategory'; title = 'Issue Category'; mode = 'Dropdown' },
            @{ t = 'FactTickets'; f = 'Escalated'; title = 'Escalated'; mode = 'Basic' }
        ) `
        -Note 'Device Offline has 62.5% SLA (5 of 8) and 25.0% FCR. Escalated tickets average 12.91h to resolve and 3.64 CSAT vs. 4.64h and 4.37 non-escalated.'
    Add-KpiRow -List $L -ProjectKey 'P3' -PageKey 'IssueDrivers' -Measures @(
        'Escalated Tickets', 'Escalation Rate %', 'SLA Breached Tickets', 'Avg CSAT When SLA Met', 'Avg CSAT When SLA Missed'
    ) -AccentHex '#2E75B6'
    [void]$L.Add((New-ChartVisual -Seed 'P3|ID|c1' -Type 'clusteredBarChart' -X 228 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'Ticket Volume by Issue Category' -CatProj @{ t = 'FactTickets'; f = 'IssueCategory' } -MeasureName 'Total Tickets' `
        -ShowLabels $true -StartZero $true -BarColor '#2E75B6' -SortByMeasure 'Total Tickets' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P3|ID|c2' -Type 'clusteredBarChart' -X 834 -Y 206 -W 590 -H 286 -Z $L.Count `
        -Title 'SLA Compliance % by Issue Category' -CatProj @{ t = 'FactTickets'; f = 'IssueCategory' } -MeasureName 'SLA Compliance %' `
        -ShowLabels $true -StartZero $true -ValueEnd 1 -BarColor '#00A3A3' -SortByMeasure 'Total Tickets' -SortDir 'Descending'))
    $proj = @(
        (ColumnProj 'FactTickets' 'Product' 'Product'),
        (MeasureProj 'Total Tickets' 'Tickets'),
        (MeasureProj 'SLA Compliance %' 'SLA %'),
        (MeasureProj 'First Contact Resolution %' 'FCR %'),
        (MeasureProj 'Escalation Rate %' 'Esc %'),
        (MeasureProj 'Avg CSAT' 'CSAT')
    )
    [void]$L.Add((New-TableVisual -Seed 'P3|ID|t1' -X 228 -Y 504 -W 788 -H 292 -Z $L.Count -Title 'Product Support Scorecard' `
        -Projections $proj -SortByMeasure 'Total Tickets' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P3|ID|c3' -Type 'donutChart' -X 1032 -Y 504 -W 392 -H 292 -Z $L.Count `
        -Title 'Ticket Priority Mix' -CatProj @{ t = 'FactTickets'; f = 'Priority' } -MeasureName 'Total Tickets' `
        -ShowLabels $true -LabelSize 10 -BarColor $null -SortByMeasure 'Total Tickets' -SortDir 'Descending'))
}

$p3Specs['AgentPerformance'] = {
    param($L)
    Add-HeaderAndRail -List $L -ProjectKey 'P3' -PageKey 'AgentPerformance' `
        -Title 'Agent and Channel Performance' `
        -Subtitle 'Agent workload, SLA, first-contact resolution and CSAT | 5 Oct - 4 Nov 2026 | Simulated data' `
        -BadgeLine1 'Customer Support Analytics' `
        -BadgeLine2 'Oct - Nov 2026 | Page 3 of 3' `
        -Slicers @(
            @{ t = 'DimAgent'; f = 'Team'; title = 'Team'; mode = 'Basic' },
            @{ t = 'DimAgent'; f = 'Shift'; title = 'Shift'; mode = 'Basic' },
            @{ t = 'FactTickets'; f = 'Channel'; title = 'Channel'; mode = 'Basic' }
        ) `
        -Note 'Meena K leads SLA at 92.3% (12 of 13). Nisha P sits in Tier 2 Escalations (3 tickets routed to her queue), explaining her 100% escalation rate.'
    Add-KpiRow -List $L -ProjectKey 'P3' -PageKey 'AgentPerformance' -Measures @(
        'CSAT Top Box % (4-5)', 'First Contact Resolution %', 'Avg Resolution Hours', 'SLA Met Tickets', 'Tickets per Active Day'
    )
    $proj = @(
        (ColumnProj 'DimAgent' 'AgentName' 'Agent'),
        (MeasureProj 'Total Tickets' 'Tickets'),
        (MeasureProj 'SLA Compliance %' 'SLA %'),
        (MeasureProj 'First Contact Resolution %' 'FCR %'),
        (MeasureProj 'Escalation Rate %' 'Esc %'),
        (MeasureProj 'Avg CSAT' 'CSAT'),
        (MeasureProj 'Avg Resolution Hours' 'Res (h)')
    )
    [void]$L.Add((New-TableVisual -Seed 'P3|AP|t1' -X 228 -Y 206 -W 788 -H 286 -Z $L.Count -Title 'Agent Scorecard (5 Oct - 4 Nov 2026)' `
        -Projections $proj -SortByMeasure 'SLA Compliance %' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P3|AP|c1' -Type 'donutChart' -X 1032 -Y 206 -W 392 -H 286 -Z $L.Count `
        -Title 'Resolved on First Contact (Yes / No)' -CatProj @{ t = 'FactTickets'; f = 'FirstContactResolution' } -MeasureName 'Total Tickets' `
        -ShowLabels $true -LabelSize 10 -BarColor $null -SortByMeasure 'Total Tickets' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P3|AP|c2' -Type 'clusteredBarChart' -X 228 -Y 504 -W 590 -H 292 -Z $L.Count `
        -Title 'SLA Compliance % by Agent' -CatProj @{ t = 'DimAgent'; f = 'AgentName' } -MeasureName 'SLA Compliance %' `
        -ShowLabels $true -StartZero $true -ValueEnd 1 -BarColor '#2E75B6' -SortByMeasure 'SLA Compliance %' -SortDir 'Descending'))
    [void]$L.Add((New-ChartVisual -Seed 'P3|AP|c3' -Type 'clusteredBarChart' -X 834 -Y 504 -W 590 -H 292 -Z $L.Count `
        -Title 'First Contact Resolution % by Channel' -CatProj @{ t = 'FactTickets'; f = 'Channel' } -MeasureName 'First Contact Resolution %' `
        -ShowLabels $true -StartZero $true -ValueEnd 1 -BarColor '#00A3A3' -SortByMeasure 'First Contact Resolution %' -SortDir 'Descending'))
}

Write-ProjectPages -ReportDir $p3Report -ProjectKey 'RingSupportAnalytics' -PageSpecs $p3Specs

Write-Output 'All report pages and brand themes built.'
