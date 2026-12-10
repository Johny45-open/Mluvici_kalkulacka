# Plán: rozšíření elektrotechnického režimu

## 1. Potvrzená příčina současného problému

`ElectricianCalculation` (models.dart:594) má pouze hodnoty `voltage`, `current`, `resistance`. `_electricianCalculationFromButton` (calculator_screen.dart:2626) mapuje jen `OHM_V/I/R`. `_calculateElectricianResult` (2797) počítá jen U=I×R, I=U/R, R=U/I. Neexistuje větev pro výkon P, takže nelze počítat výkon.

## 2. Přehled existující architektury

- `CalculatorMode.electrician`, state `_selectedElectricianCalculation`.
- Vstup: dva výrazy oddělené `;`, `_parseElectricianInputValues` vrací List<double>.
- Výsledek: `_calculateElectricianResult` → `_getScaledValueAndPrefix`, formátování jednotky, hláška `_l10n.elecResult`.
- Historie: `currentExpression = '${_getElectricianHistoryName(calculation)}($display)'`, `_lastNumericValue = result`.
- Lokalizace: app_cs.arb / app_en.arb, generované app_localizations*.dart.
- Testy: keypad_spatial_stability_test.dart a další.

## 3. Návrh UI

Čtyři oblasti implementovat jako výběr operace (standardní DropdownButton / segmented control) místo nových tlačítek v numerické klávesnici:

1. Ohmův zákon a výkon: výběr „co počítat“ (U, I, R, P) s automatickým určením dvou vstupů.
2. Reaktance: Xc, XL (f, C/L).
3. Činný/zdánlivý/jalový výkon: P, S, Q.
4. Odpor vodiče: R = ρ·l/S.

Při výběru oznámit název, vstupy, jednotky, pořadí přes `_selectElectricianCalculation` → speak.

## 4. Výpočetní architektura

Vytvořit samostatnou čistou Dart službu `lib/electrician_calculations.dart` (pure functions) s výjimkou `_ElectricianInputException`. Všechny vzorce tam. UI volá službu, formátování zůstává v calculator_screen.

Vzorce (ověřené):
- U=I·R, I=U/R, R=U/I
- P=U·I, P=I²·R, P=U²/R
- Xc=1/(2πfC) (C v F, vstup µF → ×1e-6)
- XL=2πfL (L v H, vstup mH → ×1e-3)
- P=U·I·cos φ°, S=U·I, Q=U·I·sin φ° (φ ve stupních, sin/cos převod)
- R=ρ·l/S (ρ Ω·mm²/m, l m, S mm²)

## 5. Soubory k úpravě/vytvoření

- lib/models.dart: rozšířit `ElectricianCalculation` enum (nové hodnoty).
- lib/electrician_calculations.dart (nový): čistá logika.
- lib/calculator_screen.dart: mapování, výpočet, formátování, UI výběr.
- lib/l10n/app_cs.arb, app_en.arb: nové klíče (názvy, vstupy, jednotky, tutorialElectrician).
- test/electrician_calculations_test.dart (nový).
- test/electrician_widget_test.dart (nový).

## 6. Nové testy

Jednotkové: všechny vzorce, dělení nulou, f=0, C=0, L=0, S=0, neplatná ρ, špatný počet vstupů, Infinity/NaN, záporný φ. Widgetové: přístupnost, hlas, navigace, klávesnice.

## 7. Rizika regresí

- Změna enumu může rozbít exhaustive switch v UI → nutné doplnit všechny.
- Historie/ANS musí zůstat `_lastNumericValue = result`.
- Lokalizace: generované soubory se musí regenerovat (flutter gen-l10n).

## 8. Ověření vzorců

Všechny vzorce jsou standardní elektrotechnické vztahy (Ohmův zákon, reaktance, činný/zdánlivý/jalový výkon, rezistivita). Převody jednotek: µF→F (1e-6), mH→H (1e-3). Stupně→radiány pro sin/cos. Znaménko Q podle znaménka φ zachováno přes sin.