#Requires -Version 7.0
<#
.SYNOPSIS
    Overi, zda je zadany text palindrom (urceno pro PowerShell 7.7.0).
.DESCRIPTION
    Pred porovnanim text prevede na mala pismena, odstrani diakritiku
    (napr. "Kobyla ma maly bok" -> "kobylamamalybok") a vynecha mezery
    i interpunkci. Podporuje predani textu parametrem, rourou (pipeline),
    interaktivnim zadanim i prepinacem -Test pro ukazkove vety ze zadani.
.EXAMPLE
    .\palindrom.ps1 "Jelenovi pivo nelej"
.EXAMPLE
    .\palindrom.ps1 -Test
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0, ValueFromPipeline = $true)]
    [string]$Text,

    [switch]$Test
)

begin {
    function Remove-Diakritika {
        param([Parameter(Mandatory)][string]$Vstup)

        $normalizovany = $Vstup.Normalize([System.Text.NormalizationForm]::FormD)
        $sb = [System.Text.StringBuilder]::new($normalizovany.Length)
        foreach ($znak in $normalizovany.ToCharArray()) {
            $kategorie = [System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($znak)
            if ($kategorie -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) {
                [void]$sb.Append($znak)
            }
        }
        return $sb.ToString().Normalize([System.Text.NormalizationForm]::FormC)
    }

    function Test-Palindrom {
        param([Parameter(Mandatory)][string]$Vstup)

        $bezDiakritiky = Remove-Diakritika -Vstup $Vstup.ToLowerInvariant()
        # Ponecha pouze pismena a cislice, aby mezery a interpunkce neovlivnily kontrolu.
        $cistyText = [regex]::Replace($bezDiakritiky, '[^\p{L}\p{N}]', '')

        if ([string]::IsNullOrEmpty($cistyText)) {
            return [PSCustomObject]@{
                Text        = $Vstup
                Normalizovany = ''
                JePalindrom = $false
            }
        }

        $znaky = $cistyText.ToCharArray()
        [array]::Reverse($znaky)
        $obraceny = -join $znaky

        return [PSCustomObject]@{
            Text          = $Vstup
            Normalizovany = $cistyText
            JePalindrom   = ($cistyText -ceq $obraceny)
        }
    }

    $vstupy = [System.Collections.Generic.List[string]]::new()
}

process {
    if (-not [string]::IsNullOrWhiteSpace($Text)) {
        $vstupy.Add($Text)
    }
}

end {
    if ($Test) {
        $testovaciVety = @(
            'Jelenovi pivo nelej',
            'Kobyla má malý bok',
            'Kupředu udeř puk',
            'Dal kopat Ota poklad',
            'Toto není palindrom'
        )
        foreach ($veta in $testovaciVety) {
            $vstupy.Add($veta)
        }
    }
    elseif ($vstupy.Count -eq 0) {
        $zadano = Read-Host 'Zadejte text pro kontrolu palindromu'
        if ([string]::IsNullOrWhiteSpace($zadano)) {
            Write-Warning 'Nebyl zadan zadny text.'
            return
        }
        $vstupy.Add($zadano)
    }

    foreach ($polozka in $vstupy) {
        $vysledek = Test-Palindrom -Vstup $polozka
        $verdikt = if ($vysledek.JePalindrom) { 'JE palindrom' } else { 'NENI palindrom' }
        $barva = if ($vysledek.JePalindrom) { 'Green' } else { 'Red' }

        Write-Host "`"$($vysledek.Text)`" -> " -NoNewline
        Write-Host $verdikt -ForegroundColor $barva -NoNewline
        Write-Host " (upraveno: $($vysledek.Normalizovany))" -ForegroundColor DarkGray
    }
}
