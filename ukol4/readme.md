# PowerShell 7.7.0 – práce s řetězci (palindrom a analýza textu)

## Zadání

1. Vytvořte program v PowerShellu, který ověří, že zadaný text je palindrom. K testu použijte např. `"Jelenovi pivo nelej"`, `"Kobyla má malý bok"`, `"Kupředu udeř puk"`, `"Dal kopat Ota poklad"`, `"Toto není palindrom"`.
2. Vytvořte program, kterému v terminálu předáte text, a vypíše počet znaků textu s mezerami i bez mezer, počet samohlásek a počet slov. Testovací text by měl mít **31 slov, 77 samohlásek a 219 znaků**.

## Struktura složky

- **`palindrom.ps1`** – skript pro ověření palindromu (včetně podpory české diakritiky, velkých/malých písmen, mezer a interpunkce).
- **`analyza_textu.ps1`** – skript pro výpočet počtu znaků s mezerami, znaků bez mezer, samohlásek a slov.
- **`readme.md`** – dokumentace k oběma úlohám, způsob spuštění a popis řešení.

---

## 1. Ověření palindromu (`palindrom.ps1`)

### Spuštění v PowerShellu 7.7.0

```powershell
# Předání textu parametrem
pwsh -NoProfile -File .\palindrom.ps1 "Jelenovi pivo nelej"

# Předání textu rourou (pipeline)
"Kobyla má malý bok" | .\palindrom.ps1

# Spuštění bez parametrů (interaktivní zadání přes Read-Host)
.\palindrom.ps1

# Spuštění vestavěných testovacích vět ze zadání
pwsh -NoProfile -File .\palindrom.ps1 -Test
```

### Popis řešení

Aby kontrola správně fungovala i pro české věty typu `"Kobyla má malý bok"` (`á`/`a`, `ý`/`y`) nebo `"Dal kopat Ota poklad"` (velká/malá písmena, mezery), skript před porovnáním vstup normalizuje:

1. **Převod na malá písmena** (`ToLowerInvariant()`).
2. **Odstranění diakritiky** – text se rozloží pomocí `Normalize(FormD)` na základní znaky a diakritické značky (`NonSpacingMark` zjištěné přes `[System.Globalization.CharUnicodeInfo]::GetUnicodeCategory`), značky se vynechají a výsledek se složí zpět (`FormC`).
3. **Odstranění mezer a interpunkce** – regulární výraz `'[^\p{L}\p{N}]'` ponechá pouze písmena a číslice.
4. **Porovnání s obráceným řetězcem** – znaky se převedou na pole (`ToCharArray()`), obrátí pomocí `[array]::Reverse()` a spojí (`-join`). Shoda (`-ceq`) znamená, že jde o palindrom.

### Ověřené výsledky (`-Test`)

- `"Jelenovi pivo nelej"` → **JE palindrom** (`jelenovipivonelej`)
- `"Kobyla má malý bok"` → **JE palindrom** (`kobylamamalybok`)
- `"Kupředu udeř puk"` → **JE palindrom** (`kupreduuderpuk`)
- `"Dal kopat Ota poklad"` → **JE palindrom** (`dalkopatotapoklad`)
- `"Toto není palindrom"` → **NENÍ palindrom** (`totonenipalindrom`)

---

## 2. Analýza textu (`analyza_textu.ps1`)

### Spuštění v PowerShellu 7.7.0

```powershell
# Předání textu přímo v terminálu jako parametr
pwsh -NoProfile -File .\analyza_textu.ps1 "Váš libovolný text..."

# Předání textu rourou (pipeline)
"Váš libovolný text..." | .\analyza_textu.ps1

# Interaktivní zadání po spuštění bez parametrů
.\analyza_textu.ps1

# Spuštění testovacího textu ze zadání
pwsh -NoProfile -File .\analyza_textu.ps1 -Test
```

### Popis řešení

- **Počet znaků s mezerami:** `$Vstup.Length` vrátí celkový počet znaků včetně mezer a interpunkce.
- **Počet znaků bez mezer:** `[regex]::Replace($Vstup, '\s+', '').Length` odstraní všechny bílé znaky a spočítá zbývající znaky.
- **Počet samohlásek:** `[regex]::Matches($Vstup, '[aeiouyáéěíóúůý]', 'IgnoreCase').Count` spočítá všechny české i anglické samohlásky bez ohledu na velikost písmen.
- **Počet slov:** vstup se nejprve ořízne (`Trim()`) a rozdělí podle bílých znaků pomocí `[regex]::Split($orezany, '\s+')`.

### Ověřený výsledek pro testovací text (`-Test`)

```text
--- Vysledek analyzy textu ---
Pocet znaku (s mezerami): 219
Pocet znaku (bez mezer):  189
Pocet samohlasek:         77
Pocet slov:               31
```

Výsledky přesně odpovídají zadání (**31 slov, 77 samohlásek, 219 znaků**).
