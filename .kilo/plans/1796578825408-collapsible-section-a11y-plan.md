# Plán: Oprava dvojitého/protichůdného oznámení rozbalovacích sekcí (Android TalkBack)

## Stav: READ-ONLY analýza dokončena, čeká se na schválení implementace

## 1. Potvrzená příčina problému

Na Androidu `ExpansionTile` v `_buildHeader` (zdroj: `C:\flutter\packages\flutter\lib\src\material\expansion_tile.dart:669-678`) vytváří **dva vrstvy sémantických uzlů**:

1. **Vnější uzel**: `Semantics(label: semanticsHint, liveRegion: true, accessibilityFocusBlockType: blockNode)` — není v fokusovém stromu, ale jako `liveRegion` automaticky oznamuje každou změnu `label` (tj. při rozbalení/sbalení).
2. **Vnitřní uzel**: `Semantics(hint: semanticsHint, onTapHint: onTapHint, child: ListTile)` — je fokusovatelný, čte se při vstupu fokusu (label + hint + role).

K tomu `ListTile` s `internalAddSemanticForOnTap: true` (`lib/widgets.dart:27`) přidává `button: true` (`list_tile.dart:996`).

Když uživatel rozbalí sekci:
- `liveRegion` oznámí změnu stavu (např. "Rozbaleno").
- Vnitřní `hint` uvádí opačnou akci (když je rozbaleno, hint říká "Sbalit").
- TalkBack přečte obojí → duplicitní nebo protichůdné ohlášení ("Rozbaleno. Výběr je sbalen!").

`onExpansionChanged` v `_CollapsibleSectionState` (`lib/widgets.dart:18`) volá pouze `setState`, žádné `announceEvent` ani vlastní TTS — app se spoléhá čistě na vestavěné chování `ExpansionTile`.

### Potvrzené ze zdrojového kódu
- `expansion_tile.dart:669-678` — Android má dvojitý Semantics obal (liveRegion + hint/onTapHint).
- `expansion_tile.dart:635-644` — `semanticsHint` na Androidu = `isExpanded ? collapsedHint : expandedHint` (když rozbaleno: `collapsedHint` = "Expanded", když sbaleno: `expandedHint` = "Collapsed").
- `expansion_tile.dart:549-596` — na Androidu se `SemanticsService.sendAnnouncement` NEvolá (spolehne se na liveRegion); na iOS ano (se zpožděním 1s).
- `list_tile.dart:995-997` — `internalAddSemanticForOnTap: true` přidává `button: true`.
- `widgets.dart:11-30` — `_CollapsibleSection` používá `ExpansionTile` bez vlastního sémantického obalu, `onExpansionChanged` jen `setState`.

### Nutno ověřit na zařízení
- Přesná česká podoba oznámení (záleží na lokalizaci MaterialLocalizations a TTS hlasu TalkBacku).
- Zda TalkBack čte liveRegion i hint současně nebo jen jeden z nich.
- Chování na různých Android verzích (API 21–35 vs API 36+).

## 2. Soubory a části kódu, kterých se problém týká

| Soubor | Řádky | Co |
|--------|-------|----|
| `lib/widgets.dart` | 11–30 | Třída `_CollapsibleSection` a její State — použití `ExpansionTile` s `internalAddSemanticForOnTap: true`, `onExpansionChanged` jen `setState` |
| `lib/dialogs.dart` | 448, 1119, 1328, 1362, 1415, 1506, 1602, 2985 | 8× použití `_CollapsibleSection` (Statistika, Rychlý přístup, Goniometrie/Trigonometrie, Funkce, Paměť, Periodická čísla, Zobrazení, Nastavení) |
| `lib/calculator_screen.dart` | 4224–4256 | `announceEvent` — není volána z `onExpansionChanged` collapsible sekcí |
| `test/collapsible_section_a11y_test.dart` | 188–216 | Test "State change is properly announced via accessibility" s `expect(true, true)` (nic neověřuje) |
| `C:\flutter\packages\flutter\lib\src\material\expansion_tile.dart` | 635–678 | Flutter SDK — Android sémantika (liveRegion + hint/onTapHint), `_onExpansionChanged` |
| `C:\flutter\packages\flutter\lib\src\material\list_tile.dart` | 995–997 | `internalAddSemanticForOnTap` → `button: true` |

## 3. Proč TalkBack oznamuje dvě informace

1. **LiveRegion oznámení**: Když se sekce rozbalí/sbalí, změní se `label` vnějšího `Semantics` uzlu (`liveRegion: true`). Android TalkBack toto detekuje jako změnu live regionu a ohlásí nový label (např. "Rozbaleno").
2. **Hint při fokusu**: Když fokus přejde na vnitřní uzel (tlačítko), TalkBack přečte `hint` (např. "Sbalit" když je rozbaleno) + `onTapHint` + roli "tlačítko".
3. Tyto dvě události mohou proběhnout těsně za sebou nebo překrývat se → uživatel slyší dvě zprávy, které mohou znít protichůdně.

## 4. Rozdíly mezi mechanismy Flutter Semantics

| Mechanismus | Co dělá | Na Androidu v ExpansionTile | Problém |
|-------------|---------|---------------------------|---------|
| `liveRegion: true` | Oznamuje změny obsahu uzlu bez fokusace | ANO (vnější uzel) | Automaticky oznámí každou změnu `label` |
| `label` | Popis uzlu, čte se při fokusu | ANO (stejný text jako hint) | Stejný text jako hint → duplicita |
| `hint` | Dodatečná informace, čte se po labelu | ANO (vnitřní uzel) | Uvádí opačnou akci (když rozbaleno: "Sbalit") |
| `onTapHint` | Nápověda k tapnutí | ANO (vnitřní uzel) | Další vrstva informací |
| `button: true` | Role tlačítko | ANO (přes `internalAddSemanticForOnTap`) | Přidává roli k duplicated oznámení |
| `expanded` | Stav rozbaleno/sbaleno | NEPoužívá se (Flutter ExpansionTile ho neposkytuje v sémantice) | Chybí explicitní stav pro čtečku |
| `SemanticsService.sendAnnouncement` | Explicitní ohlášení | NE na Androidu (pouze iOS a Windows) | App ani ExpansionTile na Androidu nepoužívají |

## 5. Porovnání variant A a B

### Varianta A — Zachovat ExpansionTile

**Postup:**
- Zkusit potlačit duplikaci (např. `internalAddSemanticForOnTap: false`, zabalit do `Semantics` s vlastními atributy).
- Problém: `liveRegion` a vnitřní `Semantics` s `hint`/`onTapHint` jsou **uvnitř** `ExpansionTile._buildHeader` a nelze je odebrat bez forknutí widgetu.
- `excludeSemantics: true` na wrapperu by skryl i sémantiku dětí při rozbalení.

**Výhody:**
- Minimální změna kódu.
- Zachovává animace a vzhled `ExpansionTile`.

**Nevýhody:**
- Nelze spolehlivě odstranit duplikaci bez forknutí Flutter SDK.
- `liveRegion` stále oznámí změnu stavu i když bychom chtěli jen hint.
- Riziko, že se chování změní s další verzí Flutteru.

### Varianta B — Vlastní implementace (DOPORUČENO)

**Postup:**
- Nahradit `ExpansionTile` vlastním `StatefulWidgetem` s `Semantics`, `InkWell`/`GestureDetector`, `AnimatedCrossFade`/`AnimatedSize`.
- Jeden sémantický uzel: `button: true`, `label: title`, `hint` (popis akce), `onTapHint`, `expanded: _isExpanded`.
- Děti skryté ze stromu přístupnosti když jsou sbaleny (`ExcludeSemantics` nebo `Offstage`).
- Fokus zachován (stejný uzel zůstává fokusovatelný).

**Výhody:**
- Úplná kontrola nad sémantikou — žádná duplikace.
- `expanded` stav explicitně v sémantice.
- Funguje na Android 7+ a Windows/NVDA.
- Snadno testovatelné (jednoduchý sémantický strom).

**Nevýhody:**
- Více kódu k napsání a otestování.
- Musí se ručně zajistit animace (rozbalení/sbalení).
- Musí se zachovat vizuální vzhled (tučný nadpis, šipka, odsazení).

## 6. Doporučená varianta: B

**Důvody:**
- Varianta A nelze spolehlivě provést bez forknutí `ExpansionTile` (liveRegion a vnitřní Semantics jsou tvrdě zakódovány uvnitř).
- Varianta B zajišťuje právě jedeninteraktivní uzel, explicitní `expanded` stav, žádnou liveRegion duplicitu.
- Snadnější regressivní testování (ověřitelný sémantický strom).
- Lepší kompatibilita se staršími Androidy (žádná závislost na chování `liveRegion` v různých TalkBack verzích).
- Snadnější ladění na Windows/NVDA (Standardní `Semantics` uzel, žádná platform-specifická logika uvnitř Flutter SDK).

## 7. Seznam souborů k úpravě

1. **`lib/widgets.dart`** — Nahradit třídu `_CollapsibleSection` (řádky 11–30) vlastní implementací bez `ExpansionTile`.
2. **`test/collapsible_section_a11y_test.dart`** — Nahradit `expect(true, true)` v testu 'State change is properly announced via accessibility' skutečnými assertingy (viz sekce 8).
3. **`lib/dialogs.dart`** — Žádná změna nutná (pouze používá `_CollapsibleSection`, rozhraní se nemění: `title`, `children`).

## 8. Návrh regresních testů

V souboru `test/collapsible_section_a11y_test.dart` nahradit test 'State change is properly announced via accessibility' těmito testy:

1. **Přesně jeden interaktivní sémantický uzel** — `find.byType(Semantics)` s `isButton == true` pro sekci Goniometrie vrací přesně 1 uzel.
2. **Stabilní název tlačítka** — `label` se nemění mezi rozbaleným a sbaleným stavem (stále "Goniometrie").
3. **Správná role tlačítka** — `isButton == true` (nebo `toggleButton == true`).
4. **Počáteční sbalený stav** — `expanded == false`, děti nejsou ve stromu (nebo jsou `ExcludeSemantics`).
5. **Správné rozbalení** — po `SemanticsAction.tap` je `expanded == true`, děti jsou viditelné (`find.text('SIN')`).
6. **Správné sbalení** — po druhém tapu je `expanded == false`, děti jsou skryté.
7. **Správný sémantický stav po obou operacích** — `expanded` odpovídá aktuálnímu stavu po rozbalení i po sbalení.
8. **Obsah dostupný až po rozbalení** — `find.text('SIN')` najdewidgety pouze po rozbalení.
9. **Absence protichůdných informací** — žadva dva uzly se stejným `label` a `isButton == true`; `hint` neobsahuje contradictions.
10. **Zachování fokusu a pořadí navigace** — stejný uzel zůstává v fokusovém stromu, pořadí uzlů se nemění.

**Rozdíl mezi automatickým a ručním testem:**
- Sémantický strom se ověří automaticky (`tester.ensureSemantics()` + procházení uzlů).
- Skutečný hlasový projev TalkBacku nelze ověřit v `flutter_test` — vyžaduje ruční test na fyzickém zařízení s TalkBackem.

## 9. Rizika pro Windows a NVDA

- Na Windows `announceEvent` používá `SemanticsService.sendAnnouncement` (čtečkou aktivní) nebo TTS (neaktivní). Vlastní `Semantics` uzel s `button: true` a `expanded` by měl být správně namapován na UI Automation/MSAA pro NVDA.
- Riziko: `expanded` sémantický flag může být na starších verzích Flutteru/Windows méně spolehlivě podporován — nutno ověřit.
- Riziko: `AnimatedCrossFade` nebo `AnimatedSize` může dočasně měnit sémantický strom během animace — nutno zajistit, aby se během animace nevytvářely duplicitní uzly.

## 10. Rizika pro starší Androidy (Android 7+, API 21–35)

- `liveRegion` není používán (vlastní implementace), takže není závislost na chování `liveRegion` v různých TalkBack verzích.
- `expanded` sémantický flag: podpora se liší podle verze TalkBacku a Androidu. Na starších Androidech (API < 26) může být podpora omezená — alternativou je `toggleButton: true` s `expensed` nebo čistě `button: true` s `hint` popisujícím aktuální stav.
- `SemanticsAction.tap` je široce podporován od Android 4.1+.
- Riziko: Starší TalkBack verze nemusí správně oznámit změnu `expased` bez explicitního `announceEvent` — může být nutné conditionálně volat `SemanticsService.sendAnnouncement` na Androidu při změně stavu (ale jen jednou, bez liveRegion duplicitu).

## Rozhodnutí: co je prokázáno vs. co je nutno ověřit

**Prokázáno ze zdrojového kódu:**
- `_CollapsibleSection` používá `ExpansionTile` s `internalAddSemanticForOnTap: true` a bez vlastního sémantického obalu.
- Flutter SDK `ExpansionTile` na Androidu vytváří dvojitý Semantics obal (liveRegion + hint/onTapHint).
- `onExpansionChanged` nevolá `announceEvent`.
- Test má `expect(true, true)` — nic neověřuje.
- 8 použití `_CollapsibleSection` v `dialogs.dart`.

**Nutno ověřit na skutečném zařízení:**
- Přesná česká podoba TalkBack oznámení (závisí na lokalizaci a TTS).
- Zda vlastní implementace s `expanded` flagem správně oznamuje stav na Android 7+.
- Chování NVDA na Windows s vlastní implementací.
- Zda `AnimatedCrossFade`/`AnimatedSize` nezpůsobí dočasné duplicitní sémantické uzly během animace.