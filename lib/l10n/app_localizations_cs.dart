// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class AppLocalizationsCs extends AppLocalizations {
  AppLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get appTitle => 'Mluvící kalkulačka';

  @override
  String get history => 'Historie';

  @override
  String get advancedFunctions => 'Pokročilé funkce';

  @override
  String get help => 'Nápověda';

  @override
  String get accessibility => 'Nastavení přístupnosti';

  @override
  String get historyTitle => 'Historie výpočtů';

  @override
  String get emptyHistory => 'Historie je prázdná.';

  @override
  String get clearHistory => 'VYMAZAT HISTORII';

  @override
  String get close => 'ZAVŘÍT';

  @override
  String get confirm => 'Potvrzení';

  @override
  String get deleteConfirmation => 'Opravdu chcete smazat celou historii výpočtů?';

  @override
  String get yesDelete => 'ANO, SMAZAT';

  @override
  String get noStay => 'NE, ZŮSTAT';

  @override
  String get helpTitle => 'Nápověda';

  @override
  String get understand => 'ROZUMÍM';

  @override
  String get tutorialText => 'Vítejte v Mluvící kalkulačce. \n\nZákladní ovládání:\n- Aplikace se ovládá primárně tlačítky na obrazovce nebo klávesnicí.\n- Se čtečkou obrazovky (TalkBack/NVDA) se pohybujte pomocí gest nebo kláves tabulátoru.\n- Každé tlačítko po aktivaci ohlásí svou funkci hlasem.\n- Výsledek se ohlásí automaticky po stisknutí tlačítka \'=\' (nebo klávesy Enter).\n\nRežimy a funkce:\n- Režimy (Vědecký, Statistika atd.) mění rozložení klávesnice.\n- Pokročilé funkce jsou dostupné v menu pod tlačítkem \'Pokročilé funkce\'.\n\nStatistika:\n- V režimu Statistika můžete vytvářet sady dat pro výpočty.\n- Tlačítkem SETS spravujete jednotlivé sady (vytvoření, přejmenování, mazání).\n- Tlačítkem M+ přidáte hodnotu do aktuální sady.\n- Statistické výpočty (průměr, směrodatná odchylka atd.) zobrazíte tlačítkem STATS.\n- Pokud vkládáte mnoho hodnot najednou, aplikace ohlásí pouze počet. Detailní seznam posledních vložených hodnot si můžete nechat přečíst v menu \'Pokročilé funkce\' pod volbou \'Přečíst naposledy vložená data\'.\n\nKlávesové zkratky:\n- Enter: Výsledek\n- Backspace: Smazat poslední znak\n- Escape/Delete: Vymazat displej\n- S, C, T: Sinus, Kosinus, Tangens (Shift pro inverzní funkce)\n- P: Pí, Q: Odmocnina, A: Absolutní hodnota\n- Ctrl+PageDown/PageUp: přepnutí stránky funkcí a čísel ve vědeckém režimu';

  @override
  String get tutorialTabIntro => 'Úvod';

  @override
  String get tutorialTabScreenReader => 'Čtečka obrazovky';

  @override
  String get tutorialTabAccessibilityProfiles => 'Profily přístupnosti';

  @override
  String get tutorialTabBasic => 'Základní';

  @override
  String get tutorialTabScientific => 'Vědecká';

  @override
  String get tutorialTabStatistics => 'Statistika';

  @override
  String get tutorialTabElectrician => 'Elektro';

  @override
  String get tutorialTabUnit => 'Převody';

  @override
  String get tutorialTabTime => 'Čas';

  @override
  String get tutorialTabCurrency => 'Měna';

  @override
  String get tutorialTabFinancial => 'Finanční';

  @override
  String get tutorialTabStatsManagement => 'Sady & čtení';

  @override
  String get tutorialIntro => 'Vítejte v Mluvící kalkulačce.\n\nZákladní ovládání:\n- Tlačítka na obrazovce nebo klávesnice.\n- S TalkBack/NVDA gesty nebo Tab.\n- Každé tlačítko ohlásí funkci hlasem.\n- Výsledek po \'=\' / Enter se ohlásí automaticky.\n- Historie, Pokročilé funkce a Nastavení přístupnosti v horní liště.\n\nKlávesové zkratky (všechny režimy):\n- Enter: =  • Backspace: DEL  • Esc/Delete: C  • Ctrl+1 až Ctrl+8: přepnutí režimu  • Ctrl+, : přístupnost  • Ctrl+Tab / Shift+Ctrl+Tab: další/předchozí režim\n\nNápověda ke statistice: Podrobný popis statistického režimu najdete v záložkách Statistika a Sady & čtení. Rychlou nápovědu otevřete i z Pokročilých funkcí tlačítkem Nápověda ke statistice. Pořadí čtení statistického souhrnu se nastavuje přímo v dialogu STATS tlačítkem Pořadí čtení.';

  @override
  String get tutorialScreenReader => 'Režim čtečky obrazovky\n\nNajdete jej v Nastavení přístupnosti. Toto nastavení určuje, kam aplikace posílá svá hlasová oznámení; čtečku obrazovky samo nezapíná ani nevypíná.\n\nVolby:\n- Automaticky podle čtečky (výchozí): aplikace se řídí rozpoznaným stavem čtečky systému. Při aktivní čtečce posílá oznámení jí, jinak použije hlas kalkulačky, pokud je zapnutý.\n- Zapnuto: oznámení kalkulačky posílá čtečce obrazovky. Vlastní hlas kalkulačky pro tato oznámení nepoužívá.\n- Vypnuto: oznámení kalkulačky čte vlastním hlasem, pokud je zapnutý. Systémová čtečka může dál samostatně číst ovládací prvky.\n\nCo funguje: názvy a funkce tlačítek lze procházet čtečkou; aplikace oznamuje zadávané hodnoty, výsledky a důležité změny či chyby. Na počítači lze používat také klávesnici a Tab.\n\nOmezení a tipy: Automatické rozpoznání se může lišit podle systému a zařízení. Pokud oznámení neslyšíte nebo jdou do nesprávného hlasového výstupu, vyberte Zapnuto či Vypnuto ručně a ověřte, že je systémová čtečka nebo hlas kalkulačky zapnutý. Gesta, rychlost a podrobnost čtení řídí samotná čtečka. Pohyb kurzoru uvnitř výrazu se může lišit podle čtečky a zařízení.';

  @override
  String get tutorialBasic => 'Režim Základní – běžné výpočty.\n\nTlačítka: C (vymazat), ( ) závorky, / * - + operátory, 0-9 . desetinná tečka, … perioda (krátký stisk přepne periodu, dlouhý otevře editor), % procenta, DEL, =.\n\nTip: Pro opakující se desetinná čísla zadejte např. 0,1(6) a pokračujte ve výpočtu. Krátký stisk … posune periodu vlevo, dlouhý otevře ruční editor.';

  @override
  String get tutorialScientific => 'Režim Vědecká – dvě stránky.\n\nČíselná stránka: C ( ), / 7 8 9 * 4 5 6 - 1 2 3 + 0 . … EXP % DEL = DMS ;. DMS lze použít také zde: postupně vloží stupně, minuty a sekundy. Středník (;) slouží jako oddělovač argumentů, např. pro logaritmus o libovolném základu ve tvaru LOG(argument;základ), například LOG(8;2) = 3. Zápis LOG(x) počítá dekadický logaritmus.\nFunkční stránka (FUNKCE): SIN COS TAN ASIN ACOS ATAN √ ∛ ⁿ√ ! LOG LN x² x³ ^ π DMS °→\' \'→° ABS ANS C DEL =.\nPřepínač ČÍSLA/FUNKCE dole, klávesově Ctrl+PageUp/PageDown. Tl. DEG/RAD přepíná stupně/radiány (oznamuje se). Paměť STO/RCL/CLR + proměnné A-F,X,Y,M a Pokročilé funkce (Goniometrie, Funkce, Paměť, Perioda, Zobrazení NORM/FIX/SCI/ENG).';

  @override
  String get tutorialStatistics => 'Režim Statistika – práce se sadami.\n\nTlačítka: SETS MC MR M+ STATS C DEL / 7 8 9 * 4 5 6 - 1 2 3 + 0 . ; =.\nSETS: správa sad a složek – viz záložka Sady & čtení.\nM+ krátce: uloží čísla z displeje (oddělovač ;) do aktivní sady. Vždy se zobrazí Kontrola dat před uložením s možností hodnoty zkontrolovat, upravit a uložit tlačítkem Uložit. M+ dlouze / Ctrl+M: zadá počet opakování pro hromadné vložení.\nMC: vymaže sadu. MR: přehled/editace dat (seskupené hodnoty s počtem výskytů, úprava hodnot i počtu výskytů, mazání záznamů).\nSTATS: souhrn pro vybrané pole – nahoře přepínač pole (je-li více polí), zaškrtávátko Číst hodnoty v paměti (skryje/přidá sekci Všechny hodnoty v paměti a ovlivní hlasové čtení), tabulka vypočtených statistik (N, MIN, MAX, SUM, MEAN, VAR, SD, MED, MODE, CV, WMEAN, WVAR, WSD, WCV) a tlačítko Pořadí čtení pro přizpůsobení čtení.\nPokročilé funkce: MEAN/SD/VAR/SUM/MED/MODE/CV/WMEAN/WVAR/WSD/WCV/MIN/MAX + čtení poslední dávky. Více polí: hodnoty zadávej jako např. 80;2 pro WMEAN (hodnota;váha). Jednotky polí lze nastavit při vytváření/editaci sady a zobrazují se v souhrnu.';

  @override
  String get tutorialElectrician => 'Režim Elektro – Ohmův zákon, stejnosměrný a střídavý výkon, reaktance a odpor vodiče.\n\nTlačítka: OHM_V (U) OHM_I (I) OHM_R (odpor – po stisku zvolte způsob výpočtu) PWR_P (stejnosměrný výkon) AC_PWR (střídavý výkon) REACT_XC (kapacitní reaktance) REACT_XL (induktivní reaktance) C ; 7 8 9 / 4 5 6 * 1 2 3 - 0 . DEL + ANS =.\nNejprve zvolte co počítat, pak zadejte hodnoty oddělené ; a stiskněte =.\nU = I×R, I = U/R, R = U/I. Výsledek se ohlásí s jednotkou a prefixem (mili/kilo/mega). Chyba dělení nulou se ohlásí.\nOHM_R – odpor vodiče R = ρ × l / S: po stisku OHM_R nejprve zvolte „Odpor vodiče“, pak zadejte měrný elektrický odpor ρ v Ω·mm²/m, délku vodiče l v metrech a průřez vodiče S v mm², oddělené středníkem v pořadí ρ;l;S, např. 0,0175;100;2,5 → 0,7 Ω. Průřez S musí být větší než nula, měrný odpor a délka nesmějí být záporné. Měrný odpor zadává uživatel; tabulky materiálů (měď, hliník) aplikace neuvádí.\nPWR_P – stejnosměrný výkon: nejprve zvolte kombinaci známých veličin (napětí a proud P = U×I, proud a odpor P = I²×R, napětí a odpor P = U²/R), pak zadejte dvě hodnoty oddělené středníkem, např. 12;4 → 48 W.\nAC_PWR – jednofázový střídavý výkon (U a I jsou efektivní hodnoty RMS, úhel φ ve stupních):\n- Činný výkon P = U × I × cos φ [W]: zadejte U;I;φ, např. 230;2;30 → 398,37 W.\n- Zdánlivý výkon S = U × I [VA]: zadejte U;I, např. 230;2 → 460 VA.\n- Jalový výkon Q = U × I × sin φ [var]: zadejte U;I;φ, např. 230;2;30 → 230 var. Kladné φ znamená induktivní charakter (+Q), záporné φ kapacitní charakter (−Q).\nREACT_XC – kapacitní reaktance Xc = 1/(2πfC): zadejte frekvenci v hertzech a kapacitu v mikrofaradech, např. 50;100 → 31,83 Ω.\nREACT_XL – induktivní reaktance XL = 2πfL: zadejte frekvenci v hertzech a indukčnost v milihenrych, např. 50;100 → 31,42 Ω.';

  @override
  String get tutorialUnit => 'Režim Převody jednotek.\n\nKategorie: Délka, Hmotnost, Plocha, Objem, Tlak, Čas, Napětí, Proud, Odpor, Výkon, Teplota, Rychlost.\nNa hlavní obrazovce vyberte kategorii, jednotku Z a Na (např. m → km), zadejte číslo a stiskněte PŘEVÉST nebo =. Výsledek se ohlásí i zapíše do historie (\"Převedeno z … na …\").\nKlávesnice v tomto režimu jen číselná (C 0-9 . DEL =).';

  @override
  String get tutorialTime => 'Režim Čas – práce s HH:MM[:SS].\n\nTlačítka: C : DEL / 7 8 9 * 4 5 6 - 1 2 3 + 0 ; NOW =.\nFormát: 12:34 nebo 12:34:56. Operátory + - přičítají/odečítají časy, ; = ROZDÍL (absolutní rozdíl). NOW/TEĎ vloží aktuální čas. Pokročilé: TO_SEC (čas→sekundy), TO_HMS/NA ČAS (sekundy→čas), DIFF. Příklad: 02:30 + 01:45 = 04:15:00.';

  @override
  String get tutorialCurrency => 'Režim Měna – kurzy vztažené k CZK.\n\nKlávesnice číselná, volba Z měny / Na měnu s úplnými názvy měn přímo na hlavní obrazovce, PŘEVÉST nebo =. Tlačítka SPRÁVA KURZŮ (editace/přidání/smazání, CZK=1 pevně) a AKTUALIZOVAT KURZY (online ČNB, hlásí \"Aktualizuji…\" / \"Kurzy aktualizovány\" / offline chybu). Poslední aktualizace se zobrazuje. Výsledek: \"Převedeno X EUR na Y USD. Výsledek …\". Kurzy se ukládají.';

  @override
  String get tutorialFinancial => 'Finanční režim – jednoduché a složené úročení.\n\nPořadí zadávání na displeji (odděleno středníkem ;):\nK0;d;u;n\n- K0 = počáteční vklad (nezáporné číslo)\n- d = daň z úroku v procentech (0 až 100 %)\n- u = roční úroková sazba v procentech (nezáporná)\n- n = počet celých let (nezáporné celé číslo)\n\nPříklad: 10000;15;5;3 (vklad 10 000, daň 15 %, roční úrok 5 %, 3 roky).\n\nVarianty výpočtu:\n- Čistá roční sazba: r = (u / 100) × (1 - d / 100). Daň se strhává z úroku každý rok před jeho připsáním k jistině.\n- Jednoduché úročení: Kn = K0 × (1 + n × r) → pro příklad 11 275.\n- Složené úročení (výchozí): Kn = K0 × (1 + r)^n → pro příklad přibližně 11 329,96.\n\nKlávesové zkratky: Ctrl+8 přepne do finančního režimu, Ctrl+; vloží středník.';

  @override
  String get tutorialStatsManagement => 'Správa statistických sad a čtení souhrnu.\n\nDialog SETS:\n- Hledání podle názvu, řazení Poslední použití / Název / Počet, filtr Vše / Bez složky / konkrétní složka, přepínač Zobrazit archivované.\n- Každá sada má kartu s barvou (8 barev) a ikonou (8 ikon), odznak připnuto/archivováno, počet hodnot a název složky.\n- Menu ⋮ u sady: Vybrat, Přejmenovat, Upravit pole (+jednotky), Barva a ikona, Přesunout do složky, Kopírovat do složky, Duplikovat, Připnout/Odepnout (připnuté jsou vždy nahoře), Archivovat/Obnovit, Smazat (s potvrzením).\n- Tlačítka: Vytvořit novou sadu a Více (Rychlé vytvoření, Průvodce, Hlasové vytvoření) a Složky (Nová složka / Správa složek – přejmenovat/smazat, barva+ikona složky, sady zůstanou v Bez složky).\n- Vytvoření sady: název, počet polí, názvy polí a volitelné jednotky (kategorie Délka…Výkon). Jednotky se zobrazují v souhrnu a při hlasovém čtení.\n\nDialog STATS – Statistický souhrn:\n- Hlavička s názvem aktivní sady a přepínačem pole (klepnutím cykluje, ohlásí se hlasem i pro čtečku).\n- Zaškrtávátko Číst hodnoty v paměti – vypnutím se skryje sekce Všechny hodnoty v paměti a nečte se.\n- Sekce Všechny hodnoty v paměti (seřazené, s jednotkou) a Vypočtené statistiky (tabulka N + položky podle nastaveného pořadí).\n- Tlačítko Pořadí čtení (ikona reorder) otevře samostatný dialog pro nastavení pořadí čtení. Dříve bylo v Nastavení přístupnosti, nyní je přímo v souhrnu.\n\nDialog Pořadí čtení statistického souhrnu:\n- Nahoře: Rychlé presety (Výchozí / Hodnoty první / Statistiky první) – 1 Tab na celou skupinu, šipky a Enter vyberou preset a nastaví vše jedním klikem bez šipek.\n- Střed: Seznam Pořadí čtení – 3 položky (Hlavička / Hodnoty / Vypočtené), 1 Tab na celý seznam, šipky mění výběr, Alt+šipka nahoru/dolů přesune, Home/End na kraj, tlačítka Výše/Níže fungují myší i jako akce čtečky (Posunout výše/níže). Tlačítka Obnovit výchozí a Přehrát náhled.\n- Dole: Seznam uvnitř Vypočtené statistiky – 13 položek MEAN, SUM, VAR, SD, MED, MIN, MAX, MODE, CV, WMEAN, WVAR, WSD, WCV, stejný princip 1 Tab + šipky + Alt+šipka, synchronizováno s tabulkou.\n- Změny se ukládají automaticky a oznamují hlasem i pro čtečku obrazovky (včetně pozice X z Y).\n\nPřístupnost: Všechna důležitá oznámení (uložení, smazání, změna pořadí) se oznamují hlasem kalkulačky i přes čtečku (liveRegion/announce), podle Režimu čtečky obrazovky.';

  @override
  String get tutorialAccessibilityProfiles => 'Co je profil přístupnosti?\n\nProfil je uložená sada úprav vzhledu a chování kalkulačky. Můžete mít například jeden profil pro větší písmo a lépe čitelné výsledky a jiný pro hlasové oznamování výrazů. Profily jsou součástí aplikace – nemění nastavení telefonu ani nezapínají čtečku obrazovky.\n\nVestavěné profily:\n- Standardní: běžné výchozí nastavení.\n- Nevidomý: zapíná oznamování zadávaného výrazu.\n- Slabozraký: zvětšuje text, výsledky a prvky displeje a používá širší dialogy.\n\nPoužití:\n1. Otevřete Nastavení přístupnosti z horní lišty.\n2. V části Profil přístupnosti vyberte profil ze seznamu.\n3. Tlačítkem Aktivovat použijete vybraný profil. Aktivní profil je označený zvlášť.\n\nVýběr profilu v seznamu slouží jen k jeho správě; sám o sobě profil nepřepne. Tlačítkem Upravit změníte jeho nastavení a změny uložíte. Při úpravě aktivního profilu se změny průběžně zobrazují jako náhled; Zrušit je vrátí.\n\nVlastní profil vytvoříte tlačítkem Nový profil: zadejte název a vyberte profil, z jehož nastavení má vycházet. Nový profil se po vytvoření aktivuje. Vlastní profily lze přejmenovat a smazat; vestavěné profily ne. Tlačítko Obnovit výchozí vrátí vybraný profil k původním hodnotám.\n\nKaždý profil si pamatuje vlastní nastavení přístupnosti. Globální nastavení, například hlas kalkulačky, režim čtečky obrazovky a motiv aplikace, jsou společná a změna profilu je nepřepíná.';

  @override
  String get accessibilitySettings => 'Nastavení přístupnosti';

  @override
  String get globalSettingsSection => 'Globální nastavení';

  @override
  String get voiceOutputTitle => 'Hlasový výstup';

  @override
  String get screenReaderOnLabel => 'Zapnuto';

  @override
  String get screenReaderOffLabel => 'Vypnuto';

  @override
  String get selectTtsEngine => 'Výběr TTS enginu';

  @override
  String get selectTtsVoice => 'Výběr hlasu';

  @override
  String get openSystemTtsSettings => 'Otevřít systémové nastavení TTS';

  @override
  String get systemTtsSettingsButton => 'Systémové nastavení TTS';

  @override
  String get decreaseSpeechRate => 'Snížit rychlost';

  @override
  String get increaseSpeechRate => 'Zvýšit rychlost';

  @override
  String get decreaseVolume => 'Snížit hlasitost';

  @override
  String get increaseVolume => 'Zvýšit hlasitost';

  @override
  String get globalSettingsRestoring => 'Globální nastavení se bezpečně obnovují.';

  @override
  String get resultDisplayTitle => 'Vzhled výsledkového displeje';

  @override
  String get historyExactResultFormat => 'Formát exaktního výsledku v historii';

  @override
  String get historyExactResultFormatGlobal => 'Formát exaktního výsledku v historii, globální nastavení';

  @override
  String get fractionVoiceAnnouncement => 'Hlasové oznámení zlomku';

  @override
  String get announceAvailableFraction => 'Upozorňovat na dostupný zlomek';

  @override
  String get fractionAnnouncementDescription => 'Globální nastavení doplňkové věty o zlomku ve výsledku.';

  @override
  String displayType(Object type) {
    return 'Displej: $type';
  }

  @override
  String voiceOutput(Object state) {
    return 'Hlasový výstup: $state';
  }

  @override
  String angles(Object type) {
    return 'Úhly: $type';
  }

  @override
  String get zoomUpper => 'Zoom horního řádku';

  @override
  String get zoomLower => 'Zoom dolního řádku';

  @override
  String get speechRate => 'Rychlost hlasu';

  @override
  String get volume => 'Hlasitost';

  @override
  String get done => 'HOTOVO';

  @override
  String get display => 'Zobrazení';

  @override
  String get dms => 'DMS';

  @override
  String get decimal => 'Desetinné';

  @override
  String get helpTooltip => 'Nápověda k ovládání';

  @override
  String get muteVoice => 'Ztlumit hlas';

  @override
  String get unmuteVoice => 'Zapnout hlas';

  @override
  String get modeBasic => 'Základní';

  @override
  String get modeScientific => 'Vědecká';

  @override
  String get modeStatistics => 'Statistika';

  @override
  String get modeElectrician => 'Elektro';

  @override
  String get modeUnitConversion => 'Převody jednotek';

  @override
  String get modeTime => 'Čas';

  @override
  String get modeCurrency => 'Měna';

  @override
  String get modeFinancial => 'Finanční';

  @override
  String get modeSpeechBasic => 'základní režim';

  @override
  String get modeSpeechScientific => 'vědecký režim';

  @override
  String get modeSpeechStatistics => 'statistický režim';

  @override
  String get modeSpeechElectrician => 'elektrotechnický režim';

  @override
  String get modeSpeechUnitConversion => 'režim převodů jednotek';

  @override
  String get modeSpeechTime => 'časový režim';

  @override
  String get modeSpeechCurrency => 'měnový režim';

  @override
  String get modeSpeechFinancial => 'finanční režim';

  @override
  String switchedToMode(Object mode) {
    return 'Přepnuto na $mode';
  }

  @override
  String welcomeMessage(Object mode) {
    return 'Vítejte v mluvící kalkulačce, aktivní je $mode';
  }

  @override
  String get displayEmpty => 'Prázdno';

  @override
  String get displayLabel => 'Displej';

  @override
  String get resultLabel => 'Výsledek';

  @override
  String get displayHint => 'Zoomujte dvěma prsty, posouvejte tahem';

  @override
  String get cancel => 'Zrušit';

  @override
  String get confirmAction => 'Potvrdit';

  @override
  String get statsSaveAction => 'Uložit';

  @override
  String get statsMemoryTitle => 'Statistická paměť';

  @override
  String get statsSummaryTitle => 'Statistický souhrn';

  @override
  String get statsValue => 'Hodnota';

  @override
  String get statsOccurrenceCount => 'Počet výskytů';

  @override
  String statsTotalValues(Object count) {
    return 'Celkem hodnot: $count';
  }

  @override
  String statsDistinctValues(Object count) {
    return 'Různých hodnot: $count';
  }

  @override
  String get statsColumnsLabel => 'Sloupce: hodnota a počet výskytů';

  @override
  String get statsRepeatTitle => 'Počet opakování';

  @override
  String get statsRepeatHint => 'Zadejte, kolikrát se mají hodnoty vložit do statistické paměti';

  @override
  String get statsRepeatLabel => 'Počet vložení';

  @override
  String statsRepeatInvalidRange(int max) {
    return 'Počet opakování musí být celé číslo od 1 do $max.';
  }

  @override
  String statsEditCountInvalidRange(int max) {
    return 'Počet výskytů musí být celé číslo od 1 do $max.';
  }

  @override
  String get statsReviewTitle => 'Kontrola dat před uložením';

  @override
  String statsReviewSummary(Object count, Object name) {
    return 'Připraveno $count záznamů k uložení do sady $name.';
  }

  @override
  String get statsAllValuesSection => 'Všechny hodnoty v paměti';

  @override
  String get statsComputedSection => 'Vypočtené statistiky';

  @override
  String get statsN => 'Počet hodnot';

  @override
  String get statsMin => 'Minimum';

  @override
  String get statsMax => 'Maximum';

  @override
  String get statsMean => 'Průměr';

  @override
  String get statsSum => 'Součet';

  @override
  String get statsVariance => 'Rozptyl';

  @override
  String get statsStdDev => 'Směrodatná odchylka';

  @override
  String get statsMedian => 'Medián';

  @override
  String get statsMode => 'Modus';

  @override
  String get statsCv => 'Variační koeficient';

  @override
  String get statsModeNone => 'Modus neexistuje';

  @override
  String get statsMemoryEmpty => 'Statistická paměť je prázdná.';

  @override
  String get statsMemoryEmptyHint => 'Statistická paměť je prázdná. Nejprve přidejte data pomocí tlačítka M plus.';

  @override
  String get statsMemoryCleared => 'Statistická paměť byla smazána.';

  @override
  String statsRowSemantics(Object count, Object value) {
    return 'Hodnota $value, počet výskytů: $count.';
  }

  @override
  String statsTotalSemantics(Object count, Object countLabel, Object distinct) {
    return 'Celkem $count $countLabel. Počet různých hodnot: $distinct.';
  }

  @override
  String get statsSetsTitle => 'Statistické sady';

  @override
  String get statsSetsManage => 'Správa sad';

  @override
  String get statsSetsCreate => 'Vytvořit novou sadu';

  @override
  String get statsSetsRename => 'Přejmenovat sadu';

  @override
  String get statsSetsDelete => 'Smazat sadu';

  @override
  String get statsSetNameLabel => 'Název sady';

  @override
  String statsSetCreatedAnnouncement(String name) {
    return 'Vytvořena a vybrána nová prázdná sada $name';
  }

  @override
  String statsSetRenamedAnnouncement(String name) {
    return 'Sada přejmenována na $name';
  }

  @override
  String statsSetDeletedAnnouncement(String name, String activeName) {
    return 'Sada $name smazána. Aktivní je nyní sada $activeName';
  }

  @override
  String statsSetSelectedAnnouncement(String name, int count, String countForm) {
    return 'Vybrána sada $name, obsahuje $count $countForm';
  }

  @override
  String statsSetDefaultName(int index) {
    return 'Sada $index';
  }

  @override
  String statsCurrentSetLabel(String name) {
    return 'Aktivní sada: $name';
  }

  @override
  String get statsHelpTitle => 'Nápověda ke statistice';

  @override
  String get statsHelpButton => 'Nápověda k ovládání';

  @override
  String get statsHelpText => '=== NÁPOVĚDA KE STATISTICE ===\n\nTLAČÍTKA NA KLÁVESNICI:\n\nSETS – Správa statistických sad a složek. Umožňuje vytvořit, přejmenovat, smazat, přepínat, duplikovat, připnout, archivovat a přesouvat sady mezi složkami. Obsahuje hledání, řazení (Poslední použití/Název/Počet), filtr Vše/Bez složky/složka a přepínač archivovaných. V menu Více: Rychlé vytvoření, Průvodce a Hlasové vytvoření. Složky se spravují tlačítkem Složky (Nová složka / Správa složek – barva a ikona, sady zůstanou v Bez složky po smazání).\n\nM+ (krátké stisknutí) – Přidá zadanou hodnotu (nebo více hodnot oddělených středníkem) do aktivní sady. Vždy se zobrazí Kontrola dat před uložením s možností hodnoty zkontrolovat, upravit a uložit.\n\nM+ (dlouhé stisknutí / Ctrl+M) – Přidá hodnoty a umožní zadat počet opakování pro hromadné vložení (celé číslo od 1 do 1000).\n\nMC – Smaže všechna data v aktivní sadě.\n\nMR – Zobrazí všechna uložená data v editovatelném seznamu (seskupené hodnoty s počtem výskytů, možnost mazat záznamy, tlačítko Správa sad).\n\nSTATS – Zobrazí statistický souhrn: hlavička s názvem sady a přepínačem pole, zaškrtávátko Číst hodnoty v paměti, sekce Všechny hodnoty v paměti (seřazené, s jednotkou) a Vypočtené statistiky (tabulka N, MIN, MAX, SUM, MEAN, VAR, SD, MED, MODE, CV, WMEAN, WVAR, WSD, WCV podle nastaveného pořadí). Tlačítko Pořadí čtení otevře nastavení čtení. Přepínač pole cykluje klepnutím a oznamuje se hlasem i pro čtečku.\n\n; (středník) – Oddělovač hodnot při zadávání více hodnot najednou (např. 5;10;15 nebo 80;2 pro dvě pole).\n\nPOKROČILÉ FUNKCE (dostupné z tlačítka se seznamem v horní liště):\n\nMEAN – Aritmetický průměr všech hodnot.\nSD – Směrodatná odchylka (míra rozptylu hodnot kolem průměru).\nVAR – Rozptyl (průměrná čtvercová odchylka od průměru).\nSUM – Součet všech hodnot.\nMED – Medián (prostřední hodnota seřazených dat).\nMODE – Modus (nejčastější hodnota).\nMIN – Minimální hodnota všech hodnot.\nMAX – Maximální hodnota všech hodnot.\nCV – Variační koeficient (SD v procentech průměru).\nWMEAN – Vážený průměr (vyžaduje 2 pole: hodnoty a váhy).\nWVAR – Vážený rozptyl (populační, pole 0 váženo polem 1).\nWSD – Vážená směrodatná odchylka (odmocnina z WVAR).\nWCV – Vážený variační koeficient (WSD v procentech váženého průměru).\n\nPOŘADÍ ČTENÍ SOUHRNU (tlačítko Pořadí čtení v dialogu STATS):\nHorní část nastavuje pořadí sekcí Hlavička souhrnu / Hodnoty v paměti / Vypočtené statistiky (čte se shora dolů, tlačítka Posunout výše/níže, Obnovit výchozí). Dolní část nastavuje pořadí položek uvnitř Vypočtené statistiky (MEAN, SUM, VAR, SD, MED, MIN, MAX, MODE, CV, WMEAN, WVAR, WSD, WCV) synchronizované s tabulkou. Změny se oznamují hlasem i pro čtečku. Dříve bylo v Nastavení přístupnosti, nyní přímo v souhrnu.\n\nPOLÍ V SADĚ:\n\nKaždá sada může mít více polí (např. \"Hodnota\" a \"Váha\") s volitelnou jednotkou (kategorie Délka…Výkon). Při vytváření sady (SETS → Vytvořit novou sadu nebo Více → Rychlé/Průvodce/Hlasem) přidáš pole tlačítkem \"Přidat pole\" a vybereš jednotku. Jednotky se zobrazují v souhrnu a při hlasovém čtení. Přepínat pole lze v dialogu STATS nebo v Pokročilých funkcích. Každá sada má barvu (8) a ikonu (8), lze ji připnout (vždy nahoře) nebo archivovat.\n\nVÁŽENÝ PRŮMĚR (WMEAN):\n\nVyžaduje sadu s alespoň 2 poli. Pole 0 = hodnoty, pole 1 = váhy. Postup: 1) Vytvoř sadu se 2 poli (např. \"Hodnota\" a \"Váha\"). 2) Zadávej hodnoty a váhy oddělené středníkem, např. \"80;2\" (hodnota 80 s váhou 2). 3) Po zadání všech dat klepni v Pokročilých funkcích na WMEAN. 4) Aplikace vypočte: (hodnota1 × váha1 + hodnota2 × váha2 + ...) / (váha1 + váha2 + ...).\n\nTIPY:\n- Lze vytvářet více sad pro různé skupiny dat a organizovat je do složek.\n- Každá sada může mít více polí (např. hodnoty, váhy) s jednotkami.\n- Nová sada se vytvoří automaticky při prvním vložení dat.\n- Data, pořadí čtení a nastavení Číst hodnoty v paměti se automaticky ukládají.\n- Všechna důležitá oznámení se oznamují hlasem i přes čtečku obrazovky podle Režimu čtečky.';

  @override
  String get statsHelpKeyboardSection => 'Tlačítka na klávesnici';

  @override
  String get statsHelpAdvancedSection => 'Pokročilé funkce';

  @override
  String get statsHelpFieldsSection => 'Pole v sadě';

  @override
  String get statsHelpWeightedMeanSection => 'Vážený průměr (WMEAN)';

  @override
  String get statsHelpTipsSection => 'Tipy';

  @override
  String get statsHelpKeyboardSets => 'SETS – Správa statistických sad a složek. Hledání, řazení, filtr, barva/ikona, připnutí/archiv, přesun/kopie/duplikace, složky a 3 způsoby vytvoření (Rychlé, Průvodce, Hlasem).';

  @override
  String get statsHelpKeyboardMPlus => 'M+ (krátké stisknutí) – Přidá hodnoty do aktivní sady a vždy zobrazí Kontrolu dat před uložením. Dlouhé stisknutí / Ctrl+M – zadá počet opakování pro hromadné vložení (1 až 1000).';

  @override
  String get statsHelpKeyboardMc => 'MC – Smaže všechna data v aktivní sadě.';

  @override
  String get statsHelpKeyboardMr => 'MR – Zobrazí všechna uložená data v editovatelném seznamu (seskupené hodnoty s počtem výskytů, úprava hodnot i počtu výskytů, mazání záznamů, Správa sad).';

  @override
  String get statsHelpKeyboardStats => 'STATS – Statistický souhrn: hlavička s přepínačem pole, zaškrtávátko Číst hodnoty v paměti, sekce Všechny hodnoty a Vypočtené statistiky (N, MIN, MAX, SUM, MEAN, VAR, SD, MED, MODE, CV, WMEAN, WVAR, WSD, WCV) a tlačítko Pořadí čtení.';

  @override
  String get statsHelpKeyboardSemicolon => '; (středník) – Oddělovač hodnot při zadávání více hodnot najednou (např. 5;10;15).';

  @override
  String get statsHelpAdvancedMean => 'MEAN – Aritmetický průměr všech hodnot.';

  @override
  String get statsHelpAdvancedSd => 'SD – Směrodatná odchylka (míra rozptylu hodnot kolem průměru).';

  @override
  String get statsHelpAdvancedVar => 'VAR – Rozptyl (průměrná čtvercová odchylka od průměru).';

  @override
  String get statsHelpAdvancedSum => 'SUM – Součet všech hodnot.';

  @override
  String get statsHelpAdvancedMed => 'MED – Medián (prostřední hodnota seřazených dat).';

  @override
  String get statsHelpAdvancedMode => 'MODE – Modus (nejčastější hodnota).';

  @override
  String get statsHelpAdvancedMin => 'MIN – Minimální hodnota všech hodnot.';

  @override
  String get statsHelpAdvancedMax => 'MAX – Maximální hodnota všech hodnot.';

  @override
  String get statsHelpAdvancedCv => 'CV – Variační koeficient (SD v procentech průměru).';

  @override
  String get statsHelpAdvancedWmean => 'WMEAN – Vážený průměr (vyžaduje 2 pole: hodnoty a váhy).';

  @override
  String get statsHelpAdvancedWvar => 'WVAR – Vážený rozptyl (populační, pole 0 váženo polem 1).';

  @override
  String get statsHelpAdvancedWsd => 'WSD – Vážená směrodatná odchylka (odmocnina z WVAR).';

  @override
  String get statsHelpAdvancedWcv => 'WCV – Vážený variační koeficient (WSD v procentech váženého průměru).';

  @override
  String get statsHelpFieldsDesc => 'Každá sada může mít více polí (např. \"Hodnota\" a \"Váha\") s volitelnou jednotkou (kategorie Délka…Výkon). Barva (8) a ikona (8), připnutí (vždy nahoře) / archiv. Pole přidáš při vytváření sady tlačítkem \"Přidat pole\" a vybereš jednotku. Přepínat pole lze v dialogu STATS nebo v Pokročilých funkcích.';

  @override
  String get statsHelpWeightedMeanDesc => 'Vyžaduje sadu s alespoň 2 poli. Pole 0 = hodnoty, pole 1 = váhy.\\n\\nPostup:\\n1) Vytvoř sadu se 2 poli (např. \"Hodnota\" a \"Váha\").\\n2) Zadávej hodnoty a váhy oddělené středníkem, např. \"80;2\" (hodnota 80 s váhou 2).\\n3) Po zadání všech dat klepni v Pokročilých funkcích na WMEAN.\\n4) Aplikace vypočte: (hodnota1 × váha1 + hodnota2 × váha2 + ...) / (váha1 + váha2 + ...).';

  @override
  String get statsHelpTip1 => 'Lze vytvářet více sad a organizovat je do složek (barva, ikona, připnutí, archiv).';

  @override
  String get statsHelpTip2 => 'Každá sada může mít více polí s jednotkami (např. hodnoty, váhy).';

  @override
  String get statsHelpTip3 => 'Nová sada se vytvoří automaticky při prvním vložení dat.';

  @override
  String get statsHelpTip4 => 'Data, pořadí čtení a nastavení Číst hodnoty v paměti se ukládají automaticky. Oznámení jdou hlasem i přes čtečku.';

  @override
  String get statsWeightedMean => 'Vážený průměr';

  @override
  String get statsWeightedVariance => 'Vážený rozptyl';

  @override
  String get statsWeightedSd => 'Vážená směrodatná odchylka';

  @override
  String get statsWeightedCv => 'Vážený variační koeficient';

  @override
  String get statsWeightedNeedsTwoFields => 'Vážené charakteristiky vyžadují alespoň 2 pole (hodnoty a váhy).';

  @override
  String get statsWeightedCvZeroMean => 'Nelze vypočítat vážený variační koeficient, vážený průměr je nula.';

  @override
  String get statsWeightedMissingRecord => 'Některý záznam nemá hodnotu ani váhu, nelze vypočítat váženou charakteristiku.';

  @override
  String get statsWeightedNonFinite => 'Hodnota nebo váha není konečné číslo, nelze vypočítat váženou charakteristiku.';

  @override
  String get statsWeightedNegativeWeight => 'Některá váha je záporná, nelze vypočítat váženou charakteristiku.';

  @override
  String get statsWeightedZeroWeightSum => 'Součet vah je nulový, nelze vypočítat váženou charakteristiku.';

  @override
  String get statsWeightedOverflow => 'Při výpočtu vzniklo nekonečno, nelze vypočítat váženou charakteristiku.';

  @override
  String get backupData => 'Zálohovat data';

  @override
  String get restoreData => 'Obnovit data';

  @override
  String get backupSuccess => 'Záloha vytvořena';

  @override
  String get restoreSuccess => 'Data obnovena';

  @override
  String get restoreConfirm => 'Opravdu chcete obnovit všechna data ze zálohy?';

  @override
  String get numberInfo => 'Info o čísle';

  @override
  String get infoValue => 'Hodnota';

  @override
  String get infoFraction => 'Zlomek';

  @override
  String get infoDms => 'DMS (stupně/minuty/vteřiny)';

  @override
  String get infoPercentage => 'Procenta';

  @override
  String get infoPrimeFactors => 'Rozklad na prvočísla';

  @override
  String get infoDivisors => 'Dělitele';

  @override
  String get infoRead => 'PŘEČÍST';

  @override
  String get infoNoResult => 'Nejprve vypočítejte výsledek.';

  @override
  String get readResult => 'Přečíst výsledek';

  @override
  String get infoNotInteger => 'Pouze pro celá kladná čísla';

  @override
  String get infoNotApplicable => 'nedostupné';

  @override
  String get dialogSizeSetting => 'Velikost dialogů';

  @override
  String get dialogSizeCompact => 'Kompaktní';

  @override
  String get dialogSizeWide => 'Široký';

  @override
  String get dialogSizeFullscreen => 'Celá obrazovka';

  @override
  String get voiceOn => 'Hlas je zapnutý.';

  @override
  String get voiceOff => 'Hlas je vypnutý.';

  @override
  String get cleared => 'Vymazáno';

  @override
  String get deleted => 'Smazáno';

  @override
  String get historyCleared => 'Historie smazána';

  @override
  String get historyFailedAttempt => 'Neúspěšný pokus';

  @override
  String get historyRestoreCalculation => 'Obnovit výpočet';

  @override
  String get historyCorrectInput => 'Opravit zadání';

  @override
  String get historyInsertResult => 'Vložit výsledek';

  @override
  String historyCalculationRestored(String expression) {
    return 'Výpočet byl obnoven: $expression. Kurzor je na konci původního zadání.';
  }

  @override
  String historyFailedInputRestored(String expression) {
    return 'Neúspěšné zadání bylo obnoveno k opravě: $expression. Kurzor je na konci původního zadání.';
  }

  @override
  String electricianModeCalculationSelected(String calculation) {
    return 'Aktuálně vybraný výpočet: $calculation.';
  }

  @override
  String electricianModeCalculationNotSelected(String calculation) {
    return 'Aktuálně vybraný výpočet: $calculation; varianta zatím není vybraná.';
  }

  @override
  String get appIsCurrent => 'Aplikace je aktuální.';

  @override
  String get degreesUnit => 'stupňů';

  @override
  String get minutesUnit => 'minut';

  @override
  String get secondsUnit => 'sekund';

  @override
  String get piSpoken => 'pí';

  @override
  String get minusWord => 'mínus';

  @override
  String get timesTenTo => 'krát deset na';

  @override
  String get expressionNotUnderstood => 'Výrazu nerozumím, zkuste zkontrolovat závorky nebo znaménka';

  @override
  String get cannotDivideByZero => 'Nulou nelze dělit';

  @override
  String get valueOutOfRange => 'Hodnota je mimo povolený rozsah funkce';

  @override
  String get negativeSqrtArgument => 'Odmocnina ze záporného čísla není v oboru reálných čísel.';

  @override
  String get logArgumentMustBePositive => 'Argument logaritmu musí být kladný.';

  @override
  String get logBaseInvalid => 'Základ logaritmu musí být kladný a různý od jedné.';

  @override
  String get argumentSeparator => 'Oddělovač argumentů';

  @override
  String get asinArgumentOutOfRange => 'Argument funkce asin musí být v rozsahu od minus jedna do jedna.';

  @override
  String get acosArgumentOutOfRange => 'Argument funkce acos musí být v rozsahu od minus jedna do jedna.';

  @override
  String get calculationOverflow => 'Výsledek je příliš velký.';

  @override
  String get expressionSyntaxError => 'Ve výrazu je syntaktická chyba.';

  @override
  String get unbalancedParentheses => 'Ve výrazu nejsou vyvážené závorky.';

  @override
  String get quickMemoryInsertTitle => 'Vložit proměnnou do výrazu:';

  @override
  String get memoryInsertAction => 'Vložit proměnnou';

  @override
  String get memoryStoreAction => 'Uložit hodnotu';

  @override
  String resultIs(String value) {
    return 'Výsledek je $value';
  }

  @override
  String get conversionError => 'Chyba převodu';

  @override
  String unitConverted(String from, String to, String value, String toUnit) {
    return 'Převedeno z $from na $to. Výsledek je $value $toUnit';
  }

  @override
  String get backupError => 'Chyba při vytváření zálohy';

  @override
  String get restoreError => 'Chyba při obnově dat';

  @override
  String decimalPlacesSet(int count) {
    return 'Nastaveno $count desetinných míst';
  }

  @override
  String savedToVariable(String name, String value) {
    return 'Uloženo do proměnné $name: $value';
  }

  @override
  String get cannotStoreExpression => 'Výraz nelze vypočítat, do paměti se neuložilo nic.';

  @override
  String recalledFromVariable(String name, String value) {
    return 'Vyvoláno z proměnné $name: $value';
  }

  @override
  String variableName(String name) {
    return 'Proměnná $name';
  }

  @override
  String get selectMemory => 'Vyberte paměť';

  @override
  String get selectMemoryRecall => 'Vyberte paměť pro vyvolání';

  @override
  String get memoryCleared => 'Paměť smazána';

  @override
  String memoryClearedWithVariables(String list) {
    return 'Paměť byla smazána. Smazány byly proměnné $list.';
  }

  @override
  String get memoryAlreadyEmpty => 'Paměť je již prázdná.';

  @override
  String get memoryClearedAll => 'Hodnoty všech paměťových proměnných byly smazány.';

  @override
  String memoryClearedSingle(String name) {
    return 'Smazána byla hodnota proměnné $name.';
  }

  @override
  String memoryClearedPartial(String list) {
    return 'Smazány byly hodnoty proměnných $list.';
  }

  @override
  String get quickMemorySaveTo => 'Uložit aktuální hodnotu do:';

  @override
  String saveToVariable(String name) {
    return 'Uložit do proměnné $name';
  }

  @override
  String get quickMemoryRecallTitle => 'Vyvolat proměnnou:';

  @override
  String recallFromVariableButton(String name) {
    return 'Vyvolat z proměnné $name';
  }

  @override
  String insertVariableButton(String name) {
    return 'Vložit proměnnou $name';
  }

  @override
  String get memoryRecallAction => 'Vyvolat proměnnou';

  @override
  String get memoryOverviewAction => 'Přehled proměnných';

  @override
  String get memoryClearAction => 'Vymazat paměť';

  @override
  String get memoryOverviewTitle => 'Přehled proměnných';

  @override
  String get memoryDeleteSingleAction => 'Vymazat jednu proměnnou';

  @override
  String memoryDeleteSingleTitle(String name) {
    return 'Vymazat proměnnou $name';
  }

  @override
  String memoryDeleteSingleConfirmation(String name, String value) {
    return 'Opravdu chcete smazat proměnnou $name (hodnota: $value)?';
  }

  @override
  String insertedValue(String value) {
    return 'Vloženo $value';
  }

  @override
  String inverseResult(String name) {
    return 'Inverzní $name z výsledku';
  }

  @override
  String resultOf(String name) {
    return '$name z výsledku';
  }

  @override
  String get standardDisplaySet => 'Nastaveno standardní zobrazení';

  @override
  String get segment16On => 'Zapnut 16-segmentový displej';

  @override
  String get segment7On => 'Zapnut 7-segmentový displej';

  @override
  String get screenReaderAuto => 'Režim čtečky: automaticky';

  @override
  String get screenReaderOn => 'Režim čtečky obrazovky zapnut';

  @override
  String get screenReaderOff => 'Režim čtečky obrazovky vypnut';

  @override
  String get angleFormatDms => 'Formát nastaven na stupně, minuty a sekundy';

  @override
  String get angleFormatDecimal => 'Formát nastaven na desetinné stupně';

  @override
  String themeSet(String mode) {
    return 'Motiv nastaven na $mode';
  }

  @override
  String get themeSystem => 'systémový';

  @override
  String get themeLight => 'světlý';

  @override
  String get themeDark => 'tmavý';

  @override
  String zoomUpperPct(int percent) {
    return 'Zoom horního řádku $percent procent';
  }

  @override
  String zoomLowerPct(int percent) {
    return 'Zoom dolního řádku $percent procent';
  }

  @override
  String speechRatePct(int percent) {
    return 'Rychlost $percent procent';
  }

  @override
  String volumePct(int percent) {
    return 'Hlasitost $percent procent';
  }

  @override
  String categorySelected(String category) {
    return 'Kategorie $category';
  }

  @override
  String fromUnitSelected(String unit) {
    return 'Z jednotky $unit';
  }

  @override
  String toUnitSelected(String unit) {
    return 'Na jednotku $unit';
  }

  @override
  String get calcNameVoltage => 'napětí';

  @override
  String get calcNameCurrent => 'proud';

  @override
  String get calcNameResistance => 'odpor';

  @override
  String get calcNamePower => 'výkon';

  @override
  String get calcNameReactanceCapacitive => 'kapacitní reaktance';

  @override
  String get calcNameReactanceInductive => 'induktivní reaktance';

  @override
  String get calcInputVoltage => 'proud v ampérech a odpor v ohmech';

  @override
  String get calcInputCurrent => 'napětí ve voltech a odpor v ohmech';

  @override
  String get calcInputResistance => 'napětí ve voltech a proud v ampérech';

  @override
  String get calcInputPowerVoltageCurrent => 'napětí a proud';

  @override
  String get calcInputPowerCurrentResistance => 'proud a odpor';

  @override
  String get calcInputPowerVoltageResistance => 'napětí a odpor';

  @override
  String get calcInputReactanceCapacitive => 'frekvenci v hertzech a kapacitu v mikrofaradech';

  @override
  String get calcInputReactanceInductive => 'frekvenci v hertzech a indukčnost v milihenry';

  @override
  String automaticIntermediateSteps(String status) {
    return 'Automatické mezivýsledky: $status';
  }

  @override
  String get automaticIntermediateStepsTitle => 'Automatické mezivýsledky';

  @override
  String get automaticIntermediateStepsDescription => 'Zobrazovat mezivýsledky automaticky';

  @override
  String calcIntro(String name, String input) {
    return 'Výpočet $name. Zadejte $input oddělené středníkem.';
  }

  @override
  String elecResult(String name, String value, String unit) {
    return '$name je $value $unit';
  }

  @override
  String get elecTwoValuesError => 'Zadejte dvě hodnoty oddělené středníkem.';

  @override
  String get elecFormatError => 'Zadané hodnoty v elektro režimu nemají platný číselný formát.';

  @override
  String get elecInvalidResult => 'Výsledek elektro výpočtu není platné číslo.';

  @override
  String get powerCalculationAnnouncement => 'Výpočet výkonu.';

  @override
  String get powerSelectionTitle => 'Výpočet výkonu';

  @override
  String get powerInstructionVoltageCurrent => 'Napětí a proud. Zadejte napětí ve voltech a proud v ampérech oddělené středníkem.';

  @override
  String get powerInstructionCurrentResistance => 'Proud a odpor. Zadejte proud v ampérech a odpor v ohmech oddělené středníkem.';

  @override
  String get powerInstructionVoltageResistance => 'Napětí a odpor. Zadejte napětí ve voltech a odpor v ohmech oddělené středníkem.';

  @override
  String get powerLabelVoltageCurrent => 'Napětí a proud (U × I)';

  @override
  String get powerLabelCurrentResistance => 'Proud a odpor (I² × R)';

  @override
  String get powerLabelVoltageResistance => 'Napětí a odpor (U² / R)';

  @override
  String get powerFormulaVoltageCurrent => 'P = U × I';

  @override
  String get powerFormulaCurrentResistance => 'P = I² × R';

  @override
  String get powerFormulaVoltageResistance => 'P = U² / R';

  @override
  String get formatDms => 'Formát nastaven na stupně, minuty a sekundy.';

  @override
  String get formatDecimalDegrees => 'Formát nastaven na desetinné stupně.';

  @override
  String get errorSegment => 'CHYBA';

  @override
  String get confirmationTitle => 'Potvrzení';

  @override
  String get yesConfirmHistory => 'Ano, potvrdit smazání celé historie výpočtů';

  @override
  String get noCancelHistory => 'Ne, zrušit smazání a ponechat historii';

  @override
  String get precisionTitle => 'Nastavení přesnosti';

  @override
  String get updateAvailableTitle => 'Dostupná aktualizace';

  @override
  String newVersionSemantics(String version, String current) {
    return 'Je dostupná nová verze $version. Vaše verze je $current.';
  }

  @override
  String newVersionText(String version, String current) {
    return 'Je dostupná nová verze $version.\n\nVaše verze: $current';
  }

  @override
  String get whatIsNew => 'Co je nového:';

  @override
  String get later => 'Později';

  @override
  String get showRelease => 'Zobrazit release';

  @override
  String cannotOpenBrowser(String error) {
    return 'Nelze otevřít prohlížeč: $error';
  }

  @override
  String get checkForUpdates => 'Zkontrolovat aktualizace';

  @override
  String get sectionTrigonometry => 'Goniometrie';

  @override
  String get sectionFunctions => 'Funkce';

  @override
  String get sectionMemory => 'Paměť';

  @override
  String get sectionDisplay => 'Zobrazení';

  @override
  String get collapse => 'Sbalit';

  @override
  String get expand => 'Rozbalit';

  @override
  String get convertButton => 'PŘEVÉST';

  @override
  String get standardDisplayLabel => 'Standardní zobrazení';

  @override
  String get fixedDecimalLabel => 'Zobrazení s pevným počtem desetinných míst';

  @override
  String get scientificNotationLabel => 'Vědecký zápis';

  @override
  String get engineeringNotationLabel => 'Inženýrský zápis';

  @override
  String get categoryLabel => 'Kategorie';

  @override
  String get fromLabel => 'Z';

  @override
  String get toLabel => 'Na';

  @override
  String get segment16Name => '16-segmentový';

  @override
  String get segment7Name => '7-segmentový';

  @override
  String get switchDisplayType => 'Přepnutí typu displeje';

  @override
  String get toggleVoiceOutput => 'Přepnutí hlasového výstupu';

  @override
  String get enabledState => 'Zapnuto';

  @override
  String get disabledState => 'Vypnuto';

  @override
  String get screenReaderSection => 'Režim čtečky obrazovky';

  @override
  String get screenReaderAutoLabel => 'Automaticky podle čtečky';

  @override
  String get ttsEngineSettings => 'Nastavení hlasového engine';

  @override
  String engineLabel(String engine) {
    return 'Engine: $engine';
  }

  @override
  String get defaultEngine => 'Výchozí';

  @override
  String get openTtsSystemSettings => 'Otevřít systémové nastavení TTS';

  @override
  String get ttsSettingsButton => 'Nastavení TTS';

  @override
  String get voiceSettings => 'Nastavení hlasu';

  @override
  String voiceLabel(String voice) {
    return 'Hlas: $voice';
  }

  @override
  String get toggleAngleFormat => 'Přepnutí formátu úhlů';

  @override
  String get themeSectionLabel => 'Výběr motivu aplikace';

  @override
  String get themeTitle => 'Motiv aplikace';

  @override
  String get themeSystemLabel => 'Systémový motiv';

  @override
  String get themeLightLabel => 'Světlý motiv';

  @override
  String get themeDarkLabel => 'Tmavý motiv';

  @override
  String get defaultStartupMode => 'Výchozí režim po spuštění';

  @override
  String get zoomUpperControls => 'Ovládání zoomu horního řádku';

  @override
  String get zoomLowerControls => 'Ovládání zoomu dolního řádku';

  @override
  String get decreaseUpperZoom => 'Zmenšit zoom horního řádku';

  @override
  String get increaseUpperZoom => 'Zvětšit zoom horního řádku';

  @override
  String get decreaseLowerZoom => 'Zmenšit zoom dolního řádku';

  @override
  String get increaseLowerZoom => 'Zvětšit zoom dolního řádku';

  @override
  String zoomValuePct(int value) {
    return 'Hodnota zoomu: $value %';
  }

  @override
  String get speechRateControls => 'Ovládání rychlosti hlasu';

  @override
  String speechRateValue(int value) {
    return 'Aktuální rychlost: $value %';
  }

  @override
  String get volumeControls => 'Ovládání hlasitosti';

  @override
  String volumeValue(int value) {
    return 'Aktuální hlasitost: $value %';
  }

  @override
  String get dataManagementSection => 'Záloha a obnova dat';

  @override
  String get dataManagementTitle => 'Správa dat';

  @override
  String get yesShort => 'ANO';

  @override
  String get noShort => 'NE';

  @override
  String get moreOptions => 'Další možnosti';

  @override
  String get news => 'Novinky';

  @override
  String get currencyFromLabel => 'Z měny';

  @override
  String get currencyToLabel => 'Na měnu';

  @override
  String currencyRateLabel(String code) {
    return 'Kurz (CZK za 1 $code)';
  }

  @override
  String get currencyManageTitle => 'Správa kurzů';

  @override
  String get currencyManageButton => 'SPRÁVA KURZŮ';

  @override
  String get currencyUpdateButton => 'AKTUALIZOVAT KURZY';

  @override
  String get currencyUpdating => 'Aktualizuji kurzy…';

  @override
  String get currencyUpdated => 'Kurzy aktualizovány';

  @override
  String currencyLastUpdate(String date) {
    return 'Poslední aktualizace: $date';
  }

  @override
  String get currencyNoRates => 'Žádné kurzy k zobrazení.';

  @override
  String get currencyOfflineError => 'Nepodařilo se aktualizovat kurzy. Zkontrolujte připojení. Zachovány poslední kurzy.';

  @override
  String get currencyParseError => 'Nepodařilo se zpracovat kurzy ČNB.';

  @override
  String currencyConverted(String value, String from, String to, String result, String toUnit, String rate) {
    return 'Převedeno $value $from na $to. Výsledek je $result $toUnit. Kurz $rate';
  }

  @override
  String get currencyInvalidRate => 'Neplatný kurz';

  @override
  String get currencyCzkLocked => 'Kurz koruny je pevně 1,00';

  @override
  String get currencyAddTitle => 'Přidat měnu';

  @override
  String get currencyCodeLabel => 'Kód měny (např. EUR)';

  @override
  String get currencyAddButton => 'PŘIDAT';

  @override
  String get currencyNameCZK => 'česká koruna';

  @override
  String get currencyNameEUR => 'euro';

  @override
  String get currencyNameUSD => 'americký dolar';

  @override
  String get currencyNameGBP => 'britská libra';

  @override
  String get currencyNamePLN => 'polský zlotý';

  @override
  String get currencyNameHUF => 'maďarský forint';

  @override
  String get currencyNameCHF => 'švýcarský frank';

  @override
  String get currencyNameJPY => 'japonský jen';

  @override
  String get currencyNameAUD => 'australský dolar';

  @override
  String get currencyNameBGN => 'bulharský lev';

  @override
  String get currencyNameBRL => 'brazilský real';

  @override
  String get currencyNameCAD => 'kanadský dolar';

  @override
  String get currencyNameCNY => 'čínský jüan';

  @override
  String get currencyNameDKK => 'dánská koruna';

  @override
  String get currencyNameHKD => 'hongkongský dolar';

  @override
  String get currencyNameIDR => 'indoneská rupie';

  @override
  String get currencyNameILS => 'izraelský šekel';

  @override
  String get currencyNameINR => 'indická rupie';

  @override
  String get currencyNameISK => 'islandská koruna';

  @override
  String get currencyNameKRW => 'jihokorejský won';

  @override
  String get currencyNameMXN => 'mexické peso';

  @override
  String get currencyNameMYR => 'malajsijský ringgit';

  @override
  String get currencyNameNOK => 'norská koruna';

  @override
  String get currencyNameNZD => 'novozélandský dolar';

  @override
  String get currencyNamePHP => 'filipínské peso';

  @override
  String get currencyNameRON => 'rumunský leu';

  @override
  String get currencyNameSEK => 'švédská koruna';

  @override
  String get currencyNameSGD => 'singapurský dolar';

  @override
  String get currencyNameTHB => 'thajský baht';

  @override
  String get currencyNameTRY => 'turecká lira';

  @override
  String get currencyNameXDR => 'zvláštní práva čerpání';

  @override
  String get currencyNameZAR => 'jihoafrický rand';

  @override
  String get timeNow => 'TEĎ';

  @override
  String get timeNowHint => 'Vložit aktuální čas';

  @override
  String get timeDiff => 'ROZDÍL';

  @override
  String get timeDiffHint => 'Rozdíl dvou časů';

  @override
  String get timeToSec => 'NA SEKUNDY';

  @override
  String get timeToHms => 'NA ČAS';

  @override
  String timeCurrentIs(String time) {
    return 'Aktuální čas je $time';
  }

  @override
  String get timeInvalidFormat => 'Neplatný formát času. Použijte HH:MM nebo HH:MM:SS.';

  @override
  String timeResult(String time) {
    return 'Výsledek je $time';
  }

  @override
  String timeDiffResult(String time) {
    return 'Rozdíl je $time';
  }

  @override
  String timeToSecResult(String value, String unit, String sec, String secUnit) {
    return '$value $unit je $sec $secUnit';
  }

  @override
  String timeToHmsResult(String value, String unit, String hms) {
    return '$value $unit je $hms';
  }

  @override
  String get timeHelp => 'Zadejte čas ve formátu HH:MM nebo HH:MM:SS. Použijte + nebo - mezi časy. Tlačítko ROZDÍL spočítá absolutní rozdíl. TEĎ vloží aktuální čas.';

  @override
  String expressionResultIs(String expression, String result) {
    return 'Příklad $expression, $result';
  }

  @override
  String announceExpressionState(String state) {
    return 'Oznamování příkladu: $state';
  }

  @override
  String autoReadStatsSummaryState(String state) {
    return 'Automaticky číst souhrn: $state';
  }

  @override
  String get autoReadStatsSummaryHint => 'Když je zapnuto, po otevření STATS se rovnou přečte celý souhrn v nastaveném pořadí plus nápověda pro Tab';

  @override
  String statsNavigationHintState(String state) {
    return 'Nápověda pro pohyb ve statistickém souhrnu: $state';
  }

  @override
  String get statsNavigationHintHint => 'Když je zapnuto, při otevření statistického souhrnu se ohlásí i nápověda pro pohyb klávesou Tab';

  @override
  String get welcome => 'Vítejte';

  @override
  String get accessibilityProfile => 'Režim přístupnosti';

  @override
  String get profileBlind => 'Nevidomý';

  @override
  String get profileLowVision => 'Slabozraký';

  @override
  String get selectAccessibilityLevel => 'Vyberte požadovanou úroveň usnadnění. Toto nastavení můžete kdykoliv změnit v nastavení.';

  @override
  String profileSetAndSaved(String profile) {
    return 'Režim přístupnosti $profile byl nastaven a uložen.';
  }

  @override
  String get profileStandard => 'Standardní';

  @override
  String get accessibilityProfileSection => 'Profil přístupnosti';

  @override
  String get previewSettings => 'Náhled nastavení';

  @override
  String get saveSettingsToProfile => 'Uložit aktuální nastavení do profilu';

  @override
  String activeProfile(String name) {
    return 'Aktivní profil: $name';
  }

  @override
  String activeProfileModified(String name) {
    return 'Aktivní profil: $name – upraveno';
  }

  @override
  String get applyProfile => 'Použít profil';

  @override
  String settingName(String name, String old, String newValue) {
    return '$name: nyní $old, nově $newValue';
  }

  @override
  String get noChanges => 'Žádná nastavení k aplikování.';

  @override
  String profileChangedTo(Object profile) {
    return 'Režim přístupnosti byl změněn na $profile a nastavení bylo uloženo.';
  }

  @override
  String get thousandGroupGapSection => 'Mezera mezi skupinami číslic';

  @override
  String get thousandGapSmall => 'Malá';

  @override
  String get thousandGapMedium => 'Střední';

  @override
  String get thousandGapLarge => 'Velká';

  @override
  String get thousandGapSmallLabel => 'Malá mezera mezi skupinami číslic';

  @override
  String get thousandGapMediumLabel => 'Střední mezera mezi skupinami číslic';

  @override
  String get thousandGapLargeLabel => 'Velká mezera mezi skupinami číslic';

  @override
  String thousandGapSet(Object label) {
    return 'Mezera mezi skupinami číslic: $label';
  }

  @override
  String get fractionSwitchToFraction => 'Přepnout na zlomek';

  @override
  String fractionAnnounced(Object numerator, Object denominator) {
    return 'Zlomek $numerator lomeno $denominator.';
  }

  @override
  String decimalResultAnnounced(String value) {
    return 'Desetinný výsledek $value.';
  }

  @override
  String get fractionUnavailable => 'Zlomek není pro tento výsledek dostupný';

  @override
  String get fractionViewStateOn => 'Zobrazení výsledku: zlomek. Zapnuto';

  @override
  String fractionVisualOff(String fraction) {
    return 'Zlomek: $fraction · vypnuto';
  }

  @override
  String fractionVisualOn(String fraction) {
    return 'Zlomek: $fraction · zapnuto';
  }

  @override
  String get fractionVisualUnavailable => 'Zlomek: nedostupné';

  @override
  String get fractionBaseNumeric => 'Výsledek se zobrazuje číselně';

  @override
  String get fractionBaseExact => 'Výsledek se zobrazuje exaktně';

  @override
  String get fractionSwitchToBaseNumeric => 'Přepnout na číselné zobrazení';

  @override
  String get fractionSwitchToBaseExact => 'Přepnout na exaktní zobrazení';

  @override
  String get fractionViewStateOffNumeric => 'Zlomek: vypnuto. Výsledek se zobrazuje číselně';

  @override
  String get fractionViewStateOffExact => 'Zlomek: vypnuto. Výsledek se zobrazuje exaktně';

  @override
  String fractionAvailableAnnouncement(String fraction) {
    return 'Pro tento výsledek je dostupný zlomek $fraction.';
  }

  @override
  String approximateFractionAnnounced(Object numerator, Object denominator) {
    return 'Přibližný zlomek $numerator lomeno $denominator.';
  }

  @override
  String fractionVisualOnApprox(String fraction) {
    return 'Zlomek: ≈ $fraction · zapnuto';
  }

  @override
  String get resultNotationPreferenceTitle => 'Výchozí tvar výsledku';

  @override
  String get resultNotationDecimal => 'Desetinně';

  @override
  String get resultNotationFraction => 'Zlomkem';

  @override
  String resultNotationAnnouncement(String notation) {
    return 'Výchozí tvar výsledku: $notation';
  }

  @override
  String announceFractionAvailabilityState(String state) {
    return 'Upozorňování na zlomek: $state';
  }

  @override
  String get announceFractionAvailabilityLabel => 'Upozorňovat na dostupný zlomek';

  @override
  String get announceFractionAvailabilityDesc => 'Určuje, zda hlasové oznámení výsledku obsahuje také informaci o dostupném zlomku.';

  @override
  String get toggleAnnounceFractionAvailability => 'Přepnutí upozorňování na dostupný zlomek';

  @override
  String get timeDecimalMinutes => 'Desetinné minuty';

  @override
  String get timeDecimalMinutesOn => 'Desetinné minuty zapnuty';

  @override
  String get timeDecimalMinutesOff => 'Desetinné minuty vypnuty';

  @override
  String get decimalComma => 'Desetinná čárka';

  @override
  String get acPowerSelectionTitle => 'Vyberte druh střídavého výkonu';

  @override
  String get acPowerLabelActive => 'Činný výkon P';

  @override
  String get acPowerLabelApparent => 'Zdánlivý výkon S';

  @override
  String get acPowerLabelReactive => 'Jalový výkon Q';

  @override
  String get acPowerFormulaActive => 'P = U × I × cos φ [W]';

  @override
  String get acPowerFormulaApparent => 'S = U × I [VA]';

  @override
  String get acPowerFormulaReactive => 'Q = U × I × sin φ [var]';

  @override
  String get acPowerInstructionActive => 'Činný výkon P. Zadejte efektivní napětí ve voltech, proud v ampérech a úhel fí ve stupních, oddělené středníkem.';

  @override
  String get acPowerInstructionApparent => 'Zdánlivý výkon S. Zadejte efektivní napětí ve voltech a proud v ampérech, oddělené středníkem.';

  @override
  String get acPowerInstructionReactive => 'Jalový výkon Q. Zadejte efektivní napětí ve voltech, proud v ampérech a úhel fí ve stupních, oddělené středníkem.';

  @override
  String get calcNameAcActivePower => 'Činný výkon';

  @override
  String get calcNameAcApparentPower => 'Zdánlivý výkon';

  @override
  String get calcNameAcReactivePower => 'Jalový výkon';

  @override
  String get calcInputAcActivePower => 'napětí ve voltech, proud v ampérech a úhel fí ve stupních';

  @override
  String get calcInputAcApparentPower => 'napětí ve voltech a proud v ampérech';

  @override
  String get calcInputAcReactivePower => 'napětí ve voltech, proud v ampérech a úhel fí ve stupních';

  @override
  String get elecThreeValuesError => 'Zadejte prosím přesně tři hodnoty oddělené středníkem (;).';

  @override
  String get resistanceSelectionTitle => 'Výpočet odporu';

  @override
  String get resistanceLabelOhmLaw => 'Odpor z napětí a proudu (R = U/I)';

  @override
  String get resistanceLabelWire => 'Odpor vodiče (R = ρ·l/S)';

  @override
  String get resistanceFormulaOhmLaw => 'R = U / I [Ω]';

  @override
  String get resistanceFormulaWire => 'R = ρ × l / S [Ω]';

  @override
  String get resistanceInstructionOhmLaw => 'Odpor z Ohmova zákona. Zadejte napětí ve voltech a proud v ampérech oddělené středníkem.';

  @override
  String get resistanceInstructionWire => 'Odpor vodiče. Zadejte měrný elektrický odpor ρ v Ω·mm²/m, délku vodiče l v metrech a průřez vodiče S v mm², oddělené středníkem, v pořadí ρ;l;S.';

  @override
  String get resistanceInstructionWireNatural => 'Odpor vodiče. Zadejte měrný elektrický odpor ró v jednotce ohm krát milimetr čtvereční na metr, délka vodiče el v metrech a průřez vodiče es v milimetrech čtverečních. Jednotlivé hodnoty oddělujte středníkem v pořadí měrný odpor, délka a průřez.';

  @override
  String get calcNameWireResistance => 'odpor vodiče';

  @override
  String get calcInputWireResistance => 'měrný odpor ρ v Ω·mm²/m, délku l v metrech a průřez S v mm²';

  @override
  String get elecSectionZeroError => 'Průřez S nesmí být nula.';

  @override
  String get elecWireNegativeError => 'Měrný odpor, délka ani průřez nesmějí být záporné.';

  @override
  String electricianCurrentlySelected(String selection) {
    return 'Aktuálně vybráno: $selection';
  }

  @override
  String get electricianNothingSelectedYet => 'Zatím není vybrán žádný způsob výpočtu.';

  @override
  String get electricianUseSelectedCalculation => 'Použít vybraný výpočet';

  @override
  String get downloadAndInstall => 'Stáhnout a nainstalovat';

  @override
  String get downloadingUpdate => 'Stahuji aktualizaci…';

  @override
  String downloadProgressPercent(int percent) {
    return 'Staženo $percent %';
  }

  @override
  String get verifyingUpdate => 'Ověřuji integritu instalačního balíčku…';

  @override
  String get startingInstaller => 'Spouštím systémový instalátor…';

  @override
  String get cancelDownload => 'Zrušit stahování';

  @override
  String get updateDownloadCancelled => 'Stahování aktualizace bylo zrušeno.';

  @override
  String get updateChecksumFailed => 'Kontrolní součet instalačního balíčku nesouhlasí. Aktualizace byla z bezpečnostních důvodů zrušena.';

  @override
  String get updateInsufficientStorage => 'V zařízení není dostatek volného místa pro stažení aktualizace.';

  @override
  String get updateNetworkError => 'Aktualizaci se nepodařilo stáhnout. Zkontrolujte připojení k internetu.';

  @override
  String get updateInstallPermissionTitle => 'Povolte instalaci aplikací';

  @override
  String get updateInstallPermissionBody => 'Pro instalaci aktualizace je nutné v nastavení systému Android povolit instalaci aplikací z tohoto zdroje. Po klepnutí na Otevřít nastavení přepněte přepínač Povolit z tohoto zdroje a vraťte se zpět.';

  @override
  String get openSettings => 'Otevřít nastavení';

  @override
  String get updateInstallCancelled => 'Instalace aktualizace byla zrušena.';

  @override
  String get updateSignatureError => 'Nová verze má odlišný digitální podpis a nelze ji nainstalovat přes stávající verzi.';

  @override
  String get updateInvalidVersionError => 'Stažený balíček nemá platnou novější verzi.';

  @override
  String get updateInstallFailed => 'Instalace aktualizace se nezdařila.';

  @override
  String get updateDownloadTimeout => 'Stahování aktualizace vypršelo. Zkontrolujte připojení k internetu.';

  @override
  String get updateConnectionLost => 'Při stahování aktualizace bylo spojení ztraceno.';

  @override
  String get updateHttpError => 'Server vrátil chybu při stahování aktualizace.';

  @override
  String get updateWriteError => 'Nepodařilo se zapsat soubor aktualizace do úložiště.';

  @override
  String get updateInvalidSize => 'Stažený soubor aktualizace má neplatnou velikost.';

  @override
  String get financialSimpleLabel => 'Jednoduché úročení';

  @override
  String get financialCompoundLabel => 'Složené úročení';

  @override
  String get financialSimpleSelected => 'Vybráno jednoduché úročení.';

  @override
  String get financialCompoundSelected => 'Vybráno složené úročení.';

  @override
  String get financialInputHint => 'Pořadí: vklad;daň(%);úrok(%);roky — např. 10000;15;5;3';

  @override
  String financialResultSimple(String amount) {
    return 'Jednoduché úročení. Konečná částka je $amount.';
  }

  @override
  String financialResultCompound(String amount) {
    return 'Složené úročení. Konečná částka je $amount.';
  }

  @override
  String get financialErrorInvalidFormat => 'Zadejte 4 hodnoty oddělené středníkem: vklad;daň(%);úrok(%);roky.';

  @override
  String get financialErrorInvalidNumber => 'Všechny zadané hodnoty musí být platná čísla.';

  @override
  String get financialErrorNonFinite => 'Hodnoty musí být konečná čísla.';

  @override
  String get financialErrorNegativePrincipal => 'Počáteční vklad nesmí být záporný.';

  @override
  String get financialErrorTaxOutOfRange => 'Daň z úroku musí být v rozsahu 0 až 100 procent.';

  @override
  String get financialErrorNegativeInterest => 'Roční úroková sazba nesmí být záporná.';

  @override
  String get financialErrorYearsNotInteger => 'Počet let musí být celé číslo.';

  @override
  String get financialErrorNegativeYears => 'Počet let nesmí být záporný.';

  @override
  String get financialErrorOverflow => 'Výsledek přesahuje povolený číselný rozsah.';

  @override
  String get financialHelpTitle => 'Nápověda k finančnímu režimu';

  @override
  String get financialHelpTooltip => 'Nápověda k finančnímu režimu';

  @override
  String get financialWizardTooltip => 'Průvodce finančním výpočtem';

  @override
  String get financialWizardTitle => 'Průvodce finančním výpočtem';

  @override
  String financialWizardStepHeader(int step) {
    return 'Krok $step z 5';
  }

  @override
  String financialWizardStepAnnouncement(int step, String title) {
    return 'Krok $step z 5. $title';
  }

  @override
  String get financialWizardStep1Title => 'Metoda úročení';

  @override
  String get financialWizardStep1Help => 'Vyberte, zda počítat jednoduché nebo složené úročení.';

  @override
  String get financialWizardStep2Title => 'Počáteční vklad';

  @override
  String get financialWizardStep2Help => 'Zadejte nezáporný počáteční vklad.';

  @override
  String get financialWizardStep2Label => 'Počáteční vklad (K0)';

  @override
  String get financialWizardStep2Hint => 'Např. 10000';

  @override
  String get financialWizardStep2Helper => 'Formát: K0;d;u;n';

  @override
  String get financialWizardStep3Title => 'Daň z úroku';

  @override
  String get financialWizardStep3Help => 'Zadejte daň z úroku v procentech.';

  @override
  String get financialWizardStep3Label => 'Daň z úroku (d, %)';

  @override
  String get financialWizardStep3Hint => '0 až 100';

  @override
  String get financialWizardStep3Helper => 'Povolený rozsah: 0–100 %';

  @override
  String get financialWizardStep4Title => 'Roční úrok';

  @override
  String get financialWizardStep4Help => 'Zadejte roční úrokovou sazbu v procentech.';

  @override
  String get financialWizardStep4Label => 'Roční úrok (u, %)';

  @override
  String get financialWizardStep4Hint => 'Např. 5';

  @override
  String get financialWizardStep4Helper => 'Vzorec: r = (u / 100) × (1 - d / 100)';

  @override
  String get financialWizardStep5Title => 'Počet let';

  @override
  String get financialWizardStep5Help => 'Zadejte počet celých let.';

  @override
  String get financialWizardStep5Label => 'Počet let (n)';

  @override
  String get financialWizardStep5Hint => 'Např. 3';

  @override
  String get financialWizardStep5Helper => 'Nezáporné celé číslo';

  @override
  String get financialWizardNext => 'Další';

  @override
  String get financialWizardBack => 'Zpět';

  @override
  String get financialWizardCalculate => 'Spočítat';

  @override
  String get financialWizardCancel => 'Zrušit';

  @override
  String get financialWizardPrefilledCurrent => 'Předvyplněno z aktuálního výpočtu.';

  @override
  String get financialWizardPrefilledHistory => 'Používám hodnoty z posledního úspěšného finančního výpočtu v historii. Můžete je upravit.';

  @override
  String get financialWizardEmpty => 'Nejsou k dispozici žádné předvyplněné hodnoty. Údaje zadáte postupně v následujících krocích.';

  @override
  String get financialWizardCancelled => 'Průvodce zrušen; výpočet zůstal beze změny.';

  @override
  String get financialWizardSubmitError => 'Výpočet se nepodařilo provést. Zkontrolujte zadané hodnoty.';
}
