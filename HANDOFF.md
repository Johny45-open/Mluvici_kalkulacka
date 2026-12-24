# Předání: audit hlasového výstupu

## Kontext

Flutter aplikace Mluvící kalkulačka (Android a Windows). Po úvodním oznámení režimu může hlasový výstup přestat být spolehlivý, včetně Elektrotechnického režimu.

Audit byl pouze read-only. Nebyly upraveny zdrojové soubory, spuštěny testy ani buildy. Implementace čeká na výslovné schválení.

## Závěr auditu

Z kódu nelze potvrdit trvalé uváznutí konkrétního hlasového enginu. Je však potvrzen závod mezi souběžnými požadavky na sdílenou instanci `FlutterTts`: volání řeči, zastavení a změny nastavení nejsou sjednoceny do serializované fronty. Běžné `speak()` obvykle potvrzuje přijetí požadavku, nikoli jeho slyšitelné dokončení.

Nejpravděpodobnější příčina je, že nové oznámení nebo změna nastavení přijde během předchozí řeči a přeruší ji, případně že aplikace považuje předání požadavku za dostatečný úspěch. Přesnou platformní příčinu nelze bez provozních událostí a reprodukce na zařízeních určit.

## Potvrzené nálezy

- `_initTts()` se volá při vytvoření obrazovky. Inicializace čeká na většinu konfiguračních metod a zachytává jejich chyby.
- `_ttsReady` označuje dokončení konfiguračních volání, nikoli potvrzenou připravenost enginu. `_waitForTtsReady` po pěti sekundách pokračuje i při timeoutu a nerozlišuje úspěch od selhání.
- `announceEvent()` vede vlastní řeč přes `_speakTts()`. Při přerušení se provede `stop()` a poté `speak()`, ale dvě souběžné sekvence se mohou proplést.
- `speak(force: true)` má samostatnou cestu `stop()` + `speak()`. Kontrolu aktivní čtečky neobchází; toto pravidlo musí zůstat zachováno.
- `_applyGlobalSettingsToRuntime()` spouští změny rychlosti, hlasitosti, enginu a hlasu bez čekání na dokončení. `_updateTtsLanguage()` také nečeká na `setLanguage()`.
- Uvítání jako jediná cesta dočasně povoluje `awaitSpeakCompletion(true)`, čeká na `speak()` a následně režim vrací na `false`. Jde o sdílené nastavení pluginu, které není atomické vůči dalším požadavkům.
- `_changeMode()` posílá přerušující oznámení. Časovač 150 ms se používá při aktivní čtečce; opakované přepnutí zruší starší naplánované oznámení.
- `voice_set_creation.dart` přímo zastavuje TTS před hlasovou výzvou. `dev_mode.dart` přímo mění jazyk a volá hlasový test přes `speak(force: true)`.
- Všechny zkoumané cesty Elektrotechnického režimu (OHM_V, OHM_I, OHM_R, PWR_P, AC_PWR, REACT_XC, REACT_XL) vedou přes společné `announceEvent` nebo obálku `say`. Zvláštní TTS cesta těchto výpočtů nebyla nalezena.
- Režimy přístupnosti zůstávají v centrální cestě rozlišeny: OFF používá TTS, ON publikuje přes Semantics a AUTO při nerozhodnutém stavu vlastní TTS potlačí. Ochranu proti dvojímu výstupu není dovoleno obejít.

## Platformy a závislosti

`pubspec.lock` uzamyká `flutter_tts` **4.2.5** a `speech_to_text` **7.5.0**.

- **Android:** backend používá `TextToSpeech.QUEUE_FLUSH`. Nové řečové volání může zahodit starší řeč. Plugin rozlišuje události dokončení, chyby a zrušení. Při `awaitSpeakCompletion` může čekat na dokončení nebo chybu; zrušení je samostatná událost.
- **Windows:** plugin obsahuje odlišné backendové cesty (Windows Media Speech/SAPI). Běžná řeč může vrátit úspěch před dokončením. Chování stop/dokončení se liší od Androidu, přesto je závod v aplikační Dart vrstvě společný.
- **speech_to_text:** v nalezené hlasové cestě se TTS zastaví před spuštěním rozpoznávání. Nebyl nalezen důkaz, že by rozpoznávání trvale běželo po uvítání nebo běžně samo vypínalo TTS.

## Doporučení k minimální opravě

Zavést jednotného správce řeči, který bude serializovat inicializaci, změny nastavení, přerušení a přehrávání. Přerušení musí být atomickou operací: zastavit předchozí požadavek, zpracovat jeho zrušení a až potom spustit nový. U požadavku sledovat odděleně předání, zahájení, dokončení a chybu/zrušení; dokončení omezit timeoutem, aby se fronta neuvolňovala jen při ideálním chování platformy. Opožděné události starších požadavků ignorovat pomocí ID/generačního tokenu.

Zachovat pravidla OFF/ON/AUTO a ochranu proti dvojitému výstupu. Přímé TTS přístupy ve hlasovém dialogu a vývojovém testu převést na správce. Nepřidávat pevné prodlevy jako náhradu synchronizace.

## Regresní testy

Testovací backend má zaznamenat zvlášť předání požadavku, zahájení, dokončení a chybu/zrušení. Pouhé ověření volání `speak()` nestačí.

1. Start bez čtečky: uvítání se zahájí a dokončí, následná zpráva se přehraje.
2. Start s TalkBackem: oznámení pouze přes Semantics, žádné vlastní TTS.
3. Start s NVDA: oznámení pouze přes Windows Semantics, žádné vlastní TTS.
4. Následné oznámení až po skutečném dokončení uvítání.
5. Několik oznámení za sebou, s kontrolou pořadí a politiky přerušení.
6. Přepínání mezi režimy včetně zahájení a dokončení oznámení.
7. Opakované rychlé přepnutí do Elektrotechnického režimu; zastaralé oznámení se nesmí provést.
8. OHM_V/I/R, PWR_P, AC_PWR, REACT_XC/XL: oznámení hodnot, chyb a výsledků přes společný kanál.
9. Změna jazyka a hlasu během řeči; další zpráva používá nové nastavení.
10. Rychlá opakovaná přerušení; žádný visící požadavek ani zastaralý výsledek.
11. Přechod aplikace na pozadí a návrat; následný požadavek se zahájí/dokončí, případné systémové zrušení se zachytí.

## Soubory k úpravě po schválení

- `lib/calculator_screen.dart` — správce, inicializace, konfigurace, `announceEvent`, přerušení a změna režimu.
- `lib/voice_set_creation.dart` — přímé zastavení TTS před hlasovou výzvou.
- `lib/dev_mode.dart` — přímá změna jazyka a hlasový test.
- Nový cílený test správce TTS a regresních scénářů.

## Rizika

- Nová fronta mění dosavadní okamžité nahrazování řeči režimem `QUEUE_FLUSH`; priorita a politika přerušení musí zůstat záměrná.
- Platformy neposílají totožné události dokončení a zrušení. Správce nesmí považovat zrušení za dokončení úspěšné řeči.
- Příliš široká serializace může zdržet naléhavá oznámení; přerušení proto musí mít jasnou prioritu.
- Testy na method channelu samy neprokazují skutečné audio; pro potvrzení platformního chování je potřeba integrační diagnostika Androidu i Windows.

## Doporučená diagnostika při reprodukci

Zaznamenávat ID požadavku a časové značky pro enqueue, začátek/záměr přerušení, návrat `speak()`, `onStart`, `onComplete`, `onError`, `onCancel` a změny konfigurace. Reprodukovat zvlášť na Androidu a Windows, s vypnutou čtečkou i s aktivní čtečkou. Tím půjde rozlišit zahození požadavku aplikací, chybu pluginu a selhání systémového hlasu.
