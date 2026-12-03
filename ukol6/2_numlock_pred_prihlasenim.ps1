#Requires -Version 7.0
<#
.SYNOPSIS
    Zjisti pres PowerShell Registry provider, zda je pred prihlasenim uzivatele
    zapnuty NumLock, a pokud neni, provede zmenu (urceno pro PowerShell 7.7.0).
.DESCRIPTION
    Hodnota InitialKeyboardIndicators v klici:
    Registry::HKEY_USERS\.DEFAULT\Control Panel\Keyboard
    urcuje stav NumLock pred prihlasenim uzivatele (bit 1 = hodnota 2).
    Napr. 2147483648 (0x80000000) = NumLock vypnut, 2147483650 (0x80000002) = zapnut.
.EXAMPLE
    .\2_numlock_pred_prihlasenim.ps1 -WhatIf
.EXAMPLE
    .\2_numlock_pred_prihlasenim.ps1
#>

[CmdletBinding(SupportsShouldProcess)]
param()

$cestaDefault = 'Registry::HKEY_USERS\.DEFAULT\Control Panel\Keyboard'
$cestaAktualniUzivatel = 'HKCU:\Control Panel\Keyboard'
$nazevHodnoty = 'InitialKeyboardIndicators'

function Test-NumLockZapnut {
    param([Parameter(Mandatory)][string]$Hodnota)

    $cislo = [int64]0
    if ([int64]::TryParse($Hodnota, [ref]$cislo)) {
        return (($cislo -band 2) -ne 0), $cislo
    }
    return $false, 0
}

Write-Host '=== Kontrola stavu NumLock pomoci Registry provideru ===' -ForegroundColor Cyan

$aktualniDefault = (Get-ItemProperty -Path $cestaDefault -Name $nazevHodnoty -ErrorAction Stop).$nazevHodnoty
$jeZapnutDefault, $cisloDefault = Test-NumLockZapnut -Hodnota $aktualniDefault

$aktualniUser = (Get-ItemProperty -Path $cestaAktualniUzivatel -Name $nazevHodnoty -ErrorAction SilentlyContinue).$nazevHodnoty
$jeZapnutUser, $null = Test-NumLockZapnut -Hodnota ([string]$aktualniUser)

Write-Host "Pred prihlasenim (HKEY_USERS\.DEFAULT): InitialKeyboardIndicators = $aktualniDefault -> NumLock je $(if ($jeZapnutDefault) { 'ZAPNUT' } else { 'VYPNUT' })"
Write-Host "Pro prihlaseneho uzivatele (HKCU):       InitialKeyboardIndicators = $aktualniUser -> NumLock je $(if ($jeZapnutUser) { 'ZAPNUT' } else { 'VYPNUT' })"

if ($jeZapnutDefault) {
    Write-Host 'NumLock je pred prihlasenim jiz zapnut. Zmena neni potreba.' -ForegroundColor Green
    return
}

# Nastavime bit 1 (hodnota 2), pricemz zachovame vyssi bity (napr. 2147483648 -> 2147483650).
$novaHodnota = [string]($cisloDefault -bor 2)

if ($PSCmdlet.ShouldProcess($cestaDefault, "Nastavit $nazevHodnoty na '$novaHodnota' (zapnout NumLock)")) {
    try {
        Set-ItemProperty -Path $cestaDefault -Name $nazevHodnoty -Value $novaHodnota -ErrorAction Stop
        $overeni = (Get-ItemProperty -Path $cestaDefault -Name $nazevHodnoty).$nazevHodnoty
        Write-Host "Zmena uspesne provedena: InitialKeyboardIndicators = $overeni (NumLock ZAPNUT)." -ForegroundColor Green
    }
    catch {
        Write-Warning "Zapis do '$cestaDefault' se nezdaril: $($_.Exception.Message)"
        Write-Host 'Poznamka: Uprava klice HKEY_USERS\.DEFAULT vyzaduje spusteni PowerShellu 7 jako spravce (Run as Administrator).' -ForegroundColor Yellow
    }
}
