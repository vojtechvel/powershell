#Requires -Version 7.0
<#
.SYNOPSIS
    Zjisti nazev svazku disku C: pomoci CIM rozhrani a pripadne ho prejmenuje na 'System'
    (urceno pro PowerShell 7.7.0).
.DESCRIPTION
    Dotaze se tridy Win32_LogicalDisk pro disky C: a D:, vypise jejich aktualni
    VolumeName a pokud disk C: nema nazev 'System', pokusi se ho prejmenovat
    pomoci Set-CimInstance.
.EXAMPLE
    .\2_disk_system.ps1 -WhatIf
.EXAMPLE
    .\2_disk_system.ps1
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$CilovyNazev = 'System'
)

Write-Host '=== 1. Prehled logickych disku (Win32_LogicalDisk) ===' -ForegroundColor Cyan
$disky = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:' OR DeviceID='D:'"
$disky | Select-Object DeviceID, VolumeName, FileSystem, @{
    Name       = 'VelikostGB'
    Expression = { [math]::Round($_.Size / 1GB, 2) }
} | Format-Table -AutoSize

$diskC = $disky | Where-Object { $_.DeviceID -eq 'C:' }
if ($null -eq $diskC) {
    Write-Warning 'Disk C: nebyl nalezen.'
    return
}

$aktualniNazev = if ([string]::IsNullOrEmpty($diskC.VolumeName)) { '(bez nazvu)' } else { $diskC.VolumeName }
Write-Host "Aktualni nazev disku C: je: $aktualniNazev"

if ($diskC.VolumeName -ceq $CilovyNazev) {
    Write-Host "Disk C: se jiz jmenuje '$CilovyNazev'. Prejmenovani neni nutne." -ForegroundColor Green
    return
}

if ($PSCmdlet.ShouldProcess('Disk C:', "Prejmenovat VolumeName na '$CilovyNazev'")) {
    try {
        Set-CimInstance -InputObject $diskC -Property @{ VolumeName = $CilovyNazev } -ErrorAction Stop
        $diskCPoZmene = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'"
        Write-Host "Novy nazev disku C: je: '$($diskCPoZmene.VolumeName)'" -ForegroundColor Green
    }
    catch {
        Write-Warning "Disk C: se nepodarilo prejmenovat: $($_.Exception.Message)"
        Write-Host 'Poznamka: Prejmenovani systemoveho disku C: vyzaduje spusteni PowerShellu 7 jako spravce (Run as Administrator).' -ForegroundColor Yellow
    }
}
