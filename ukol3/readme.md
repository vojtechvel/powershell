# PowerShell 7.7.0 – vytvoření, záloha a obnova aliasů

## Zadání

V PowerShellu vytvořte alias `np` (`notepad.exe`) a `ct` (`control.exe`). Oba aliasy si zálohujte do formátu JSON a také do formátu XML. Potom oba aliasy smažte a obnovte je z JSON souboru. Znovu je smažte a obnovte z XML souboru.

## Struktura složky

- **`aliasy_zaloha_obnova.ps1`** – skript pro PowerShell 7.7.0 (`pwsh`), který provede všechny kroky zadání včetně ověření po každém kroku.
- **`aliasy.json`** – záloha obou aliasů ve formátu JSON.
- **`aliasy.xml`** – záloha obou aliasů ve formátu PowerShell CLIXML (platné XML).
- **`readme.md`** – dokumentace k řešení a popis jednotlivých příkazů.

## Spuštění v PowerShellu 7.7.0

Spuštění ze složky `ukol3`:

```powershell
pwsh -NoProfile -File .\aliasy_zaloha_obnova.ps1
```

Pokud chcete, aby obnovené aliasy zůstaly aktivní i ve vašem aktuálním okně PowerShellu 7, spusťte skript pomocí dot-sourcingu:

```powershell
. .\aliasy_zaloha_obnova.ps1
```

## Co skript provádí

### 1. Vytvoření aliasů

```powershell
Set-Alias -Name np -Value notepad.exe -Force
Set-Alias -Name ct -Value control.exe -Force
```

- `np` spouští Poznámkový blok (`notepad.exe`).
- `ct` spouští Ovládací panely (`control.exe`).
- Parametr `-Force` zajistí přepsání případně již existujícího aliasu se stejným názvem v aktuální relaci.

### 2. Záloha do JSON a XML

Skript načte oba aliasy přes `Get-Alias`, vybere vlastnosti `Name` a `Definition` a uloží je vedle skriptu (`$PSScriptRoot`):

- **JSON (`aliasy.json`):** pomocí `ConvertTo-Json` a `Set-Content -Encoding utf8NoBOM` (UTF-8 bez BOM).
- **XML (`aliasy.xml`):** pomocí `Export-Clixml`, což je standardní PowerShell formát CLIXML pro serializaci objektů do XML.

Ukázka obsahu `aliasy.json`:

```json
[
  {
    "Name": "np",
    "Definition": "notepad.exe"
  },
  {
    "Name": "ct",
    "Definition": "control.exe"
  }
]
```

### 3. První smazání aliasů

```powershell
Remove-Alias -Name np, ct -Force
```

Cmdlet `Remove-Alias` (dostupný v PowerShellu 7+) odstraní oba aliasy z aktuální relace. Skript následně ověří, že již neexistují.

### 4. Obnova z JSON souboru

```powershell
Get-Content .\aliasy.json -Raw | ConvertFrom-Json | ForEach-Object {
    New-Alias -Name $_.Name -Value $_.Definition
}
```

`ConvertFrom-Json` v PowerShellu 7 automaticky rozbaluje JSON pole na jednotlivé objekty a `New-Alias` oba aliasy znovu vytvoří. Skript předem zkontroluje platnost záznamů ze zálohy a po obnově ověří jejich definici.

### 5. Druhé smazání aliasů

Stejným způsobem pomocí `Remove-Alias -Name np, ct -Force` se oba aliasy znovu odstraní a ověří se jejich smazání.

### 6. Obnova z XML souboru

```powershell
Import-Clixml .\aliasy.xml | ForEach-Object {
    New-Alias -Name $_.Name -Value $_.Definition
}
```

`Import-Clixml` načte serializované objekty ze souboru `aliasy.xml` a `New-Alias` oba aliasy obnoví.

### 7. Závěrečná kontrola

```powershell
Get-Alias -Name np, ct | Format-Table CommandType, Name, Definition -AutoSize
```

Očekávaný výstup:

```text
CommandType Name Definition
----------- ---- ----------
Alias       np   notepad.exe
Alias       ct   control.exe
```

## Kontrola splnění zadání

| Krok | Požadavek | Použité příkazy / výstup |
|---|---|---|
| 1 | Vytvoření aliasu `np` (`notepad.exe`) a `ct` (`control.exe`) | `Set-Alias`, kontrola `Get-Alias` |
| 2 | Záloha obou aliasů do formátu JSON | `ConvertTo-Json` + `Set-Content` -> `aliasy.json` |
| 3 | Záloha obou aliasů do formátu XML | `Export-Clixml` -> `aliasy.xml` |
| 4 | Smazání obou aliasů | `Remove-Alias -Name np, ct -Force` |
| 5 | Obnova obou aliasů z JSON souboru | `Get-Content` + `ConvertFrom-Json` + `New-Alias` |
| 6 | Opětovné smazání obou aliasů | `Remove-Alias -Name np, ct -Force` |
| 7 | Obnova obou aliasů z XML souboru | `Import-Clixml` + `New-Alias` |
| 8 | Ověření funkčnosti v PowerShellu 7.7.0 | `pwsh -NoProfile -File .\aliasy_zaloha_obnova.ps1` |
