# PowerShell 7.7.0 – správa systému pomocí CIM rozhraní

## Zadání

1. Zjistěte vlastnosti třídy umožňující spravovat tiskárny. Změňte umístění faxu.
2. V informačních systémech MO se disk `C:` nazývá `"System"` a disk `D:` `"Data"`. Zjistěte, jak se nazývá váš disk `C:` a případně ho přejmenujte na `"System"`.
3. Vypište seznam nepoužitých účtů (účtů, ke kterým se nikdo nikdy nepřihlásil) a seznam uzamčených účtů. Porovnejte řešení pomocí vhodného příkazu PowerShellu pro práci s uživatelskými účty a řešení pomocí CIM rozhraní.

## Struktura složky

- **`1_tiskarny_fax.ps1`** – výpis vlastností třídy `Win32_Printer`, zobrazení tiskáren a změna vlastnosti `Location` u tiskárny `Fax` pomocí `Set-CimInstance`.
- **`2_disk_system.ps1`** – zjištění názvu svazku disku `C:` (`Win32_LogicalDisk.VolumeName`) a jeho přejmenování na `System`.
- **`3_ucty_porovnani.ps1`** – výpis nepoužitých a uzamčených účtů pomocí `Get-LocalUser` i pomocí CIM (`Win32_UserAccount` + `Win32_NetworkLoginProfile`) a jejich srovnání.
- **`readme.md`** – dokumentace řešení a výsledků ověření na tomto počítači.

---

## 1. Tiskárny a změna umístění faxu (`1_tiskarny_fax.ps1`)

### Použité CIM příkazy

```powershell
# Výpis vlastností třídy Win32_Printer
(Get-CimClass -ClassName Win32_Printer).CimClassProperties

# Načtení tiskárny Fax a změna jejího umístění (vyžaduje práva správce)
$fax = Get-CimInstance -ClassName Win32_Printer -Filter "Name = 'Fax'"
Set-CimInstance -InputObject $fax -Property @{ Location = 'Kancelar 101' }
```

### Spuštění

```powershell
# Náhled změny bez úpravy systému
pwsh -NoProfile -File .\1_tiskarny_fax.ps1 -WhatIf

# Provedení změny (v terminálu spuštěném jako správce)
pwsh -NoProfile -File .\1_tiskarny_fax.ps1 -NoveUmisteni 'Kancelar 101'
```

- Třída `Win32_Printer` má **86 vlastností**, přičemž vlastnost `Location` má kvalifikátor `write = True`, takže ji lze měnit přímo pomocí `Set-CimInstance`.
- Na tomto počítači existuje tiskárna `Fax` s prázdnou hodnotou `Location` (`''`). Úprava vlastností tiskárny vyžaduje spuštění `pwsh` jako správce (*Run as Administrator*).

---

## 2. Název disku `C:` a přejmenování na `"System"` (`2_disk_system.ps1`)

### Použité CIM příkazy

```powershell
# Zjištění aktuálního názvu disku C: a D:
Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:' OR DeviceID='D:'" |
    Select-Object DeviceID, VolumeName, FileSystem

# Přejmenování disku C: na "System" (vyžaduje práva správce)
$diskC = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'"
Set-CimInstance -InputObject $diskC -Property @{ VolumeName = 'System' }
```

### Zjištěný stav na tomto počítači

- Disk `C:` nemá nastavený název svazku (`VolumeName` je prázdné `""`, souborový systém `NTFS`).
- Disk `D:` má název `"Nový svazek"`.
- Protože se disk `C:` nejmenuje `"System"`, skript jej po spuštění s právy správce přejmenuje na `"System"`. Při spuštění bez práv správce nebo s `-WhatIf` bezpečně zobrazí aktuální stav a upozorní na nutnost elevace.

---

## 3. Nepoužité a uzamčené účty + porovnání (`3_ucty_porovnani.ps1`)

### A) Řešení pomocí PowerShell cmdletu `Get-LocalUser`

```powershell
# Nepoužité účty (nikdo se k nim nikdy nepřihlásil)
Get-LocalUser | Where-Object { $null -eq $_.LastLogon }
```

- **Výsledek na tomto PC:** `Administrator`, `DefaultAccount`, `Guest`, `WDAGUtilityAccount` (všechny mají `LastLogon` prázdné; účet `vojta` má poslední přihlášení `09.09.2024 23:35:47`).
- **Omezení:** Objekt vrácený `Get-LocalUser` **neobsahuje vlastnost pro uzamčení účtu** (`Lockout`) – obsahuje pouze `Enabled` (zda je účet povolený/zakázaný, což není totéž jako uzamčení po chybných heslech).

### B) Řešení pomocí CIM rozhraní

```powershell
# Uzamčené účty (Lockout = True)
Get-CimInstance -ClassName Win32_UserAccount -Filter "LocalAccount = True AND Lockout = True"

# Nepoužité účty (spojení Win32_UserAccount a Win32_NetworkLoginProfile)
$ucty = Get-CimInstance -ClassName Win32_UserAccount -Filter 'LocalAccount = True'
$profily = Get-CimInstance -ClassName Win32_NetworkLoginProfile
foreach ($ucet in $ucty) {
    $profil = $profily | Where-Object { $_.Name -eq $ucet.Caption }
    if ($null -eq $profil -or $null -eq $profil.LastLogon) {
        $ucet.Name
    }
}
```

- **Výsledek na tomto PC:**
  - **Nepoužité účty:** `Administrator`, `DefaultAccount`, `Guest`, `WDAGUtilityAccount` (nemají záznam s `LastLogon` v `Win32_NetworkLoginProfile`).
  - **Uzamčené účty:** žádný (`Lockout = False` u všech 5 lokálních účtů).

### Porovnání obou přístupů

| Kritérium | `Get-LocalUser` (`Microsoft.PowerShell.LocalAccounts`) | CIM rozhraní (`Win32_UserAccount` + `Win32_NetworkLoginProfile`) |
|---|---|---|
| **Nepoužité účty (`LastLogon`)** | **Přímo** – vlastnost `LastLogon` je součástí objektu | **Nepřímo** – `Win32_UserAccount` nemá `LastLogon`, je nutné napojení na `Win32_NetworkLoginProfile` přes `Caption` = `Name` |
| **Uzamčené účty (`Lockout`)** | **Chybí** – zná jen `Enabled` (zakázaný vs. povolený účet) | **Přímo** – `Win32_UserAccount` má logickou vlastnost `Lockout` i `Disabled` |
| **Vzdálená správa** | Pouze lokálně (nebo přes `Invoke-Command`) | Nativně přes parametry `-ComputerName` / `-CimSession` |
| **Přehlednost zápisu** | Stručný a snadno čitelný zápis | Složitější, vyžaduje znalost konkrétních WMI/CIM tříd |

**Závěr:** Ani jeden z příkazů sám o sobě neposkytuje oba údaje najednou. `Get-LocalUser` je nejjednodušší pro zjištění `LastLogon` (nepoužité účty), zatímco CIM `Win32_UserAccount` je nezbytný pro zjištění skutečného uzamčení účtu (`Lockout`).
