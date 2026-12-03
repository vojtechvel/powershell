#Requires -Version 7.0
<#
.SYNOPSIS
    Vypise podrobny seznam nainstalovaneho softwaru ze 4 ruznych zdroju
    bez pouziti WMI/CIM a odstrani duplicity (urceno pro PowerShell 7.7.0).
.DESCRIPTION
    Vyuziva PowerShell providery (Registry, FileSystem) a COM API:
    1. Registry provider: Uninstall klice (HKLM 64-bit, HKLM WOW6432Node, HKCU).
    2. Windows Installer COM (WindowsInstaller.Installer): MSI produkty.
    3. Registry provider: AppModel balicky Microsoft Store / UWP.
    4. FileSystem provider: zastupci v Nabidce Start a aplikace v LocalAppData\Programs.
.EXAMPLE
    .\1_instalovany_software.ps1
.EXAMPLE
    .\1_instalovany_software.ps1 -ExportCsv .\software.csv
#>

[CmdletBinding()]
param(
    [string]$ExportCsv
)

function Get-MsiPropertySafe {
    param(
        [Parameter(Mandatory)]$Installer,
        [Parameter(Mandatory)][string]$ProductCode,
        [Parameter(Mandatory)][string]$PropertyName
    )

    try {
        return $Installer.ProductInfo($ProductCode, $PropertyName)
    }
    catch {
        return ''
    }
}

$vsechnyZaznamy = [System.Collections.Generic.List[object]]::new()

# --- ZDROJ 1: Registry provider (Uninstall klice) ---
$uninstallCesty = @(
    @{ Cesta = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'; Zdroj = 'Registr (HKLM 64-bit)' }
    @{ Cesta = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'; Zdroj = 'Registr (HKLM 32-bit)' }
    @{ Cesta = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'; Zdroj = 'Registr (HKCU)' }
)

foreach ($polozkaCesty in $uninstallCesty) {
    $klice = Get-ItemProperty -Path $polozkaCesty.Cesta -ErrorAction SilentlyContinue |
        Where-Object { -not [string]::IsNullOrWhiteSpace($_.DisplayName) }

    foreach ($klic in $klice) {
        $vsechnyZaznamy.Add([PSCustomObject]@{
            Nazev       = $klic.DisplayName.Trim()
            Verze       = if ($klic.DisplayVersion) { [string]$klic.DisplayVersion } else { '' }
            Vydavatel   = if ($klic.Publisher) { [string]$klic.Publisher } else { '' }
            Umisteni    = if ($klic.InstallLocation) { [string]$klic.InstallLocation } else { '' }
            Zdroj       = $polozkaCesty.Zdroj
            Priorita    = 1
        })
    }
}

# --- ZDROJ 2: Windows Installer COM (MSI databaze, bez WMI/CIM) ---
try {
    $installer = New-Object -ComObject WindowsInstaller.Installer
    foreach ($kod in $installer.Products()) {
        $nazev = Get-MsiPropertySafe -Installer $installer -ProductCode $kod -PropertyName 'ProductName'
        if ([string]::IsNullOrWhiteSpace($nazev)) {
            continue
        }

        $vsechnyZaznamy.Add([PSCustomObject]@{
            Nazev     = $nazev.Trim()
            Verze     = Get-MsiPropertySafe -Installer $installer -ProductCode $kod -PropertyName 'VersionString'
            Vydavatel = Get-MsiPropertySafe -Installer $installer -ProductCode $kod -PropertyName 'Publisher'
            Umisteni  = Get-MsiPropertySafe -Installer $installer -ProductCode $kod -PropertyName 'InstallLocation'
            Zdroj     = 'Windows Installer (MSI)'
            Priorita  = 2
        })
    }
}
catch {
    Write-Warning "Nepodarilo se nacist MSI databazi pres COM: $($_.Exception.Message)"
}

# --- ZDROJ 3: Registry provider (Microsoft Store / UWP AppModel balicky) ---
$appModelCesta = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages'
$appModelKlice = Get-ChildItem -Path $appModelCesta -ErrorAction SilentlyContinue
foreach ($balicek in $appModelKlice) {
    $casti = $balicek.PSChildName -split '_'
    if ($casti.Count -ge 2) {
        $surovyNazev = $casti[0]
        # Vynechame ciste GUID systemove interni komponenty bez citelneho nazvu
        if ($surovyNazev -match '^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$') {
            continue
        }

        $vydavatel = if ($surovyNazev -match '^([^.]+)\.') { $Matches[1] } else { '' }
        $vsechnyZaznamy.Add([PSCustomObject]@{
            Nazev     = $surovyNazev
            Verze     = $casti[1]
            Vydavatel = $vydavatel
            Umisteni  = ''
            Zdroj     = 'Registr (AppModel/Store)'
            Priorita  = 3
        })
    }
}

# --- ZDROJ 4: FileSystem provider (Nabidka Start .lnk + LocalAppData\Programs) ---
$shell = New-Object -ComObject WScript.Shell
$startMenuCesty = @(
    "$env:ProgramData\Microsoft\Windows\Start Menu\Programs",
    "$env:APPDATA\Microsoft\Windows\Start Menu\Programs"
)

foreach ($startCesta in $startMenuCesty) {
    if (-not (Test-Path -LiteralPath $startCesta)) {
        continue
    }

    $zastupci = Get-ChildItem -LiteralPath $startCesta -Filter '*.lnk' -Recurse -ErrorAction SilentlyContinue
    foreach ($lnk in $zastupci) {
        $nazev = [System.IO.Path]::GetFileNameWithoutExtension($lnk.Name)
        if ($nazev -match '(?i)uninstall|odinstalovat|readme|help|nápověda') {
            continue
        }

        $cil = ''
        try {
            $cil = $shell.CreateShortcut($lnk.FullName).TargetPath
        }
        catch {
            $cil = $lnk.FullName
        }

        $vsechnyZaznamy.Add([PSCustomObject]@{
            Nazev     = $nazev.Trim()
            Verze     = ''
            Vydavatel = ''
            Umisteni  = $cil
            Zdroj     = 'FileSystem (Start Menu)'
            Priorita  = 4
        })
    }
}

$localPrograms = Join-Path -Path $env:LOCALAPPDATA -ChildPath 'Programs'
if (Test-Path -LiteralPath $localPrograms) {
    foreach ($slozka in (Get-ChildItem -LiteralPath $localPrograms -Directory -ErrorAction SilentlyContinue)) {
        $vsechnyZaznamy.Add([PSCustomObject]@{
            Nazev     = $slozka.Name.Trim()
            Verze     = ''
            Vydavatel = ''
            Umisteni  = $slozka.FullName
            Zdroj     = 'FileSystem (LocalPrograms)'
            Priorita  = 4
        })
    }
}

# --- Slouceni a odstraneni duplicit ---
# Seradime podle priority zdroje a bohatosti metadat, aby zustal nejdetailnejsi zaznam.
$serazene = $vsechnyZaznamy | Sort-Object Priorita, @{ Expression = { [string]::IsNullOrEmpty($_.Verze) } }, Nazev

$unikatni = [System.Collections.Generic.List[object]]::new()
$videneKlice = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$nazvySVerzi = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

foreach ($zaznam in $serazene) {
    $normNazev = ($zaznam.Nazev -replace '\s+', ' ').Trim()
    $normVerze = $zaznam.Verze.Trim()

    if (-not [string]::IsNullOrEmpty($normVerze)) {
        [void]$nazvySVerzi.Add($normNazev)
        $klic = "$normNazev|$normVerze"
    }
    else {
        # Pokud uz stejny program zname i s verzi, zaznam bez verze preskocime.
        if ($nazvySVerzi.Contains($normNazev)) {
            continue
        }
        $klic = "$normNazev|"
    }

    if ($videneKlice.Add($klic)) {
        $unikatni.Add($zaznam)
    }
}

$vystup = $unikatni | Sort-Object Nazev, Verze | Select-Object Nazev, Verze, Vydavatel, Umisteni, Zdroj

Write-Host '=== Souhrn podle zdroju (pred deduplikaci) ===' -ForegroundColor Cyan
$vsechnyZaznamy | Group-Object Zdroj | Select-Object @{ Name = 'Zdroj'; Expression = { $_.Name } }, Count | Format-Table -AutoSize

Write-Host "Celkem nalezeno zaznamu: $($vsechnyZaznamy.Count)"
Write-Host "Po odstraneni duplicit:  $($vystup.Count)`n" -ForegroundColor Green

$vystup | Format-Table Nazev, Verze, Vydavatel, Zdroj -AutoSize

if (-not [string]::IsNullOrWhiteSpace($ExportCsv)) {
    $vystup | Export-Csv -LiteralPath $ExportCsv -NoTypeInformation -Encoding utf8NoBOM
    Write-Host "Exportovano do CSV: $ExportCsv" -ForegroundColor Green
}
