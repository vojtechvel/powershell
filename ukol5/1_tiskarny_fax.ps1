#Requires -Version 7.0
<#
.SYNOPSIS
    Zobrazi vlastnosti tridy Win32_Printer a zmeni umisteni tiskarny Fax
    pomoci CIM rozhrani (urceno pro PowerShell 7.7.0).
.DESCRIPTION
    1. Pomoci Get-CimClass nacte vsechny vlastnosti tridy Win32_Printer
       a zobrazi, ktere vlastnosti jsou zapisovatelne (napr. Location).
    2. Vyhleda tiskarnu 'Fax' pres Get-CimInstance.
    3. Zmeni jeji vlastnost Location pomoci Set-CimInstance.
.EXAMPLE
    .\1_tiskarny_fax.ps1
.EXAMPLE
    .\1_tiskarny_fax.ps1 -NoveUmisteni 'Ucebna B2' -WhatIf
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$NoveUmisteni = 'Kancelar 101'
)

Write-Host '=== 1. Vlastnosti tridy Win32_Printer ===' -ForegroundColor Cyan
$trida = Get-CimClass -ClassName Win32_Printer
$vlastnosti = $trida.CimClassProperties | ForEach-Object {
    $zapisovatelna = [bool]($_.Qualifiers['write'].Value)
    [PSCustomObject]@{
        Nazev         = $_.Name
        Typ           = $_.CimType
        Zapisovatelna = $zapisovatelna
    }
} | Sort-Object Nazev

Write-Host "Celkovy pocet vlastnosti tridy Win32_Printer: $($vlastnosti.Count)"
$vlastnosti | Format-Table -AutoSize

Write-Host '=== 2. Zapisovatelne vlastnosti tridy Win32_Printer ===' -ForegroundColor Cyan
$vlastnosti | Where-Object { $_.Zapisovatelna } | Format-Table -AutoSize

Write-Host '=== 3. Aktualni stav tiskaren a zmena umisteni Faxu ===' -ForegroundColor Cyan
Get-CimInstance -ClassName Win32_Printer |
    Select-Object Name, Location, PrinterStatus, Default |
    Format-Table -AutoSize

$fax = Get-CimInstance -ClassName Win32_Printer -Filter "Name = 'Fax'"
if ($null -eq $fax) {
    Write-Warning "Tiskarna 'Fax' nebyla v systemu nalezena."
    return
}

Write-Host "Aktualni umisteni Faxu: '$($fax.Location)'"

if ($PSCmdlet.ShouldProcess("Tiskarna '$($fax.Name)'", "Nastavit Location na '$NoveUmisteni'")) {
    try {
        Set-CimInstance -InputObject $fax -Property @{ Location = $NoveUmisteni } -ErrorAction Stop
        $faxPoZmene = Get-CimInstance -ClassName Win32_Printer -Filter "Name = 'Fax'"
        Write-Host "Nove umisteni Faxu: '$($faxPoZmene.Location)'" -ForegroundColor Green
    }
    catch {
        Write-Warning "Umisteni Faxu se nepodarilo zmenit: $($_.Exception.Message)"
        Write-Host 'Poznamka: Zmena vlastnosti tiskarny vyzaduje spusteni PowerShellu 7 jako spravce (Run as Administrator).' -ForegroundColor Yellow
    }
}
