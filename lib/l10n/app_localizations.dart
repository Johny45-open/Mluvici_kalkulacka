import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_cs.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('cs'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Talking Calculator'**
  String get appTitle;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @advancedFunctions.
  ///
  /// In en, this message translates to:
  /// **'Advanced Functions'**
  String get advancedFunctions;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// No description provided for @accessibility.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get accessibility;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Calculation History'**
  String get historyTitle;

  /// No description provided for @emptyHistory.
  ///
  /// In en, this message translates to:
  /// **'History is empty.'**
  String get emptyHistory;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'CLEAR HISTORY'**
  String get clearHistory;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'CLOSE'**
  String get close;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @deleteConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear the entire history?'**
  String get deleteConfirmation;

  /// No description provided for @yesDelete.
  ///
  /// In en, this message translates to:
  /// **'YES, CLEAR'**
  String get yesDelete;

  /// No description provided for @noStay.
  ///
  /// In en, this message translates to:
  /// **'NO, KEEP'**
  String get noStay;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTitle;

  /// No description provided for @understand.
  ///
  /// In en, this message translates to:
  /// **'UNDERSTAND'**
  String get understand;

  /// No description provided for @tutorialText.
  ///
  /// In en, this message translates to:
  /// **'This calculator supports scientific calculations, statistics, electrical formulas, and unit conversions. \n\nKeyboard shortcuts:\nS - Sine (Shift+S for Arcsine)\nC - Cosine (Shift+C for Arccosine)\nT - Tangent (Shift+T for Arctangent)\nP - Pi\nQ - Square root\nEnter - Result\nCtrl+PageDown/PageUp - Switch between functions and numbers page in scientific mode'**
  String get tutorialText;

  /// No description provided for @tutorialTabIntro.
  ///
  /// In en, this message translates to:
  /// **'Intro'**
  String get tutorialTabIntro;

  /// No description provided for @tutorialTabScreenReader.
  ///
  /// In en, this message translates to:
  /// **'Screen reader'**
  String get tutorialTabScreenReader;

  /// No description provided for @tutorialTabAccessibilityProfiles.
  ///
  /// In en, this message translates to:
  /// **'Accessibility profiles'**
  String get tutorialTabAccessibilityProfiles;

  /// No description provided for @tutorialTabBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get tutorialTabBasic;

  /// No description provided for @tutorialTabScientific.
  ///
  /// In en, this message translates to:
  /// **'Scientific'**
  String get tutorialTabScientific;

  /// No description provided for @tutorialTabStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get tutorialTabStatistics;

  /// No description provided for @tutorialTabElectrician.
  ///
  /// In en, this message translates to:
  /// **'Electrical'**
  String get tutorialTabElectrician;

  /// No description provided for @tutorialTabUnit.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get tutorialTabUnit;

  /// No description provided for @tutorialTabTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get tutorialTabTime;

  /// No description provided for @tutorialTabCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get tutorialTabCurrency;

  /// No description provided for @tutorialTabFinancial.
  ///
  /// In en, this message translates to:
  /// **'Financial'**
  String get tutorialTabFinancial;

  /// No description provided for @tutorialTabStatsManagement.
  ///
  /// In en, this message translates to:
  /// **'Sets & Reading'**
  String get tutorialTabStatsManagement;

  /// No description provided for @tutorialIntro.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Talking Calculator.\n\nBasic controls:\n- On-screen buttons or keyboard.\n- With TalkBack/NVDA use gestures or Tab.\n- Each button announces its function.\n- Result after \'=\' / Enter is announced automatically.\n- History, Advanced functions and Accessibility in the top bar.\n\nGlobal shortcuts:\n- Enter: =  • Backspace: DEL  • Esc/Delete: C  • Ctrl+1 to Ctrl+8: switch mode  • Ctrl+, : accessibility  • Ctrl+Tab / Shift+Ctrl+Tab: next/previous mode\n\nStatistics help: See tabs Statistics and Sets & Reading for details. Quick help is also in Advanced functions via Statistics Help. Reading order of the summary is set directly in the STATS dialog with the Reading order button.'**
  String get tutorialIntro;

  /// No description provided for @tutorialScreenReader.
  ///
  /// In en, this message translates to:
  /// **'Screen reader mode\n\nFind it in Accessibility settings. This setting controls where the app sends its spoken announcements; it does not turn the system screen reader on or off.\n\nOptions:\n- Automatic (default): follows the detected system screen-reader state. When a screen reader is active, announcements go to it; otherwise the calculator voice is used if enabled.\n- On: sends calculator announcements to the screen reader instead of using the calculator\'s own voice for those announcements.\n- Off: speaks calculator announcements with its own voice, if enabled. The system screen reader may still read controls independently.\n\nWhat works: button names and functions can be browsed with a screen reader; the app announces entered values, results, and important changes or errors. A physical keyboard and Tab can also be used on computers.\n\nLimitations and tips: Automatic detection can vary by operating system and device. If announcements are silent or use the wrong output, select On or Off manually and check that the system screen reader or calculator voice is enabled. Gestures, speech rate, and reading detail are controlled by the screen reader itself. Moving the cursor within an expression may vary by screen reader and device.'**
  String get tutorialScreenReader;

  /// No description provided for @tutorialBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic mode – everyday calculations.\n\nButtons: C (clear), ( ) parentheses, / * - + operators, 0-9 . decimal point, … repeating decimal (tap toggles period, long press opens editor), % percent, DEL, =.\n\nTip: Enter repeating decimals as e.g. 0.1(6) and continue. Short press … moves period left, long press opens manual editor.'**
  String get tutorialBasic;

  /// No description provided for @tutorialScientific.
  ///
  /// In en, this message translates to:
  /// **'Scientific mode – two pages.\n\nNumbers page: C ( ) / 7 8 9 * 4 5 6 - 1 2 3 + 0 . … EXP % DEL = DMS ;. DMS is also available here to enter degrees, minutes and seconds in sequence. Semicolon (;) serves as an argument separator, e.g. for logarithm with custom base LOG(argument;base), such as LOG(8;2) = 3. Standard LOG(x) computes base-10 logarithm.\nFunctions page (FUNCTIONS): SIN COS TAN ASIN ACOS ATAN √ ∛ ⁿ√ ! LOG LN x² x³ ^ π DMS °→\' \'→° ABS ANS C DEL =.\nToggle NUMBERS/FUNCTIONS at bottom, Ctrl+PageUp/PageDown. DEG/RAD switches degrees/radians. Memory STO/RCL/CLR + variables A-F,X,Y,M and Advanced functions (Trigonometry, Functions, Memory, Repeating, Display NORM/FIX/SCI/ENG).'**
  String get tutorialScientific;

  /// No description provided for @tutorialStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics mode – data sets.\n\nButtons: SETS MC MR M+ STATS C DEL / 7 8 9 * 4 5 6 - 1 2 3 + 0 . ; =.\nSETS: manage sets and folders – see Sets & Reading tab.\nM+ short: stores display numbers (separator ;) to the active set. A Review before saving dialog always appears, letting you check, edit and save the values with the Save button. M+ long / Ctrl+M: enter a repeat count for bulk insertion.\nMC: clear set. MR: view/edit data (grouped values with occurrence counts, edit values and occurrence counts, delete records).\nSTATS: summary for selected field – field switcher at top (if multiple fields), checkbox Read values in memory (hides/shows All values section and affects speech), table of computed statistics (N, MIN, MAX, SUM, MEAN, VAR, SD, MED, MODE, CV, WMEAN, WVAR, WSD, WCV) and Reading order button for customization.\nAdvanced: MEAN/SD/VAR/SUM/MED/MODE/CV/WMEAN/WVAR/WSD/WCV/MIN/MAX + read last batch. Multiple fields: enter as e.g. 80;2 for WMEAN (value;weight). Field units can be set when creating/editing a set and appear in the summary.'**
  String get tutorialStatistics;

  /// No description provided for @tutorialElectrician.
  ///
  /// In en, this message translates to:
  /// **'Electrical mode – Ohm\'s law, DC and AC power, reactance, and wire resistance.\n\nButtons: OHM_V (U) OHM_I (I) OHM_R (resistance – choose the calculation method after pressing) PWR_P (DC power) AC_PWR (AC power) REACT_XC (capacitive reactance) REACT_XL (inductive reactance) C ; 7 8 9 / 4 5 6 * 1 2 3 - 0 . DEL + ANS =.\nFirst choose what to calculate, then enter values separated by ; and press =.\nU = I×R, I = U/R, R = U/I. Result is announced with unit and prefix (milli/kilo/mega). Division by zero is announced.\nOHM_R – wire resistance R = ρ × l / S: after pressing OHM_R, first choose “Wire resistance”, then enter resistivity ρ in Ω·mm²/m, conductor length l in metres, and conductor cross-section S in mm², separated by semicolons in the order ρ;l;S, e.g. 0.0175;100;2.5 → 0.7 Ω. Cross-section S must be greater than zero; resistivity and length must not be negative. The user enters resistivity; the app does not list material tables (copper, aluminium).\nPWR_P – DC power: first choose the known quantities (voltage & current P = U×I, current & resistance P = I²×R, voltage & resistance P = U²/R), then enter two values separated by ; e.g. 12;4 → 48 W.\nAC_PWR – single-phase AC power (U and I are RMS values, angle φ in degrees):\n- Active power P = U × I × cos φ [W]: enter U;I;φ, e.g. 230;2;30 → 398.37 W.\n- Apparent power S = U × I [VA]: enter U;I, e.g. 230;2 → 460 VA.\n- Reactive power Q = U × I × sin φ [var]: enter U;I;φ, e.g. 230;2;30 → 230 var. Positive φ means inductive (+Q), negative φ means capacitive (−Q).\nREACT_XC – capacitive reactance Xc = 1/(2πfC): enter frequency in hertz and capacitance in microfarads, e.g. 50;100 → 31.83 Ω.\nREACT_XL – inductive reactance XL = 2πfL: enter frequency in hertz and inductance in millihenries, e.g. 50;100 → 31.42 Ω.'**
  String get tutorialElectrician;

  /// No description provided for @tutorialUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit conversion mode.\n\nCategories: Length, Mass, Area, Volume, Pressure, Time, Voltage, Current, Resistance, Power, Temperature, Speed.\nOn the main screen pick category, From and To units (e.g. m → km), enter a number and press CONVERT or =. Result is announced and added to history (\"Converted from … to …\").\nKeyboard is numeric only (C 0-9 . DEL =).'**
  String get tutorialUnit;

  /// No description provided for @tutorialTime.
  ///
  /// In en, this message translates to:
  /// **'Time mode – HH:MM[:SS].\n\nButtons: C : DEL / 7 8 9 * 4 5 6 - 1 2 3 + 0 ; NOW =.\nFormat: 12:34 or 12:34:56. Operators + - add/subtract, ; = DIFF (absolute difference). NOW inserts current time. Advanced: TO_SEC (time→seconds), TO_HMS (seconds→time), DIFF. Example: 02:30 + 01:45 = 04:15:00.'**
  String get tutorialTime;

  /// No description provided for @tutorialCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency mode – rates relative to CZK.\n\nNumeric keyboard, pick From / To currency with full names right on the main screen, CONVERT or =. Buttons MANAGE RATES (edit/add/delete, CZK=1 fixed) and UPDATE RATES (online CNB, announces \"Updating…\" / \"Rates updated\" / offline error). Last update is shown. Result: \"Converted X EUR to Y USD. Result …\". Rates are persisted.'**
  String get tutorialCurrency;

  /// No description provided for @tutorialFinancial.
  ///
  /// In en, this message translates to:
  /// **'Financial mode – simple and compound interest.\n\nInput order on the display (separated by semicolons ;):\nK0;d;u;n\n- K0 = initial principal (non-negative)\n- d = interest tax in percent (0 to 100%)\n- u = annual interest rate in percent (non-negative)\n- n = number of whole years (non-negative integer)\n\nExample: 10000;15;5;3 (principal 10,000, tax 15%, annual interest 5%, 3 years).\n\nCalculation methods:\n- Net annual rate: r = (u / 100) × (1 - d / 100). Tax is deducted from interest each year before compounding.\n- Simple interest: Kn = K0 × (1 + n × r) → 11,275 for the example.\n- Compound interest (default): Kn = K0 × (1 + r)^n → approx. 11,329.96 for the example.\n\nKeyboard shortcuts: Ctrl+8 switches to financial mode, Ctrl+; inserts a semicolon.'**
  String get tutorialFinancial;

  /// No description provided for @tutorialStatsManagement.
  ///
  /// In en, this message translates to:
  /// **'Managing statistics sets and reading order.\n\nSETS dialog:\n- Search by name, sort by Last used / Name / Count, filter All / No folder / specific folder, toggle Show archived.\n- Each set card has color (8) and icon (8), pinned/archived badge, value count and folder name.\n- ⋮ menu: Select, Rename, Edit fields (+units), Color & icon, Move to folder, Copy to folder, Duplicate, Pin/Unpin (pinned stay on top), Archive/Restore, Delete (with confirmation).\n- Buttons: Create new set and More (Quick create, Guided wizard, Voice creation) and Folders (New folder / Manage folders – rename/delete, folder color+icon; sets stay in No folder after deletion).\n- Creating a set: name, field count, field names and optional units (categories Length…Power). Units appear in the summary and are spoken.\n\nSTATS – Statistics summary:\n- Header with active set name and field switcher (tap cycles, announced via voice and screen reader).\n- Checkbox Read values in memory – off hides the All values in memory section and skips it in speech.\n- Sections All values in memory (sorted, with unit) and Computed statistics (table N + items in custom order).\n- Reading order button (reorder icon) opens the dedicated dialog. Previously in Accessibility settings, now directly in the summary.\n\nReading order dialog:\n- Top: Quick presets (Default / Values first / Stats first) – 1 Tab for whole group, arrows and Enter select preset and set all without arrows.\n- Middle: Reading order list – 3 items (Header / Values / Computed), 1 Tab for whole list, arrows change selection, Alt+Arrow Up/Down moves, Home/End to edges, Up/Down buttons work with mouse and as screen reader actions (Move up/down). Buttons Restore default and Play preview.\n- Bottom: List inside Computed statistics – 13 items MEAN, SUM, VAR, SD, MED, MIN, MAX, MODE, CV, WMEAN, WVAR, WSD, WCV, same 1 Tab + arrows + Alt+Arrow, synced with table.\n- Changes are saved automatically and announced via voice and screen reader (including position X of Y).\n\nAccessibility: All important announcements (save, delete, order change) go via calculator voice and screen reader (liveRegion/announce) according to Screen reader mode.'**
  String get tutorialStatsManagement;

  /// No description provided for @tutorialAccessibilityProfiles.
  ///
  /// In en, this message translates to:
  /// **'What is an accessibility profile?\n\nA profile is a saved set of calculator appearance and behavior adjustments. For example, you could use one profile for larger text and easier-to-read results, and another for spoken announcements of expressions. Profiles belong to the app: they do not change your device settings or turn on its screen reader.\n\nBuilt-in profiles:\n- Standard: the usual default settings.\n- Blind: enables spoken announcements of the entered expression.\n- Low vision: enlarges text, results, and display elements, and uses wider dialogs.\n\nTo use a profile:\n1. Open Accessibility Settings from the top bar.\n2. Under Accessibility profile, choose one from the list.\n3. Press Activate to use it. The active profile is marked separately.\n\nSelecting a profile in the list is for managing it; it does not switch profiles by itself. Press Edit to change its settings and save your changes. When editing the active profile, changes appear as a live preview; Cancel restores the previous settings.\n\nCreate a profile with New profile: enter a name and choose which profile to copy settings from. The new profile becomes active when created. Custom profiles can be renamed and deleted; built-in profiles cannot. Restore default returns the selected profile to its original settings.\n\nEach profile remembers its own accessibility settings. Global settings, such as calculator voice, screen reader mode, and app theme, are shared and are not changed when you switch profiles.'**
  String get tutorialAccessibilityProfiles;

  /// No description provided for @accessibilitySettings.
  ///
  /// In en, this message translates to:
  /// **'Accessibility Settings'**
  String get accessibilitySettings;

  /// No description provided for @globalSettingsSection.
  ///
  /// In en, this message translates to:
  /// **'Global settings'**
  String get globalSettingsSection;

  /// No description provided for @voiceOutputTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice output'**
  String get voiceOutputTitle;

  /// No description provided for @screenReaderOnLabel.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get screenReaderOnLabel;

  /// No description provided for @screenReaderOffLabel.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get screenReaderOffLabel;

  /// No description provided for @selectTtsEngine.
  ///
  /// In en, this message translates to:
  /// **'Select TTS engine'**
  String get selectTtsEngine;

  /// No description provided for @selectTtsVoice.
  ///
  /// In en, this message translates to:
  /// **'Select voice'**
  String get selectTtsVoice;

  /// No description provided for @openSystemTtsSettings.
  ///
  /// In en, this message translates to:
  /// **'Open system TTS settings'**
  String get openSystemTtsSettings;

  /// No description provided for @systemTtsSettingsButton.
  ///
  /// In en, this message translates to:
  /// **'System TTS settings'**
  String get systemTtsSettingsButton;

  /// No description provided for @decreaseSpeechRate.
  ///
  /// In en, this message translates to:
  /// **'Decrease speech rate'**
  String get decreaseSpeechRate;

  /// No description provided for @increaseSpeechRate.
  ///
  /// In en, this message translates to:
  /// **'Increase speech rate'**
  String get increaseSpeechRate;

  /// No description provided for @decreaseVolume.
  ///
  /// In en, this message translates to:
  /// **'Decrease volume'**
  String get decreaseVolume;

  /// No description provided for @increaseVolume.
  ///
  /// In en, this message translates to:
  /// **'Increase volume'**
  String get increaseVolume;

  /// No description provided for @globalSettingsRestoring.
  ///
  /// In en, this message translates to:
  /// **'Global settings are being safely restored.'**
  String get globalSettingsRestoring;

  /// No description provided for @resultDisplayTitle.
  ///
  /// In en, this message translates to:
  /// **'Result display'**
  String get resultDisplayTitle;

  /// No description provided for @historyExactResultFormat.
  ///
  /// In en, this message translates to:
  /// **'History exact result format'**
  String get historyExactResultFormat;

  /// No description provided for @historyExactResultFormatGlobal.
  ///
  /// In en, this message translates to:
  /// **'History exact result format, global setting'**
  String get historyExactResultFormatGlobal;

  /// No description provided for @fractionVoiceAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Fraction voice announcement'**
  String get fractionVoiceAnnouncement;

  /// No description provided for @announceAvailableFraction.
  ///
  /// In en, this message translates to:
  /// **'Announce available fraction'**
  String get announceAvailableFraction;

  /// No description provided for @fractionAnnouncementDescription.
  ///
  /// In en, this message translates to:
  /// **'Global setting for the additional fraction sentence in results.'**
  String get fractionAnnouncementDescription;

  /// No description provided for @displayType.
  ///
  /// In en, this message translates to:
  /// **'Display: {type}'**
  String displayType(Object type);

  /// No description provided for @voiceOutput.
  ///
  /// In en, this message translates to:
  /// **'Voice output: {state}'**
  String voiceOutput(Object state);

  /// No description provided for @angles.
  ///
  /// In en, this message translates to:
  /// **'Angles: {type}'**
  String angles(Object type);

  /// No description provided for @zoomUpper.
  ///
  /// In en, this message translates to:
  /// **'Upper line zoom'**
  String get zoomUpper;

  /// No description provided for @zoomLower.
  ///
  /// In en, this message translates to:
  /// **'Lower line zoom'**
  String get zoomLower;

  /// No description provided for @speechRate.
  ///
  /// In en, this message translates to:
  /// **'Speech rate'**
  String get speechRate;

  /// No description provided for @volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'DONE'**
  String get done;

  /// No description provided for @display.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get display;

  /// No description provided for @dms.
  ///
  /// In en, this message translates to:
  /// **'DMS'**
  String get dms;

  /// No description provided for @decimal.
  ///
  /// In en, this message translates to:
  /// **'Decimal'**
  String get decimal;

  /// No description provided for @helpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Usage help'**
  String get helpTooltip;

  /// No description provided for @muteVoice.
  ///
  /// In en, this message translates to:
  /// **'Mute voice'**
  String get muteVoice;

  /// No description provided for @unmuteVoice.
  ///
  /// In en, this message translates to:
  /// **'Enable voice'**
  String get unmuteVoice;

  /// No description provided for @modeBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get modeBasic;

  /// No description provided for @modeScientific.
  ///
  /// In en, this message translates to:
  /// **'Scientific'**
  String get modeScientific;

  /// No description provided for @modeStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get modeStatistics;

  /// No description provided for @modeElectrician.
  ///
  /// In en, this message translates to:
  /// **'Electrical'**
  String get modeElectrician;

  /// No description provided for @modeUnitConversion.
  ///
  /// In en, this message translates to:
  /// **'Unit conversion'**
  String get modeUnitConversion;

  /// No description provided for @modeTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get modeTime;

  /// No description provided for @modeCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get modeCurrency;

  /// No description provided for @modeFinancial.
  ///
  /// In en, this message translates to:
  /// **'Financial'**
  String get modeFinancial;

  /// No description provided for @modeSpeechBasic.
  ///
  /// In en, this message translates to:
  /// **'basic mode'**
  String get modeSpeechBasic;

  /// No description provided for @modeSpeechScientific.
  ///
  /// In en, this message translates to:
  /// **'scientific mode'**
  String get modeSpeechScientific;

  /// No description provided for @modeSpeechStatistics.
  ///
  /// In en, this message translates to:
  /// **'statistics mode'**
  String get modeSpeechStatistics;

  /// No description provided for @modeSpeechElectrician.
  ///
  /// In en, this message translates to:
  /// **'electrical mode'**
  String get modeSpeechElectrician;

  /// No description provided for @modeSpeechUnitConversion.
  ///
  /// In en, this message translates to:
  /// **'unit conversion mode'**
  String get modeSpeechUnitConversion;

  /// No description provided for @modeSpeechTime.
  ///
  /// In en, this message translates to:
  /// **'time mode'**
  String get modeSpeechTime;

  /// No description provided for @modeSpeechCurrency.
  ///
  /// In en, this message translates to:
  /// **'currency mode'**
  String get modeSpeechCurrency;

  /// No description provided for @modeSpeechFinancial.
  ///
  /// In en, this message translates to:
  /// **'financial mode'**
  String get modeSpeechFinancial;

  /// No description provided for @switchedToMode.
  ///
  /// In en, this message translates to:
  /// **'Switched to {mode}'**
  String switchedToMode(Object mode);

  /// No description provided for @welcomeMessage.
  ///
  /// In en, this message translates to:
  /// **'Welcome to the talking calculator, active mode is {mode}'**
  String welcomeMessage(Object mode);

  /// No description provided for @displayEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get displayEmpty;

  /// No description provided for @displayLabel.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get displayLabel;

  /// No description provided for @resultLabel.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get resultLabel;

  /// No description provided for @displayHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch to zoom, drag to scroll'**
  String get displayHint;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmAction;

  /// No description provided for @statsSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get statsSaveAction;

  /// No description provided for @statsMemoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics memory'**
  String get statsMemoryTitle;

  /// No description provided for @statsSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics summary'**
  String get statsSummaryTitle;

  /// No description provided for @statsValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get statsValue;

  /// No description provided for @statsOccurrenceCount.
  ///
  /// In en, this message translates to:
  /// **'Occurrences'**
  String get statsOccurrenceCount;

  /// No description provided for @statsTotalValues.
  ///
  /// In en, this message translates to:
  /// **'Total values: {count}'**
  String statsTotalValues(Object count);

  /// No description provided for @statsDistinctValues.
  ///
  /// In en, this message translates to:
  /// **'Distinct values: {count}'**
  String statsDistinctValues(Object count);

  /// No description provided for @statsColumnsLabel.
  ///
  /// In en, this message translates to:
  /// **'Columns: value and occurrence count'**
  String get statsColumnsLabel;

  /// No description provided for @statsRepeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat count'**
  String get statsRepeatTitle;

  /// No description provided for @statsRepeatHint.
  ///
  /// In en, this message translates to:
  /// **'Enter how many times the values should be added to statistics memory'**
  String get statsRepeatHint;

  /// No description provided for @statsRepeatLabel.
  ///
  /// In en, this message translates to:
  /// **'Insert count'**
  String get statsRepeatLabel;

  /// No description provided for @statsRepeatInvalidRange.
  ///
  /// In en, this message translates to:
  /// **'Repeat count must be a whole number from 1 to {max}.'**
  String statsRepeatInvalidRange(int max);

  /// No description provided for @statsEditCountInvalidRange.
  ///
  /// In en, this message translates to:
  /// **'Occurrence count must be a whole number from 1 to {max}.'**
  String statsEditCountInvalidRange(int max);

  /// No description provided for @statsReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review data before saving'**
  String get statsReviewTitle;

  /// No description provided for @statsReviewSummary.
  ///
  /// In en, this message translates to:
  /// **'Ready to save {count} records to set {name}.'**
  String statsReviewSummary(Object count, Object name);

  /// No description provided for @statsAllValuesSection.
  ///
  /// In en, this message translates to:
  /// **'All values in memory'**
  String get statsAllValuesSection;

  /// No description provided for @statsComputedSection.
  ///
  /// In en, this message translates to:
  /// **'Computed statistics'**
  String get statsComputedSection;

  /// No description provided for @statsN.
  ///
  /// In en, this message translates to:
  /// **'N'**
  String get statsN;

  /// No description provided for @statsMin.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get statsMin;

  /// No description provided for @statsMax.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get statsMax;

  /// No description provided for @statsMean.
  ///
  /// In en, this message translates to:
  /// **'Mean'**
  String get statsMean;

  /// No description provided for @statsSum.
  ///
  /// In en, this message translates to:
  /// **'Sum'**
  String get statsSum;

  /// No description provided for @statsVariance.
  ///
  /// In en, this message translates to:
  /// **'Variance'**
  String get statsVariance;

  /// No description provided for @statsStdDev.
  ///
  /// In en, this message translates to:
  /// **'Standard deviation'**
  String get statsStdDev;

  /// No description provided for @statsMedian.
  ///
  /// In en, this message translates to:
  /// **'Median'**
  String get statsMedian;

  /// No description provided for @statsMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get statsMode;

  /// No description provided for @statsCv.
  ///
  /// In en, this message translates to:
  /// **'Coefficient of variation'**
  String get statsCv;

  /// No description provided for @statsModeNone.
  ///
  /// In en, this message translates to:
  /// **'No mode'**
  String get statsModeNone;

  /// No description provided for @statsMemoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Statistics memory is empty.'**
  String get statsMemoryEmpty;

  /// No description provided for @statsMemoryEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Statistics memory is empty. Add data first using the M+ button.'**
  String get statsMemoryEmptyHint;

  /// No description provided for @statsMemoryCleared.
  ///
  /// In en, this message translates to:
  /// **'Statistics memory was cleared.'**
  String get statsMemoryCleared;

  /// No description provided for @statsRowSemantics.
  ///
  /// In en, this message translates to:
  /// **'Value {value}, occurrences: {count}.'**
  String statsRowSemantics(Object count, Object value);

  /// No description provided for @statsTotalSemantics.
  ///
  /// In en, this message translates to:
  /// **'Total {count} {countLabel}. Distinct values: {distinct}.'**
  String statsTotalSemantics(Object count, Object countLabel, Object distinct);

  /// No description provided for @statsSetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics Sets'**
  String get statsSetsTitle;

  /// No description provided for @statsSetsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage Sets'**
  String get statsSetsManage;

  /// No description provided for @statsSetsCreate.
  ///
  /// In en, this message translates to:
  /// **'Create new set'**
  String get statsSetsCreate;

  /// No description provided for @statsSetsRename.
  ///
  /// In en, this message translates to:
  /// **'Rename set'**
  String get statsSetsRename;

  /// No description provided for @statsSetsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete set'**
  String get statsSetsDelete;

  /// No description provided for @statsSetNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Set name'**
  String get statsSetNameLabel;

  /// No description provided for @statsSetCreatedAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Created and selected new empty set {name}'**
  String statsSetCreatedAnnouncement(String name);

  /// No description provided for @statsSetRenamedAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Set renamed to {name}'**
  String statsSetRenamedAnnouncement(String name);

  /// No description provided for @statsSetDeletedAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Set {name} deleted. Active set is now {activeName}'**
  String statsSetDeletedAnnouncement(String name, String activeName);

  /// No description provided for @statsSetSelectedAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Selected set {name}, contains {count} {countForm}'**
  String statsSetSelectedAnnouncement(String name, int count, String countForm);

  /// No description provided for @statsSetDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Set {index}'**
  String statsSetDefaultName(int index);

  /// No description provided for @statsCurrentSetLabel.
  ///
  /// In en, this message translates to:
  /// **'Active set: {name}'**
  String statsCurrentSetLabel(String name);

  /// No description provided for @statsHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics Help'**
  String get statsHelpTitle;

  /// No description provided for @statsHelpButton.
  ///
  /// In en, this message translates to:
  /// **'Help with controls'**
  String get statsHelpButton;

  /// No description provided for @statsHelpText.
  ///
  /// In en, this message translates to:
  /// **'=== STATISTICS HELP ===\n\nKEYBOARD BUTTONS:\n\nSETS – Manage statistics sets and folders. Create, rename, delete, switch, duplicate, pin, archive and move sets between folders. Includes search, sort (Last used/Name/Count), filter All/No folder/folder and Show archived toggle. More menu: Quick create, Guided wizard, Voice creation. Folders via Folders button (New folder / Manage folders – color and icon; sets remain in No folder after deletion).\n\nM+ (short press) – Add the entered value (or multiple values separated by semicolons) to the active set. A Review before saving dialog always appears, letting you check, edit and save the values.\n\nM+ (long press / Ctrl+M) – Add values and specify a repeat count for bulk insertion (a whole number from 1 to 1000).\n\nMC – Clear all data in the active set.\n\nMR – Show all stored data in an editable list (grouped values with occurrence counts, delete records, Manage sets button).\n\nSTATS – Show the statistics summary: header with set name and field switcher, checkbox Read values in memory, section All values in memory (sorted, with unit) and Computed statistics (table N, MIN, MAX, SUM, MEAN, VAR, SD, MED, MODE, CV, WMEAN, WVAR, WSD, WCV in custom order). Reading order button opens the reading settings. Field switcher cycles on tap and is announced via voice and screen reader.\n\n; (semicolon) – Separator for multiple values (e.g. 5;10;15 or 80;2 for two fields).\n\nADVANCED FUNCTIONS (available from the list button in the top bar):\n\nMEAN – Arithmetic mean of all values.\nSD – Standard deviation (measure of dispersion around the mean).\nVAR – Variance (average squared deviation from the mean).\nSUM – Sum of all values.\nMED – Median (middle value of sorted data).\nMODE – Mode (most frequent value).\nMIN – Minimum of all values.\nMAX – Maximum of all values.\nCV – Coefficient of variation (SD as percentage of the mean).\nWMEAN – Weighted mean (requires 2 fields: values and weights).\nWVAR – Weighted variance (population, field 0 weighted by field 1).\nWSD – Weighted standard deviation (square root of WVAR).\nWCV – Weighted coefficient of variation (WSD as percentage of the weighted mean).\n\nREADING ORDER (Reading order button in STATS dialog):\nTop sets order of Summary header / Values in memory / Computed statistics (read top to bottom, Move up/down, Restore default). Bottom sets order inside Computed statistics (MEAN, SUM, VAR, SD, MED, MIN, MAX, MODE, CV, WMEAN, WVAR, WSD, WCV) synced with the table. Changes are announced via voice and screen reader. Previously in Accessibility settings, now directly in the summary.\n\nFIELDS IN A SET:\n\nEach set can have multiple fields (e.g. \"Value\" and \"Weight\") with optional unit (categories Length…Power). When creating a set (SETS → Create new set or More → Quick/Guided/Voice) add fields with \"Add field\" and pick a unit. Units appear in the summary and spoken output. Switch fields in the STATS dialog or Advanced Functions. Each set has color (8) and icon (8), can be pinned (always on top) or archived.\n\nWEIGHTED MEAN (WMEAN):\n\nRequires a set with at least 2 fields. Field 0 = values, field 1 = weights. Steps: 1) Create a set with 2 fields (e.g. \"Value\" and \"Weight\"). 2) Enter values and weights separated by a semicolon, e.g. \"80;2\" (value 80 with weight 2). 3) After entering all data, tap WMEAN in Advanced Functions. 4) The app calculates: (value1 × weight1 + value2 × weight2 + ...) / (weight1 + weight2 + ...).\n\nTIPS:\n- Create multiple sets for different data groups and organize them into folders.\n- Each set can have multiple fields with units (e.g. values, weights).\n- A new set is created automatically on first data entry.\n- Data, reading order and Read values setting are saved automatically.\n- All important announcements go via voice and screen reader according to Screen reader mode.'**
  String get statsHelpText;

  /// No description provided for @statsHelpKeyboardSection.
  ///
  /// In en, this message translates to:
  /// **'Keyboard buttons'**
  String get statsHelpKeyboardSection;

  /// No description provided for @statsHelpAdvancedSection.
  ///
  /// In en, this message translates to:
  /// **'Advanced functions'**
  String get statsHelpAdvancedSection;

  /// No description provided for @statsHelpFieldsSection.
  ///
  /// In en, this message translates to:
  /// **'Fields in a set'**
  String get statsHelpFieldsSection;

  /// No description provided for @statsHelpWeightedMeanSection.
  ///
  /// In en, this message translates to:
  /// **'Weighted mean (WMEAN)'**
  String get statsHelpWeightedMeanSection;

  /// No description provided for @statsHelpTipsSection.
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get statsHelpTipsSection;

  /// No description provided for @statsHelpKeyboardSets.
  ///
  /// In en, this message translates to:
  /// **'SETS – Manage statistics sets and folders. Search, sort, filter, color/icon, pin/archive, move/copy/duplicate, folders and 3 creation methods (Quick, Guided, Voice).'**
  String get statsHelpKeyboardSets;

  /// No description provided for @statsHelpKeyboardMPlus.
  ///
  /// In en, this message translates to:
  /// **'M+ (short) – Add values to the active set and always show Review before saving. Long press / Ctrl+M – enter a repeat count for bulk insertion (1 to 1000).'**
  String get statsHelpKeyboardMPlus;

  /// No description provided for @statsHelpKeyboardMc.
  ///
  /// In en, this message translates to:
  /// **'MC – Clear all data in the active set.'**
  String get statsHelpKeyboardMc;

  /// No description provided for @statsHelpKeyboardMr.
  ///
  /// In en, this message translates to:
  /// **'MR – Show all stored data in editable list (grouped values with occurrence counts, edit values and occurrence counts, delete records, Manage sets).'**
  String get statsHelpKeyboardMr;

  /// No description provided for @statsHelpKeyboardStats.
  ///
  /// In en, this message translates to:
  /// **'STATS – Summary: header with field switcher, checkbox Read values in memory, All values and Computed statistics sections (N, MIN, MAX, SUM, MEAN, VAR, SD, MED, MODE, CV, WMEAN, WVAR, WSD, WCV) and Reading order button.'**
  String get statsHelpKeyboardStats;

  /// No description provided for @statsHelpKeyboardSemicolon.
  ///
  /// In en, this message translates to:
  /// **'; (semicolon) – Separator for multiple values (e.g. 5;10;15).'**
  String get statsHelpKeyboardSemicolon;

  /// No description provided for @statsHelpAdvancedMean.
  ///
  /// In en, this message translates to:
  /// **'MEAN – Arithmetic mean of all values.'**
  String get statsHelpAdvancedMean;

  /// No description provided for @statsHelpAdvancedSd.
  ///
  /// In en, this message translates to:
  /// **'SD – Standard deviation (measure of dispersion around the mean).'**
  String get statsHelpAdvancedSd;

  /// No description provided for @statsHelpAdvancedVar.
  ///
  /// In en, this message translates to:
  /// **'VAR – Variance (average squared deviation from the mean).'**
  String get statsHelpAdvancedVar;

  /// No description provided for @statsHelpAdvancedSum.
  ///
  /// In en, this message translates to:
  /// **'SUM – Sum of all values.'**
  String get statsHelpAdvancedSum;

  /// No description provided for @statsHelpAdvancedMed.
  ///
  /// In en, this message translates to:
  /// **'MED – Median (middle value of sorted data).'**
  String get statsHelpAdvancedMed;

  /// No description provided for @statsHelpAdvancedMode.
  ///
  /// In en, this message translates to:
  /// **'MODE – Mode (most frequent value).'**
  String get statsHelpAdvancedMode;

  /// No description provided for @statsHelpAdvancedMin.
  ///
  /// In en, this message translates to:
  /// **'MIN – Minimum of all values.'**
  String get statsHelpAdvancedMin;

  /// No description provided for @statsHelpAdvancedMax.
  ///
  /// In en, this message translates to:
  /// **'MAX – Maximum of all values.'**
  String get statsHelpAdvancedMax;

  /// No description provided for @statsHelpAdvancedCv.
  ///
  /// In en, this message translates to:
  /// **'CV – Coefficient of variation (SD as percentage of the mean).'**
  String get statsHelpAdvancedCv;

  /// No description provided for @statsHelpAdvancedWmean.
  ///
  /// In en, this message translates to:
  /// **'WMEAN – Weighted mean (requires 2 fields: values and weights).'**
  String get statsHelpAdvancedWmean;

  /// No description provided for @statsHelpAdvancedWvar.
  ///
  /// In en, this message translates to:
  /// **'WVAR – Weighted variance (population, field 0 weighted by field 1).'**
  String get statsHelpAdvancedWvar;

  /// No description provided for @statsHelpAdvancedWsd.
  ///
  /// In en, this message translates to:
  /// **'WSD – Weighted standard deviation (square root of WVAR).'**
  String get statsHelpAdvancedWsd;

  /// No description provided for @statsHelpAdvancedWcv.
  ///
  /// In en, this message translates to:
  /// **'WCV – Weighted coefficient of variation (WSD as percentage of the weighted mean).'**
  String get statsHelpAdvancedWcv;

  /// No description provided for @statsHelpFieldsDesc.
  ///
  /// In en, this message translates to:
  /// **'Each set can have multiple fields (e.g. \"Value\" and \"Weight\") with optional unit (categories Length…Power). Color (8) and icon (8), pin (always on top) / archive. Add fields when creating a set with \"Add field\" and pick a unit. Switch fields in STATS or Advanced Functions.'**
  String get statsHelpFieldsDesc;

  /// No description provided for @statsHelpWeightedMeanDesc.
  ///
  /// In en, this message translates to:
  /// **'Requires a set with at least 2 fields. Field 0 = values, field 1 = weights.\\n\\nSteps:\\n1) Create a set with 2 fields (e.g. \"Value\" and \"Weight\").\\n2) Enter values and weights separated by a semicolon, e.g. \"80;2\" (value 80 with weight 2).\\n3) After entering all data, tap WMEAN in Advanced Functions.\\n4) The app calculates: (value1 × weight1 + value2 × weight2 + ...) / (weight1 + weight2 + ...).'**
  String get statsHelpWeightedMeanDesc;

  /// No description provided for @statsHelpTip1.
  ///
  /// In en, this message translates to:
  /// **'Create multiple sets and organize them into folders (color, icon, pin, archive).'**
  String get statsHelpTip1;

  /// No description provided for @statsHelpTip2.
  ///
  /// In en, this message translates to:
  /// **'Each set can have multiple fields with units (e.g. values, weights).'**
  String get statsHelpTip2;

  /// No description provided for @statsHelpTip3.
  ///
  /// In en, this message translates to:
  /// **'A new set is created automatically on first data entry.'**
  String get statsHelpTip3;

  /// No description provided for @statsHelpTip4.
  ///
  /// In en, this message translates to:
  /// **'Data, reading order and Read values setting are saved automatically. Announcements go via voice and screen reader.'**
  String get statsHelpTip4;

  /// No description provided for @statsWeightedMean.
  ///
  /// In en, this message translates to:
  /// **'Weighted mean'**
  String get statsWeightedMean;

  /// No description provided for @statsWeightedVariance.
  ///
  /// In en, this message translates to:
  /// **'Weighted variance'**
  String get statsWeightedVariance;

  /// No description provided for @statsWeightedSd.
  ///
  /// In en, this message translates to:
  /// **'Weighted standard deviation'**
  String get statsWeightedSd;

  /// No description provided for @statsWeightedCv.
  ///
  /// In en, this message translates to:
  /// **'Weighted coefficient of variation'**
  String get statsWeightedCv;

  /// No description provided for @statsWeightedNeedsTwoFields.
  ///
  /// In en, this message translates to:
  /// **'Weighted statistics require at least 2 fields (values and weights).'**
  String get statsWeightedNeedsTwoFields;

  /// No description provided for @statsWeightedCvZeroMean.
  ///
  /// In en, this message translates to:
  /// **'Cannot calculate weighted coefficient of variation, weighted mean is zero.'**
  String get statsWeightedCvZeroMean;

  /// No description provided for @statsWeightedMissingRecord.
  ///
  /// In en, this message translates to:
  /// **'Some record has no value or weight, weighted statistic cannot be calculated.'**
  String get statsWeightedMissingRecord;

  /// No description provided for @statsWeightedNonFinite.
  ///
  /// In en, this message translates to:
  /// **'A value or weight is not a finite number, weighted statistic cannot be calculated.'**
  String get statsWeightedNonFinite;

  /// No description provided for @statsWeightedNegativeWeight.
  ///
  /// In en, this message translates to:
  /// **'Some weight is negative, weighted statistic cannot be calculated.'**
  String get statsWeightedNegativeWeight;

  /// No description provided for @statsWeightedZeroWeightSum.
  ///
  /// In en, this message translates to:
  /// **'Sum of weights is zero, weighted statistic cannot be calculated.'**
  String get statsWeightedZeroWeightSum;

  /// No description provided for @statsWeightedOverflow.
  ///
  /// In en, this message translates to:
  /// **'Overflow occurred during calculation, weighted statistic cannot be calculated.'**
  String get statsWeightedOverflow;

  /// No description provided for @backupData.
  ///
  /// In en, this message translates to:
  /// **'Backup data'**
  String get backupData;

  /// No description provided for @restoreData.
  ///
  /// In en, this message translates to:
  /// **'Restore data'**
  String get restoreData;

  /// No description provided for @backupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup created'**
  String get backupSuccess;

  /// No description provided for @restoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Data restored'**
  String get restoreSuccess;

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to restore all data from backup?'**
  String get restoreConfirm;

  /// No description provided for @numberInfo.
  ///
  /// In en, this message translates to:
  /// **'Number Info'**
  String get numberInfo;

  /// No description provided for @infoValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get infoValue;

  /// No description provided for @infoFraction.
  ///
  /// In en, this message translates to:
  /// **'Fraction'**
  String get infoFraction;

  /// No description provided for @infoDms.
  ///
  /// In en, this message translates to:
  /// **'DMS (degrees/minutes/seconds)'**
  String get infoDms;

  /// No description provided for @infoPercentage.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get infoPercentage;

  /// No description provided for @infoPrimeFactors.
  ///
  /// In en, this message translates to:
  /// **'Prime factors'**
  String get infoPrimeFactors;

  /// No description provided for @infoDivisors.
  ///
  /// In en, this message translates to:
  /// **'Divisors'**
  String get infoDivisors;

  /// No description provided for @infoRead.
  ///
  /// In en, this message translates to:
  /// **'READ ALOUD'**
  String get infoRead;

  /// No description provided for @infoNoResult.
  ///
  /// In en, this message translates to:
  /// **'Calculate a result first.'**
  String get infoNoResult;

  /// No description provided for @readResult.
  ///
  /// In en, this message translates to:
  /// **'Read result'**
  String get readResult;

  /// No description provided for @infoNotInteger.
  ///
  /// In en, this message translates to:
  /// **'Positive integers only'**
  String get infoNotInteger;

  /// No description provided for @infoNotApplicable.
  ///
  /// In en, this message translates to:
  /// **'N/A'**
  String get infoNotApplicable;

  /// No description provided for @dialogSizeSetting.
  ///
  /// In en, this message translates to:
  /// **'Dialog size'**
  String get dialogSizeSetting;

  /// No description provided for @dialogSizeCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get dialogSizeCompact;

  /// No description provided for @dialogSizeWide.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get dialogSizeWide;

  /// No description provided for @dialogSizeFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get dialogSizeFullscreen;

  /// No description provided for @voiceOn.
  ///
  /// In en, this message translates to:
  /// **'Voice on'**
  String get voiceOn;

  /// No description provided for @voiceOff.
  ///
  /// In en, this message translates to:
  /// **'Voice off'**
  String get voiceOff;

  /// No description provided for @cleared.
  ///
  /// In en, this message translates to:
  /// **'Cleared'**
  String get cleared;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @historyCleared.
  ///
  /// In en, this message translates to:
  /// **'History cleared'**
  String get historyCleared;

  /// No description provided for @historyFailedAttempt.
  ///
  /// In en, this message translates to:
  /// **'Failed attempt'**
  String get historyFailedAttempt;

  /// No description provided for @historyRestoreCalculation.
  ///
  /// In en, this message translates to:
  /// **'Restore calculation'**
  String get historyRestoreCalculation;

  /// No description provided for @historyCorrectInput.
  ///
  /// In en, this message translates to:
  /// **'Correct input'**
  String get historyCorrectInput;

  /// No description provided for @historyInsertResult.
  ///
  /// In en, this message translates to:
  /// **'Insert result'**
  String get historyInsertResult;

  /// No description provided for @historyCalculationRestored.
  ///
  /// In en, this message translates to:
  /// **'Calculation restored: {expression}. The cursor is at the end of the original input.'**
  String historyCalculationRestored(String expression);

  /// No description provided for @historyFailedInputRestored.
  ///
  /// In en, this message translates to:
  /// **'Failed input restored for correction: {expression}. The cursor is at the end of the original input.'**
  String historyFailedInputRestored(String expression);

  /// No description provided for @electricianModeCalculationSelected.
  ///
  /// In en, this message translates to:
  /// **'Current calculation: {calculation}.'**
  String electricianModeCalculationSelected(String calculation);

  /// No description provided for @electricianModeCalculationNotSelected.
  ///
  /// In en, this message translates to:
  /// **'Current calculation: {calculation}; no variant has been selected yet.'**
  String electricianModeCalculationNotSelected(String calculation);

  /// No description provided for @appIsCurrent.
  ///
  /// In en, this message translates to:
  /// **'The app is up to date.'**
  String get appIsCurrent;

  /// No description provided for @degreesUnit.
  ///
  /// In en, this message translates to:
  /// **'degrees'**
  String get degreesUnit;

  /// No description provided for @minutesUnit.
  ///
  /// In en, this message translates to:
  /// **'minutes'**
  String get minutesUnit;

  /// No description provided for @secondsUnit.
  ///
  /// In en, this message translates to:
  /// **'seconds'**
  String get secondsUnit;

  /// No description provided for @piSpoken.
  ///
  /// In en, this message translates to:
  /// **'pi'**
  String get piSpoken;

  /// No description provided for @minusWord.
  ///
  /// In en, this message translates to:
  /// **'minus'**
  String get minusWord;

  /// No description provided for @timesTenTo.
  ///
  /// In en, this message translates to:
  /// **'times ten to the'**
  String get timesTenTo;

  /// No description provided for @expressionNotUnderstood.
  ///
  /// In en, this message translates to:
  /// **'I don\'t understand the expression, please check the parentheses or signs'**
  String get expressionNotUnderstood;

  /// No description provided for @cannotDivideByZero.
  ///
  /// In en, this message translates to:
  /// **'Cannot divide by zero'**
  String get cannotDivideByZero;

  /// No description provided for @valueOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Value is outside the valid range of the function'**
  String get valueOutOfRange;

  /// No description provided for @negativeSqrtArgument.
  ///
  /// In en, this message translates to:
  /// **'Square root of a negative number is not a real number.'**
  String get negativeSqrtArgument;

  /// No description provided for @logArgumentMustBePositive.
  ///
  /// In en, this message translates to:
  /// **'Logarithm argument must be positive.'**
  String get logArgumentMustBePositive;

  /// No description provided for @logBaseInvalid.
  ///
  /// In en, this message translates to:
  /// **'Logarithm base must be positive and different from one.'**
  String get logBaseInvalid;

  /// No description provided for @argumentSeparator.
  ///
  /// In en, this message translates to:
  /// **'Argument separator'**
  String get argumentSeparator;

  /// No description provided for @asinArgumentOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Argument of asin must be between minus one and one.'**
  String get asinArgumentOutOfRange;

  /// No description provided for @acosArgumentOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Argument of acos must be between minus one and one.'**
  String get acosArgumentOutOfRange;

  /// No description provided for @calculationOverflow.
  ///
  /// In en, this message translates to:
  /// **'The result is too large.'**
  String get calculationOverflow;

  /// No description provided for @expressionSyntaxError.
  ///
  /// In en, this message translates to:
  /// **'There is a syntax error in the expression.'**
  String get expressionSyntaxError;

  /// No description provided for @unbalancedParentheses.
  ///
  /// In en, this message translates to:
  /// **'Parentheses in the expression are not balanced.'**
  String get unbalancedParentheses;

  /// No description provided for @quickMemoryInsertTitle.
  ///
  /// In en, this message translates to:
  /// **'Insert variable into expression:'**
  String get quickMemoryInsertTitle;

  /// No description provided for @memoryInsertAction.
  ///
  /// In en, this message translates to:
  /// **'Insert variable'**
  String get memoryInsertAction;

  /// No description provided for @memoryStoreAction.
  ///
  /// In en, this message translates to:
  /// **'Store value'**
  String get memoryStoreAction;

  /// No description provided for @resultIs.
  ///
  /// In en, this message translates to:
  /// **'The result is {value}'**
  String resultIs(String value);

  /// No description provided for @conversionError.
  ///
  /// In en, this message translates to:
  /// **'Conversion error'**
  String get conversionError;

  /// No description provided for @unitConverted.
  ///
  /// In en, this message translates to:
  /// **'Converted from {from} to {to}. The result is {value} {toUnit}'**
  String unitConverted(String from, String to, String value, String toUnit);

  /// No description provided for @backupError.
  ///
  /// In en, this message translates to:
  /// **'Error creating the backup'**
  String get backupError;

  /// No description provided for @restoreError.
  ///
  /// In en, this message translates to:
  /// **'Error restoring the data'**
  String get restoreError;

  /// No description provided for @decimalPlacesSet.
  ///
  /// In en, this message translates to:
  /// **'Set to {count} decimal places'**
  String decimalPlacesSet(int count);

  /// No description provided for @savedToVariable.
  ///
  /// In en, this message translates to:
  /// **'Saved to variable {name}: {value}'**
  String savedToVariable(String name, String value);

  /// Error announced when the user tries to store an expression that cannot be evaluated into memory.
  ///
  /// In en, this message translates to:
  /// **'The expression cannot be calculated, nothing was saved to memory.'**
  String get cannotStoreExpression;

  /// No description provided for @recalledFromVariable.
  ///
  /// In en, this message translates to:
  /// **'Recalled from variable {name}: {value}'**
  String recalledFromVariable(String name, String value);

  /// No description provided for @variableName.
  ///
  /// In en, this message translates to:
  /// **'Variable {name}'**
  String variableName(String name);

  /// No description provided for @selectMemory.
  ///
  /// In en, this message translates to:
  /// **'Select memory'**
  String get selectMemory;

  /// No description provided for @selectMemoryRecall.
  ///
  /// In en, this message translates to:
  /// **'Select a memory to recall'**
  String get selectMemoryRecall;

  /// No description provided for @memoryCleared.
  ///
  /// In en, this message translates to:
  /// **'Memory cleared'**
  String get memoryCleared;

  /// No description provided for @memoryClearedWithVariables.
  ///
  /// In en, this message translates to:
  /// **'Memory cleared. Cleared variables {list}.'**
  String memoryClearedWithVariables(String list);

  /// No description provided for @memoryAlreadyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Memory is already empty.'**
  String get memoryAlreadyEmpty;

  /// No description provided for @memoryClearedAll.
  ///
  /// In en, this message translates to:
  /// **'All memory variable values have been cleared.'**
  String get memoryClearedAll;

  /// No description provided for @memoryClearedSingle.
  ///
  /// In en, this message translates to:
  /// **'Cleared value of variable {name}.'**
  String memoryClearedSingle(String name);

  /// No description provided for @memoryClearedPartial.
  ///
  /// In en, this message translates to:
  /// **'Cleared values of variables {list}.'**
  String memoryClearedPartial(String list);

  /// Heading in the quick memory dialog above the variable grid.
  ///
  /// In en, this message translates to:
  /// **'Save current value to:'**
  String get quickMemorySaveTo;

  /// No description provided for @saveToVariable.
  ///
  /// In en, this message translates to:
  /// **'Save to variable {name}'**
  String saveToVariable(String name);

  /// Heading in the quick memory dialog recall step.
  ///
  /// In en, this message translates to:
  /// **'Recall variable:'**
  String get quickMemoryRecallTitle;

  /// No description provided for @recallFromVariableButton.
  ///
  /// In en, this message translates to:
  /// **'Recall from variable {name}'**
  String recallFromVariableButton(String name);

  /// No description provided for @insertVariableButton.
  ///
  /// In en, this message translates to:
  /// **'Insert variable {name}'**
  String insertVariableButton(String name);

  /// No description provided for @memoryRecallAction.
  ///
  /// In en, this message translates to:
  /// **'Recall variable'**
  String get memoryRecallAction;

  /// No description provided for @memoryOverviewAction.
  ///
  /// In en, this message translates to:
  /// **'Show variables'**
  String get memoryOverviewAction;

  /// No description provided for @memoryClearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear memory'**
  String get memoryClearAction;

  /// No description provided for @memoryOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Variables overview'**
  String get memoryOverviewTitle;

  /// No description provided for @memoryDeleteSingleAction.
  ///
  /// In en, this message translates to:
  /// **'Delete one variable'**
  String get memoryDeleteSingleAction;

  /// No description provided for @memoryDeleteSingleTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete variable {name}'**
  String memoryDeleteSingleTitle(String name);

  /// No description provided for @memoryDeleteSingleConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete variable {name} (value: {value})?'**
  String memoryDeleteSingleConfirmation(String name, String value);

  /// No description provided for @insertedValue.
  ///
  /// In en, this message translates to:
  /// **'Inserted {value}'**
  String insertedValue(String value);

  /// No description provided for @inverseResult.
  ///
  /// In en, this message translates to:
  /// **'Inverse {name} of the result'**
  String inverseResult(String name);

  /// No description provided for @resultOf.
  ///
  /// In en, this message translates to:
  /// **'{name} of the result'**
  String resultOf(String name);

  /// No description provided for @standardDisplaySet.
  ///
  /// In en, this message translates to:
  /// **'Standard display set'**
  String get standardDisplaySet;

  /// No description provided for @segment16On.
  ///
  /// In en, this message translates to:
  /// **'16-segment display on'**
  String get segment16On;

  /// No description provided for @segment7On.
  ///
  /// In en, this message translates to:
  /// **'7-segment display on'**
  String get segment7On;

  /// No description provided for @screenReaderAuto.
  ///
  /// In en, this message translates to:
  /// **'Screen reader mode: automatic'**
  String get screenReaderAuto;

  /// No description provided for @screenReaderOn.
  ///
  /// In en, this message translates to:
  /// **'Screen reader mode on'**
  String get screenReaderOn;

  /// No description provided for @screenReaderOff.
  ///
  /// In en, this message translates to:
  /// **'Screen reader mode off'**
  String get screenReaderOff;

  /// No description provided for @angleFormatDms.
  ///
  /// In en, this message translates to:
  /// **'Angle format set to degrees, minutes and seconds'**
  String get angleFormatDms;

  /// No description provided for @angleFormatDecimal.
  ///
  /// In en, this message translates to:
  /// **'Angle format set to decimal degrees'**
  String get angleFormatDecimal;

  /// No description provided for @themeSet.
  ///
  /// In en, this message translates to:
  /// **'Theme set to {mode}'**
  String themeSet(String mode);

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'system'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'dark'**
  String get themeDark;

  /// No description provided for @zoomUpperPct.
  ///
  /// In en, this message translates to:
  /// **'Upper line zoom {percent} percent'**
  String zoomUpperPct(int percent);

  /// No description provided for @zoomLowerPct.
  ///
  /// In en, this message translates to:
  /// **'Lower line zoom {percent} percent'**
  String zoomLowerPct(int percent);

  /// No description provided for @speechRatePct.
  ///
  /// In en, this message translates to:
  /// **'Speech rate {percent} percent'**
  String speechRatePct(int percent);

  /// No description provided for @volumePct.
  ///
  /// In en, this message translates to:
  /// **'Volume {percent} percent'**
  String volumePct(int percent);

  /// No description provided for @categorySelected.
  ///
  /// In en, this message translates to:
  /// **'Category {category}'**
  String categorySelected(String category);

  /// No description provided for @fromUnitSelected.
  ///
  /// In en, this message translates to:
  /// **'From unit {unit}'**
  String fromUnitSelected(String unit);

  /// No description provided for @toUnitSelected.
  ///
  /// In en, this message translates to:
  /// **'To unit {unit}'**
  String toUnitSelected(String unit);

  /// No description provided for @calcNameVoltage.
  ///
  /// In en, this message translates to:
  /// **'voltage'**
  String get calcNameVoltage;

  /// No description provided for @calcNameCurrent.
  ///
  /// In en, this message translates to:
  /// **'current'**
  String get calcNameCurrent;

  /// No description provided for @calcNameResistance.
  ///
  /// In en, this message translates to:
  /// **'resistance'**
  String get calcNameResistance;

  /// No description provided for @calcNamePower.
  ///
  /// In en, this message translates to:
  /// **'power'**
  String get calcNamePower;

  /// No description provided for @calcNameReactanceCapacitive.
  ///
  /// In en, this message translates to:
  /// **'capacitive reactance'**
  String get calcNameReactanceCapacitive;

  /// No description provided for @calcNameReactanceInductive.
  ///
  /// In en, this message translates to:
  /// **'inductive reactance'**
  String get calcNameReactanceInductive;

  /// No description provided for @calcInputVoltage.
  ///
  /// In en, this message translates to:
  /// **'current in amperes and resistance in ohms'**
  String get calcInputVoltage;

  /// No description provided for @calcInputCurrent.
  ///
  /// In en, this message translates to:
  /// **'voltage in volts and resistance in ohms'**
  String get calcInputCurrent;

  /// No description provided for @calcInputResistance.
  ///
  /// In en, this message translates to:
  /// **'voltage in volts and current in amperes'**
  String get calcInputResistance;

  /// No description provided for @calcInputPowerVoltageCurrent.
  ///
  /// In en, this message translates to:
  /// **'voltage and current'**
  String get calcInputPowerVoltageCurrent;

  /// No description provided for @calcInputPowerCurrentResistance.
  ///
  /// In en, this message translates to:
  /// **'current and resistance'**
  String get calcInputPowerCurrentResistance;

  /// No description provided for @calcInputPowerVoltageResistance.
  ///
  /// In en, this message translates to:
  /// **'voltage and resistance'**
  String get calcInputPowerVoltageResistance;

  /// No description provided for @calcInputReactanceCapacitive.
  ///
  /// In en, this message translates to:
  /// **'frequency in hertz and capacitance in microfarads'**
  String get calcInputReactanceCapacitive;

  /// No description provided for @calcInputReactanceInductive.
  ///
  /// In en, this message translates to:
  /// **'frequency in hertz and inductance in millihenries'**
  String get calcInputReactanceInductive;

  /// No description provided for @automaticIntermediateSteps.
  ///
  /// In en, this message translates to:
  /// **'Automatic intermediate steps: {status}'**
  String automaticIntermediateSteps(String status);

  /// No description provided for @automaticIntermediateStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic intermediate steps'**
  String get automaticIntermediateStepsTitle;

  /// No description provided for @automaticIntermediateStepsDescription.
  ///
  /// In en, this message translates to:
  /// **'Show intermediate steps automatically'**
  String get automaticIntermediateStepsDescription;

  /// No description provided for @calcIntro.
  ///
  /// In en, this message translates to:
  /// **'Calculate {name}. Enter {input} separated by semicolons.'**
  String calcIntro(String name, String input);

  /// No description provided for @elecResult.
  ///
  /// In en, this message translates to:
  /// **'{name} is {value} {unit}'**
  String elecResult(String name, String value, String unit);

  /// No description provided for @elecTwoValuesError.
  ///
  /// In en, this message translates to:
  /// **'Enter two values separated by semicolons.'**
  String get elecTwoValuesError;

  /// No description provided for @elecFormatError.
  ///
  /// In en, this message translates to:
  /// **'The values entered in electrical mode are not in a valid numeric format.'**
  String get elecFormatError;

  /// No description provided for @elecInvalidResult.
  ///
  /// In en, this message translates to:
  /// **'The electrical calculation result is not a valid number.'**
  String get elecInvalidResult;

  /// No description provided for @powerCalculationAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Power calculation.'**
  String get powerCalculationAnnouncement;

  /// No description provided for @powerSelectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Select power calculation'**
  String get powerSelectionTitle;

  /// No description provided for @powerInstructionVoltageCurrent.
  ///
  /// In en, this message translates to:
  /// **'Voltage and current. Enter voltage in volts and current in amperes separated by semicolons.'**
  String get powerInstructionVoltageCurrent;

  /// No description provided for @powerInstructionCurrentResistance.
  ///
  /// In en, this message translates to:
  /// **'Current and resistance. Enter current in amperes and resistance in ohms separated by semicolons.'**
  String get powerInstructionCurrentResistance;

  /// No description provided for @powerInstructionVoltageResistance.
  ///
  /// In en, this message translates to:
  /// **'Voltage and resistance. Enter voltage in volts and resistance in ohms separated by semicolons.'**
  String get powerInstructionVoltageResistance;

  /// No description provided for @powerLabelVoltageCurrent.
  ///
  /// In en, this message translates to:
  /// **'Voltage and current (U × I)'**
  String get powerLabelVoltageCurrent;

  /// No description provided for @powerLabelCurrentResistance.
  ///
  /// In en, this message translates to:
  /// **'Current and resistance (I² × R)'**
  String get powerLabelCurrentResistance;

  /// No description provided for @powerLabelVoltageResistance.
  ///
  /// In en, this message translates to:
  /// **'Voltage and resistance (U² / R)'**
  String get powerLabelVoltageResistance;

  /// No description provided for @powerFormulaVoltageCurrent.
  ///
  /// In en, this message translates to:
  /// **'P = U × I'**
  String get powerFormulaVoltageCurrent;

  /// No description provided for @powerFormulaCurrentResistance.
  ///
  /// In en, this message translates to:
  /// **'P = I² × R'**
  String get powerFormulaCurrentResistance;

  /// No description provided for @powerFormulaVoltageResistance.
  ///
  /// In en, this message translates to:
  /// **'P = U² / R'**
  String get powerFormulaVoltageResistance;

  /// No description provided for @formatDms.
  ///
  /// In en, this message translates to:
  /// **'Format set to degrees, minutes and seconds.'**
  String get formatDms;

  /// No description provided for @formatDecimalDegrees.
  ///
  /// In en, this message translates to:
  /// **'Format set to decimal degrees.'**
  String get formatDecimalDegrees;

  /// No description provided for @errorSegment.
  ///
  /// In en, this message translates to:
  /// **'ERROR'**
  String get errorSegment;

  /// No description provided for @confirmationTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirmation'**
  String get confirmationTitle;

  /// No description provided for @yesConfirmHistory.
  ///
  /// In en, this message translates to:
  /// **'Yes, confirm clearing the entire calculation history'**
  String get yesConfirmHistory;

  /// No description provided for @noCancelHistory.
  ///
  /// In en, this message translates to:
  /// **'No, cancel and keep the history'**
  String get noCancelHistory;

  /// No description provided for @precisionTitle.
  ///
  /// In en, this message translates to:
  /// **'Precision settings'**
  String get precisionTitle;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// No description provided for @newVersionSemantics.
  ///
  /// In en, this message translates to:
  /// **'A new version {version} is available. Your version is {current}.'**
  String newVersionSemantics(String version, String current);

  /// No description provided for @newVersionText.
  ///
  /// In en, this message translates to:
  /// **'A new version {version} is available.\n\nYour version: {current}'**
  String newVersionText(String version, String current);

  /// No description provided for @whatIsNew.
  ///
  /// In en, this message translates to:
  /// **'What is new:'**
  String get whatIsNew;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @showRelease.
  ///
  /// In en, this message translates to:
  /// **'Show release'**
  String get showRelease;

  /// No description provided for @cannotOpenBrowser.
  ///
  /// In en, this message translates to:
  /// **'Cannot open browser: {error}'**
  String cannotOpenBrowser(String error);

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkForUpdates;

  /// No description provided for @sectionTrigonometry.
  ///
  /// In en, this message translates to:
  /// **'Trigonometry'**
  String get sectionTrigonometry;

  /// No description provided for @sectionFunctions.
  ///
  /// In en, this message translates to:
  /// **'Functions'**
  String get sectionFunctions;

  /// No description provided for @sectionMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get sectionMemory;

  /// No description provided for @sectionDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get sectionDisplay;

  /// No description provided for @collapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get collapse;

  /// No description provided for @expand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get expand;

  /// No description provided for @convertButton.
  ///
  /// In en, this message translates to:
  /// **'CONVERT'**
  String get convertButton;

  /// No description provided for @standardDisplayLabel.
  ///
  /// In en, this message translates to:
  /// **'Standard display'**
  String get standardDisplayLabel;

  /// No description provided for @fixedDecimalLabel.
  ///
  /// In en, this message translates to:
  /// **'Display with a fixed number of decimal places'**
  String get fixedDecimalLabel;

  /// No description provided for @scientificNotationLabel.
  ///
  /// In en, this message translates to:
  /// **'Scientific notation'**
  String get scientificNotationLabel;

  /// No description provided for @engineeringNotationLabel.
  ///
  /// In en, this message translates to:
  /// **'Engineering notation'**
  String get engineeringNotationLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @fromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromLabel;

  /// No description provided for @toLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toLabel;

  /// No description provided for @segment16Name.
  ///
  /// In en, this message translates to:
  /// **'16-segment'**
  String get segment16Name;

  /// No description provided for @segment7Name.
  ///
  /// In en, this message translates to:
  /// **'7-segment'**
  String get segment7Name;

  /// No description provided for @switchDisplayType.
  ///
  /// In en, this message translates to:
  /// **'Switch display type'**
  String get switchDisplayType;

  /// No description provided for @toggleVoiceOutput.
  ///
  /// In en, this message translates to:
  /// **'Toggle voice output'**
  String get toggleVoiceOutput;

  /// No description provided for @enabledState.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get enabledState;

  /// No description provided for @disabledState.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get disabledState;

  /// No description provided for @screenReaderSection.
  ///
  /// In en, this message translates to:
  /// **'Screen reader mode'**
  String get screenReaderSection;

  /// No description provided for @screenReaderAutoLabel.
  ///
  /// In en, this message translates to:
  /// **'Automatic based on screen reader'**
  String get screenReaderAutoLabel;

  /// No description provided for @ttsEngineSettings.
  ///
  /// In en, this message translates to:
  /// **'Text-to-speech engine settings'**
  String get ttsEngineSettings;

  /// No description provided for @engineLabel.
  ///
  /// In en, this message translates to:
  /// **'Engine: {engine}'**
  String engineLabel(String engine);

  /// No description provided for @defaultEngine.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultEngine;

  /// No description provided for @openTtsSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Open system TTS settings'**
  String get openTtsSystemSettings;

  /// No description provided for @ttsSettingsButton.
  ///
  /// In en, this message translates to:
  /// **'TTS settings'**
  String get ttsSettingsButton;

  /// No description provided for @voiceSettings.
  ///
  /// In en, this message translates to:
  /// **'Voice settings'**
  String get voiceSettings;

  /// No description provided for @voiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice: {voice}'**
  String voiceLabel(String voice);

  /// No description provided for @toggleAngleFormat.
  ///
  /// In en, this message translates to:
  /// **'Toggle angle format'**
  String get toggleAngleFormat;

  /// No description provided for @themeSectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Choose app theme'**
  String get themeSectionLabel;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'App theme'**
  String get themeTitle;

  /// No description provided for @themeSystemLabel.
  ///
  /// In en, this message translates to:
  /// **'System theme'**
  String get themeSystemLabel;

  /// No description provided for @themeLightLabel.
  ///
  /// In en, this message translates to:
  /// **'Light theme'**
  String get themeLightLabel;

  /// No description provided for @themeDarkLabel.
  ///
  /// In en, this message translates to:
  /// **'Dark theme'**
  String get themeDarkLabel;

  /// No description provided for @defaultStartupMode.
  ///
  /// In en, this message translates to:
  /// **'Default mode on startup'**
  String get defaultStartupMode;

  /// No description provided for @zoomUpperControls.
  ///
  /// In en, this message translates to:
  /// **'Upper line zoom controls'**
  String get zoomUpperControls;

  /// No description provided for @zoomLowerControls.
  ///
  /// In en, this message translates to:
  /// **'Lower line zoom controls'**
  String get zoomLowerControls;

  /// No description provided for @decreaseUpperZoom.
  ///
  /// In en, this message translates to:
  /// **'Decrease upper line zoom'**
  String get decreaseUpperZoom;

  /// No description provided for @increaseUpperZoom.
  ///
  /// In en, this message translates to:
  /// **'Increase upper line zoom'**
  String get increaseUpperZoom;

  /// No description provided for @decreaseLowerZoom.
  ///
  /// In en, this message translates to:
  /// **'Decrease lower line zoom'**
  String get decreaseLowerZoom;

  /// No description provided for @increaseLowerZoom.
  ///
  /// In en, this message translates to:
  /// **'Increase lower line zoom'**
  String get increaseLowerZoom;

  /// No description provided for @zoomValuePct.
  ///
  /// In en, this message translates to:
  /// **'Zoom value: {value} %'**
  String zoomValuePct(int value);

  /// No description provided for @speechRateControls.
  ///
  /// In en, this message translates to:
  /// **'Speech rate controls'**
  String get speechRateControls;

  /// No description provided for @speechRateValue.
  ///
  /// In en, this message translates to:
  /// **'Current speech rate: {value} %'**
  String speechRateValue(int value);

  /// No description provided for @volumeControls.
  ///
  /// In en, this message translates to:
  /// **'Volume controls'**
  String get volumeControls;

  /// No description provided for @volumeValue.
  ///
  /// In en, this message translates to:
  /// **'Current volume: {value} %'**
  String volumeValue(int value);

  /// No description provided for @dataManagementSection.
  ///
  /// In en, this message translates to:
  /// **'Data backup and restore'**
  String get dataManagementSection;

  /// No description provided for @dataManagementTitle.
  ///
  /// In en, this message translates to:
  /// **'Data management'**
  String get dataManagementTitle;

  /// No description provided for @yesShort.
  ///
  /// In en, this message translates to:
  /// **'YES'**
  String get yesShort;

  /// No description provided for @noShort.
  ///
  /// In en, this message translates to:
  /// **'NO'**
  String get noShort;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @news.
  ///
  /// In en, this message translates to:
  /// **'What is new'**
  String get news;

  /// No description provided for @currencyFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From currency'**
  String get currencyFromLabel;

  /// No description provided for @currencyToLabel.
  ///
  /// In en, this message translates to:
  /// **'To currency'**
  String get currencyToLabel;

  /// No description provided for @currencyRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Rate (CZK per 1 {code})'**
  String currencyRateLabel(String code);

  /// No description provided for @currencyManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage rates'**
  String get currencyManageTitle;

  /// No description provided for @currencyManageButton.
  ///
  /// In en, this message translates to:
  /// **'MANAGE RATES'**
  String get currencyManageButton;

  /// No description provided for @currencyUpdateButton.
  ///
  /// In en, this message translates to:
  /// **'UPDATE RATES'**
  String get currencyUpdateButton;

  /// No description provided for @currencyUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating rates…'**
  String get currencyUpdating;

  /// No description provided for @currencyUpdated.
  ///
  /// In en, this message translates to:
  /// **'Rates updated'**
  String get currencyUpdated;

  /// No description provided for @currencyLastUpdate.
  ///
  /// In en, this message translates to:
  /// **'Last update: {date}'**
  String currencyLastUpdate(String date);

  /// No description provided for @currencyNoRates.
  ///
  /// In en, this message translates to:
  /// **'No rates to display.'**
  String get currencyNoRates;

  /// No description provided for @currencyOfflineError.
  ///
  /// In en, this message translates to:
  /// **'Failed to update rates. Check connection. Keeping last rates.'**
  String get currencyOfflineError;

  /// No description provided for @currencyParseError.
  ///
  /// In en, this message translates to:
  /// **'Failed to parse CNB rates.'**
  String get currencyParseError;

  /// No description provided for @currencyConverted.
  ///
  /// In en, this message translates to:
  /// **'Converted {value} {from} to {to}. Result is {result} {toUnit}. Rate {rate}'**
  String currencyConverted(String value, String from, String to, String result, String toUnit, String rate);

  /// No description provided for @currencyInvalidRate.
  ///
  /// In en, this message translates to:
  /// **'Invalid rate'**
  String get currencyInvalidRate;

  /// No description provided for @currencyCzkLocked.
  ///
  /// In en, this message translates to:
  /// **'Koruna rate is fixed at 1.00'**
  String get currencyCzkLocked;

  /// No description provided for @currencyAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add currency'**
  String get currencyAddTitle;

  /// No description provided for @currencyCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency code (e.g. EUR)'**
  String get currencyCodeLabel;

  /// No description provided for @currencyAddButton.
  ///
  /// In en, this message translates to:
  /// **'ADD'**
  String get currencyAddButton;

  /// No description provided for @currencyNameCZK.
  ///
  /// In en, this message translates to:
  /// **'Czech koruna'**
  String get currencyNameCZK;

  /// No description provided for @currencyNameEUR.
  ///
  /// In en, this message translates to:
  /// **'euro'**
  String get currencyNameEUR;

  /// No description provided for @currencyNameUSD.
  ///
  /// In en, this message translates to:
  /// **'US dollar'**
  String get currencyNameUSD;

  /// No description provided for @currencyNameGBP.
  ///
  /// In en, this message translates to:
  /// **'British pound'**
  String get currencyNameGBP;

  /// No description provided for @currencyNamePLN.
  ///
  /// In en, this message translates to:
  /// **'Polish zloty'**
  String get currencyNamePLN;

  /// No description provided for @currencyNameHUF.
  ///
  /// In en, this message translates to:
  /// **'Hungarian forint'**
  String get currencyNameHUF;

  /// No description provided for @currencyNameCHF.
  ///
  /// In en, this message translates to:
  /// **'Swiss franc'**
  String get currencyNameCHF;

  /// No description provided for @currencyNameJPY.
  ///
  /// In en, this message translates to:
  /// **'Japanese yen'**
  String get currencyNameJPY;

  /// No description provided for @currencyNameAUD.
  ///
  /// In en, this message translates to:
  /// **'Australian dollar'**
  String get currencyNameAUD;

  /// No description provided for @currencyNameBGN.
  ///
  /// In en, this message translates to:
  /// **'Bulgarian lev'**
  String get currencyNameBGN;

  /// No description provided for @currencyNameBRL.
  ///
  /// In en, this message translates to:
  /// **'Brazilian real'**
  String get currencyNameBRL;

  /// No description provided for @currencyNameCAD.
  ///
  /// In en, this message translates to:
  /// **'Canadian dollar'**
  String get currencyNameCAD;

  /// No description provided for @currencyNameCNY.
  ///
  /// In en, this message translates to:
  /// **'Chinese yuan'**
  String get currencyNameCNY;

  /// No description provided for @currencyNameDKK.
  ///
  /// In en, this message translates to:
  /// **'Danish krone'**
  String get currencyNameDKK;

  /// No description provided for @currencyNameHKD.
  ///
  /// In en, this message translates to:
  /// **'Hong Kong dollar'**
  String get currencyNameHKD;

  /// No description provided for @currencyNameIDR.
  ///
  /// In en, this message translates to:
  /// **'Indonesian rupiah'**
  String get currencyNameIDR;

  /// No description provided for @currencyNameILS.
  ///
  /// In en, this message translates to:
  /// **'Israeli new shekel'**
  String get currencyNameILS;

  /// No description provided for @currencyNameINR.
  ///
  /// In en, this message translates to:
  /// **'Indian rupee'**
  String get currencyNameINR;

  /// No description provided for @currencyNameISK.
  ///
  /// In en, this message translates to:
  /// **'Icelandic króna'**
  String get currencyNameISK;

  /// No description provided for @currencyNameKRW.
  ///
  /// In en, this message translates to:
  /// **'South Korean won'**
  String get currencyNameKRW;

  /// No description provided for @currencyNameMXN.
  ///
  /// In en, this message translates to:
  /// **'Mexican peso'**
  String get currencyNameMXN;

  /// No description provided for @currencyNameMYR.
  ///
  /// In en, this message translates to:
  /// **'Malaysian ringgit'**
  String get currencyNameMYR;

  /// No description provided for @currencyNameNOK.
  ///
  /// In en, this message translates to:
  /// **'Norwegian krone'**
  String get currencyNameNOK;

  /// No description provided for @currencyNameNZD.
  ///
  /// In en, this message translates to:
  /// **'New Zealand dollar'**
  String get currencyNameNZD;

  /// No description provided for @currencyNamePHP.
  ///
  /// In en, this message translates to:
  /// **'Philippine peso'**
  String get currencyNamePHP;

  /// No description provided for @currencyNameRON.
  ///
  /// In en, this message translates to:
  /// **'Romanian leu'**
  String get currencyNameRON;

  /// No description provided for @currencyNameSEK.
  ///
  /// In en, this message translates to:
  /// **'Swedish krona'**
  String get currencyNameSEK;

  /// No description provided for @currencyNameSGD.
  ///
  /// In en, this message translates to:
  /// **'Singapore dollar'**
  String get currencyNameSGD;

  /// No description provided for @currencyNameTHB.
  ///
  /// In en, this message translates to:
  /// **'Thai baht'**
  String get currencyNameTHB;

  /// No description provided for @currencyNameTRY.
  ///
  /// In en, this message translates to:
  /// **'Turkish lira'**
  String get currencyNameTRY;

  /// No description provided for @currencyNameXDR.
  ///
  /// In en, this message translates to:
  /// **'special drawing rights'**
  String get currencyNameXDR;

  /// No description provided for @currencyNameZAR.
  ///
  /// In en, this message translates to:
  /// **'South African rand'**
  String get currencyNameZAR;

  /// No description provided for @timeNow.
  ///
  /// In en, this message translates to:
  /// **'NOW'**
  String get timeNow;

  /// No description provided for @timeNowHint.
  ///
  /// In en, this message translates to:
  /// **'Insert current time'**
  String get timeNowHint;

  /// No description provided for @timeDiff.
  ///
  /// In en, this message translates to:
  /// **'DIFF'**
  String get timeDiff;

  /// No description provided for @timeDiffHint.
  ///
  /// In en, this message translates to:
  /// **'Difference of two times'**
  String get timeDiffHint;

  /// No description provided for @timeToSec.
  ///
  /// In en, this message translates to:
  /// **'TO SEC'**
  String get timeToSec;

  /// No description provided for @timeToHms.
  ///
  /// In en, this message translates to:
  /// **'TO HMS'**
  String get timeToHms;

  /// No description provided for @timeCurrentIs.
  ///
  /// In en, this message translates to:
  /// **'Current time is {time}'**
  String timeCurrentIs(String time);

  /// No description provided for @timeInvalidFormat.
  ///
  /// In en, this message translates to:
  /// **'Invalid time format. Use HH:MM or HH:MM:SS.'**
  String get timeInvalidFormat;

  /// No description provided for @timeResult.
  ///
  /// In en, this message translates to:
  /// **'Result is {time}'**
  String timeResult(String time);

  /// No description provided for @timeDiffResult.
  ///
  /// In en, this message translates to:
  /// **'Difference is {time}'**
  String timeDiffResult(String time);

  /// No description provided for @timeToSecResult.
  ///
  /// In en, this message translates to:
  /// **'{value} {unit} is {sec} {secUnit}'**
  String timeToSecResult(String value, String unit, String sec, String secUnit);

  /// No description provided for @timeToHmsResult.
  ///
  /// In en, this message translates to:
  /// **'{value} {unit} is {hms}'**
  String timeToHmsResult(String value, String unit, String hms);

  /// No description provided for @timeHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter time as HH:MM or HH:MM:SS. Use + or - between times. DIFF gives absolute difference. NOW inserts current time.'**
  String get timeHelp;

  /// No description provided for @expressionResultIs.
  ///
  /// In en, this message translates to:
  /// **'Expression {expression}, {result}'**
  String expressionResultIs(String expression, String result);

  /// No description provided for @announceExpressionState.
  ///
  /// In en, this message translates to:
  /// **'Announce expression: {state}'**
  String announceExpressionState(String state);

  /// No description provided for @autoReadStatsSummaryState.
  ///
  /// In en, this message translates to:
  /// **'Auto-read summary: {state}'**
  String autoReadStatsSummaryState(String state);

  /// No description provided for @autoReadStatsSummaryHint.
  ///
  /// In en, this message translates to:
  /// **'When on, opening STATS reads the full summary in the configured order plus the Tab hint'**
  String get autoReadStatsSummaryHint;

  /// No description provided for @statsNavigationHintState.
  ///
  /// In en, this message translates to:
  /// **'Stats navigation hint: {state}'**
  String statsNavigationHintState(String state);

  /// No description provided for @statsNavigationHintHint.
  ///
  /// In en, this message translates to:
  /// **'When on, opening the statistics summary also announces the Tab navigation hint'**
  String get statsNavigationHintHint;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// No description provided for @accessibilityProfile.
  ///
  /// In en, this message translates to:
  /// **'Accessibility mode'**
  String get accessibilityProfile;

  /// No description provided for @profileBlind.
  ///
  /// In en, this message translates to:
  /// **'Blind'**
  String get profileBlind;

  /// No description provided for @profileLowVision.
  ///
  /// In en, this message translates to:
  /// **'Low vision'**
  String get profileLowVision;

  /// No description provided for @selectAccessibilityLevel.
  ///
  /// In en, this message translates to:
  /// **'Select the desired accessibility level. You can change this at any time in the settings.'**
  String get selectAccessibilityLevel;

  /// No description provided for @profileSetAndSaved.
  ///
  /// In en, this message translates to:
  /// **'Accessibility mode {profile} has been set and saved.'**
  String profileSetAndSaved(String profile);

  /// No description provided for @profileStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get profileStandard;

  /// No description provided for @accessibilityProfileSection.
  ///
  /// In en, this message translates to:
  /// **'Accessibility profile'**
  String get accessibilityProfileSection;

  /// No description provided for @previewSettings.
  ///
  /// In en, this message translates to:
  /// **'Preview settings'**
  String get previewSettings;

  /// No description provided for @saveSettingsToProfile.
  ///
  /// In en, this message translates to:
  /// **'Save current settings to profile'**
  String get saveSettingsToProfile;

  /// No description provided for @activeProfile.
  ///
  /// In en, this message translates to:
  /// **'Active profile: {name}'**
  String activeProfile(String name);

  /// No description provided for @activeProfileModified.
  ///
  /// In en, this message translates to:
  /// **'Active profile: {name} – modified'**
  String activeProfileModified(String name);

  /// No description provided for @applyProfile.
  ///
  /// In en, this message translates to:
  /// **'Apply profile'**
  String get applyProfile;

  /// No description provided for @settingName.
  ///
  /// In en, this message translates to:
  /// **'{name}: now {old}, new {newValue}'**
  String settingName(String name, String old, String newValue);

  /// No description provided for @noChanges.
  ///
  /// In en, this message translates to:
  /// **'No settings to apply.'**
  String get noChanges;

  /// No description provided for @profileChangedTo.
  ///
  /// In en, this message translates to:
  /// **'Accessibility mode has been changed to {profile} and the settings have been saved.'**
  String profileChangedTo(Object profile);

  /// No description provided for @thousandGroupGapSection.
  ///
  /// In en, this message translates to:
  /// **'Digit grouping gap'**
  String get thousandGroupGapSection;

  /// No description provided for @thousandGapSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get thousandGapSmall;

  /// No description provided for @thousandGapMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get thousandGapMedium;

  /// No description provided for @thousandGapLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get thousandGapLarge;

  /// No description provided for @thousandGapSmallLabel.
  ///
  /// In en, this message translates to:
  /// **'Small gap between digit groups'**
  String get thousandGapSmallLabel;

  /// No description provided for @thousandGapMediumLabel.
  ///
  /// In en, this message translates to:
  /// **'Medium gap between digit groups'**
  String get thousandGapMediumLabel;

  /// No description provided for @thousandGapLargeLabel.
  ///
  /// In en, this message translates to:
  /// **'Large gap between digit groups'**
  String get thousandGapLargeLabel;

  /// No description provided for @thousandGapSet.
  ///
  /// In en, this message translates to:
  /// **'Digit grouping gap: {label}'**
  String thousandGapSet(Object label);

  /// No description provided for @fractionSwitchToFraction.
  ///
  /// In en, this message translates to:
  /// **'Switch to fraction'**
  String get fractionSwitchToFraction;

  /// No description provided for @fractionAnnounced.
  ///
  /// In en, this message translates to:
  /// **'Fraction {numerator} over {denominator}.'**
  String fractionAnnounced(Object numerator, Object denominator);

  /// No description provided for @decimalResultAnnounced.
  ///
  /// In en, this message translates to:
  /// **'Decimal result {value}.'**
  String decimalResultAnnounced(String value);

  /// No description provided for @fractionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Fraction not available for this result'**
  String get fractionUnavailable;

  /// No description provided for @fractionViewStateOn.
  ///
  /// In en, this message translates to:
  /// **'Result display: fraction. On'**
  String get fractionViewStateOn;

  /// No description provided for @fractionVisualOff.
  ///
  /// In en, this message translates to:
  /// **'Fraction: {fraction} · off'**
  String fractionVisualOff(String fraction);

  /// No description provided for @fractionVisualOn.
  ///
  /// In en, this message translates to:
  /// **'Fraction: {fraction} · on'**
  String fractionVisualOn(String fraction);

  /// No description provided for @fractionVisualUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Fraction: unavailable'**
  String get fractionVisualUnavailable;

  /// No description provided for @fractionBaseNumeric.
  ///
  /// In en, this message translates to:
  /// **'Result is shown numerically'**
  String get fractionBaseNumeric;

  /// No description provided for @fractionBaseExact.
  ///
  /// In en, this message translates to:
  /// **'Result is shown exactly'**
  String get fractionBaseExact;

  /// No description provided for @fractionSwitchToBaseNumeric.
  ///
  /// In en, this message translates to:
  /// **'Switch back to numeric display'**
  String get fractionSwitchToBaseNumeric;

  /// No description provided for @fractionSwitchToBaseExact.
  ///
  /// In en, this message translates to:
  /// **'Switch back to exact display'**
  String get fractionSwitchToBaseExact;

  /// No description provided for @fractionViewStateOffNumeric.
  ///
  /// In en, this message translates to:
  /// **'Fraction: off. Result is shown numerically'**
  String get fractionViewStateOffNumeric;

  /// No description provided for @fractionViewStateOffExact.
  ///
  /// In en, this message translates to:
  /// **'Fraction: off. Result is shown exactly'**
  String get fractionViewStateOffExact;

  /// No description provided for @fractionAvailableAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'A fraction {fraction} is available for this result.'**
  String fractionAvailableAnnouncement(String fraction);

  /// No description provided for @approximateFractionAnnounced.
  ///
  /// In en, this message translates to:
  /// **'Approximate fraction {numerator} over {denominator}.'**
  String approximateFractionAnnounced(Object numerator, Object denominator);

  /// No description provided for @fractionVisualOnApprox.
  ///
  /// In en, this message translates to:
  /// **'Fraction: ≈ {fraction} · on'**
  String fractionVisualOnApprox(String fraction);

  /// No description provided for @resultNotationPreferenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Default result notation'**
  String get resultNotationPreferenceTitle;

  /// No description provided for @resultNotationDecimal.
  ///
  /// In en, this message translates to:
  /// **'Decimal'**
  String get resultNotationDecimal;

  /// No description provided for @resultNotationFraction.
  ///
  /// In en, this message translates to:
  /// **'Fraction'**
  String get resultNotationFraction;

  /// No description provided for @resultNotationAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Default result notation: {notation}'**
  String resultNotationAnnouncement(String notation);

  /// No description provided for @announceFractionAvailabilityState.
  ///
  /// In en, this message translates to:
  /// **'Announce fraction availability: {state}'**
  String announceFractionAvailabilityState(String state);

  /// No description provided for @announceFractionAvailabilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Announce fraction availability'**
  String get announceFractionAvailabilityLabel;

  /// No description provided for @announceFractionAvailabilityDesc.
  ///
  /// In en, this message translates to:
  /// **'Controls whether spoken result announcements include an additional notice about an available fraction.'**
  String get announceFractionAvailabilityDesc;

  /// No description provided for @toggleAnnounceFractionAvailability.
  ///
  /// In en, this message translates to:
  /// **'Toggle announce fraction availability'**
  String get toggleAnnounceFractionAvailability;

  /// No description provided for @timeDecimalMinutes.
  ///
  /// In en, this message translates to:
  /// **'Decimal minutes'**
  String get timeDecimalMinutes;

  /// No description provided for @timeDecimalMinutesOn.
  ///
  /// In en, this message translates to:
  /// **'Decimal minutes enabled'**
  String get timeDecimalMinutesOn;

  /// No description provided for @timeDecimalMinutesOff.
  ///
  /// In en, this message translates to:
  /// **'Decimal minutes disabled'**
  String get timeDecimalMinutesOff;

  /// No description provided for @decimalComma.
  ///
  /// In en, this message translates to:
  /// **'Decimal comma'**
  String get decimalComma;

  /// No description provided for @acPowerSelectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Select AC power type'**
  String get acPowerSelectionTitle;

  /// No description provided for @acPowerLabelActive.
  ///
  /// In en, this message translates to:
  /// **'Active power P'**
  String get acPowerLabelActive;

  /// No description provided for @acPowerLabelApparent.
  ///
  /// In en, this message translates to:
  /// **'Apparent power S'**
  String get acPowerLabelApparent;

  /// No description provided for @acPowerLabelReactive.
  ///
  /// In en, this message translates to:
  /// **'Reactive power Q'**
  String get acPowerLabelReactive;

  /// No description provided for @acPowerFormulaActive.
  ///
  /// In en, this message translates to:
  /// **'P = U × I × cos φ [W]'**
  String get acPowerFormulaActive;

  /// No description provided for @acPowerFormulaApparent.
  ///
  /// In en, this message translates to:
  /// **'S = U × I [VA]'**
  String get acPowerFormulaApparent;

  /// No description provided for @acPowerFormulaReactive.
  ///
  /// In en, this message translates to:
  /// **'Q = U × I × sin φ [var]'**
  String get acPowerFormulaReactive;

  /// No description provided for @acPowerInstructionActive.
  ///
  /// In en, this message translates to:
  /// **'Active power P. Enter RMS voltage in volts, current in amperes, and angle phi in degrees, separated by semicolons.'**
  String get acPowerInstructionActive;

  /// No description provided for @acPowerInstructionApparent.
  ///
  /// In en, this message translates to:
  /// **'Apparent power S. Enter RMS voltage in volts and current in amperes, separated by a semicolon.'**
  String get acPowerInstructionApparent;

  /// No description provided for @acPowerInstructionReactive.
  ///
  /// In en, this message translates to:
  /// **'Reactive power Q. Enter RMS voltage in volts, current in amperes, and angle phi in degrees, separated by semicolons.'**
  String get acPowerInstructionReactive;

  /// No description provided for @calcNameAcActivePower.
  ///
  /// In en, this message translates to:
  /// **'Active power'**
  String get calcNameAcActivePower;

  /// No description provided for @calcNameAcApparentPower.
  ///
  /// In en, this message translates to:
  /// **'Apparent power'**
  String get calcNameAcApparentPower;

  /// No description provided for @calcNameAcReactivePower.
  ///
  /// In en, this message translates to:
  /// **'Reactive power'**
  String get calcNameAcReactivePower;

  /// No description provided for @calcInputAcActivePower.
  ///
  /// In en, this message translates to:
  /// **'voltage in volts, current in amperes, and angle phi in degrees'**
  String get calcInputAcActivePower;

  /// No description provided for @calcInputAcApparentPower.
  ///
  /// In en, this message translates to:
  /// **'voltage in volts and current in amperes'**
  String get calcInputAcApparentPower;

  /// No description provided for @calcInputAcReactivePower.
  ///
  /// In en, this message translates to:
  /// **'voltage in volts, current in amperes, and angle phi in degrees'**
  String get calcInputAcReactivePower;

  /// No description provided for @elecThreeValuesError.
  ///
  /// In en, this message translates to:
  /// **'Please enter exactly three values separated by semicolons (;).'**
  String get elecThreeValuesError;

  /// No description provided for @resistanceSelectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Resistance calculation'**
  String get resistanceSelectionTitle;

  /// No description provided for @resistanceLabelOhmLaw.
  ///
  /// In en, this message translates to:
  /// **'Resistance from voltage and current (R = U/I)'**
  String get resistanceLabelOhmLaw;

  /// No description provided for @resistanceLabelWire.
  ///
  /// In en, this message translates to:
  /// **'Wire resistance (R = ρ·l/S)'**
  String get resistanceLabelWire;

  /// No description provided for @resistanceFormulaOhmLaw.
  ///
  /// In en, this message translates to:
  /// **'R = U / I [Ω]'**
  String get resistanceFormulaOhmLaw;

  /// No description provided for @resistanceFormulaWire.
  ///
  /// In en, this message translates to:
  /// **'R = ρ × l / S [Ω]'**
  String get resistanceFormulaWire;

  /// No description provided for @resistanceInstructionOhmLaw.
  ///
  /// In en, this message translates to:
  /// **'Resistance from Ohm\'s law. Enter voltage in volts and current in amperes separated by a semicolon.'**
  String get resistanceInstructionOhmLaw;

  /// No description provided for @resistanceInstructionWire.
  ///
  /// In en, this message translates to:
  /// **'Wire resistance. Enter resistivity ρ in Ω·mm²/m, conductor length l in metres, and conductor cross-section S in mm², separated by semicolons, in the order ρ;l;S.'**
  String get resistanceInstructionWire;

  /// No description provided for @resistanceInstructionWireNatural.
  ///
  /// In en, this message translates to:
  /// **'Wire resistance. Enter resistivity ró in ohm times square millimetres per metre, conductor length el in metres and conductor cross-section es in square millimetres. Separate the individual values with a semicolon in the order resistivity, length and cross-section.'**
  String get resistanceInstructionWireNatural;

  /// No description provided for @calcNameWireResistance.
  ///
  /// In en, this message translates to:
  /// **'wire resistance'**
  String get calcNameWireResistance;

  /// No description provided for @calcInputWireResistance.
  ///
  /// In en, this message translates to:
  /// **'resistivity ρ in Ω·mm²/m, length l in metres, and cross-section S in mm²'**
  String get calcInputWireResistance;

  /// No description provided for @elecSectionZeroError.
  ///
  /// In en, this message translates to:
  /// **'Cross-section S must not be zero.'**
  String get elecSectionZeroError;

  /// No description provided for @elecWireNegativeError.
  ///
  /// In en, this message translates to:
  /// **'Resistivity, length, and cross-section must not be negative.'**
  String get elecWireNegativeError;

  /// No description provided for @electricianCurrentlySelected.
  ///
  /// In en, this message translates to:
  /// **'Currently selected: {selection}'**
  String electricianCurrentlySelected(String selection);

  /// No description provided for @electricianNothingSelectedYet.
  ///
  /// In en, this message translates to:
  /// **'No calculation method is selected yet.'**
  String get electricianNothingSelectedYet;

  /// No description provided for @electricianUseSelectedCalculation.
  ///
  /// In en, this message translates to:
  /// **'Use selected calculation'**
  String get electricianUseSelectedCalculation;

  /// No description provided for @downloadAndInstall.
  ///
  /// In en, this message translates to:
  /// **'Download and install'**
  String get downloadAndInstall;

  /// No description provided for @downloadingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Downloading update…'**
  String get downloadingUpdate;

  /// No description provided for @downloadProgressPercent.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {percent}%'**
  String downloadProgressPercent(int percent);

  /// No description provided for @verifyingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Verifying package integrity…'**
  String get verifyingUpdate;

  /// No description provided for @startingInstaller.
  ///
  /// In en, this message translates to:
  /// **'Starting system installer…'**
  String get startingInstaller;

  /// No description provided for @cancelDownload.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get cancelDownload;

  /// No description provided for @updateDownloadCancelled.
  ///
  /// In en, this message translates to:
  /// **'Update download was cancelled.'**
  String get updateDownloadCancelled;

  /// No description provided for @updateChecksumFailed.
  ///
  /// In en, this message translates to:
  /// **'Package checksum verification failed. The update was aborted for security reasons.'**
  String get updateChecksumFailed;

  /// No description provided for @updateInsufficientStorage.
  ///
  /// In en, this message translates to:
  /// **'There is not enough free storage space to download the update.'**
  String get updateInsufficientStorage;

  /// No description provided for @updateNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Failed to download the update. Please check your internet connection.'**
  String get updateNetworkError;

  /// No description provided for @updateInstallPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow app installs'**
  String get updateInstallPermissionTitle;

  /// No description provided for @updateInstallPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'To install the update, enable installing apps from this source in Android settings. Tap Open settings, turn on Allow from this source, and return to the app.'**
  String get updateInstallPermissionBody;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @updateInstallCancelled.
  ///
  /// In en, this message translates to:
  /// **'Update installation was cancelled.'**
  String get updateInstallCancelled;

  /// No description provided for @updateSignatureError.
  ///
  /// In en, this message translates to:
  /// **'The new version has a different digital signature and cannot be installed over the current version.'**
  String get updateSignatureError;

  /// No description provided for @updateInvalidVersionError.
  ///
  /// In en, this message translates to:
  /// **'The downloaded package does not have a valid newer version.'**
  String get updateInvalidVersionError;

  /// No description provided for @updateInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Update installation failed.'**
  String get updateInstallFailed;

  /// No description provided for @updateDownloadTimeout.
  ///
  /// In en, this message translates to:
  /// **'The update download timed out. Please check your internet connection.'**
  String get updateDownloadTimeout;

  /// No description provided for @updateConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost during the update download.'**
  String get updateConnectionLost;

  /// No description provided for @updateHttpError.
  ///
  /// In en, this message translates to:
  /// **'The server returned an error while downloading the update.'**
  String get updateHttpError;

  /// No description provided for @updateWriteError.
  ///
  /// In en, this message translates to:
  /// **'Failed to write the update file to storage.'**
  String get updateWriteError;

  /// No description provided for @updateInvalidSize.
  ///
  /// In en, this message translates to:
  /// **'The downloaded update file has an invalid size.'**
  String get updateInvalidSize;

  /// No description provided for @financialSimpleLabel.
  ///
  /// In en, this message translates to:
  /// **'Simple interest'**
  String get financialSimpleLabel;

  /// No description provided for @financialCompoundLabel.
  ///
  /// In en, this message translates to:
  /// **'Compound interest'**
  String get financialCompoundLabel;

  /// No description provided for @financialSimpleSelected.
  ///
  /// In en, this message translates to:
  /// **'Simple interest selected.'**
  String get financialSimpleSelected;

  /// No description provided for @financialCompoundSelected.
  ///
  /// In en, this message translates to:
  /// **'Compound interest selected.'**
  String get financialCompoundSelected;

  /// No description provided for @financialInputHint.
  ///
  /// In en, this message translates to:
  /// **'Order: principal;tax(%);interest(%);years — e.g. 10000;15;5;3'**
  String get financialInputHint;

  /// No description provided for @financialResultSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple interest. Final amount is {amount}.'**
  String financialResultSimple(String amount);

  /// No description provided for @financialResultCompound.
  ///
  /// In en, this message translates to:
  /// **'Compound interest. Final amount is {amount}.'**
  String financialResultCompound(String amount);

  /// No description provided for @financialErrorInvalidFormat.
  ///
  /// In en, this message translates to:
  /// **'Enter 4 values separated by semicolons: principal;tax(%);interest(%);years.'**
  String get financialErrorInvalidFormat;

  /// No description provided for @financialErrorInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'All entered values must be valid numbers.'**
  String get financialErrorInvalidNumber;

  /// No description provided for @financialErrorNonFinite.
  ///
  /// In en, this message translates to:
  /// **'Values must be finite numbers.'**
  String get financialErrorNonFinite;

  /// No description provided for @financialErrorNegativePrincipal.
  ///
  /// In en, this message translates to:
  /// **'Initial principal must not be negative.'**
  String get financialErrorNegativePrincipal;

  /// No description provided for @financialErrorTaxOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Interest tax must be between 0 and 100 percent.'**
  String get financialErrorTaxOutOfRange;

  /// No description provided for @financialErrorNegativeInterest.
  ///
  /// In en, this message translates to:
  /// **'Annual interest rate must not be negative.'**
  String get financialErrorNegativeInterest;

  /// No description provided for @financialErrorYearsNotInteger.
  ///
  /// In en, this message translates to:
  /// **'Number of years must be a whole number.'**
  String get financialErrorYearsNotInteger;

  /// No description provided for @financialErrorNegativeYears.
  ///
  /// In en, this message translates to:
  /// **'Number of years must not be negative.'**
  String get financialErrorNegativeYears;

  /// No description provided for @financialErrorOverflow.
  ///
  /// In en, this message translates to:
  /// **'Result exceeds the allowed numeric range.'**
  String get financialErrorOverflow;

  /// No description provided for @financialHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Financial mode help'**
  String get financialHelpTitle;

  /// No description provided for @financialHelpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Financial mode help'**
  String get financialHelpTooltip;

  /// No description provided for @financialWizardTooltip.
  ///
  /// In en, this message translates to:
  /// **'Financial calculator wizard'**
  String get financialWizardTooltip;

  /// No description provided for @financialWizardTitle.
  ///
  /// In en, this message translates to:
  /// **'Financial calculator wizard'**
  String get financialWizardTitle;

  /// No description provided for @financialWizardStepHeader.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 5'**
  String financialWizardStepHeader(int step);

  /// No description provided for @financialWizardStepAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 5. {title}'**
  String financialWizardStepAnnouncement(int step, String title);

  /// No description provided for @financialWizardStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Interest method'**
  String get financialWizardStep1Title;

  /// No description provided for @financialWizardStep1Help.
  ///
  /// In en, this message translates to:
  /// **'Choose whether to calculate simple or compound interest.'**
  String get financialWizardStep1Help;

  /// No description provided for @financialWizardStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Initial principal'**
  String get financialWizardStep2Title;

  /// No description provided for @financialWizardStep2Help.
  ///
  /// In en, this message translates to:
  /// **'Enter a non-negative initial principal.'**
  String get financialWizardStep2Help;

  /// No description provided for @financialWizardStep2Label.
  ///
  /// In en, this message translates to:
  /// **'Initial principal (K0)'**
  String get financialWizardStep2Label;

  /// No description provided for @financialWizardStep2Hint.
  ///
  /// In en, this message translates to:
  /// **'E.g. 10000'**
  String get financialWizardStep2Hint;

  /// No description provided for @financialWizardStep2Helper.
  ///
  /// In en, this message translates to:
  /// **'Format: K0;d;u;n'**
  String get financialWizardStep2Helper;

  /// No description provided for @financialWizardStep3Title.
  ///
  /// In en, this message translates to:
  /// **'Interest tax'**
  String get financialWizardStep3Title;

  /// No description provided for @financialWizardStep3Help.
  ///
  /// In en, this message translates to:
  /// **'Enter the interest tax in percent.'**
  String get financialWizardStep3Help;

  /// No description provided for @financialWizardStep3Label.
  ///
  /// In en, this message translates to:
  /// **'Interest tax (d, %)'**
  String get financialWizardStep3Label;

  /// No description provided for @financialWizardStep3Hint.
  ///
  /// In en, this message translates to:
  /// **'0 to 100'**
  String get financialWizardStep3Hint;

  /// No description provided for @financialWizardStep3Helper.
  ///
  /// In en, this message translates to:
  /// **'Allowed range: 0–100%'**
  String get financialWizardStep3Helper;

  /// No description provided for @financialWizardStep4Title.
  ///
  /// In en, this message translates to:
  /// **'Annual interest rate'**
  String get financialWizardStep4Title;

  /// No description provided for @financialWizardStep4Help.
  ///
  /// In en, this message translates to:
  /// **'Enter the annual interest rate in percent.'**
  String get financialWizardStep4Help;

  /// No description provided for @financialWizardStep4Label.
  ///
  /// In en, this message translates to:
  /// **'Annual interest rate (u, %)'**
  String get financialWizardStep4Label;

  /// No description provided for @financialWizardStep4Hint.
  ///
  /// In en, this message translates to:
  /// **'E.g. 5'**
  String get financialWizardStep4Hint;

  /// No description provided for @financialWizardStep4Helper.
  ///
  /// In en, this message translates to:
  /// **'Formula: r = (u / 100) × (1 - d / 100)'**
  String get financialWizardStep4Helper;

  /// No description provided for @financialWizardStep5Title.
  ///
  /// In en, this message translates to:
  /// **'Number of years'**
  String get financialWizardStep5Title;

  /// No description provided for @financialWizardStep5Help.
  ///
  /// In en, this message translates to:
  /// **'Enter the number of whole years.'**
  String get financialWizardStep5Help;

  /// No description provided for @financialWizardStep5Label.
  ///
  /// In en, this message translates to:
  /// **'Number of years (n)'**
  String get financialWizardStep5Label;

  /// No description provided for @financialWizardStep5Hint.
  ///
  /// In en, this message translates to:
  /// **'E.g. 3'**
  String get financialWizardStep5Hint;

  /// No description provided for @financialWizardStep5Helper.
  ///
  /// In en, this message translates to:
  /// **'Non-negative whole number'**
  String get financialWizardStep5Helper;

  /// No description provided for @financialWizardNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get financialWizardNext;

  /// No description provided for @financialWizardBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get financialWizardBack;

  /// No description provided for @financialWizardCalculate.
  ///
  /// In en, this message translates to:
  /// **'Calculate'**
  String get financialWizardCalculate;

  /// No description provided for @financialWizardCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get financialWizardCancel;

  /// No description provided for @financialWizardPrefilledCurrent.
  ///
  /// In en, this message translates to:
  /// **'Prefilled from the current calculation.'**
  String get financialWizardPrefilledCurrent;

  /// No description provided for @financialWizardPrefilledHistory.
  ///
  /// In en, this message translates to:
  /// **'Prefilled from history.'**
  String get financialWizardPrefilledHistory;

  /// No description provided for @financialWizardEmpty.
  ///
  /// In en, this message translates to:
  /// **'The inputs are empty; please fill them in.'**
  String get financialWizardEmpty;

  /// No description provided for @financialWizardCancelled.
  ///
  /// In en, this message translates to:
  /// **'Wizard cancelled; the calculation is unchanged.'**
  String get financialWizardCancelled;

  /// No description provided for @financialWizardSubmitError.
  ///
  /// In en, this message translates to:
  /// **'Could not perform the calculation. Check the entered values.'**
  String get financialWizardSubmitError;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['cs', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'cs': return AppLocalizationsCs();
    case 'en': return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
