// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Talking Calculator';

  @override
  String get history => 'History';

  @override
  String get advancedFunctions => 'Advanced Functions';

  @override
  String get help => 'Help';

  @override
  String get accessibility => 'Accessibility';

  @override
  String get historyTitle => 'Calculation History';

  @override
  String get emptyHistory => 'History is empty.';

  @override
  String get clearHistory => 'CLEAR HISTORY';

  @override
  String get close => 'CLOSE';

  @override
  String get confirm => 'Confirm';

  @override
  String get deleteConfirmation => 'Are you sure you want to clear the entire history?';

  @override
  String get yesDelete => 'YES, CLEAR';

  @override
  String get noStay => 'NO, KEEP';

  @override
  String get helpTitle => 'Help';

  @override
  String get understand => 'UNDERSTAND';

  @override
  String get tutorialText => 'This calculator supports scientific calculations, statistics, electrical formulas, and unit conversions. \n\nKeyboard shortcuts:\nS - Sine (Shift+S for Arcsine)\nC - Cosine (Shift+C for Arccosine)\nT - Tangent (Shift+T for Arctangent)\nP - Pi\nQ - Square root\nEnter - Result\nCtrl+PageDown/PageUp - Switch between functions and numbers page in scientific mode';

  @override
  String get tutorialTabIntro => 'Intro';

  @override
  String get tutorialTabScreenReader => 'Screen reader';

  @override
  String get tutorialTabAccessibilityProfiles => 'Accessibility profiles';

  @override
  String get tutorialTabBasic => 'Basic';

  @override
  String get tutorialTabScientific => 'Scientific';

  @override
  String get tutorialTabStatistics => 'Statistics';

  @override
  String get tutorialTabElectrician => 'Electrical';

  @override
  String get tutorialTabUnit => 'Units';

  @override
  String get tutorialTabTime => 'Time';

  @override
  String get tutorialTabCurrency => 'Currency';

  @override
  String get tutorialTabFinancial => 'Financial';

  @override
  String get tutorialTabStatsManagement => 'Sets & Reading';

  @override
  String get tutorialIntro => 'Welcome to Talking Calculator.\n\nBasic controls:\n- On-screen buttons or keyboard.\n- With TalkBack/NVDA use gestures or Tab.\n- Each button announces its function.\n- Result after \'=\' / Enter is announced automatically.\n- History, Advanced functions and Accessibility in the top bar.\n\nGlobal shortcuts:\n- Enter: =  • Backspace: DEL  • Esc/Delete: C  • Ctrl+1 to Ctrl+8: switch mode  • Ctrl+, : accessibility  • Ctrl+Tab / Shift+Ctrl+Tab: next/previous mode\n\nStatistics help: See tabs Statistics and Sets & Reading for details. Quick help is also in Advanced functions via Statistics Help. Reading order of the summary is set directly in the STATS dialog with the Reading order button.';

  @override
  String get tutorialScreenReader => 'Screen reader mode\n\nFind it in Accessibility settings. This setting controls where the app sends its spoken announcements; it does not turn the system screen reader on or off.\n\nOptions:\n- Automatic (default): follows the detected system screen-reader state. When a screen reader is active, announcements go to it; otherwise the calculator voice is used if enabled.\n- On: sends calculator announcements to the screen reader instead of using the calculator\'s own voice for those announcements.\n- Off: speaks calculator announcements with its own voice, if enabled. The system screen reader may still read controls independently.\n\nWhat works: button names and functions can be browsed with a screen reader; the app announces entered values, results, and important changes or errors. A physical keyboard and Tab can also be used on computers.\n\nLimitations and tips: Automatic detection can vary by operating system and device. If announcements are silent or use the wrong output, select On or Off manually and check that the system screen reader or calculator voice is enabled. Gestures, speech rate, and reading detail are controlled by the screen reader itself. Moving the cursor within an expression may vary by screen reader and device.';

  @override
  String get tutorialBasic => 'Basic mode – everyday calculations.\n\nButtons: C (clear), ( ) parentheses, / * - + operators, 0-9 . decimal point, … repeating decimal (tap toggles period, long press opens editor), % percent, DEL, =.\n\nTip: Enter repeating decimals as e.g. 0.1(6) and continue. Short press … moves period left, long press opens manual editor.';

  @override
  String get tutorialScientific => 'Scientific mode – two pages.\n\nNumbers page: C ( ) / 7 8 9 * 4 5 6 - 1 2 3 + 0 . … EXP % DEL = DMS ;. DMS is also available here to enter degrees, minutes and seconds in sequence. Semicolon (;) serves as an argument separator, e.g. for logarithm with custom base LOG(argument;base), such as LOG(8;2) = 3. Standard LOG(x) computes base-10 logarithm.\nFunctions page (FUNCTIONS): SIN COS TAN ASIN ACOS ATAN √ ∛ ⁿ√ ! LOG LN x² x³ ^ π DMS °→\' \'→° ABS ANS C DEL =.\nToggle NUMBERS/FUNCTIONS at bottom, Ctrl+PageUp/PageDown. DEG/RAD switches degrees/radians. Memory STO/RCL/CLR + variables A-F,X,Y,M and Advanced functions (Trigonometry, Functions, Memory, Repeating, Display NORM/FIX/SCI/ENG).';

  @override
  String get tutorialStatistics => 'Statistics mode – data sets.\n\nButtons: SETS MC MR M+ STATS C DEL / 7 8 9 * 4 5 6 - 1 2 3 + 0 . ; =.\nSETS: manage sets and folders – see Sets & Reading tab.\nM+ short: stores display numbers (separator ;) to the active set. A Review before saving dialog always appears, letting you check, edit and save the values with the Save button. M+ long / Ctrl+M: enter a repeat count for bulk insertion.\nMC: clear set. MR: view/edit data (grouped values with occurrence counts, edit values and occurrence counts, delete records).\nSTATS: summary for selected field – field switcher at top (if multiple fields), checkbox Read values in memory (hides/shows All values section and affects speech), table of computed statistics (N, MIN, MAX, SUM, MEAN, VAR, SD, MED, MODE, CV, WMEAN, WVAR, WSD, WCV) and Reading order button for customization.\nAdvanced: MEAN/SD/VAR/SUM/MED/MODE/CV/WMEAN/WVAR/WSD/WCV/MIN/MAX + read last batch. Multiple fields: enter as e.g. 80;2 for WMEAN (value;weight). Field units can be set when creating/editing a set and appear in the summary.';

  @override
  String get tutorialElectrician => 'Electrical mode – Ohm\'s law, DC and AC power, reactance, and wire resistance.\n\nButtons: OHM_V (U) OHM_I (I) OHM_R (resistance – choose the calculation method after pressing) PWR_P (DC power) AC_PWR (AC power) REACT_XC (capacitive reactance) REACT_XL (inductive reactance) C ; 7 8 9 / 4 5 6 * 1 2 3 - 0 . DEL + ANS =.\nFirst choose what to calculate, then enter values separated by ; and press =.\nU = I×R, I = U/R, R = U/I. Result is announced with unit and prefix (milli/kilo/mega). Division by zero is announced.\nOHM_R – wire resistance R = ρ × l / S: after pressing OHM_R, first choose “Wire resistance”, then enter resistivity ρ in Ω·mm²/m, conductor length l in metres, and conductor cross-section S in mm², separated by semicolons in the order ρ;l;S, e.g. 0.0175;100;2.5 → 0.7 Ω. Cross-section S must be greater than zero; resistivity and length must not be negative. The user enters resistivity; the app does not list material tables (copper, aluminium).\nPWR_P – DC power: first choose the known quantities (voltage & current P = U×I, current & resistance P = I²×R, voltage & resistance P = U²/R), then enter two values separated by ; e.g. 12;4 → 48 W.\nAC_PWR – single-phase AC power (U and I are RMS values, angle φ in degrees):\n- Active power P = U × I × cos φ [W]: enter U;I;φ, e.g. 230;2;30 → 398.37 W.\n- Apparent power S = U × I [VA]: enter U;I, e.g. 230;2 → 460 VA.\n- Reactive power Q = U × I × sin φ [var]: enter U;I;φ, e.g. 230;2;30 → 230 var. Positive φ means inductive (+Q), negative φ means capacitive (−Q).\nREACT_XC – capacitive reactance Xc = 1/(2πfC): enter frequency in hertz and capacitance in microfarads, e.g. 50;100 → 31.83 Ω.\nREACT_XL – inductive reactance XL = 2πfL: enter frequency in hertz and inductance in millihenries, e.g. 50;100 → 31.42 Ω.';

  @override
  String get tutorialUnit => 'Unit conversion mode.\n\nCategories: Length, Mass, Area, Volume, Pressure, Time, Voltage, Current, Resistance, Power, Temperature, Speed.\nOn the main screen pick category, From and To units (e.g. m → km), enter a number and press CONVERT or =. Result is announced and added to history (\"Converted from … to …\").\nKeyboard is numeric only (C 0-9 . DEL =).';

  @override
  String get tutorialTime => 'Time mode – HH:MM[:SS].\n\nButtons: C : DEL / 7 8 9 * 4 5 6 - 1 2 3 + 0 ; NOW =.\nFormat: 12:34 or 12:34:56. Operators + - add/subtract, ; = DIFF (absolute difference). NOW inserts current time. Advanced: TO_SEC (time→seconds), TO_HMS (seconds→time), DIFF. Example: 02:30 + 01:45 = 04:15:00.';

  @override
  String get tutorialCurrency => 'Currency mode – rates relative to CZK.\n\nNumeric keyboard, pick From / To currency with full names right on the main screen, CONVERT or =. Buttons MANAGE RATES (edit/add/delete, CZK=1 fixed) and UPDATE RATES (online CNB, announces \"Updating…\" / \"Rates updated\" / offline error). Last update is shown. Result: \"Converted X EUR to Y USD. Result …\". Rates are persisted.';

  @override
  String get tutorialFinancial => 'Financial mode – simple and compound interest.\n\nInput order on the display (separated by semicolons ;):\nK0;d;u;n\n- K0 = initial principal (non-negative)\n- d = interest tax in percent (0 to 100%)\n- u = annual interest rate in percent (non-negative)\n- n = number of whole years (non-negative integer)\n\nExample: 10000;15;5;3 (principal 10,000, tax 15%, annual interest 5%, 3 years).\n\nCalculation methods:\n- Net annual rate: r = (u / 100) × (1 - d / 100). Tax is deducted from interest each year before compounding.\n- Simple interest: Kn = K0 × (1 + n × r) → 11,275 for the example.\n- Compound interest (default): Kn = K0 × (1 + r)^n → approx. 11,329.96 for the example.\n\nKeyboard shortcuts: Ctrl+8 switches to financial mode, Ctrl+; inserts a semicolon.';

  @override
  String get tutorialStatsManagement => 'Managing statistics sets and reading order.\n\nSETS dialog:\n- Search by name, sort by Last used / Name / Count, filter All / No folder / specific folder, toggle Show archived.\n- Each set card has color (8) and icon (8), pinned/archived badge, value count and folder name.\n- ⋮ menu: Select, Rename, Edit fields (+units), Color & icon, Move to folder, Copy to folder, Duplicate, Pin/Unpin (pinned stay on top), Archive/Restore, Delete (with confirmation).\n- Buttons: Create new set and More (Quick create, Guided wizard, Voice creation) and Folders (New folder / Manage folders – rename/delete, folder color+icon; sets stay in No folder after deletion).\n- Creating a set: name, field count, field names and optional units (categories Length…Power). Units appear in the summary and are spoken.\n\nSTATS – Statistics summary:\n- Header with active set name and field switcher (tap cycles, announced via voice and screen reader).\n- Checkbox Read values in memory – off hides the All values in memory section and skips it in speech.\n- Sections All values in memory (sorted, with unit) and Computed statistics (table N + items in custom order).\n- Reading order button (reorder icon) opens the dedicated dialog. Previously in Accessibility settings, now directly in the summary.\n\nReading order dialog:\n- Top: Quick presets (Default / Values first / Stats first) – 1 Tab for whole group, arrows and Enter select preset and set all without arrows.\n- Middle: Reading order list – 3 items (Header / Values / Computed), 1 Tab for whole list, arrows change selection, Alt+Arrow Up/Down moves, Home/End to edges, Up/Down buttons work with mouse and as screen reader actions (Move up/down). Buttons Restore default and Play preview.\n- Bottom: List inside Computed statistics – 13 items MEAN, SUM, VAR, SD, MED, MIN, MAX, MODE, CV, WMEAN, WVAR, WSD, WCV, same 1 Tab + arrows + Alt+Arrow, synced with table.\n- Changes are saved automatically and announced via voice and screen reader (including position X of Y).\n\nAccessibility: All important announcements (save, delete, order change) go via calculator voice and screen reader (liveRegion/announce) according to Screen reader mode.';

  @override
  String get tutorialAccessibilityProfiles => 'What is an accessibility profile?\n\nA profile is a saved set of calculator appearance and behavior adjustments. For example, you could use one profile for larger text and easier-to-read results, and another for spoken announcements of expressions. Profiles belong to the app: they do not change your device settings or turn on its screen reader.\n\nBuilt-in profiles:\n- Standard: the usual default settings.\n- Blind: enables spoken announcements of the entered expression.\n- Low vision: enlarges text, results, and display elements, and uses wider dialogs.\n\nTo use a profile:\n1. Open Accessibility Settings from the top bar.\n2. Under Accessibility profile, choose one from the list.\n3. Press Activate to use it. The active profile is marked separately.\n\nSelecting a profile in the list is for managing it; it does not switch profiles by itself. Press Edit to change its settings and save your changes. When editing the active profile, changes appear as a live preview; Cancel restores the previous settings.\n\nCreate a profile with New profile: enter a name and choose which profile to copy settings from. The new profile becomes active when created. Custom profiles can be renamed and deleted; built-in profiles cannot. Restore default returns the selected profile to its original settings.\n\nEach profile remembers its own accessibility settings. Global settings, such as calculator voice, screen reader mode, and app theme, are shared and are not changed when you switch profiles.';

  @override
  String get accessibilitySettings => 'Accessibility Settings';

  @override
  String get globalSettingsSection => 'Global settings';

  @override
  String get voiceOutputTitle => 'Voice output';

  @override
  String get screenReaderOnLabel => 'On';

  @override
  String get screenReaderOffLabel => 'Off';

  @override
  String get selectTtsEngine => 'Select TTS engine';

  @override
  String get selectTtsVoice => 'Select voice';

  @override
  String get openSystemTtsSettings => 'Open system TTS settings';

  @override
  String get systemTtsSettingsButton => 'System TTS settings';

  @override
  String get decreaseSpeechRate => 'Decrease speech rate';

  @override
  String get increaseSpeechRate => 'Increase speech rate';

  @override
  String get decreaseVolume => 'Decrease volume';

  @override
  String get increaseVolume => 'Increase volume';

  @override
  String get globalSettingsRestoring => 'Global settings are being safely restored.';

  @override
  String get resultDisplayTitle => 'Result display';

  @override
  String get historyExactResultFormat => 'History exact result format';

  @override
  String get historyExactResultFormatGlobal => 'History exact result format, global setting';

  @override
  String get fractionVoiceAnnouncement => 'Fraction voice announcement';

  @override
  String get announceAvailableFraction => 'Announce available fraction';

  @override
  String get fractionAnnouncementDescription => 'Global setting for the additional fraction sentence in results.';

  @override
  String displayType(Object type) {
    return 'Display: $type';
  }

  @override
  String voiceOutput(Object state) {
    return 'Voice output: $state';
  }

  @override
  String angles(Object type) {
    return 'Angles: $type';
  }

  @override
  String get zoomUpper => 'Upper line zoom';

  @override
  String get zoomLower => 'Lower line zoom';

  @override
  String get speechRate => 'Speech rate';

  @override
  String get volume => 'Volume';

  @override
  String get done => 'DONE';

  @override
  String get display => 'Display';

  @override
  String get dms => 'DMS';

  @override
  String get decimal => 'Decimal';

  @override
  String get helpTooltip => 'Usage help';

  @override
  String get muteVoice => 'Mute voice';

  @override
  String get unmuteVoice => 'Enable voice';

  @override
  String get modeBasic => 'Basic';

  @override
  String get modeScientific => 'Scientific';

  @override
  String get modeStatistics => 'Statistics';

  @override
  String get modeElectrician => 'Electrical';

  @override
  String get modeUnitConversion => 'Unit conversion';

  @override
  String get modeTime => 'Time';

  @override
  String get modeCurrency => 'Currency';

  @override
  String get modeFinancial => 'Financial';

  @override
  String get modeSpeechBasic => 'basic mode';

  @override
  String get modeSpeechScientific => 'scientific mode';

  @override
  String get modeSpeechStatistics => 'statistics mode';

  @override
  String get modeSpeechElectrician => 'electrical mode';

  @override
  String get modeSpeechUnitConversion => 'unit conversion mode';

  @override
  String get modeSpeechTime => 'time mode';

  @override
  String get modeSpeechCurrency => 'currency mode';

  @override
  String get modeSpeechFinancial => 'financial mode';

  @override
  String switchedToMode(Object mode) {
    return 'Switched to $mode';
  }

  @override
  String welcomeMessage(Object mode) {
    return 'Welcome to the talking calculator, active mode is $mode';
  }

  @override
  String get displayEmpty => 'Empty';

  @override
  String get displayLabel => 'Display';

  @override
  String get resultLabel => 'Result';

  @override
  String get displayHint => 'Pinch to zoom, drag to scroll';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirmAction => 'Confirm';

  @override
  String get statsSaveAction => 'Save';

  @override
  String get statsMemoryTitle => 'Statistics memory';

  @override
  String get statsSummaryTitle => 'Statistics summary';

  @override
  String get statsValue => 'Value';

  @override
  String get statsOccurrenceCount => 'Occurrences';

  @override
  String statsTotalValues(Object count) {
    return 'Total values: $count';
  }

  @override
  String statsDistinctValues(Object count) {
    return 'Distinct values: $count';
  }

  @override
  String get statsColumnsLabel => 'Columns: value and occurrence count';

  @override
  String get statsRepeatTitle => 'Repeat count';

  @override
  String get statsRepeatHint => 'Enter how many times the values should be added to statistics memory';

  @override
  String get statsRepeatLabel => 'Insert count';

  @override
  String statsRepeatInvalidRange(int max) {
    return 'Repeat count must be a whole number from 1 to $max.';
  }

  @override
  String statsEditCountInvalidRange(int max) {
    return 'Occurrence count must be a whole number from 1 to $max.';
  }

  @override
  String get statsReviewTitle => 'Review data before saving';

  @override
  String statsReviewSummary(Object count, Object name) {
    return 'Ready to save $count records to set $name.';
  }

  @override
  String get statsAllValuesSection => 'All values in memory';

  @override
  String get statsComputedSection => 'Computed statistics';

  @override
  String get statsN => 'N';

  @override
  String get statsMin => 'Minimum';

  @override
  String get statsMax => 'Maximum';

  @override
  String get statsMean => 'Mean';

  @override
  String get statsSum => 'Sum';

  @override
  String get statsVariance => 'Variance';

  @override
  String get statsStdDev => 'Standard deviation';

  @override
  String get statsMedian => 'Median';

  @override
  String get statsMode => 'Mode';

  @override
  String get statsCv => 'Coefficient of variation';

  @override
  String get statsModeNone => 'No mode';

  @override
  String get statsMemoryEmpty => 'Statistics memory is empty.';

  @override
  String get statsMemoryEmptyHint => 'Statistics memory is empty. Add data first using the M+ button.';

  @override
  String get statsMemoryCleared => 'Statistics memory was cleared.';

  @override
  String statsRowSemantics(Object count, Object value) {
    return 'Value $value, occurrences: $count.';
  }

  @override
  String statsTotalSemantics(Object count, Object countLabel, Object distinct) {
    return 'Total $count $countLabel. Distinct values: $distinct.';
  }

  @override
  String get statsSetsTitle => 'Statistics Sets';

  @override
  String get statsSetsManage => 'Manage Sets';

  @override
  String get statsSetsCreate => 'Create new set';

  @override
  String get statsSetsRename => 'Rename set';

  @override
  String get statsSetsDelete => 'Delete set';

  @override
  String get statsSetNameLabel => 'Set name';

  @override
  String statsSetCreatedAnnouncement(String name) {
    return 'Created and selected new empty set $name';
  }

  @override
  String statsSetRenamedAnnouncement(String name) {
    return 'Set renamed to $name';
  }

  @override
  String statsSetDeletedAnnouncement(String name, String activeName) {
    return 'Set $name deleted. Active set is now $activeName';
  }

  @override
  String statsSetSelectedAnnouncement(String name, int count, String countForm) {
    return 'Selected set $name, contains $count $countForm';
  }

  @override
  String statsSetDefaultName(int index) {
    return 'Set $index';
  }

  @override
  String statsCurrentSetLabel(String name) {
    return 'Active set: $name';
  }

  @override
  String get statsHelpTitle => 'Statistics Help';

  @override
  String get statsHelpButton => 'Help with controls';

  @override
  String get statsHelpText => '=== STATISTICS HELP ===\n\nKEYBOARD BUTTONS:\n\nSETS – Manage statistics sets and folders. Create, rename, delete, switch, duplicate, pin, archive and move sets between folders. Includes search, sort (Last used/Name/Count), filter All/No folder/folder and Show archived toggle. More menu: Quick create, Guided wizard, Voice creation. Folders via Folders button (New folder / Manage folders – color and icon; sets remain in No folder after deletion).\n\nM+ (short press) – Add the entered value (or multiple values separated by semicolons) to the active set. A Review before saving dialog always appears, letting you check, edit and save the values.\n\nM+ (long press / Ctrl+M) – Add values and specify a repeat count for bulk insertion (a whole number from 1 to 1000).\n\nMC – Clear all data in the active set.\n\nMR – Show all stored data in an editable list (grouped values with occurrence counts, delete records, Manage sets button).\n\nSTATS – Show the statistics summary: header with set name and field switcher, checkbox Read values in memory, section All values in memory (sorted, with unit) and Computed statistics (table N, MIN, MAX, SUM, MEAN, VAR, SD, MED, MODE, CV, WMEAN, WVAR, WSD, WCV in custom order). Reading order button opens the reading settings. Field switcher cycles on tap and is announced via voice and screen reader.\n\n; (semicolon) – Separator for multiple values (e.g. 5;10;15 or 80;2 for two fields).\n\nADVANCED FUNCTIONS (available from the list button in the top bar):\n\nMEAN – Arithmetic mean of all values.\nSD – Standard deviation (measure of dispersion around the mean).\nVAR – Variance (average squared deviation from the mean).\nSUM – Sum of all values.\nMED – Median (middle value of sorted data).\nMODE – Mode (most frequent value).\nMIN – Minimum of all values.\nMAX – Maximum of all values.\nCV – Coefficient of variation (SD as percentage of the mean).\nWMEAN – Weighted mean (requires 2 fields: values and weights).\nWVAR – Weighted variance (population, field 0 weighted by field 1).\nWSD – Weighted standard deviation (square root of WVAR).\nWCV – Weighted coefficient of variation (WSD as percentage of the weighted mean).\n\nREADING ORDER (Reading order button in STATS dialog):\nTop sets order of Summary header / Values in memory / Computed statistics (read top to bottom, Move up/down, Restore default). Bottom sets order inside Computed statistics (MEAN, SUM, VAR, SD, MED, MIN, MAX, MODE, CV, WMEAN, WVAR, WSD, WCV) synced with the table. Changes are announced via voice and screen reader. Previously in Accessibility settings, now directly in the summary.\n\nFIELDS IN A SET:\n\nEach set can have multiple fields (e.g. \"Value\" and \"Weight\") with optional unit (categories Length…Power). When creating a set (SETS → Create new set or More → Quick/Guided/Voice) add fields with \"Add field\" and pick a unit. Units appear in the summary and spoken output. Switch fields in the STATS dialog or Advanced Functions. Each set has color (8) and icon (8), can be pinned (always on top) or archived.\n\nWEIGHTED MEAN (WMEAN):\n\nRequires a set with at least 2 fields. Field 0 = values, field 1 = weights. Steps: 1) Create a set with 2 fields (e.g. \"Value\" and \"Weight\"). 2) Enter values and weights separated by a semicolon, e.g. \"80;2\" (value 80 with weight 2). 3) After entering all data, tap WMEAN in Advanced Functions. 4) The app calculates: (value1 × weight1 + value2 × weight2 + ...) / (weight1 + weight2 + ...).\n\nTIPS:\n- Create multiple sets for different data groups and organize them into folders.\n- Each set can have multiple fields with units (e.g. values, weights).\n- A new set is created automatically on first data entry.\n- Data, reading order and Read values setting are saved automatically.\n- All important announcements go via voice and screen reader according to Screen reader mode.';

  @override
  String get statsHelpKeyboardSection => 'Keyboard buttons';

  @override
  String get statsHelpAdvancedSection => 'Advanced functions';

  @override
  String get statsHelpFieldsSection => 'Fields in a set';

  @override
  String get statsHelpWeightedMeanSection => 'Weighted mean (WMEAN)';

  @override
  String get statsHelpTipsSection => 'Tips';

  @override
  String get statsHelpKeyboardSets => 'SETS – Manage statistics sets and folders. Search, sort, filter, color/icon, pin/archive, move/copy/duplicate, folders and 3 creation methods (Quick, Guided, Voice).';

  @override
  String get statsHelpKeyboardMPlus => 'M+ (short) – Add values to the active set and always show Review before saving. Long press / Ctrl+M – enter a repeat count for bulk insertion (1 to 1000).';

  @override
  String get statsHelpKeyboardMc => 'MC – Clear all data in the active set.';

  @override
  String get statsHelpKeyboardMr => 'MR – Show all stored data in editable list (grouped values with occurrence counts, edit values and occurrence counts, delete records, Manage sets).';

  @override
  String get statsHelpKeyboardStats => 'STATS – Summary: header with field switcher, checkbox Read values in memory, All values and Computed statistics sections (N, MIN, MAX, SUM, MEAN, VAR, SD, MED, MODE, CV, WMEAN, WVAR, WSD, WCV) and Reading order button.';

  @override
  String get statsHelpKeyboardSemicolon => '; (semicolon) – Separator for multiple values (e.g. 5;10;15).';

  @override
  String get statsHelpAdvancedMean => 'MEAN – Arithmetic mean of all values.';

  @override
  String get statsHelpAdvancedSd => 'SD – Standard deviation (measure of dispersion around the mean).';

  @override
  String get statsHelpAdvancedVar => 'VAR – Variance (average squared deviation from the mean).';

  @override
  String get statsHelpAdvancedSum => 'SUM – Sum of all values.';

  @override
  String get statsHelpAdvancedMed => 'MED – Median (middle value of sorted data).';

  @override
  String get statsHelpAdvancedMode => 'MODE – Mode (most frequent value).';

  @override
  String get statsHelpAdvancedMin => 'MIN – Minimum of all values.';

  @override
  String get statsHelpAdvancedMax => 'MAX – Maximum of all values.';

  @override
  String get statsHelpAdvancedCv => 'CV – Coefficient of variation (SD as percentage of the mean).';

  @override
  String get statsHelpAdvancedWmean => 'WMEAN – Weighted mean (requires 2 fields: values and weights).';

  @override
  String get statsHelpAdvancedWvar => 'WVAR – Weighted variance (population, field 0 weighted by field 1).';

  @override
  String get statsHelpAdvancedWsd => 'WSD – Weighted standard deviation (square root of WVAR).';

  @override
  String get statsHelpAdvancedWcv => 'WCV – Weighted coefficient of variation (WSD as percentage of the weighted mean).';

  @override
  String get statsHelpFieldsDesc => 'Each set can have multiple fields (e.g. \"Value\" and \"Weight\") with optional unit (categories Length…Power). Color (8) and icon (8), pin (always on top) / archive. Add fields when creating a set with \"Add field\" and pick a unit. Switch fields in STATS or Advanced Functions.';

  @override
  String get statsHelpWeightedMeanDesc => 'Requires a set with at least 2 fields. Field 0 = values, field 1 = weights.\\n\\nSteps:\\n1) Create a set with 2 fields (e.g. \"Value\" and \"Weight\").\\n2) Enter values and weights separated by a semicolon, e.g. \"80;2\" (value 80 with weight 2).\\n3) After entering all data, tap WMEAN in Advanced Functions.\\n4) The app calculates: (value1 × weight1 + value2 × weight2 + ...) / (weight1 + weight2 + ...).';

  @override
  String get statsHelpTip1 => 'Create multiple sets and organize them into folders (color, icon, pin, archive).';

  @override
  String get statsHelpTip2 => 'Each set can have multiple fields with units (e.g. values, weights).';

  @override
  String get statsHelpTip3 => 'A new set is created automatically on first data entry.';

  @override
  String get statsHelpTip4 => 'Data, reading order and Read values setting are saved automatically. Announcements go via voice and screen reader.';

  @override
  String get statsWeightedMean => 'Weighted mean';

  @override
  String get statsWeightedVariance => 'Weighted variance';

  @override
  String get statsWeightedSd => 'Weighted standard deviation';

  @override
  String get statsWeightedCv => 'Weighted coefficient of variation';

  @override
  String get statsWeightedNeedsTwoFields => 'Weighted statistics require at least 2 fields (values and weights).';

  @override
  String get statsWeightedCvZeroMean => 'Cannot calculate weighted coefficient of variation, weighted mean is zero.';

  @override
  String get statsWeightedMissingRecord => 'Some record has no value or weight, weighted statistic cannot be calculated.';

  @override
  String get statsWeightedNonFinite => 'A value or weight is not a finite number, weighted statistic cannot be calculated.';

  @override
  String get statsWeightedNegativeWeight => 'Some weight is negative, weighted statistic cannot be calculated.';

  @override
  String get statsWeightedZeroWeightSum => 'Sum of weights is zero, weighted statistic cannot be calculated.';

  @override
  String get statsWeightedOverflow => 'Overflow occurred during calculation, weighted statistic cannot be calculated.';

  @override
  String get backupData => 'Backup data';

  @override
  String get restoreData => 'Restore data';

  @override
  String get backupSuccess => 'Backup created';

  @override
  String get restoreSuccess => 'Data restored';

  @override
  String get restoreConfirm => 'Are you sure you want to restore all data from backup?';

  @override
  String get numberInfo => 'Number Info';

  @override
  String get infoValue => 'Value';

  @override
  String get infoFraction => 'Fraction';

  @override
  String get infoDms => 'DMS (degrees/minutes/seconds)';

  @override
  String get infoPercentage => 'Percentage';

  @override
  String get infoPrimeFactors => 'Prime factors';

  @override
  String get infoDivisors => 'Divisors';

  @override
  String get infoRead => 'READ ALOUD';

  @override
  String get infoNoResult => 'Calculate a result first.';

  @override
  String get readResult => 'Read result';

  @override
  String get infoNotInteger => 'Positive integers only';

  @override
  String get infoNotApplicable => 'N/A';

  @override
  String get dialogSizeSetting => 'Dialog size';

  @override
  String get dialogSizeCompact => 'Compact';

  @override
  String get dialogSizeWide => 'Wide';

  @override
  String get dialogSizeFullscreen => 'Full screen';

  @override
  String get voiceOn => 'Voice on';

  @override
  String get voiceOff => 'Voice off';

  @override
  String get cleared => 'Cleared';

  @override
  String get deleted => 'Deleted';

  @override
  String get historyCleared => 'History cleared';

  @override
  String get historyFailedAttempt => 'Failed attempt';

  @override
  String get historyRestoreCalculation => 'Restore calculation';

  @override
  String get historyCorrectInput => 'Correct input';

  @override
  String get historyInsertResult => 'Insert result';

  @override
  String historyCalculationRestored(String expression) {
    return 'Calculation restored: $expression. The cursor is at the end of the original input.';
  }

  @override
  String historyFailedInputRestored(String expression) {
    return 'Failed input restored for correction: $expression. The cursor is at the end of the original input.';
  }

  @override
  String electricianModeCalculationSelected(String calculation) {
    return 'Current calculation: $calculation.';
  }

  @override
  String electricianModeCalculationNotSelected(String calculation) {
    return 'Current calculation: $calculation; no variant has been selected yet.';
  }

  @override
  String get appIsCurrent => 'The app is up to date.';

  @override
  String get degreesUnit => 'degrees';

  @override
  String get minutesUnit => 'minutes';

  @override
  String get secondsUnit => 'seconds';

  @override
  String get piSpoken => 'pi';

  @override
  String get minusWord => 'minus';

  @override
  String get timesTenTo => 'times ten to the';

  @override
  String get expressionNotUnderstood => 'I don\'t understand the expression, please check the parentheses or signs';

  @override
  String get cannotDivideByZero => 'Cannot divide by zero';

  @override
  String get valueOutOfRange => 'Value is outside the valid range of the function';

  @override
  String get negativeSqrtArgument => 'Square root of a negative number is not a real number.';

  @override
  String get logArgumentMustBePositive => 'Logarithm argument must be positive.';

  @override
  String get logBaseInvalid => 'Logarithm base must be positive and different from one.';

  @override
  String get argumentSeparator => 'Argument separator';

  @override
  String get asinArgumentOutOfRange => 'Argument of asin must be between minus one and one.';

  @override
  String get acosArgumentOutOfRange => 'Argument of acos must be between minus one and one.';

  @override
  String get calculationOverflow => 'The result is too large.';

  @override
  String get expressionSyntaxError => 'There is a syntax error in the expression.';

  @override
  String get unbalancedParentheses => 'Parentheses in the expression are not balanced.';

  @override
  String get quickMemoryInsertTitle => 'Insert variable into expression:';

  @override
  String get memoryInsertAction => 'Insert variable';

  @override
  String get memoryStoreAction => 'Store value';

  @override
  String resultIs(String value) {
    return 'The result is $value';
  }

  @override
  String get conversionError => 'Conversion error';

  @override
  String unitConverted(String from, String to, String value, String toUnit) {
    return 'Converted from $from to $to. The result is $value $toUnit';
  }

  @override
  String get backupError => 'Error creating the backup';

  @override
  String get restoreError => 'Error restoring the data';

  @override
  String decimalPlacesSet(int count) {
    return 'Set to $count decimal places';
  }

  @override
  String savedToVariable(String name, String value) {
    return 'Saved to variable $name: $value';
  }

  @override
  String get cannotStoreExpression => 'The expression cannot be calculated, nothing was saved to memory.';

  @override
  String recalledFromVariable(String name, String value) {
    return 'Recalled from variable $name: $value';
  }

  @override
  String variableName(String name) {
    return 'Variable $name';
  }

  @override
  String get selectMemory => 'Select memory';

  @override
  String get selectMemoryRecall => 'Select a memory to recall';

  @override
  String get memoryCleared => 'Memory cleared';

  @override
  String memoryClearedWithVariables(String list) {
    return 'Memory cleared. Cleared variables $list.';
  }

  @override
  String get memoryAlreadyEmpty => 'Memory is already empty.';

  @override
  String get memoryClearedAll => 'All memory variable values have been cleared.';

  @override
  String memoryClearedSingle(String name) {
    return 'Cleared value of variable $name.';
  }

  @override
  String memoryClearedPartial(String list) {
    return 'Cleared values of variables $list.';
  }

  @override
  String get quickMemorySaveTo => 'Save current value to:';

  @override
  String saveToVariable(String name) {
    return 'Save to variable $name';
  }

  @override
  String get quickMemoryRecallTitle => 'Recall variable:';

  @override
  String recallFromVariableButton(String name) {
    return 'Recall from variable $name';
  }

  @override
  String insertVariableButton(String name) {
    return 'Insert variable $name';
  }

  @override
  String get memoryRecallAction => 'Recall variable';

  @override
  String get memoryOverviewAction => 'Show variables';

  @override
  String get memoryClearAction => 'Clear memory';

  @override
  String get memoryOverviewTitle => 'Variables overview';

  @override
  String get memoryDeleteSingleAction => 'Delete one variable';

  @override
  String memoryDeleteSingleTitle(String name) {
    return 'Delete variable $name';
  }

  @override
  String memoryDeleteSingleConfirmation(String name, String value) {
    return 'Are you sure you want to delete variable $name (value: $value)?';
  }

  @override
  String insertedValue(String value) {
    return 'Inserted $value';
  }

  @override
  String inverseResult(String name) {
    return 'Inverse $name of the result';
  }

  @override
  String resultOf(String name) {
    return '$name of the result';
  }

  @override
  String get standardDisplaySet => 'Standard display set';

  @override
  String get segment16On => '16-segment display on';

  @override
  String get segment7On => '7-segment display on';

  @override
  String get screenReaderAuto => 'Screen reader mode: automatic';

  @override
  String get screenReaderOn => 'Screen reader mode on';

  @override
  String get screenReaderOff => 'Screen reader mode off';

  @override
  String get angleFormatDms => 'Angle format set to degrees, minutes and seconds';

  @override
  String get angleFormatDecimal => 'Angle format set to decimal degrees';

  @override
  String themeSet(String mode) {
    return 'Theme set to $mode';
  }

  @override
  String get themeSystem => 'system';

  @override
  String get themeLight => 'light';

  @override
  String get themeDark => 'dark';

  @override
  String zoomUpperPct(int percent) {
    return 'Upper line zoom $percent percent';
  }

  @override
  String zoomLowerPct(int percent) {
    return 'Lower line zoom $percent percent';
  }

  @override
  String speechRatePct(int percent) {
    return 'Speech rate $percent percent';
  }

  @override
  String volumePct(int percent) {
    return 'Volume $percent percent';
  }

  @override
  String categorySelected(String category) {
    return 'Category $category';
  }

  @override
  String fromUnitSelected(String unit) {
    return 'From unit $unit';
  }

  @override
  String toUnitSelected(String unit) {
    return 'To unit $unit';
  }

  @override
  String get calcNameVoltage => 'voltage';

  @override
  String get calcNameCurrent => 'current';

  @override
  String get calcNameResistance => 'resistance';

  @override
  String get calcNamePower => 'power';

  @override
  String get calcNameReactanceCapacitive => 'capacitive reactance';

  @override
  String get calcNameReactanceInductive => 'inductive reactance';

  @override
  String get calcInputVoltage => 'current in amperes and resistance in ohms';

  @override
  String get calcInputCurrent => 'voltage in volts and resistance in ohms';

  @override
  String get calcInputResistance => 'voltage in volts and current in amperes';

  @override
  String get calcInputPowerVoltageCurrent => 'voltage and current';

  @override
  String get calcInputPowerCurrentResistance => 'current and resistance';

  @override
  String get calcInputPowerVoltageResistance => 'voltage and resistance';

  @override
  String get calcInputReactanceCapacitive => 'frequency in hertz and capacitance in microfarads';

  @override
  String get calcInputReactanceInductive => 'frequency in hertz and inductance in millihenries';

  @override
  String automaticIntermediateSteps(String status) {
    return 'Automatic intermediate steps: $status';
  }

  @override
  String get automaticIntermediateStepsTitle => 'Automatic intermediate steps';

  @override
  String get automaticIntermediateStepsDescription => 'Show intermediate steps automatically';

  @override
  String calcIntro(String name, String input) {
    return 'Calculate $name. Enter $input separated by semicolons.';
  }

  @override
  String elecResult(String name, String value, String unit) {
    return '$name is $value $unit';
  }

  @override
  String get elecTwoValuesError => 'Enter two values separated by semicolons.';

  @override
  String get elecFormatError => 'The values entered in electrical mode are not in a valid numeric format.';

  @override
  String get elecInvalidResult => 'The electrical calculation result is not a valid number.';

  @override
  String get powerCalculationAnnouncement => 'Power calculation.';

  @override
  String get powerSelectionTitle => 'Select power calculation';

  @override
  String get powerInstructionVoltageCurrent => 'Voltage and current. Enter voltage in volts and current in amperes separated by semicolons.';

  @override
  String get powerInstructionCurrentResistance => 'Current and resistance. Enter current in amperes and resistance in ohms separated by semicolons.';

  @override
  String get powerInstructionVoltageResistance => 'Voltage and resistance. Enter voltage in volts and resistance in ohms separated by semicolons.';

  @override
  String get powerLabelVoltageCurrent => 'Voltage and current (U × I)';

  @override
  String get powerLabelCurrentResistance => 'Current and resistance (I² × R)';

  @override
  String get powerLabelVoltageResistance => 'Voltage and resistance (U² / R)';

  @override
  String get powerFormulaVoltageCurrent => 'P = U × I';

  @override
  String get powerFormulaCurrentResistance => 'P = I² × R';

  @override
  String get powerFormulaVoltageResistance => 'P = U² / R';

  @override
  String get formatDms => 'Format set to degrees, minutes and seconds.';

  @override
  String get formatDecimalDegrees => 'Format set to decimal degrees.';

  @override
  String get errorSegment => 'ERROR';

  @override
  String get confirmationTitle => 'Confirmation';

  @override
  String get yesConfirmHistory => 'Yes, confirm clearing the entire calculation history';

  @override
  String get noCancelHistory => 'No, cancel and keep the history';

  @override
  String get precisionTitle => 'Precision settings';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String newVersionSemantics(String version, String current) {
    return 'A new version $version is available. Your version is $current.';
  }

  @override
  String newVersionText(String version, String current) {
    return 'A new version $version is available.\n\nYour version: $current';
  }

  @override
  String get whatIsNew => 'What is new:';

  @override
  String get later => 'Later';

  @override
  String get showRelease => 'Show release';

  @override
  String cannotOpenBrowser(String error) {
    return 'Cannot open browser: $error';
  }

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get sectionTrigonometry => 'Trigonometry';

  @override
  String get sectionFunctions => 'Functions';

  @override
  String get sectionMemory => 'Memory';

  @override
  String get sectionDisplay => 'Display';

  @override
  String get collapse => 'Collapse';

  @override
  String get expand => 'Expand';

  @override
  String get convertButton => 'CONVERT';

  @override
  String get standardDisplayLabel => 'Standard display';

  @override
  String get fixedDecimalLabel => 'Display with a fixed number of decimal places';

  @override
  String get scientificNotationLabel => 'Scientific notation';

  @override
  String get engineeringNotationLabel => 'Engineering notation';

  @override
  String get categoryLabel => 'Category';

  @override
  String get fromLabel => 'From';

  @override
  String get toLabel => 'To';

  @override
  String get segment16Name => '16-segment';

  @override
  String get segment7Name => '7-segment';

  @override
  String get switchDisplayType => 'Switch display type';

  @override
  String get toggleVoiceOutput => 'Toggle voice output';

  @override
  String get enabledState => 'On';

  @override
  String get disabledState => 'Off';

  @override
  String get screenReaderSection => 'Screen reader mode';

  @override
  String get screenReaderAutoLabel => 'Automatic based on screen reader';

  @override
  String get ttsEngineSettings => 'Text-to-speech engine settings';

  @override
  String engineLabel(String engine) {
    return 'Engine: $engine';
  }

  @override
  String get defaultEngine => 'Default';

  @override
  String get openTtsSystemSettings => 'Open system TTS settings';

  @override
  String get ttsSettingsButton => 'TTS settings';

  @override
  String get voiceSettings => 'Voice settings';

  @override
  String voiceLabel(String voice) {
    return 'Voice: $voice';
  }

  @override
  String get toggleAngleFormat => 'Toggle angle format';

  @override
  String get themeSectionLabel => 'Choose app theme';

  @override
  String get themeTitle => 'App theme';

  @override
  String get themeSystemLabel => 'System theme';

  @override
  String get themeLightLabel => 'Light theme';

  @override
  String get themeDarkLabel => 'Dark theme';

  @override
  String get defaultStartupMode => 'Default mode on startup';

  @override
  String get zoomUpperControls => 'Upper line zoom controls';

  @override
  String get zoomLowerControls => 'Lower line zoom controls';

  @override
  String get decreaseUpperZoom => 'Decrease upper line zoom';

  @override
  String get increaseUpperZoom => 'Increase upper line zoom';

  @override
  String get decreaseLowerZoom => 'Decrease lower line zoom';

  @override
  String get increaseLowerZoom => 'Increase lower line zoom';

  @override
  String zoomValuePct(int value) {
    return 'Zoom value: $value %';
  }

  @override
  String get speechRateControls => 'Speech rate controls';

  @override
  String speechRateValue(int value) {
    return 'Current speech rate: $value %';
  }

  @override
  String get volumeControls => 'Volume controls';

  @override
  String volumeValue(int value) {
    return 'Current volume: $value %';
  }

  @override
  String get dataManagementSection => 'Data backup and restore';

  @override
  String get dataManagementTitle => 'Data management';

  @override
  String get yesShort => 'YES';

  @override
  String get noShort => 'NO';

  @override
  String get moreOptions => 'More options';

  @override
  String get news => 'What is new';

  @override
  String get currencyFromLabel => 'From currency';

  @override
  String get currencyToLabel => 'To currency';

  @override
  String currencyRateLabel(String code) {
    return 'Rate (CZK per 1 $code)';
  }

  @override
  String get currencyManageTitle => 'Manage rates';

  @override
  String get currencyManageButton => 'MANAGE RATES';

  @override
  String get currencyUpdateButton => 'UPDATE RATES';

  @override
  String get currencyUpdating => 'Updating rates…';

  @override
  String get currencyUpdated => 'Rates updated';

  @override
  String currencyLastUpdate(String date) {
    return 'Last update: $date';
  }

  @override
  String get currencyNoRates => 'No rates to display.';

  @override
  String get currencyOfflineError => 'Failed to update rates. Check connection. Keeping last rates.';

  @override
  String get currencyParseError => 'Failed to parse CNB rates.';

  @override
  String currencyConverted(String value, String from, String to, String result, String toUnit, String rate) {
    return 'Converted $value $from to $to. Result is $result $toUnit. Rate $rate';
  }

  @override
  String get currencyInvalidRate => 'Invalid rate';

  @override
  String get currencyCzkLocked => 'Koruna rate is fixed at 1.00';

  @override
  String get currencyAddTitle => 'Add currency';

  @override
  String get currencyCodeLabel => 'Currency code (e.g. EUR)';

  @override
  String get currencyAddButton => 'ADD';

  @override
  String get currencyNameCZK => 'Czech koruna';

  @override
  String get currencyNameEUR => 'euro';

  @override
  String get currencyNameUSD => 'US dollar';

  @override
  String get currencyNameGBP => 'British pound';

  @override
  String get currencyNamePLN => 'Polish zloty';

  @override
  String get currencyNameHUF => 'Hungarian forint';

  @override
  String get currencyNameCHF => 'Swiss franc';

  @override
  String get currencyNameJPY => 'Japanese yen';

  @override
  String get currencyNameAUD => 'Australian dollar';

  @override
  String get currencyNameBGN => 'Bulgarian lev';

  @override
  String get currencyNameBRL => 'Brazilian real';

  @override
  String get currencyNameCAD => 'Canadian dollar';

  @override
  String get currencyNameCNY => 'Chinese yuan';

  @override
  String get currencyNameDKK => 'Danish krone';

  @override
  String get currencyNameHKD => 'Hong Kong dollar';

  @override
  String get currencyNameIDR => 'Indonesian rupiah';

  @override
  String get currencyNameILS => 'Israeli new shekel';

  @override
  String get currencyNameINR => 'Indian rupee';

  @override
  String get currencyNameISK => 'Icelandic króna';

  @override
  String get currencyNameKRW => 'South Korean won';

  @override
  String get currencyNameMXN => 'Mexican peso';

  @override
  String get currencyNameMYR => 'Malaysian ringgit';

  @override
  String get currencyNameNOK => 'Norwegian krone';

  @override
  String get currencyNameNZD => 'New Zealand dollar';

  @override
  String get currencyNamePHP => 'Philippine peso';

  @override
  String get currencyNameRON => 'Romanian leu';

  @override
  String get currencyNameSEK => 'Swedish krona';

  @override
  String get currencyNameSGD => 'Singapore dollar';

  @override
  String get currencyNameTHB => 'Thai baht';

  @override
  String get currencyNameTRY => 'Turkish lira';

  @override
  String get currencyNameXDR => 'special drawing rights';

  @override
  String get currencyNameZAR => 'South African rand';

  @override
  String get timeNow => 'NOW';

  @override
  String get timeNowHint => 'Insert current time';

  @override
  String get timeDiff => 'DIFF';

  @override
  String get timeDiffHint => 'Difference of two times';

  @override
  String get timeToSec => 'TO SEC';

  @override
  String get timeToHms => 'TO HMS';

  @override
  String timeCurrentIs(String time) {
    return 'Current time is $time';
  }

  @override
  String get timeInvalidFormat => 'Invalid time format. Use HH:MM or HH:MM:SS.';

  @override
  String timeResult(String time) {
    return 'Result is $time';
  }

  @override
  String timeDiffResult(String time) {
    return 'Difference is $time';
  }

  @override
  String timeToSecResult(String value, String unit, String sec, String secUnit) {
    return '$value $unit is $sec $secUnit';
  }

  @override
  String timeToHmsResult(String value, String unit, String hms) {
    return '$value $unit is $hms';
  }

  @override
  String get timeHelp => 'Enter time as HH:MM or HH:MM:SS. Use + or - between times. DIFF gives absolute difference. NOW inserts current time.';

  @override
  String expressionResultIs(String expression, String result) {
    return 'Expression $expression, $result';
  }

  @override
  String announceExpressionState(String state) {
    return 'Announce expression: $state';
  }

  @override
  String autoReadStatsSummaryState(String state) {
    return 'Auto-read summary: $state';
  }

  @override
  String get autoReadStatsSummaryHint => 'When on, opening STATS reads the full summary in the configured order plus the Tab hint';

  @override
  String statsNavigationHintState(String state) {
    return 'Stats navigation hint: $state';
  }

  @override
  String get statsNavigationHintHint => 'When on, opening the statistics summary also announces the Tab navigation hint';

  @override
  String get welcome => 'Welcome';

  @override
  String get accessibilityProfile => 'Accessibility mode';

  @override
  String get profileBlind => 'Blind';

  @override
  String get profileLowVision => 'Low vision';

  @override
  String get selectAccessibilityLevel => 'Select the desired accessibility level. You can change this at any time in the settings.';

  @override
  String profileSetAndSaved(String profile) {
    return 'Accessibility mode $profile has been set and saved.';
  }

  @override
  String get profileStandard => 'Standard';

  @override
  String get accessibilityProfileSection => 'Accessibility profile';

  @override
  String get previewSettings => 'Preview settings';

  @override
  String get saveSettingsToProfile => 'Save current settings to profile';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String activeProfileModified(String name) {
    return 'Active profile: $name – modified';
  }

  @override
  String get applyProfile => 'Apply profile';

  @override
  String settingName(String name, String old, String newValue) {
    return '$name: now $old, new $newValue';
  }

  @override
  String get noChanges => 'No settings to apply.';

  @override
  String profileChangedTo(Object profile) {
    return 'Accessibility mode has been changed to $profile and the settings have been saved.';
  }

  @override
  String get thousandGroupGapSection => 'Digit grouping gap';

  @override
  String get thousandGapSmall => 'Small';

  @override
  String get thousandGapMedium => 'Medium';

  @override
  String get thousandGapLarge => 'Large';

  @override
  String get thousandGapSmallLabel => 'Small gap between digit groups';

  @override
  String get thousandGapMediumLabel => 'Medium gap between digit groups';

  @override
  String get thousandGapLargeLabel => 'Large gap between digit groups';

  @override
  String thousandGapSet(Object label) {
    return 'Digit grouping gap: $label';
  }

  @override
  String get fractionSwitchToFraction => 'Switch to fraction';

  @override
  String fractionAnnounced(Object numerator, Object denominator) {
    return 'Fraction $numerator over $denominator.';
  }

  @override
  String decimalResultAnnounced(String value) {
    return 'Decimal result $value.';
  }

  @override
  String get fractionUnavailable => 'Fraction not available for this result';

  @override
  String get fractionViewStateOn => 'Result display: fraction. On';

  @override
  String fractionVisualOff(String fraction) {
    return 'Fraction: $fraction · off';
  }

  @override
  String fractionVisualOn(String fraction) {
    return 'Fraction: $fraction · on';
  }

  @override
  String get fractionVisualUnavailable => 'Fraction: unavailable';

  @override
  String get fractionBaseNumeric => 'Result is shown numerically';

  @override
  String get fractionBaseExact => 'Result is shown exactly';

  @override
  String get fractionSwitchToBaseNumeric => 'Switch back to numeric display';

  @override
  String get fractionSwitchToBaseExact => 'Switch back to exact display';

  @override
  String get fractionViewStateOffNumeric => 'Fraction: off. Result is shown numerically';

  @override
  String get fractionViewStateOffExact => 'Fraction: off. Result is shown exactly';

  @override
  String fractionAvailableAnnouncement(String fraction) {
    return 'A fraction $fraction is available for this result.';
  }

  @override
  String approximateFractionAnnounced(Object numerator, Object denominator) {
    return 'Approximate fraction $numerator over $denominator.';
  }

  @override
  String fractionVisualOnApprox(String fraction) {
    return 'Fraction: ≈ $fraction · on';
  }

  @override
  String get resultNotationPreferenceTitle => 'Default result notation';

  @override
  String get resultNotationDecimal => 'Decimal';

  @override
  String get resultNotationFraction => 'Fraction';

  @override
  String resultNotationAnnouncement(String notation) {
    return 'Default result notation: $notation';
  }

  @override
  String announceFractionAvailabilityState(String state) {
    return 'Announce fraction availability: $state';
  }

  @override
  String get announceFractionAvailabilityLabel => 'Announce fraction availability';

  @override
  String get announceFractionAvailabilityDesc => 'Controls whether spoken result announcements include an additional notice about an available fraction.';

  @override
  String get toggleAnnounceFractionAvailability => 'Toggle announce fraction availability';

  @override
  String get timeDecimalMinutes => 'Decimal minutes';

  @override
  String get timeDecimalMinutesOn => 'Decimal minutes enabled';

  @override
  String get timeDecimalMinutesOff => 'Decimal minutes disabled';

  @override
  String get decimalComma => 'Decimal comma';

  @override
  String get acPowerSelectionTitle => 'Select AC power type';

  @override
  String get acPowerLabelActive => 'Active power P';

  @override
  String get acPowerLabelApparent => 'Apparent power S';

  @override
  String get acPowerLabelReactive => 'Reactive power Q';

  @override
  String get acPowerFormulaActive => 'P = U × I × cos φ [W]';

  @override
  String get acPowerFormulaApparent => 'S = U × I [VA]';

  @override
  String get acPowerFormulaReactive => 'Q = U × I × sin φ [var]';

  @override
  String get acPowerInstructionActive => 'Active power P. Enter RMS voltage in volts, current in amperes, and angle phi in degrees, separated by semicolons.';

  @override
  String get acPowerInstructionApparent => 'Apparent power S. Enter RMS voltage in volts and current in amperes, separated by a semicolon.';

  @override
  String get acPowerInstructionReactive => 'Reactive power Q. Enter RMS voltage in volts, current in amperes, and angle phi in degrees, separated by semicolons.';

  @override
  String get calcNameAcActivePower => 'Active power';

  @override
  String get calcNameAcApparentPower => 'Apparent power';

  @override
  String get calcNameAcReactivePower => 'Reactive power';

  @override
  String get calcInputAcActivePower => 'voltage in volts, current in amperes, and angle phi in degrees';

  @override
  String get calcInputAcApparentPower => 'voltage in volts and current in amperes';

  @override
  String get calcInputAcReactivePower => 'voltage in volts, current in amperes, and angle phi in degrees';

  @override
  String get elecThreeValuesError => 'Please enter exactly three values separated by semicolons (;).';

  @override
  String get resistanceSelectionTitle => 'Resistance calculation';

  @override
  String get resistanceLabelOhmLaw => 'Resistance from voltage and current (R = U/I)';

  @override
  String get resistanceLabelWire => 'Wire resistance (R = ρ·l/S)';

  @override
  String get resistanceFormulaOhmLaw => 'R = U / I [Ω]';

  @override
  String get resistanceFormulaWire => 'R = ρ × l / S [Ω]';

  @override
  String get resistanceInstructionOhmLaw => 'Resistance from Ohm\'s law. Enter voltage in volts and current in amperes separated by a semicolon.';

  @override
  String get resistanceInstructionWire => 'Wire resistance. Enter resistivity ρ in Ω·mm²/m, conductor length l in metres, and conductor cross-section S in mm², separated by semicolons, in the order ρ;l;S.';

  @override
  String get resistanceInstructionWireNatural => 'Wire resistance. Enter resistivity ró in ohm times square millimetres per metre, conductor length el in metres and conductor cross-section es in square millimetres. Separate the individual values with a semicolon in the order resistivity, length and cross-section.';

  @override
  String get calcNameWireResistance => 'wire resistance';

  @override
  String get calcInputWireResistance => 'resistivity ρ in Ω·mm²/m, length l in metres, and cross-section S in mm²';

  @override
  String get elecSectionZeroError => 'Cross-section S must not be zero.';

  @override
  String get elecWireNegativeError => 'Resistivity, length, and cross-section must not be negative.';

  @override
  String electricianCurrentlySelected(String selection) {
    return 'Currently selected: $selection';
  }

  @override
  String get electricianNothingSelectedYet => 'No calculation method is selected yet.';

  @override
  String get electricianUseSelectedCalculation => 'Use selected calculation';

  @override
  String get downloadAndInstall => 'Download and install';

  @override
  String get downloadingUpdate => 'Downloading update…';

  @override
  String downloadProgressPercent(int percent) {
    return 'Downloaded $percent%';
  }

  @override
  String get verifyingUpdate => 'Verifying package integrity…';

  @override
  String get startingInstaller => 'Starting system installer…';

  @override
  String get cancelDownload => 'Cancel download';

  @override
  String get updateDownloadCancelled => 'Update download was cancelled.';

  @override
  String get updateChecksumFailed => 'Package checksum verification failed. The update was aborted for security reasons.';

  @override
  String get updateInsufficientStorage => 'There is not enough free storage space to download the update.';

  @override
  String get updateNetworkError => 'Failed to download the update. Please check your internet connection.';

  @override
  String get updateInstallPermissionTitle => 'Allow app installs';

  @override
  String get updateInstallPermissionBody => 'To install the update, enable installing apps from this source in Android settings. Tap Open settings, turn on Allow from this source, and return to the app.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get updateInstallCancelled => 'Update installation was cancelled.';

  @override
  String get updateSignatureError => 'The new version has a different digital signature and cannot be installed over the current version.';

  @override
  String get updateInvalidVersionError => 'The downloaded package does not have a valid newer version.';

  @override
  String get updateInstallFailed => 'Update installation failed.';

  @override
  String get updateDownloadTimeout => 'The update download timed out. Please check your internet connection.';

  @override
  String get updateConnectionLost => 'The connection was lost during the update download.';

  @override
  String get updateHttpError => 'The server returned an error while downloading the update.';

  @override
  String get updateWriteError => 'Failed to write the update file to storage.';

  @override
  String get updateInvalidSize => 'The downloaded update file has an invalid size.';

  @override
  String get financialSimpleLabel => 'Simple interest';

  @override
  String get financialCompoundLabel => 'Compound interest';

  @override
  String get financialSimpleSelected => 'Simple interest selected.';

  @override
  String get financialCompoundSelected => 'Compound interest selected.';

  @override
  String get financialInputHint => 'Order: principal;tax(%);interest(%);years — e.g. 10000;15;5;3';

  @override
  String financialResultSimple(String amount) {
    return 'Simple interest. Final amount is $amount.';
  }

  @override
  String financialResultCompound(String amount) {
    return 'Compound interest. Final amount is $amount.';
  }

  @override
  String get financialErrorInvalidFormat => 'Enter 4 values separated by semicolons: principal;tax(%);interest(%);years.';

  @override
  String get financialErrorInvalidNumber => 'All entered values must be valid numbers.';

  @override
  String get financialErrorNonFinite => 'Values must be finite numbers.';

  @override
  String get financialErrorNegativePrincipal => 'Initial principal must not be negative.';

  @override
  String get financialErrorTaxOutOfRange => 'Interest tax must be between 0 and 100 percent.';

  @override
  String get financialErrorNegativeInterest => 'Annual interest rate must not be negative.';

  @override
  String get financialErrorYearsNotInteger => 'Number of years must be a whole number.';

  @override
  String get financialErrorNegativeYears => 'Number of years must not be negative.';

  @override
  String get financialErrorOverflow => 'Result exceeds the allowed numeric range.';

  @override
  String get financialHelpTitle => 'Financial mode help';

  @override
  String get financialHelpTooltip => 'Financial mode help';

  @override
  String get financialWizardTooltip => 'Financial calculator wizard';

  @override
  String get financialWizardTitle => 'Financial calculator wizard';

  @override
  String financialWizardStepHeader(int step) {
    return 'Step $step of 5';
  }

  @override
  String financialWizardStepAnnouncement(int step, String title) {
    return 'Step $step of 5. $title';
  }

  @override
  String get financialWizardStep1Title => 'Interest method';

  @override
  String get financialWizardStep1Help => 'Choose whether to calculate simple or compound interest.';

  @override
  String get financialWizardStep2Title => 'Initial principal';

  @override
  String get financialWizardStep2Help => 'Enter a non-negative initial principal.';

  @override
  String get financialWizardStep2Label => 'Initial principal (K0)';

  @override
  String get financialWizardStep2Hint => 'E.g. 10000';

  @override
  String get financialWizardStep2Helper => 'Format: K0;d;u;n';

  @override
  String get financialWizardStep3Title => 'Interest tax';

  @override
  String get financialWizardStep3Help => 'Enter the interest tax in percent.';

  @override
  String get financialWizardStep3Label => 'Interest tax (d, %)';

  @override
  String get financialWizardStep3Hint => '0 to 100';

  @override
  String get financialWizardStep3Helper => 'Allowed range: 0–100%';

  @override
  String get financialWizardStep4Title => 'Annual interest rate';

  @override
  String get financialWizardStep4Help => 'Enter the annual interest rate in percent.';

  @override
  String get financialWizardStep4Label => 'Annual interest rate (u, %)';

  @override
  String get financialWizardStep4Hint => 'E.g. 5';

  @override
  String get financialWizardStep4Helper => 'Formula: r = (u / 100) × (1 - d / 100)';

  @override
  String get financialWizardStep5Title => 'Number of years';

  @override
  String get financialWizardStep5Help => 'Enter the number of whole years.';

  @override
  String get financialWizardStep5Label => 'Number of years (n)';

  @override
  String get financialWizardStep5Hint => 'E.g. 3';

  @override
  String get financialWizardStep5Helper => 'Non-negative whole number';

  @override
  String get financialWizardNext => 'Next';

  @override
  String get financialWizardBack => 'Back';

  @override
  String get financialWizardCalculate => 'Calculate';

  @override
  String get financialWizardCancel => 'Cancel';

  @override
  String get financialWizardPrefilledCurrent => 'Prefilled from the current calculation.';

  @override
  String get financialWizardPrefilledHistory => 'I am using values from the last successful financial calculation in the history. You can edit them.';

  @override
  String get financialWizardEmpty => 'No prefilled values are available. You will enter the data step by step in the following steps.';

  @override
  String get financialWizardCancelled => 'Wizard cancelled; the calculation is unchanged.';

  @override
  String get financialWizardSubmitError => 'Could not perform the calculation. Check the entered values.';
}
