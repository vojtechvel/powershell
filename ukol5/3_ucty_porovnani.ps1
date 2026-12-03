#Requires -Version 7.0
<#
.SYNOPSIS
    Vypise nepouzite ucty (nikdy neprihlasene) a uzamcene ucty pomoci modulu
    LocalAccounts (Get-LocalUser) a pomoci CIM rozhrani, vcetne porovnani obou pristupu.
.NOTES
    Urceno pro PowerShell 7.7.0. Nevyzaduje prava spravce pro cteni lokalnich uctu.
#>

Write-Host '============================================================' -ForegroundColor DarkCyan
Write-Host ' A) RESENI POMOCI POWERSHELL CMDLETU (Get-LocalUser)' -ForegroundColor Cyan
Write-Host '============================================================' -ForegroundColor DarkCyan

$localUsers = Get-LocalUser
$nepouziteLocal = $localUsers | Where-Object { $null -eq $_.LastLogon }

Write-Host "`n--- 1. Vsechny lokalni ucty (Get-LocalUser) ---" -ForegroundColor Yellow
$localUsers | Select-Object Name, Enabled, LastLogon, PasswordRequired | Format-Table -AutoSize

Write-Host '--- 2. Nepouzite ucty (LastLogon -eq $null) ---' -ForegroundColor Yellow
if ($nepouziteLocal) {
    $nepouziteLocal | Select-Object Name, Enabled, LastLogon, Description | Format-Table -AutoSize
}
else {
    Write-Host 'Zadne nepouzite ucty nebyly nalezeny.'
}

Write-Host '--- 3. Uzamcene ucty pomoci Get-LocalUser ---' -ForegroundColor Yellow
Write-Host 'Omezeni: Get-LocalUser NEOBSAHUJE vlastnost Lockout (nelze primo zjistit uzamceni uctu).' -ForegroundColor DarkYellow
Write-Host 'Lze vypsat pouze zakazane ucty (Enabled -eq $false), coz neni totez jako uzamceni:'
$localUsers | Where-Object { -not $_.Enabled } | Select-Object Name, Enabled | Format-Table -AutoSize

Write-Host '============================================================' -ForegroundColor DarkCyan
Write-Host ' B) RESENI POMOCI CIM ROZHRANI (Win32_UserAccount + Win32_NetworkLoginProfile)' -ForegroundColor Cyan
Write-Host '============================================================' -ForegroundColor DarkCyan

$cimUcty = Get-CimInstance -ClassName Win32_UserAccount -Filter 'LocalAccount = True'
$profily = Get-CimInstance -ClassName Win32_NetworkLoginProfile

$cimPrehled = foreach ($ucet in $cimUcty) {
    $profil = $profily | Where-Object { $_.Name -eq $ucet.Caption } | Select-Object -First 1
    [PSCustomObject]@{
        Name           = $ucet.Name
        Caption        = $ucet.Caption
        Disabled       = $ucet.Disabled
        Lockout        = $ucet.Lockout
        LastLogon      = $profil.LastLogon
        NumberOfLogons = $profil.NumberOfLogons
        Nepouzity      = ($null -eq $profil -or $null -eq $profil.LastLogon)
    }
}

Write-Host "`n--- 1. Vsechny lokalni ucty (CIM spojeni obou trid) ---" -ForegroundColor Yellow
$cimPrehled | Select-Object Name, Disabled, Lockout, LastLogon, NumberOfLogons, Nepouzity | Format-Table -AutoSize

Write-Host '--- 2. Nepouzite ucty pomoci CIM (chybi profil nebo LastLogon) ---' -ForegroundColor Yellow
$nepouziteCim = $cimPrehled | Where-Object { $_.Nepouzity }
if ($nepouziteCim) {
    $nepouziteCim | Select-Object Name, Disabled, Lockout, LastLogon | Format-Table -AutoSize
}
else {
    Write-Host 'Zadne nepouzite ucty nebyly nalezeny.'
}

Write-Host '--- 3. Uzamcene ucty pomoci CIM (Lockout -eq $true) ---' -ForegroundColor Yellow
$uzamceneCim = $cimUcty | Where-Object { $_.Lockout -eq $true }
if ($uzamceneCim) {
    $uzamceneCim | Select-Object Name, Disabled, Lockout, Status | Format-Table -AutoSize
}
else {
    Write-Host 'Zadne uzamcene ucty (Lockout = True) nebyly nalezeny.' -ForegroundColor Green
}

Write-Host '============================================================' -ForegroundColor DarkCyan
Write-Host ' C) POROVNANI OBOU PRISTUPU' -ForegroundColor Cyan
Write-Host '============================================================' -ForegroundColor DarkCyan
@(
    [PSCustomObject]@{
        Kriterium          = 'Nepouzite ucty (LastLogon)'
        'Get-LocalUser'    = 'Prime (vlastnost LastLogon)'
        'CIM rozhrani'     = 'Nutno spojit Win32_UserAccount a Win32_NetworkLoginProfile'
    }
    [PSCustomObject]@{
        Kriterium          = 'Uzamcene ucty (Lockout)'
        'Get-LocalUser'    = 'Chybi vlastnost Lockout (umi jen Enabled)'
        'CIM rozhrani'     = 'Prime (Win32_UserAccount.Lockout)'
    }
    [PSCustomObject]@{
        Kriterium          = 'Vzdalene dotazovani'
        'Get-LocalUser'    = 'Pouze lokalne (nebo pres Invoke-Command)'
        'CIM rozhrani'     = 'Nativne pres -ComputerName / -CimSession'
    }
    [PSCustomObject]@{
        Kriterium          = 'Jednoduchost zapisu'
        'Get-LocalUser'    = 'Velmi jednoduche a citelne'
        'CIM rozhrani'     = 'Podrobnejsi, vyzaduje znalost WMI/CIM trid'
    }
) | Format-Table -AutoSize -Wrap
