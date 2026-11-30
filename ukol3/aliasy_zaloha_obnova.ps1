#Requires -Version 7.0
<#
.SYNOPSIS
    Vytvori aliasy np a ct, zalohuje je do JSON a XML, postupne je smaze
    a obnovi nejprve z JSON a pote z XML (urceno pro PowerShell 7.7.0).
.NOTES
    Pro zachovani obnovenych aliasu v aktualni relaci spustte pomoci dot-sourcingu:
    . .\aliasy_zaloha_obnova.ps1

    Zalozni soubory aliasy.json a aliasy.xml se ukladaji do stejne slozky jako skript.
#>

$pozadovaneAliasy = @(
    [PSCustomObject]@{ Name = 'np'; Definition = 'notepad.exe' }
    [PSCustomObject]@{ Name = 'ct'; Definition = 'control.exe' }
)

$jsonSoubor = Join-Path -Path $PSScriptRoot -ChildPath 'aliasy.json'
$xmlSoubor  = Join-Path -Path $PSScriptRoot -ChildPath 'aliasy.xml'
$krok = 'inicializace'

function Assert-AliasyExist {
    param([Parameter(Mandatory)][object[]]$Ocekavane)

    foreach ($polozka in $Ocekavane) {
        $alias = Get-Alias -Name $polozka.Name -ErrorAction SilentlyContinue
        if ($null -eq $alias -or $alias.Definition -cne $polozka.Definition) {
            throw "Alias '$($polozka.Name)' neexistuje nebo nema ocekavanou definici '$($polozka.Definition)'."
        }
    }
}

function Assert-AliasyRemoved {
    param([Parameter(Mandatory)][object[]]$Ocekavane)

    foreach ($polozka in $Ocekavane) {
        if ($null -ne (Get-Alias -Name $polozka.Name -ErrorAction SilentlyContinue)) {
            throw "Alias '$($polozka.Name)' nebyl odstranen."
        }
    }
}

function Assert-ZalohaValid {
    param(
        [Parameter(Mandatory)][object[]]$Zaznamy,
        [Parameter(Mandatory)][object[]]$Ocekavane,
        [Parameter(Mandatory)][string]$Format
    )

    if ($Zaznamy.Count -ne $Ocekavane.Count) {
        throw "Zaloha $Format obsahuje $($Zaznamy.Count) zaznamu misto ocekavanych $($Ocekavane.Count)."
    }

    foreach ($polozka in $Ocekavane) {
        $shody = @($Zaznamy | Where-Object {
            $null -ne $_ -and $_.Name -ceq $polozka.Name -and $_.Definition -ceq $polozka.Definition
        })
        if ($shody.Count -ne 1) {
            throw "Zaloha $Format neobsahuje platny zaznam pro alias '$($polozka.Name)'."
        }
    }
}

function Remove-PozadovaneAliasy {
    param([Parameter(Mandatory)][object[]]$Aliasy)

    $nazvy = @($Aliasy | ForEach-Object { $_.Name })
    Remove-Alias -Name $nazvy -Scope Script -Force -ErrorAction Stop
    Assert-AliasyRemoved -Ocekavane $Aliasy
}

function Restore-AliasyZeZaznamu {
    param(
        [Parameter(Mandatory)][object[]]$Zaznamy,
        [Parameter(Mandatory)][object[]]$Ocekavane,
        [Parameter(Mandatory)][string]$Format
    )

    Assert-ZalohaValid -Zaznamy $Zaznamy -Ocekavane $Ocekavane -Format $Format
    foreach ($polozka in $Zaznamy) {
        New-Alias -Name $polozka.Name -Value $polozka.Definition -Scope Script -ErrorAction Stop
    }
    Assert-AliasyExist -Ocekavane $Ocekavane
}

try {
    Write-Host "PowerShell verze: $($PSVersionTable.PSVersion)" -ForegroundColor DarkGray

    $krok = '1/7 - vytvoreni aliasu np a ct'
    Write-Host $krok -ForegroundColor Cyan
    foreach ($polozka in $pozadovaneAliasy) {
        Set-Alias -Name $polozka.Name -Value $polozka.Definition -Force -ErrorAction Stop
    }
    Assert-AliasyExist -Ocekavane $pozadovaneAliasy

    $krok = '2/7 - zaloha aliasu do JSON a XML'
    Write-Host $krok -ForegroundColor Cyan
    $dataKeZaloze = @(
        Get-Alias -Name ($pozadovaneAliasy.Name) -ErrorAction Stop |
            Select-Object -Property Name, Definition
    )
    $dataKeZaloze | ConvertTo-Json -Depth 2 -ErrorAction Stop |
        Set-Content -LiteralPath $jsonSoubor -Encoding utf8NoBOM -ErrorAction Stop
    $dataKeZaloze | Export-Clixml -LiteralPath $xmlSoubor -ErrorAction Stop

    $krok = '3/7 - prvni smazani aliasu'
    Write-Host $krok -ForegroundColor Cyan
    Remove-PozadovaneAliasy -Aliasy $pozadovaneAliasy

    $krok = '4/7 - obnova aliasu z JSON souboru'
    Write-Host $krok -ForegroundColor Cyan
    $zJson = @(Get-Content -LiteralPath $jsonSoubor -Raw -Encoding utf8NoBOM -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop)
    Restore-AliasyZeZaznamu -Zaznamy $zJson -Ocekavane $pozadovaneAliasy -Format 'JSON'
    Assert-AliasyExist -Ocekavane $pozadovaneAliasy

    $krok = '5/7 - druhe smazani aliasu'
    Write-Host $krok -ForegroundColor Cyan
    Remove-PozadovaneAliasy -Aliasy $pozadovaneAliasy

    $krok = '6/7 - obnova aliasu z XML souboru'
    Write-Host $krok -ForegroundColor Cyan
    $zXml = @(Import-Clixml -LiteralPath $xmlSoubor -ErrorAction Stop)
    Restore-AliasyZeZaznamu -Zaznamy $zXml -Ocekavane $pozadovaneAliasy -Format 'XML'
    Assert-AliasyExist -Ocekavane $pozadovaneAliasy

    $krok = '7/7 - zaverecna kontrola'
    Write-Host $krok -ForegroundColor Cyan
    Get-Alias -Name ($pozadovaneAliasy.Name) | Format-Table CommandType, Name, Definition -AutoSize
    Write-Host 'Hotovo: oba aliasy byly uspesne zalohovany, smazany a obnoveny z JSON i XML.' -ForegroundColor Green
    Write-Host "JSON zaloha: $jsonSoubor"
    Write-Host "XML zaloha:  $xmlSoubor"
}
catch {
    Write-Error "Skript selhal v kroku '$krok': $($_.Exception.Message)"
}
