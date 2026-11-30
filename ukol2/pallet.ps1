#Requires -Version 7.0
<#
.SYNOPSIS
    Vykresli paletu 16 prednastavenych barev terminalu ve trech sloupcich
    (urceno pro PowerShell 7.7.0).
.NOTES
    Pro kazdou z 16 barev System.ConsoleColor zobrazi:
    1. vychozi sedy text na cernem pozadi,
    2. text v dane barve na cernem pozadi,
    3. sedy text na pozadi dane barvy.
#>

$sirkaSloupce = 20
$barvy = [Enum]::GetValues([System.ConsoleColor])

foreach ($barva in $barvy) {
    $popisek = ([string]$barva).PadRight($sirkaSloupce)

    Write-Host $popisek -ForegroundColor Gray -BackgroundColor Black -NoNewline
    Write-Host $popisek -ForegroundColor $barva -BackgroundColor Black -NoNewline
    Write-Host $popisek -ForegroundColor Gray -BackgroundColor $barva
}
