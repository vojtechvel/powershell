# PowerShell 7.7.0 – PowerShell Providers (software a NumLock)

## Zadání

1. Vytvořte skript, který vypíše co nejpodrobnější seznam nainstalovaného softwaru ve Windows. Najděte alespoň 3 různé zdroje informací o instalovaném softwaru, ale nepoužívejte rozhraní WMI/CIM. Veškerý nalezený software spojte do jednoho seznamu, ze kterého odstraníte duplicity.
2. Zjistěte, zda je před přihlášením uživatele zapnuta klávesa NumLock. Pokud není, tak proveďte potřebnou změnu.

## Struktura složky

- **`1_instalovany_software.ps1`** – sběr nainstalovaného softwaru ze 4 různých zdrojů bez použití WMI/CIM, sloučení a deduplikace.
- **`2_numlock_pred_prihlasenim.ps1`** – kontrola a případné zapnutí klávesy NumLock před přihlášením přes PowerShell Registry provider.
- **`readme.md`** – dokumentace řešení a výsledky ověření.

---

## 1. Seznam nainstalovaného softwaru (`1_instalovany_software.ps1`)

### Použité zdroje (bez WMI/CIM)

1. **PowerShell Registry Provider – klíče `Uninstall`:**
   - `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*` (64bitové aplikace)
   - `HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*` (32bitové aplikace)
   - `HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*` (aplikace pro aktuálního uživatele)
2. **Windows Installer COM (`WindowsInstaller.Installer`):**
   - přímý dotaz na produkty z MSI databáze (`ProductName`, `VersionString`, `Publisher`, `InstallLocation`).
3. **PowerShell Registry Provider – `AppModel` (Microsoft Store / UWP aplikace):**
   - `HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages`.
4. **PowerShell FileSystem Provider – Nabídka Start a `LocalAppData\Programs`:**
   - zástupci `.lnk` ve složkách `Start Menu\Programs` (společné i uživatelské) a podsložky v `$env:LOCALAPPDATA\Programs` (zachytí i přenosné nebo uživatelské aplikace bez záznamu v `Uninstall`).

### Odstranění duplicit

Záznamy se seřadí podle priority zdroje (nejbohatší metadata z `Uninstall` a `MSI` mají přednost před zástupci ze `Start Menu`). Deduplikace pomocí `HashSet` s klíčem `Název|Verze` zachová různé verze stejného programu (např. různé verze Pythonu), ale odfiltruje stejné aplikace nalezené ve více zdrojích (včetně záznamů bez verze, pokud již existuje podrobnější záznam s verzí).

### Spuštění v PowerShellu 7.7.0

```powershell
pwsh -NoProfile -File .\1_instalovany_software.ps1
# Volitelný export do CSV:
pwsh -NoProfile -File .\1_instalovany_software.ps1 -ExportCsv .\software.csv
```

---

## 2. Klávesa NumLock před přihlášením (`2_numlock_pred_prihlasenim.ps1`)

### Princip přes Registry Provider

Stav klávesy NumLock před přihlášením určuje hodnota **`InitialKeyboardIndicators`** v klíči registru:

```text
Registry::HKEY_USERS\.DEFAULT\Control Panel\Keyboard
```

Rozhodující je **bit 1** (hodnota `2`):
- `0` nebo `2147483648` (`0x80000000`) → NumLock je **vypnutý**.
- `2` nebo `2147483650` (`0x80000002`) → NumLock je **zapnutý**.

### Zjištěný stav na tomto počítači

- **`HKEY_USERS\.DEFAULT\Control Panel\Keyboard`:** `InitialKeyboardIndicators = 2147483648` → **NumLock je před přihlášením VYPNUT**.
- **`HKCU:\Control Panel\Keyboard` (přihlášený uživatel):** `InitialKeyboardIndicators = 2` → po přihlášení je **ZAPNUT**.

Skript proto vypočítá novou hodnotu bitovým operátorem `-bor 2` (`2147483648 -bor 2` = **`2147483650`**) a zapíše ji pomocí `Set-ItemProperty`.

### Spuštění v PowerShellu 7.7.0

```powershell
# Náhled změny bez zápisu do registru
pwsh -NoProfile -File .\2_numlock_pred_prihlasenim.ps1 -WhatIf

# Provedení změny (v terminálu spuštěném jako správce)
pwsh -NoProfile -File .\2_numlock_pred_prihlasenim.ps1
```
