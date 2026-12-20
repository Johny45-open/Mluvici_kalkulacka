# Oprava výpočtu činného výkonu při úhlu ±90°

## Goal Description
Opravit výpočet činného výkonu v Elektro režimu (`AC_PWR`) v projektu Mluvící kalkulačka (`C:\Honza\Projekty_Android\Mluvici_kalkulacka`), kde funkce `activePower()` při úhlu $\varphi = \pm 90^\circ$ vrací nepatrnou nenulovou hodnotu místo přesné nuly (`0.0`).

### Analýza příčiny
Celý průchod výpočtu pro vstup `230;2;90`:
1. **Zpracování vstupu:** V [`calculator_screen.dart`](file:///C:/Honza/Projekty_Android/Mluvici_kalkulacka/lib/calculator_screen.dart#L3116-L3139) metoda `_calculateElectricianResult()` rozparsuje vstup pomocí `_parseElectricianInputValues(input, expectedCount: 3)` na `[230.0, 2.0, 90.0]` a zavolá `activePower(values[0], values[1], values[2])`.
2. **Převod na radiány:** V [`electrician_calculations.dart`](file:///C:/Honza/Projekty_Android/Mluvici_kalkulacka/lib/electrician_calculations.dart#L77) funkce `_degToRad(90.0)` spočítá `90.0 * pi / 180.0`, což je v IEEE 754 `double` pouze konečná aproximace $\pi / 2$.
3. **Výpočet v `activePower()`:** Volání `cos(_degToRad(90.0))` na řádku 97 nevrací `0.0`, ale hodnotu přibližně `6.123233995736766e-17`. Po vynásobení `230 * 2` vyjde `~2.8167e-14`. Totéž nastává pro `-90.0`.
4. **Návrat do `_calculateElectricianResult()`:** Nepatrná kladná hodnota projde kontrolou `result.isFinite` v [`calculator_screen.dart`](file:///C:/Honza/Projekty_Android/Mluvici_kalkulacka/lib/calculator_screen.dart#L7083-L7086).
5. **Převod jednotek a zobrazení:** V [`_getScaledValueAndPrefix()`](file:///C:/Honza/Projekty_Android/Mluvici_kalkulacka/lib/calculator_screen.dart#L2047-L2058) hodnota `absValue > 0` a `< 1e-9` spadne do větve `piko` (`value * 1e12`), takže se místo `0 W` zobrazí hodnota v pikowattech (`pikoW`).
6. **Ukládání číselné hodnoty:** Na řádku 7141 se do `_lastNumericValue` uloží tato nepatrná nenulová hodnota místo `0.0`.

## User Review Required
> [!NOTE]
> **Samostatné zjištění (mimo rozsah této opravy):**
> Funkce [`reactivePower()`](file:///C:/Honza/Projekty_Android/Mluvici_kalkulacka/lib/electrician_calculations.dart#L106-L111) trpí analogickou numerickou nepřesností při úhlech $\varphi = \pm 180^\circ$, kdy `sin(_degToRad(±180.0))` v IEEE 754 nevrací `0.0`, ale hodnotu řádu `±1.2246e-16` (např. při `230;2;180` vznikne zbytková hodnota řádu `10^-14` var převáděná na `pikovar`). V souladu se zadáním tato funkce v rámci této opravy zůstává beze změny.

## Proposed Changes

### Doménová logika výpočtů
Ošetření matematicky nulového kosinu pro úhly `90.0` a `-90.0` přímo v `activePower()` až po validaci vstupů a rozsahu úhlu.

#### [MODIFY] [electrician_calculations.dart](file:///C:/Honza/Projekty_Android/Mluvici_kalkulacka/lib/electrician_calculations.dart#L93-L98)
```dart
double activePower(double voltage, double current, double phiDegrees) {
  _requireNonNegative(voltage, 'voltage');
  _requireNonNegative(current, 'current');
  _requirePhiRange(phiDegrees);
  if (phiDegrees.abs() == 90.0) {
    return 0.0;
  }
  return voltage * current * cos(_degToRad(phiDegrees));
}
```
- Validace `_requireNonNegative` pro `voltage`, `current` a `_requirePhiRange` pro `phiDegrees` zůstávají beze změny a proběhnou před kontrolou `phiDegrees.abs() == 90.0`.
- Pro všechny ostatní úhly zůstává původní výpočet `voltage * current * cos(_degToRad(phiDegrees))`.
- Nedochází k žádné změně globální tolerance, zaokrouhlování malých výsledků ani formátování jednotek.

---

### Regresní testy

#### [MODIFY] [electrician_calculations_test.dart](file:///C:/Honza/Projekty_Android/Mluvici_kalkulacka/test/electrician_calculations_test.dart#L23-L57)
Do skupiny `group('Power triangle', ...)` doplnit ověření:
- `activePower(230, 2, 90)` vrací přesně `0.0` (`equals(0.0)`).
- `activePower(230, 2, -90)` vrací přesně `0.0` (`equals(0.0)`).
- Ověření zachování přesnosti pro `30°` (`closeTo(398.3716857, 1e-2)`) a `0°` (`460.0`) – stávající testy zůstanou zachovány a projdou.

#### [MODIFY] [electrician_ac_power_ui_test.dart](file:///C:/Honza/Projekty_Android/Mluvici_kalkulacka/test/electrician_ac_power_ui_test.dart#L71-L111)
Doplnit widgetový test ověřující výpočet činného výkonu P pro `230;2;90` a `230;2;-90`:
- Zobrazený výsledek (`state.lastResultForTest`): `'0 W'`.
- Uložená číselná hodnota (`state.lastNumericForTest`): `0.0`.
- Žádná chyba při výpočtu (`expect(tester.takeException(), isNull)` a očekávaný formát bez chybového hlášení).

## Verification Plan

### Automated Tests
Spuštění cílených jednotkových a widgetových testů v adresáři `C:\Honza\Projekty_Android\Mluvici_kalkulacka`:
```pwsh
flutter test test/electrician_calculations_test.dart
flutter test test/electrician_ac_power_ui_test.dart
```
Případně společně:
```pwsh
flutter test test/electrician_calculations_test.dart test/electrician_ac_power_ui_test.dart
```
