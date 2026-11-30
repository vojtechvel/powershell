#Requires -Version 7.0
<#
.SYNOPSIS
    Spocita pocet znaku (s mezerami i bez mezer), samohlasek a slov
    v zadanem textu (urceno pro PowerShell 7.7.0).
.DESCRIPTION
    Text lze predat jako parametr v terminalu, pres rouru (pipeline),
    interaktivne pomoci Read-Host nebo spustit vestaveny test prepinacem -Test.
.EXAMPLE
    .\analyza_textu.ps1 "Ahoj světe!"
.EXAMPLE
    .\analyza_textu.ps1 -Test
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0, ValueFromPipeline = $true)]
    [string]$Text,

    [switch]$Test
)

begin {
    function Get-TextStatistiky {
        param([Parameter(Mandatory)][string]$Vstup)

        $znakySMezerami = $Vstup.Length
        $znakyBezMezer  = ([regex]::Replace($Vstup, '\s+', '')).Length
        $samohlasky     = ([regex]::Matches($Vstup, '[aeiouyáéěíóúůý]', 'IgnoreCase')).Count

        # Slova oddelena bilymi znaky; pripadne prazdne vstupy maji 0 slov.
        $orezany = $Vstup.Trim()
        $slova = if ([string]::IsNullOrEmpty($orezany)) {
            0
        }
        else {
            ([regex]::Split($orezany, '\s+')).Count
        }

        return [PSCustomObject]@{
            ZnakySMezerami = $znakySMezerami
            ZnakyBezMezer  = $znakyBezMezer
            Samohlasky     = $samohlasky
            Slova          = $slova
        }
    }

    $castiTextu = [System.Collections.Generic.List[string]]::new()
}

process {
    if ($null -ne $Text -and $Text.Length -gt 0) {
        $castiTextu.Add($Text)
    }
}

end {
    if ($Test) {
        $analyzovanyText = 'Lewis Powell působil jako právník specializující se na tabákový průmysl ve společnosti Philip Morris. Byl pověřen, aby pro Americkou obchodní komoru vypracoval důvěrný dokument s cílem obnovit a rozšířit vliv korporací.'
    }
    elseif ($castiTextu.Count -gt 0) {
        $analyzovanyText = $castiTextu -join "`n"
    }
    else {
        $analyzovanyText = Read-Host 'Zadejte text k analyze'
        if ([string]::IsNullOrWhiteSpace($analyzovanyText)) {
            Write-Warning 'Nebyl zadan zadny text.'
            return
        }
    }

    $statistiky = Get-TextStatistiky -Vstup $analyzovanyText

    Write-Host '--- Vysledek analyzy textu ---' -ForegroundColor Cyan
    Write-Host "Pocet znaku (s mezerami): $($statistiky.ZnakySMezerami)"
    Write-Host "Pocet znaku (bez mezer):  $($statistiky.ZnakyBezMezer)"
    Write-Host "Pocet samohlasek:         $($statistiky.Samohlasky)"
    Write-Host "Pocet slov:               $($statistiky.Slova)"
}
