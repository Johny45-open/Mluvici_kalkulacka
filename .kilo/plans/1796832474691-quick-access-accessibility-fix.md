# Plán opravy přístupnosti Rychlého přístupu

## 1. Přesná příčina obou problémů

### Problém 1: Přidání/odebrání funkce (FilterChip)
**Příčina:** Dialog `_AdvancedFunctionsDialog` **nemá vlastní `_DialogAnnouncementRegion` v `AlertDialog.actions`**. Když se volá `announceEvent()` z `FilterChip.onSelected`, metoda `_publishSemanticsAnnouncement()` na Windows nejprve zkusí `SemanticsService.sendAnnouncement()` a teprve při chybě použije dialogový publisher (který neexistuje) nebo globální kontroler. Na Androidu se pokusí použít dialogový publisher (který neexistuje) a pak globální kontroler. Výsledkem je, že oznámení buď nejde do správné živé oblasti dialogu, nebo se ztrácí.

### Problém 2: Přeorganizování funkcí (přesun nahoru/dolů)
**Příčina:** Stejná jako u problému 1 – dialog nemá registrován vlastní oznamovací region. Funkce `move()` volá `announceAndSave()` → `announceEvent()`, ale zpráva se nedostane do dostupné živé oblasti uvnitř otevřeného dialogu. Uživatel se o přesunu dozví až po zavření dialogu, když se pravděpodobně použije globální region.

---

## 2. Rozdíly mezi Windows a Android oznamovacím mechanismem

| Aspekt | Windows (NVDA) | Android (TalkBack) |
|--------|----------------|-------------------|
| **Primární cesta v `_publishSemanticsAnnouncement()`** | `SemanticsService.sendAnnouncement()` (per-call event, NVDA vysloví i opakovaný text) | Dialogový publisher (`_dialogAnnouncementPublisher`) → live region v dialogu |
| **Fallback** | Dialog publisher → globální `_globalAnnouncementController` | Globální `_globalAnnouncementController` |
| **Klíčový rozdíl** | Windows nepotřebuje live region v dialogu pro základní funkčnost, ale **pro spolehlivost v dialogu je nutný dialogový publisher** | Android **vyžaduje** live region v dialogu (doporučení Flutteru místo deprecated announcement eventů) |

**Důležitá nesrovnalost:** Komentář k `_publishSemanticsAnnouncement()` popisuje "dialogovou živou oblast na všech platformách", ale implementace na Windows používá `SemanticsService.sendAnnouncement()` jako primární cestu. To je v pořádku pro globální oznámení, ale **v dialogu** by měl mít přednost dialogový publisher (live region uvnitř dialogu), aby čtečka četla z kontextu dialogu.

**Navržené chování:** Pokud existuje `_dialogAnnouncementPublisher` (dialog má `_DialogAnnouncementRegion`), použít jej **přednostně na obou platformách**. Zachovat Windows `SemanticsService.sendAnnouncement()` jen jako fallback pro situace, kdy **žádný** dialogový publisher není registrován. **Nikdy neposílat dvojitě** (jedna zpráva = jedno oznámení).

---

## 3. Seznam souborů k úpravě

1. **`lib/dialogs.dart`** – `_AdvancedFunctionsDialog`:
   - Přidat `_DialogAnnouncementRegion(parent: parent)` do `AlertDialog.actions`
   - Opravit `_publishSemanticsAnnouncement()` v `calculator_screen.dart` (viz bod 4.2)

2. **`lib/calculator_screen.dart`** – `_publishSemanticsAnnouncement()`:
   - Změnit pořadí: nejprve zkusit dialogový publisher (pokud existuje), pak Windows `SemanticsService.sendAnnouncement()`, pak globální kontroler
   - Zachovat ochranu proti dvojitému publikování

3. **`test/quick_access_accessibility_test.dart`** – rozšířit testy:
   - Ověřit existenci live regionu uvnitř AlertDialog
   - Testy pro přesun nahoru/dolů
   - Testy pro ScreenReaderMode (ON/OFF/AUTO)
   - Ověřit právě jedno oznámení na akci

---

## 4. Konkrétní navrhované změny

### 4.1 `lib/dialogs.dart` – `_AdvancedFunctionsDialog.build()` (řádky 1702–1729)

**Před:**
```dart
actions: [
  TextButton(
    onPressed: () {
      Navigator.pop(context);
    },
    child: Text(parent._s('ZAVŘÍT', 'CLOSE')),
  ),
],
```

**Po:**
```dart
actions: [
  _DialogAnnouncementRegion(parent: parent),
  TextButton(
    onPressed: () {
      Navigator.pop(context);
    },
    child: Text(parent._s('ZAVŘÍT', 'CLOSE')),
  ),
],
```

> **Vzor:** Stejně jako v `reading_order_dialog.dart` řádek 1005.

### 4.2 `lib/calculator_screen.dart` – `_publishSemanticsAnnouncement()` (řádky 4280–4325)

**Aktuální logika (zjednodušeně):**
```dart
if (windows) {
  try SemanticsService.sendAnnouncement()
  catch -> dialogPublisher? -> globalController
} else {
  dialogPublisher? -> globalController
}
```

**Nová logika:**
```dart
final dialogPublisher = _dialogAnnouncementPublisher;

_lastPublishedAnnouncement = formatted;
_publishedAnnouncementCount++;

if (dialogPublisher != null) {
  // Dialog má vlastní live region – použít ho PŘEDNOSTNĚ na VŠECH platformách
  dialogPublisher(formatted);
  return;
}

// Žádný dialogový publisher – fallback podle platformy
if (defaultTargetPlatform == TargetPlatform.windows) {
  _globalAnnouncementController.clear();
  try {
    final view = View.of(context);
    TextDirection dir = TextDirection.ltr;
    try {
      dir = Directionality.of(context);
    } catch (_) {
      dir = TextDirection.ltr;
    }
    unawaited(
      SemanticsService.sendAnnouncement(view, formatted, dir).catchError((_) {
        if (!mounted) return;
        _globalAnnouncementController.publish(formatted);
      }),
    );
  } catch (_) {
    if (mounted) {
      _globalAnnouncementController.publish(formatted);
    }
  }
  return;
}

// Android/iOS bez dialogového publisheru
_globalAnnouncementController.publish(formatted);
```

**Důvody:**
- Priorita dialogového publisheru na obou platformách zajistí, že oznámení jde do správné živé oblasti uvnitř dialogu
- Windows `SemanticsService.sendAnnouncement()` zůstává jako fallback pro globální oznámení (kdy není dialog otevřen)
- Žádné dvojité publikování – každá cesta končí `return`

### 4.3 Zachování stávajícího chování `announceEvent()` a `FilterChip`

**Žádné změny v `FilterChip.onSelected` (řádky 1178–1199) ani v `move()` (řádky 1237–1260) ani v `announceAndSave()` (řádky 1227–1235).** Ty už správně volají `parent.announceEvent()` s korektními zprávami. Oprava spočívá v doručení zprávy do správné živé oblasti.

---

## 5. Plán nových a upravených testů

**Soubor:** `test/quick_access_accessibility_test.dart`

### Nové testy k přidání:

1. **`testWidgets('Live region exists inside AlertDialog', ...)`**
   - Otevřít dialog Rychlý přístup
   - Najít `Semantics` uzel s `liveRegion: true` uvnitř `AlertDialog` (klíč `dialog_announcement_live_region`)
   - Ověřit, že existuje a je v stromu sémantik

2. **`testWidgets('Move up announces new position', ...)`**
   - Přidat alespoň 3 funkce (SIN, COS, TAN)
   - Stisknout tlačítko "Výše" u prostřední funkce
   - Ověřit oznámení: "Kosinus přesunuto nahoru na pozici 1 z 3."
   - Ověřit pořadí v `_quickAccessFunctions`

3. **`testWidgets('Move down announces new position', ...)`**
   - Analogicky pro přesun dolů
   - Ověřit: "Kosinus přesunuto dolů na pozici 2 z 3."

4. **`testWidgets('ScreenReaderMode ON uses Semantics channel', ...)`**
   - Nastavit `screenReaderMode: ScreenReaderMode.on`
   - Ověřit, že `_publishSemanticsAnnouncement` volá dialogový publisher
   - Žádné TTS volání

5. **`testWidgets('ScreenReaderMode OFF uses TTS', ...)`**
   - Nastavit `screenReaderMode: ScreenReaderMode.off`
   - Ověřit, že se volá `_speakTts`

6. **`testWidgets('ScreenReaderMode AUTO with active reader uses Semantics', ...)`**
   - Mock detekce čtečky na `true`
   - Ověřit Semantics kanál

7. **`testWidgets('ScreenReaderMode AUTO with unknown detection stays silent', ...)`**
   - Mock detekce čtečky na `null`
   - Ověřit, že se NEvolá TTS ani Semantics (bezpečné chování proti double-speech)

8. **`testWidgets('Exactly one announcement per action', ...)`**
   - Pro každou akci (přidat, odebrat, posunout nahoru, posunout dolů)
   - Ověřit `publishedAnnouncementCountForTest` inkrement o 1

### Upravené stávající testy:
- Přidat ověření existence live regionu v `openQuickAccess()` helperu
- Zachovat stávající aserce na `label` a `selected` stav FilterChip

### Testovací pomocníci:
- Využít `state.publishedAnnouncementCountForTest` a `state.lastAnnouncementForTest`
- Mock TTS přes `TestDefaultBinaryMessengerBinding`
- Mock detekce čtečky přes `MethodChannel('com.example.mluvici_kalkulacka/accessibility')`

---

## 6. Rizika možných regresí

| Oblast | Riziko | Mitigace |
|--------|--------|----------|
| **Ostatní dialogy** (Reading Order, Quick Memory, Currency Manager, News) | Všechny už mají `_DialogAnnouncementRegion` v `actions`. Změna priorit v `_publishSemanticsAnnouncement()` by neměla ovlivnit jejich chování – budou používat svůj dialogový publisher jako dřív. | Testy: `reading_order_dialog_a11y_test.dart`, `quick_memory_dialog_test.dart` |
| **Globální oznámení** (mimo dialogy) | Když není dialog otevřen, `_dialogAnnouncementPublisher` je `null` → použije se Windows `SemanticsService.sendAnnouncement()` nebo globální kontroler – **beze změny**. | Existující testy `single_announcement_test.dart`, `keyboard_button_announcement_test.dart` |
| **Windows NVDA** | Primární cesta `SemanticsService.sendAnnouncement()` se posune do fallbacku. NVDA by měl i nadále fungovat, protože dialogový publisher publikuje do live regionu, který NVDA sleduje. | Manuální test s NVDA |
| **Android TalkBack** | TalkBack závisí na live regionu v dialogu. Priorita dialogového publisheru to **opraví**. | Manuální test s TalkBack |
| **Dvojité oznámení** | Nová logika má explicitní `return` po každé cestě. Žádná cesta nevede k dvěma publikováním. | Test "Exactly one announcement per action" |

---

## 7. Přesný postup manuálního ověření

### Windows + NVDA:
1. Spustit aplikaci v debug/release módu na Windows
2. Zapnout NVDA
3. Přejít do vědeckého režimu → Pokročilé funkce → Rychlý přístup
4. **Test přidání:** Klepnout na FilterChip "SIN" → NVDA by mělo oznámit: *"Přidáno do rychlého přístupu: Sinus."*
5. **Test odebrání:** Klepnout znovu na "SIN" → *"Odebráno z rychlého přístupu: Sinus."*
6. **Test přesunu nahoru:** Přidat 3 funkce (SIN, COS, TAN), klepnout na "Výše" u COS → *"Kosinus přesunuto nahoru na pozici 1 z 3."*
7. **Test přesunu dolů:** Klepnout na "Níže" u SIN → *"Sinus přesunuto dolů na pozici 2 z 3."*
8. Ověřit, že se **nikdy neoznámí jen "Vybráno"** (to je pouze sémantika FilterChip, ne potvrzovací zpráva)
9. Zavřít dialog, ověřit že funkce fungují na hlavních stránkách vědeckého režimu

### Android + TalkBack:
1. Nainstalovat APK na Android zařízení/emulátor
2. Zapnout TalkBack
3. Stejné kroky 3–8 jako u Windows
4. Pozornost: TalkBack by měl číst z live regionu **uvnitř dialogu** (ne z globální oblasti)

### ScreenReaderMode testy:
| Režim | Očekávané chování |
|-------|-------------------|
| **ON** | Všechna oznámení přes Semantics (dialogový publisher) |
| **OFF** | Všechna oznámení přes vlastní TTS (`_speakTts`) |
| **AUTO + čtečka aktivní** | Stejně jako ON |
| **AUTO + čtečka neaktivní** | Stejně jako OFF |
| **AUTO + detekce neznámá (null)** | **Ticho** – žádné oznámení (bezpečné proti double-speech) |

---

## Shrnutí změn

| Soubor | Změna |
|--------|-------|
| `lib/dialogs.dart` | Přidat `_DialogAnnouncementRegion(parent: parent)` do `AlertDialog.actions` v `_AdvancedFunctionsDialog` |
| `lib/calculator_screen.dart` | Přeprioritizovat `_publishSemanticsAnnouncement()`: dialog publisher → Windows sendAnnouncement → global controller |
| `test/quick_access_accessibility_test.dart` | Přidat 8 nových testů + ověření live regionu v helperu |

Všechny změny jsou minimální, cílené a zachovávají stávající architekturu přístupnosti.