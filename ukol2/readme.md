# PowerShell 7.7.0 – paleta 16 přednastavených barev terminálu

## Zadání

Vytvořte skript, který vykreslí paletu 16 odstínů barev přednastavených v terminálu.

## Struktura složky

- **`pallet.ps1`** – skript pro PowerShell 7.7.0 (`pwsh`), který vykreslí všech 16 barev terminálu ve třech přehledných sloupcích.
- **`readme.md`** – dokumentace k řešení a vysvětlení použitých příkazů.

## Spuštění v PowerShellu 7.7.0

```powershell
pwsh -NoProfile -File .\pallet.ps1
```

## Popis řešení

Skript načte všech 16 přednastavených barev konzole přímo z výčtového typu `[System.ConsoleColor]` a pro každou barvu vypíše jeden řádek rozdělený do tří zarovnaných sloupců o šířce 20 znaků:

1. **První sloupec** – název barvy v neutrálním zobrazení (šedý text `Gray` na černém pozadí `Black`).
2. **Druhý sloupec** – název barvy vykreslený jako barva písma (`-ForegroundColor $barva`) na černém pozadí. Barva `Black` splývá s černým pozadím, což odpovídá vzorové paletě.
3. **Třetí sloupec** – šedý text (`Gray`) vykreslený na pozadí dané barvy (`-BackgroundColor $barva`). Barva `Gray` splývá se šedým pozadím.

### Vysvětlení jednotlivých částí skriptu

- **`#Requires -Version 7.0`** – vyžaduje spuštění v PowerShellu 7+ (ověřeno v PowerShellu 7.7.0).
- **`[Enum]::GetValues([System.ConsoleColor])`** – vrátí všech 16 standardních barev terminálu v pevně daném pořadí (`Black`, `DarkBlue`, `DarkGreen`, `DarkCyan`, `DarkRed`, `DarkMagenta`, `DarkYellow`, `Gray`, `DarkGray`, `Blue`, `Green`, `Cyan`, `Red`, `Magenta`, `Yellow`, `White`).
- **`PadRight($sirkaSloupce)`** – zarovná název barvy zprava mezerami na pevnou šířku 20 znaků, aby všechny tři sloupce (včetně barevného bloku pozadí ve třetím sloupci) tvořily rovný obdélník.
- **`Write-Host ... -NoNewline`** – první dva sloupce ponechají kurzor na stejném řádku, třetí `Write-Host` bez `-NoNewline` řádek ukončí.

## Ukázka textového výstupu (16 barev)

```text
Black               Black               Black               
DarkBlue            DarkBlue            DarkBlue            
DarkGreen           DarkGreen           DarkGreen           
DarkCyan            DarkCyan            DarkCyan            
DarkRed             DarkRed             DarkRed             
DarkMagenta         DarkMagenta         DarkMagenta         
DarkYellow          DarkYellow          DarkYellow          
Gray                Gray                Gray                
DarkGray            DarkGray            DarkGray            
Blue                Blue                Blue                
Green               Green               Green               
Cyan                Cyan                Cyan                
Red                 Red                 Red                 
Magenta             Magenta             Magenta             
Yellow              Yellow              Yellow              
White               White               White               
```

V terminálu je druhý sloupec obarvený pomocí `-ForegroundColor` a třetí pomocí `-BackgroundColor`.
