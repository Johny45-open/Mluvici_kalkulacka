# Audit a plán: Oprava hlasu odmocnin + průběžný výpočet výsledku

**Projekt:** Mluvící kalkulačka (Flutter), `lib/calculator_screen.dart` (~20 100 řádků, `part of 'main.dart'`)
**Wearing:** PLAN MODE — pouze analýva a plán, žádné změny zdrojáků.
**Vazby:** Navazuje na esistující plán `.kilo/plans/1796494767629-accessibility-fixes-plan.md` (jiná oblast: CollapsibleSection, tutorial dialog — není součástí tohoto zásahu).

---

## 1. Aktuální stav Git repozitáře

- HEAD: `b165703` ("Opraveny drobné chyby a přidána drobná vylepšení")
- Pracovnístrom: čistý (`git status --short` prázdný)
- Aktuální větev se nepodařilo určit (příkaz `git branch --show-current` je v daném prostředí omezen);HEAD a čistota stromu ověřeny.
- Žádné necommitnuté změny — bezpečné pro geplánované zásahy.

## 2. Přesná příčina chyby hlasového výstupu odmocnin

**Lokace:** `lib/calculator_screen.dart`, metoda `calculateResult()`, řádky 6094–6117.

Kód:
```dart
final bool showSurdDirectly =
    (_globalResultDisplayMode == ResultDisplayMode.text ||
        _globalResultDisplayMode == ResultDisplayMode.auto) &&
    spokenSurd != null;

final bool speakSurdDirectly = spokenSurd != null;   // <-- BUG

if (showFractionDirectly) { ... }
else if (speakSurdDirectly) {
  spoken = _l10n.resultIs(_spokenForDisplay(formatSurd(spokenSurd!)));
} ...
```

`showSurdDirectly` správně respektuje `ResultDisplayMode` (text/auto), ale `speakSurdDirectly` ignoruje režim a při jakémkoliv existujícím `spokenSurd` (např. √800 → `SurdValue(20,2,2)`) vynutí hlasovou hlášku surdu. V **Segment** režimu tedy displej ukazuje numeriku (`_activeResultString()` → `_numericDisplayResult`), ale hlas hlásí "20 odmocnina ze dvou". To je přesně hlášený rozdíl mezi displejem a hlasem.

Potvrzeno testem `result_display_mode_test.dart:271–295` ("segment + surd: displej i čtečka numericky"), který je označen jako "ZÁMĚRNÁ ZMĚNA kontraktu" a v současném stavu selhává, protože hlas surdu nevnucuje.

## 3. Nejmenší bezpečná oprava chyby

**Změna:** Jedna řádka v `calculateResult()`:
```dart
// PŘED (řádek 6103):
final bool speakSurdDirectly = spokenSurd != null;

// PO:
final bool speakSurdDirectly = showSurdDirectly;
```

**Proč je to bezpečné a dostatečné:**
- Segment: `showSurdDirectly == false` → hlas jde do `else` větve `_spokenForDisplay(resStr)` (numerika) = shoda s displejem.
- Text: `showSurdDirectly == true` → hlas surd = shoda s displejem.
- Auto: `showSurdDirectly == true` (když `spokenSurd != null`) → hlas surd = shoda s displejem.
- `_lastResult`, `_lastNumericValue`, `_lastExact`, `_lastExactKey`, `_resultGeneration`, ANS, historie, fraction toggle, metadata zůstávají nedotčeny (proměnná se jen čte, nikde se nemění stav).
- Po opravě je `spoken` z `calculateResult()` konsistentní s tím, co vrací `_currentResultSpeech()` (které používá `_activeResultString()` respektující režim). Rozdíly mohou být jen v additivních wrapperech (`_announceExpression`, fraction suffix), které jádro hodnoty nemění.

## 4. Analýza stávající architektury obou displejů

**Horní displej (vstupní výraz):**
- Stav: `String display = ''` (řádek 300) + `int _cursorPosition`.
- Aktualizace: `_insertAtCursor()` (ř. 4917) volán z `_handleButtonPressed()` a klávesnice; `_deleteAtCursor()`, `backspace()`, `clear()` přímo mění `display`.
- Po `=` (v `calculateResult()`, ř. 6136): `display = ''` (vymazán).
- Přístupnost: `_buildDisplayA11yProxy()` (ř. 5153) — jediný Semantics uzel `label='Displej'`, `value` = slovní podoba výrazu (`_expressionToSpeech(display)`), `EditableText` proxy, `skipTraversal: false` (Z6), jeden uzel, žádné duplikáty.

**Dolní displej (výsledek):**
- Stav: `String _lastResult = '0.'` (vždy numerický string), `double? _lastNumericValue`, `CalcValue? _lastExact` + `_lastExactKey` + `_resultGeneration` (exaktní metadata).
- Aktualizace: výhradně v `calculateResult()` (ř. 6134 `setState(() { _lastResult = resStr; ... })`).
- Zobrazovací reprezentace: `_activeResultString()` (ř. 348) — segment → vždy numerika; text/auto → exaktní tvar (surd/racionál) pokud platný (`_isLastExactValid`).
- Hlasová reprezentace: `_currentResultSpeech()` (ř. 7369) — vrací slovní podobu `_activeResultString()` (respektuje režim, fraction override, chybu).
- Vykreslení: `_buildMainResultDisplay()` (ř. 8054) — segment / mathText / DMS.
- Přístupnost: `_buildResultA11yNode()` (ř. 5247) — jediný Semantics uzel `label='Výsledek'`, `value = _currentResultSpeech()`, `Focus(_resultFocusNode)`, `skipTraversal: false`, jeden uzel, žádné redundantní Semantics.

**Hlasový kanál (R1, R4):** `announceEvent()` (ř. 4208) — při aktivní čtečce (`_isScreenReaderActive == true`) jde vše přes Semantics liveRegion (`_publishSemanticsAnnouncement`), jinak vlastní TTS (`_speakTts`). Nikdy obojí současně (prevence duplikace NVDA/TalkBack).

**Matematika:** `_evaluateExpression()` (ř. 6712) — stávající evaluátor vrací `double`. `tryEvaluateRational()` (rational.dart:178) a `trySurdFromExpression()` (surd.dart:179) poskytují exaktní metadata (nikdy aproximace jako zdroj přesnosti).

## 5. Konkrétní návrh průběžného výpočtu

**Požadavek:** Dolní displej zobrazuje průběžný výsledek aktuálního výrazu bez stisku `=`, odděleně od potvrzeného `_lastResult`. `calculateResult()` se nesmí volat automaticky.

### Nová onafhanklá stavová proměnná
```dart
/// Průběžný výsleDEK aktuálního (nepotvrzeného) výrazu.
/// null = žádný platný průběžný výsledek (prázdný/neúplný/chybný výraz).
/// Nikdy nepřepíše _lastResult, _lastNumericValue, ANS ani exaktní metadata.
String? _pendingResultString;
String? _pendingResultSpeech;
```

### Nová metoda (nezávazný výpočet)
```dart
/// Přepočítá průběžný výsledek z aktuálního [display] pomocí stávajícího
/// _evaluateExpression(). V případě neúplného/chybového výrazu ponechá null
/// (nedospěje k zobrazení předchozího potvrzeného výsledku).
void _recomputePendingResult() {
  _pendingResultString = null;
  _pendingResultSpeech = null;
  if (_currentMode != CalculatorMode.basic &&
      _currentMode != CalculatorMode.scientific) return;
  if (display.isEmpty) return;
  try {
    final val = _evaluateExpression(display);
    if (!val.isFinite) return; // dělení nulou, přetečení, neplatná operace
    SurdValue? surd;
    Rational? rational;
    if (_displayFormat == DisplayFormat.standard &&
        (_currentMode == CalculatorMode.basic ||
            _currentMode == CalculatorMode.scientific)) {
      final expanded = _expandAnsForRational(display);
      if (expanded != null) {
        final re = tryEvaluateRational(expanded);
        if (re is RationalOk) rational = re.value;
      }
    }
    if (rational == null) {
      final s = trySurdFromExpression(display);
      if (s != null) surd = s;
    }
    final mode = _globalResultDisplayMode;
    final useExact =
        mode == ResultDisplayMode.text ||
        (mode == ResultDisplayMode.auto && (surd != null || rational != null));
    final disp = useExact
        ? (surd != null ? formatSurd(surd) : (rational != null
            ? rational.toDisplayString() : _formatNumber(val)))
        : _formatNumber(val);
    _pendingResultString = disp;
    _pendingResultSpeech = _spokenForDisplay(disp);
  } catch (_) {
    // neúplný výraz (např. "2+", "(") -> ponechat null, žádné hlášení
  }
}
```

**Kdy se volá (centrální hook na všechny změny výrazu):** na konci každé metody, která mění `display`:
- `_insertAtCursor()` (ř. 4917) — po `_syncA11yProxy()`
- `_deleteAtCursor()` (ř. 4941)
- `backspace()` — po úpravě display
- `clear()` — po vymazání
- `_handleButtonpped()` větve, které přímo přiřazují `display = ...` (pokračování přes ANS, ř. 11833–11888)
- `calculateResult()` — uvnitř finálního `setState` po `display = ''` (pending = null, protože display prázdný)

### Zobrazení (dolní displej)
`_activeResultString()` a `_currentResultSpeech()` se stanou pending-aware:
```dart
String _activeResultString() {
  if (display.isNotEmpty && _pendingResultString != null) {
    return _pendingResultString!;
  }
  // existující switch (segment/text/auto)
  ...
}

String _currentResultSpeech() {
  if (display.isNotEmpty && _pendingResultSpeech != null) {
    return _pendingResultSpeech!;
  }
  // existující logika (_isShowingFraction, _isForceDecimalActive, _activeResultString())
  ...
}
```
Důsledek: během editace ukazuje/mluví dolní displej průběžný výsledek; po `=` (display prázdný) se vrátí k potvrzenému `_lastResult`. Při neúplném výrazu (_pendingResultString == null) se předchozí potvrzený výsledek NEzobrazuje (splněno požadavkem).

### Přesnost a režimy
- Průběžný výsledek respektuje `ResultDisplayMode`: Segment → numerika, Text/auto → surd/racionál (pokud existuje).
- `tryEvaluateRational()` a `trySurdFromExpression()` použity pro exaktní tvary; žádné nepodložené aproximace.
- Funguje v `basic` a `scientific`; ostatní režimy (statistics, electrician, time, unitConversion, currency) ponechány bez průběžného výpočtu (`return` hned na začátku).

### Chování pro neúplné/chybné výrazy
- `2+`, otevřená závorka, neúplná odmocnina → `_evaluateExpression()` vyhodí `CalcError` → `catch` → `pending = null` → dolní displej nic neukáže (neukáže starý `_lastResult`), žádný hlasový výstup (není volán `announceEvent`/`speak` v rámci přepočtu).
- Dělení nulou / neplatná operace → stejná cesta → `pending = null`.

### Přístupnost (Zachováno)
- Jeden přístupný uzel horního displeje (`_buildDisplayA11yProxy`) — beze změny.
- Jeden přístupný uzel dolního displeje (`_buildResultA11yNode`) — `value` nyní obsahuje průběžný výsledek během editace, label "Výsledek" beze změny.
- Tab/Shift+Tab navigace a pořadí fokusu beze změny.
- Žádné nové `Semantics` widgety, žádné další fokusovatelné prvky.
- Žádné `liveRegion` automatické oznamování každého mezivýsledku při psaní (přepočet jen překreslí stav, nevolá `announceEvent`).
- Jednotlivá oznámení stisků tlačítek (`valueChange`) zachována.

### Volitelná automatická hláška průběžného výsledku (DEFAULT VYPNOUT)
- Bezpečný návrh: `_TransientAnnouncementController` s debounce (např. 800 ms po poslední změně výrazu), jednotný kanál (`announceEvent` → Semantics při aktivní čtečce, jinak TTS), vypnuto ve výchozím nastavení, zapínatelné v nastavení přístupnosti. Pokud zapnuto: hlásí pouze když se výraz změnil a je platný, nikoliv při každém stisku. Popisováno samostatně, není součástí povinné implementace.

## 6. Návrh hlasového chování pro NVDA, TalkBack a vlastní TTS kalkulačky

- **Čtečka aktivní (NVDA/TalkBack):** Všechny výsledkové a kurzorové hlášky jdou jedinou cestou `announceEvent()` → Semantics liveRegion. Vlastní TTS nikdy nespouští (prevence duplikace). Během editace se průběžný výsledek NEhlasuje automaticky (pouze vizuální aktualizace dolního displeje + sémantická hodnota uzlu "Výsledek", kterou čtečka přečte při navigaci/fokusu).
- **Čtečka neaktivní / vlastní TTS kalkulačky:** Hlasová hláška výsledku po `=` přes `announceEvent()` → `_speakTts()`. Během editace výchozí bez automatického čtení mezivýsledků.
- **Shoda po `=`:** Po opravě Úkolu A je `spoken` z `calculateResult()` identické s hodnotou, kterou vrací `_currentResultSpeech()` (oba vycházejí z režimu-respektujícího `_activeResultString()`). Otestováno testem na shodu `currentResultSpeechForTest()` s hodnotou dolního displeje.
- **Žádný liveRegion spam:** Každý mezivýsledek při psaní není oznamován hlasově (viz bod 5).

## 7. Přehled možných regresních rizik

| Riziko | Popis | Mitigace |
|--------|-------|----------|
| Změna `speakSurdDirectly` → `showSurdDirectly` | V Segment režimu nyní mluví numerika místo surdu (záměná oprava). Test `result_display_mode_test.dart:271` již očekává toto chování. | Test pokrývá segment/text/auto; ostatní metriky (ANS, historie, exact) nedotčeny. |
| Průběžný výsledek přepíše `_lastResult` | Pokud by chybně zapisoval do sdíleného stavu. | Oddělené proměnné `_pendingResultString`/`_pendingResultSpeech`; nikdy se neassignují do `_lastResult`. |
| Průběžný výpočet mění ANS/_lastNumericValue | `_evaluate_expression` je jen čtení; `_lastNumericValue` se neassignuje v přepočtu. | Pouze čtení `display` → `_evaluate_expression` → lokální proměnná. |
| Zápis do historie při přepočtu | `_add_to_history` volán jen v `calculate_result()`. | Přepočet nevolá `_add_to_history`. |
| Neúplný výraz zobrazí starý výsledek | `pending == null` → `_active_result_string`/`_current_result_speech` použijí `_last_result`. | Explicitní podmínka `display.isNotEmpty && _pending_result != null`; jinak fallback na potvrzený výsledek (což je správné: prázdný displej → potvrzený výsledek; neprázdný ale neplatný → nic). |
| Duplikátní hlasové oznámení při psaní | Pokud by přepočet volal `announce_event`. | Přepočet nevolá `announce_event` ani `speak`. |
| Ostatní režimy narušeny | Přepočet aktivní jen v basic/scientific. | Early return pro ostatní režimy. |
| Zvuk/fokus dolního displeje | Změna `value` v `_build_result_a11y_node` při editaci. | Uzol zůstává jeden; `focused` řídí `_result_has_focus` beze změny. |

## 8. Seznam souborů a metod, které by bylo nutné změnit

**Jediný zdrojový soubor:** `lib/calculator_screen.dart`

Metody/zásahy:
1. `calculateResult()` — řádek 6103: `speakSurdDirectly = spokenSurd != null` → `speakSurdDirectly = showSurdDirectly` (Úkol A).
2. Nové pole: `String? _pendingResultString; String? _pendingResultSpeech;` (vedle ř. 1072 `_last_numeric_value`).
3. Nová metoda `_recomputePending_result()` (viz bod 5).
4. Volání `_recomputePending_result()` na konci: `_insert_at_cursor()` (ř. 4917), `_delete_at_cursor()` (ř. 4941), `backspace()`, `clear()`, větve přímé přiřazení `display =` v `_handle_button_pressed()` (ř. 11833–11888), uvnitř finálního `set_state` v `calculate_result()` (ř. 6133).
5. `_active_result_string()` (ř. 348) — pending-aware fallback (viz bod 5).
6. `_current_result_speech()` (ř. 7369) — pending-aware fallback (viz bod 5).

**Žádný nový soubor pro zdrojový kód.** Testovací soubory viz bod 9.

## 9. Konkrétní návrh nových a upravených testů

### Nový soubor: `test/continuous_result_test.dart` (nebo přidat do existujících)
Unit/widget testy pomocí `calculator_screen.dart` test accessorů (`calculate_for_test()`, `set_display_for_test()`, `current_result_speech_for_test()`, `active_result_for_test()`, `last_result_for_test`, `last_numeric_for_test`, `history_for_test`, `set_result_display_mode_for_test()`), s mocknutými kanály (`flutter_tts`, `accessibility`) jako v existujících testech.

1. **Průběžné zobrazení 2+5*3 = 17 bez `=`.**
   - `set_display_for_test('2+5*3', 5)` → `_recompute` → `active_result_for_test()` == '17'; `last_result_for_test()` zatím starý (nebo '0.'); `_last_numeric_value` nezměněn.
2. **Aktualizace při změně výrazu.**
   - '2' → '2'; pak '2+5' → '7'; pak '2+5*3' → '17'. Každý krok `active_result_for_test()` odpovídá.
3. **Výraz zůstává na horním displeji.**
   - Po každém kroku `display_for_test` obsahuje aktuální výraz; dolní displej (`active_result_for_test()`) ukazuje výsledek.
4. **Neúplný výraz.**
   - '2+' → `active_result_for_test()` neukazuje starý `_last_result` (pending null → nezobrazuje potvrzený výsledek); žádné `announce`/`tts` volání.
   - Otevřená závorka '(' → pending null.
5. **Chybný výraz.**
   - Dělení nulou '1/0' → pending null; žádná chybová hláška při psaní (pouze po `=` by byla chyba).
6. **Respektování ResultDisplayMode.**
   - √800 v Segment → `active_result_for_test()` numerika (~28.284271).
   - √800 v Text → `active_result_for_test()` '20√2'.
   - √800 v Auto → '20√2'.
   - √72 v Segment → numerika; v Text/Auto → '6√2'.
7. **Průběžné odmocňování a přesné výsledky.**
   - Stejné jako 6, včetně `current_result_speech_for_test()` shody s `active_result_for_test()` (slovní podoba).
8. **Zachování ANS a historie.**
   - Po přepočtu průběžného výsledku: `_last_result`, `_last_numeric_value`, `history_for_test()` nezměněny (historie zůstává prázdná/stará).
9. **Shoda Semantics.value s aktuálním výsledkem.**
   - `result_single_swipe_test`-styl: jeden uzel 'Výsledek', `value` obsahuje průběžný výsledek během editace, po `=` potvrzený výsledek.
10. **Jeden sémantický uzel výsledku.**
    - `find.by_semantics(label='Výsledek')` → `finds_one_widget` i během editace.
11. **Navigace a fokus.**
    - `display_keyboard_traversal_test`-styl: Tab dosáhne vstupu před výsledkem; `_result_focus_node` chování beze změny.
12. **Absence duplicitního hlasového oznamování.**
    - `tts_log` prázdný při aktivní čtečce během editace; `published_announcement_count` se nemění při přepočtu průběžného výsledku (pouze u stisků tlačítek a po `=`).

### Úprava existujících testů
- `test/result_display_mode_test.dart:271–295` — již očekává opravené chování (segment mluví numericky); po Úkolu A by měl projít. Přidat scénář √800 (nejen √72).
- `test/surd_presentation_regression_test.dart` — přidat testy pro √800 v Segment/Text/Auto se zaměřením na `current_result_speech_for_test()` (skutečná hlasová hláška, ne jen `Semantics.value`).

## 10. Manuální testovací protokol

### Windows + NVDA
1. Spustit aplikaci, NVDA zapnout, režim čtečky v kalkulačce na 'auto' nebo 'on'.
2. Režim Segment: zadat `√800`, stisknout `=`. Očekáváno: displej numerika (~28,284271), NVDA přečte numeriku (ne "20 odmocnina ze dvou").
3. Režim Text: `√800`, `=`. Displej i hlas "20√2" (slovně "20 odmocnina ze dvou").
4. Režim Automaticky: `√800`, `=`. Stejné jako Text.
5. Průběžný výsledek: zadat `2+5*3` bez `=`. Dolní displej ukazuje 17. NVDA při navigaci na uzel "Výsledek" přečte "17". Žádné automatické hlasové oznámení při každém stisku.
6. Neúplný výraz: `2+`. Dolní displej neukazuje předchozí výsledek, žádné hlasové hlášení.
7. `=` → potvrzený výsledek, hlas odpovídá displeji; ANS/historie neporušeny.

### Android + TalkBack
1. Stejné scénáře jako výše. TalkBack čteSemantics uzly: jeden uzel "Displej", jeden uzel "Výsledek".
2. Tab/Shift+Tab (externí klávesnice): vstupní řádek před výsledkem, obrysy sledují fokus.
3. Dvojité klepnutí na "Výsledek" → přečte aktuální hodnotu (průběžnou nebo potvrzenou).
4. Žádné duplikátní čtení (TalkBack nehlásí stejnou věc dvakrát).

## Verdikt

Navržené řešení je **BEZPEČNÉ pro implementaci**:
- Úkol A je jednostránková, lokalizovaná oprava (`showSurdDirectly` místo `speakSurdDirectly`), která pouze sladí hlas s existujícím režim-respektujícím zobrazovacím kódem; žádný stav se nemění.
- Úkol B přidává nezávislé, jen-čtení proměnné a pomocnou metodu; nemá vliv na `_last_result`, `_last_numeric_value`, ANS, historii, metadata ani chování po `=`; ostatní režimy jsou vyjmuty early returnem; žádné automatické hlasové oznámení mezivýsledků.
- Všechny existující testy (`surd_presentation_regression_test`, `result_display_mode_test`, `display_single_node_test`, `display_keyboard_traversal_test`, `result_single_swipe_test`, `intermediate_evaluation_test`) zůstanou beze změny ve své struktuře; přidají se pouze nové regression testy.
- Žádný druhý matematicý parser není zaváděn; používá se stávající `_evaluate_expression()`.

Doporučeno pokračovat k implementaci po schválení tohoto plánu.
