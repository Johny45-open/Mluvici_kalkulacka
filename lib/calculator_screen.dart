part of 'main.dart';

class CalculatorScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode) onThemeModeChanged;
  static bool skipNetworkUpdatesForTest = false;
  @visibleForTesting
  static Future<bool> Function()? mockSaveProfilesErrorForTest;

  const CalculatorScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

/// Z1-dokončení: důvod vypnutí režimu ovládání výrazu. Určuje, zda smí
/// první stisk šipky/Home/End po návratu primárního fokusu režim znovu
/// aktivovat (`traversal`), nebo je vyžadován výslovný tap na displej
/// (`dialog`). `none` = režim aktivní nebo výchozí stav. Není zdrojem
/// pozice kurzoru (tou zůstává `_cursorPosition`).
enum _ExpressionControlOffReason { none, traversal, dialog }

/// Cíl příštího stisku zlomkového přepínače (jediný autoritativní zdroj pro
/// popisek, přístupný stav i hlas; žádná část UI cíl neodhaduje samostatně).
/// - fraction: po stisku se ukáže zlomek.
/// - numeric: po stisku se ukáže desetinná numerika.
/// - surd: po stisku se ukáže exaktní surd tvar základu.
enum _FractionTargetKind { fraction, numeric, surd }

class _TransientAnnouncementController extends ChangeNotifier {
  static const Duration _lifetime = Duration(seconds: 5);

  Timer? _timer;
  int _generation = 0;
  String? _message;
  bool _disposed = false;

  String? get message => _message;

  void publish(String message) {
    if (_disposed || message.isEmpty) return;

    final generation = ++_generation;
    _timer?.cancel();
    _timer = null;
    _message = null;
    notifyListeners();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || generation != _generation) return;
      _message = message;
      notifyListeners();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_disposed || generation != _generation) return;
        _timer = Timer(_lifetime, () => _expire(generation));
      });
    });
  }

  void clear() {
    if (_disposed) return;
    _generation++;
    _timer?.cancel();
    _timer = null;
    if (_message == null) return;
    _message = null;
    notifyListeners();
  }

  void _expire(int generation) {
    if (_disposed || generation != _generation) return;
    _timer = null;
    _message = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}

Widget _buildTransientAnnouncementRegion(
  _TransientAnnouncementController controller, {
  required Key semanticsKey,
}) {
  return ListenableBuilder(
    key: ValueKey<Object>(semanticsKey),
    listenable: controller,
    builder: (context, _) {
      final message = controller.message;
      if (message == null) {
        return const SizedBox(width: 1, height: 1);
      }
      return Semantics(
        key: semanticsKey,
        container: true,
        liveRegion: true,
        label: message,
        excludeSemantics: true,
        child: const SizedBox(width: 1, height: 1),
      );
    },
  );
}

class _DialogAnnouncementRegion extends StatefulWidget {
  const _DialogAnnouncementRegion({
    required this.parent,
    this.announceWhenOpened,
  });

  final _CalculatorScreenState parent;
  final String? announceWhenOpened;

  /// Výchozí klíč živého uzlu oblasti. Centrálně ji přidává
  /// `showAppDialog` do každé dialogové trasy, takže ho sdílí všechny
  /// dialogy; při hledání v testech se proto musí omezit na kontext
  /// konkrétního dialogu.
  static const Key defaultSemanticsKey = ValueKey<String>(
    'dialog_announcement_live_region',
  );

  @override
  State<_DialogAnnouncementRegion> createState() =>
      _DialogAnnouncementRegionState();
}

class _DialogAnnouncementRegionState extends State<_DialogAnnouncementRegion> {
  final _TransientAnnouncementController _announcementController =
      _TransientAnnouncementController();

  late final void Function(String) _publisher = _announcementController.publish;
  ModalRoute<dynamic>? _route;
  Animation<double>? _routeAnimation;
  bool _openingAnnouncementSent = false;

  void _handleRouteStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _openingAnnouncementSent) return;
    _openingAnnouncementSent = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _route?.isCurrent != true) return;
      final message = widget.announceWhenOpened;
      if (message != null && message.isNotEmpty) {
        unawaited(
          widget.parent.announceEvent(
            message,
            category: SpeechCategory.actionConfirm,
          ),
        );
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.announceWhenOpened == null ||
        widget.announceWhenOpened!.isEmpty) {
      return;
    }
    final route = ModalRoute.of(context);
    if (identical(route, _route)) return;
    _routeAnimation?.removeStatusListener(_handleRouteStatus);
    _route = route;
    _routeAnimation = route?.animation;
    _routeAnimation?.addStatusListener(_handleRouteStatus);
    if (_routeAnimation?.status == AnimationStatus.completed) {
      _handleRouteStatus(AnimationStatus.completed);
    }
  }

  @override
  void initState() {
    super.initState();
    widget.parent._registerDialogAnnouncementPublisher(this, _publisher);
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_handleRouteStatus);
    widget.parent._unregisterDialogAnnouncementPublisher(this);
    _announcementController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _buildTransientAnnouncementRegion(
      _announcementController,
      semanticsKey: _DialogAnnouncementRegion.defaultSemanticsKey,
    );
  }
}

/// Kombinace známých veličin pro výpočet stejnosměrného výkonu (PWR_P).
enum _ElectricianPowerCombination {
  voltageCurrent, // P = U × I (zadáno: napětí;proud)
  currentResistance, // P = I² × R (zadáno: proud;odpor)
  voltageResistance, // P = U² / R (zadáno: napětí;odpor)
}

/// Druh jednofázového střídavého výkonu (AC_PWR).
enum _ElectricianAcPowerType {
  active, // P = U × I × cos φ [W] (zadáno: U;I;φ)
  apparent, // S = U × I [VA] (zadáno: U;I)
  reactive, // Q = U × I × sin φ [var] (zadáno: U;I;φ)
}

/// Způsob výpočtu odporu (OHM_R).
enum _ElectricianResistanceType {
  ohmLaw, // R = U / I [Ω] (zadáno: U;I)
  wire, // R = ρ × l / S [Ω] (zadáno: ρ;l;S)
}

class _CalculatorScreenState extends State<CalculatorScreen>
    with WidgetsBindingObserver {
  static const int _kKeypadColumns = 4;
  static const int _kKeypadReferenceRows = 7;
  static const int _kKeypadCellCount = _kKeypadColumns * _kKeypadReferenceRows;
  static const double _kLandscapeTabletBreakpoint = 760;
  static const double _kLandscapeTabletShortestSide = 480;
  bool? _androidPlatformOverrideForTest;

  /// Maximální počet opakování v dialogu počtu vložení (M+ dlouhý stisk).
  /// Chrání před neúměrnou dávkou záznamů (překlep typu 1000000 by jinak
  /// synchronně zablokoval UI a nafoukl perzistovaná data). 1000 je
  /// velkorysé pro legitimní hromadné vkládání (typicky desítky) a drží
  /// jednu dávku hluboko pod prahem zrcadlení do SharedPreferences.
  static const int kMaxStatsRepeatCount = 1000;

  /// Jediné autoritativní úložiště verze aplikace (formát
  /// 'version+buildNumber' z PackageInfo). Notifier, aby se již otevřený
  /// dialog Nastavení přístupnosti překreslil po dokončení async načtení.
  /// Počáteční '' = ještě nenačteno (žádný odhad, žádné hardcoded číslo).
  final ValueNotifier<String> _appVersionNotifier = ValueNotifier<String>('');
  String get _currentAppVersion => _appVersionNotifier.value;
  static const MethodChannel _accessibilityChannel = MethodChannel(
    'com.example.mluvici_kalkulacka/accessibility',
  );
  static const EventChannel _accessibilityEventsChannel = EventChannel(
    'com.example.mluvici_kalkulacka/accessibility_events',
  );

  final FlutterTts tts = FlutterTts();
  final FocusNode _mainFocusNode = FocusNode();

  /// Režim ovládání výrazu (Z1): zda smějí fyzické šipky/Home/End měnit
  /// [_cursorPosition]. NENÍ druhým zdrojem pozice kurzoru — pouze brána
  /// klávesového handleru. Platí společně s
  /// `_mainFocusNode.hasPrimaryFocus` (samotné `hasFocus` by pouštělo šipky
  /// i při fokusovaném potomkovi, např. tlačítku klávesnice). Výchozí `true`
  /// odpovídá počátečnímu `_mainFocusNode.requestFocus()` ve
  /// [_initPrimaryFocus]; explicitní aktivace je vyžadována až po každé
  /// deaktivaci (odchod primárního fokusu, otevření dialogu, ztráta
  /// přístupného fokusu proxy). Listener režim nikdy sám nezapíná.
  bool _expressionControlActive = true;

  /// Z1-dokončení: proč je režim momentálně vypnutý (viz
  /// [_ExpressionControlOffReason]). Diagnostická hodnota; samotnou
  /// reaktivaci řídí [_dialogDepth] spolu s primárním fokusem (viz
  /// [_tryReactivateExpressionControl]).
  _ExpressionControlOffReason _expressionControlOffReason =
      _ExpressionControlOffReason.none;

  /// Z1-reaktivace-po-dialogu: počet právě otevřených dialogů (vnořené se
  /// sčítají). Dokud je > 0, nesmí žádná klávesa obejít dialog ani armovat
  /// ovládání výrazu za ním; reaktivace je možná až po úplném zavření
  /// (spolu s obnoveným primárním fokusem, viz [_tryReactivateExpressionControl]).
  /// Není zdrojem pravdy o fokusu ani kurzoru — pouze strážce.
  int _dialogDepth = 0;
  late final FocusNode _readingOrderFocusNode = FocusNode(
    debugLabel: 'readingOrderButton',
  );

  /// Skrytá accessibility proxy vstupního výrazu (stabilní BUILD spike:
  /// proxy je ve stromě vždy, i při prázdném výrazu).
  /// Jediný standardní textový prvek displeje: při editaci publikuje slovní
  /// podobu `display`; sémantické selection pozice se mapují na zdrojový
  /// `_cursorPosition`. Při prázdném výrazu nese wrapper hodnotu prázdného
  /// stavu ("Prázdno"). Vizuál zůstává `CustomDotMatrixDisplay` s `_` markerem.
  /// Controller je POUZE derivace `display`/`_cursorPosition` (viz
  /// [_syncA11yProxy]), nikdy zdroj pravdy. Proxy si nikdy sama nebere
  /// input focus (`autofocus: false`); `readOnly: true`
  /// brání otevření softwarové klávesnice (`_shouldCreateInputConnection`).
  /// `canRequestFocus` zůstává záměrně true — s false by `RenderEditable`
  /// nikdy nepublikoval `onSetSelection` (ověřeno v SDK).
  ///
  /// Z6: `skipTraversal: false` — vstupní řádek je skutečnou zastávkou
  /// klávesnicového traversálu (Tab/Shift+Tab) ještě PŘED výsledkem.
  /// Důvod (oprava NVDA): NVDA na Windows sleduje klávesnicový fokus přes
  /// UIA stav `focused`; uzel, který Flutterův traversál přeskakuje, nemůže
  /// zaměření získat, a NVDA proto při Tab-navigaci přeskakovalo horní
  /// vstupní řádek a dosahovalo pouze na výsledek. Při získání fokusu
  /// `RenderEditable` sám publikuje skutečné `isFocused` i akci
  /// `onSetSelection` (ověřeno v SDK — `rendering/editable.dart`), takže
  /// žádný fokusový stav se nepředstírá. Pohyb virtuálního kurzoru NVDA
  /// v Browse Mode fokusový uzel nemění — obrys ani `focused` se tím
  /// nespustí. Vzor zrcadlí [_resultFocusNode] (Z5).
  final TextEditingController _displayA11yController = TextEditingController();
  late final FocusNode _displayA11yFocusNode = FocusNode(
    debugLabel: 'displayA11yProxy',
    skipTraversal: false,
  );

  /// Z5: klávesnicový fokus dolního výsledkového řádku (Tab/Shift+Tab).
  /// Dlouhodobě spravovaný uzel (stejně jako [_mainFocusNode]): `skipTraversal`
  /// záměrně false, aby byl výsledek dosažitelný Tabem; `canRequestFocus`
  /// true, aby šel fokusovat. Žádný `autofocus` — počáteční fokus drží
  /// [_mainFocusNode]. Vlastní `onKeyEvent` NENÍ: události propadnou
  /// kořenovému [_handleKeyboardInput] (předek), viz [_buildResultA11yNode].
  final FocusNode _resultFocusNode = FocusNode(
    debugLabel: 'resultDisplay',
    skipTraversal: false,
    canRequestFocus: true,
  );

  /// Z5: zda má [_resultFocusNode] právě klávesnicový fokus. Zdroj pravdy je
  /// fokusový strom (`onFocusChange`); tato hodnota pouze řídí publikaci
  /// `focused:` na existujícím sémantickém uzlu výsledku a viditelnou
  /// indikaci (viz [_buildResultA11yNode]).
  bool _resultHasFocus = false;

  /// Zda je naplánován post-frame sync proxy (ochrana před frontou duplicit).
  bool _a11ySyncScheduled = false;
  int _a11yProxySelectionOffset = 0;

  void _returnFocusToKeyboard() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted && _mainFocusNode.hasFocus == false) {
        _mainFocusNode.requestFocus();
      }
    });
  }

  /// Z1: odchod primárního fokusu z [_mainFocusNode] vypíná režim ovládání
  /// výrazu. Pouze vypíná, nikdy nezapíná (opětovné zapnutí patří výhradně
  /// aktivační cestě displeje nebo reaktivaci šipkou). Návrat fokusu
  /// z dialogu proto režim sám neaktivuje. Listener čte čerstvý
  /// `FocusManager.instance.primaryFocus` při každém oznámení — reaguje
  /// tedy na změnu primárního fokusu, nikoli pouze na `hasFocus` (to je
  /// pravdivé i pro předka fokusovaného potomka). Dialogový důvod se zde
  /// nikdy nepřepisuje traversálovým (`showAppDialog` jej nastavil dřív,
  /// než route přesune fokus do dialogu). Registrováno v [initState],
  /// odregistrováno v [dispose].
  void _handlePrimaryFocusChanged() {
    if (!mounted) return;
    if (FocusManager.instance.primaryFocus == _mainFocusNode) return;
    if (!_expressionControlActive) return;
    _expressionControlActive = false;
    if (_expressionControlOffReason != _ExpressionControlOffReason.dialog) {
      _expressionControlOffReason = _ExpressionControlOffReason.traversal;
    }
  }

  String display = '';
  // Poslední výraz, který byl úspěšně vyhodnocen. Po stisku „=“ je display
  // prázdný a obsahuje pouze výsledek, ale mezivýpočty stále potřebují zdrojový
  // výraz se závorkami.
  String _lastCalculatedExpression = '';
  int _cursorPosition = 0;
  String _lastResult = '0.';
  // Exaktní částečně odmocněný výsledek (např. √72 -> 6√2) jako vedlejší
  // prezentační metadata. _lastResult zůstává VŽDY numerický string a je
  // zdrojem pravdy pro výpočty, historii i ANS. _lastExactKey říká, ke
  // kterému _lastResult exact patří — všechny ostatní výpočetní cesty mění
  // _lastResult, takže zastaralý exact se klíčem automaticky zneplatní
  // a není potřeba nulovat ho na desítkách míst.
  CalcValue? _lastExact;
  String _lastExactKey = '';
  // Vrací text skutečně zobrazený na výsledkovém displeji: exaktní surd
  // či racionální tvar, pokud patří k aktuálnímu výsledku (klíč + generace),
  // jinak numerický _lastResult. Přesnost se nikdy neodvozuje parsováním
  // numerického řetězce.
  String get _numericDisplayResult {
    if (_lastResult.isEmpty) return '0.';
    if (!_usePeriodicNotation &&
        _lastResult.contains('(') &&
        _lastNumericValue != null &&
        _lastNumericValue!.isFinite) {
      return _formatNumberSmart(_lastNumericValue!);
    }
    return _lastResult;
  }

  String get _displayedResultString {
    final exact = _lastExact;
    if (_isLastExactValid && _lastResult.isNotEmpty) {
      if (exact is SurdValue) return formatSurd(exact);
      final r = _validRationalNonTrivial;
      if (r != null &&
          _globalResultNotationPreference ==
              ResultNotationPreference.fraction) {
        return r.toDisplayString();
      }
    }
    return _numericDisplayResult;
  }

  // Aktivní reprezentace výsledku mimo zlomkový pohled podle skutečně
  // zvoleného ResultDisplayMode. Jediná mode-aware pravda pro displej
  // i hlas: text -> exaktní tvar pokud validní, auto -> exaktní tvar pokud
  // validní, segment -> vždy numerika. Nemění _lastResult/_lastNumericValue/
  // _lastExact/_lastExactKey, nic nepřepočítává, neřeší TTS ani focus.
  // Fraction view má vyšší prioritu a řeší se v místě použití.
  // Vynucené desetinné (override false při platném RationalValue) základ
  // obchází ve vykreslovací cestě — nikdy zde.
  String _activeResultString() {
    if (display.isNotEmpty && _pendingResultString != null) {
      return _pendingResultString!;
    }
    if (display.isNotEmpty && _lastValidPendingString != null) {
      return _lastValidPendingString!;
    }
    switch (_globalResultDisplayMode) {
      case ResultDisplayMode.text:
        return _displayedResultString;
      case ResultDisplayMode.auto:
        if (_isSurdValid || _validRationalNonTrivial != null) {
          return _displayedResultString;
        }
        return _numericDisplayResult;
      case ResultDisplayMode.segment:
        return _numericDisplayResult;
    }
  }

  // Platnost exaktních metadat: vyžaduje shodu klíče i generace výsledku.
  // Samotný řetězec nestačí — dva různé výpočty (např. 1/3 racionálně
  // a 0.3333333333 numericky) mohou vytvořit stejný _lastResult.
  bool get _isLastExactValid =>
      _lastExact != null &&
      _lastExactKey == _lastResult &&
      _lastExactGeneration == _resultGeneration;

  bool get _isSurdValid =>
      _isLastExactValid && _lastExact is SurdValue && _lastResult.isNotEmpty;

  // Platný přesný racionální výsledek pro matematiku (ANS, paměť).
  // Bez ohledu na zobrazovací způsobilost (plain-numeric) — matematika
  // není závislá na formátu displeje.
  Rational? get _validRational =>
      (_isLastExactValid && _lastExact is RationalValue)
      ? (_lastExact as RationalValue).value
      : null;

  // Platný netriviální racionální tvar pro zobrazení (d != 1, plain-numeric
  // kontext). Triviální n/1 (včetně 0/1) není zlomek a vrací null.
  Rational? get _validRationalNonTrivial {
    final r = _validRational;
    if (r == null) return null;
    if (!_lastResultIsPlainNumeric) return null;
    if (r.denominator == BigInt.one) return null;
    return r;
  }

  // Čistě prezentační helper: říká, zda se právě teď (bez zlomkového
  // překryvu) zobrazuje exaktní surd tvar v režimu text/auto. Kopíruje
  // podmínku _activeResultString()/_displayedResultString pro surd,
  // nic nepřepočítává, nemění _lastResult/_lastExact/_lastExactKey.
  // Záměrně pouze surd: racionální základ se v text/auto sice ukazuje jako
  // n/d automaticky, ale popisek přepínače se ve všech větvích odvozuje
  // od cíle příštího stisku (_fractionTargetKindAfterNextPress), nikdy
  // odsud. Tato funkce nikdy nerozhoduje o cíli akce.
  bool get _fractionBaseIsExact {
    if (_globalResultDisplayMode != ResultDisplayMode.text &&
        _globalResultDisplayMode != ResultDisplayMode.auto) {
      return false;
    }
    return _isSurdValid;
  }

  // Stack pozic '(' vložených tlačítkem NEG (±) – pro auto-uzavření
  final List<int> _pendingNegOpens = [];
  CalculatorMode _currentMode = CalculatorMode.scientific;
  CalculatorMode _defaultMode = CalculatorMode.scientific;
  List<int> _modeUsageCounts = List<int>.filled(
    CalculatorMode.values.length,
    0,
  );
  int _totalModeSwitches = 0;
  String? _lastSeenNewsVersion;
  int? _lastSuggestedMode;

  bool _updateDialogShown = false;

  /// Výsledek runtime kontroly shody Dart ↔ `BuildConfig.DIST_CHANNEL`.
  ///
  /// [DistRuntimeCheck.unavailable] = kanál `dist_info` ještě neodpověděl
  /// (nebo neexistuje, např. mimo Android) – pak platí compile-time hodnota.
  /// [DistRuntimeCheck.mismatch] = konfigurační rozpor, aplikace se musí
  /// chovat jako `disabled` (viz [_updaterProvider]).
  DistRuntimeCheck _distRuntimeCheck = DistRuntimeCheck.unavailable;
  bool _isDegreeMode = true;
  List<StatsSummarySection> _statsSummaryOrder = [
    StatsSummarySection.header,
    StatsSummarySection.dataValues,
    StatsSummarySection.computed,
  ];
  // Výchozí pořadí = pořadí enumu (vážené položky pohromadě na konci).
  // normalizeStatsComputedOrder zajistí úplnost i při přidání položek.
  List<StatsComputedItem> _statsComputedOrder = normalizeStatsComputedOrder(
    const [],
  );
  StatsDisplayConfig _statsDisplayConfig = StatsDisplayConfig.defaults();
  final bool _sayWelcome = true;
  bool _welcomeAnnounced = false;
  bool _welcomeInProgress = false;
  final Completer<void> _welcomeFinished = Completer<void>();
  final Completer<bool> _ttsReady = Completer<bool>();
  // Dokončeno po načtení globálů + profilů (před stats/TTS). Startup draft
  // smí číst runtime stav teprve po tomto markeru, nikdy dřív.
  final Completer<void> _configLoaded = Completer<void>();
  void _markConfigLoaded() {
    if (!_configLoaded.isCompleted) _configLoaded.complete();
  }

  // Serializace TTS operací na sdílené instanci FlutterTts. Každá operace
  // čeká na dokončení předchozí, takže speak/stop/settings nikdy neprobíhají
  // souběžně. Přerušení (stop + speak) je atomické: běží v rámci jednoho
  // _ttsRun volání.
  Future<void> _ttsLock = Future.value();

  Future<R> _ttsRun<R>(Future<R> Function() action) async {
    await _ttsLock;
    final release = Completer<void>();
    _ttsLock = release.future;
    try {
      return await action();
    } finally {
      release.complete();
    }
  }

  Future<void> get _waitForTtsReady async {
    if (_ttsReady.isCompleted) return;
    try {
      final ready = await _ttsReady.future.timeout(const Duration(seconds: 5));
      if (!ready) {
        debugPrint('TTS initialization failed — engine may not be ready.');
      }
    } catch (_) {
      debugPrint('TTS readiness timeout — engine may not be ready.');
    }
  }

  // --- Per-profile accessibility (nový model) ---
  String _activeProfileId = 'standard';
  List<AccessibilityProfile> _profiles = [];
  bool _profilesLoaded = false;

  // --- Globální nastavení (nezávislé na profilu) ---
  // Result display mode and fraction announcements are part of GlobalSettings;
  // profiles never read or write them (except for one-time migration).
  ResultNotationPreference _globalResultNotationPreference =
      ResultNotationPreference.decimal;
  GlobalSettings _globalSettings = GlobalSettings.defaults();
  bool _globalSettingsReady = false;

  // Serializace zápisů globálního nastavení: každý zápis čeká na předchozí,
  // takže starší snapshot nikdy nepřepíše novější volbu. Revize roste při
  // každé optimistické aktualizaci a umožňuje rollback pouze tehdy, když
  // selhávající změna nebyla mezitím předběhnuta novější volbou.
  Future<void> _globalPersistTail = Future.value();
  int _globalSettingsRevision = 0;

  ResultDisplayMode get _globalResultDisplayMode =>
      _globalSettings.resultDisplayMode;
  bool get _globalAnnounceFractionAvailability =>
      _globalSettings.announceFractionAvailability;
  bool get _announceFractionAvailability =>
      _globalSettings.announceFractionAvailability;

  void setGlobalAnnounceFractionAvailability(bool v) {
    if (_globalSettings.announceFractionAvailability == v) return;
    unawaited(
      _updateGlobalSettingsWith(
        (s) => s.copyWith(announceFractionAvailability: v),
      ),
    );
  }

  void setAnnounceFractionAvailabilityForTest(bool v) {
    setGlobalAnnounceFractionAvailability(v);
  }

  bool get announceFractionAvailabilityForTest =>
      _globalAnnounceFractionAvailability;

  ResultNotationPreference get _resultNotationPreference =>
      _globalResultNotationPreference;

  void setGlobalResultNotationPreference(ResultNotationPreference p) {
    if (_globalResultNotationPreference == p) return;
    setState(() => _globalResultNotationPreference = p);
    unawaited(_saveGlobalSettings());
  }

  String _resultNotationPreferenceName(ResultNotationPreference p) {
    switch (p) {
      case ResultNotationPreference.decimal:
        return _s('Desetinně', 'Decimal');
      case ResultNotationPreference.fraction:
        return _s('Zlomkem', 'Fraction');
    }
  }

  void setResultNotationPreferenceForTest(ResultNotationPreference p) {
    setGlobalResultNotationPreference(p);
  }

  ResultNotationPreference get resultNotationPreferenceForTest =>
      _globalResultNotationPreference;
  // Legacy persistovaný údaj (persistence/contract/UI zachováno pro zpětnou
  // kompatibilitu). Není zdrojem pravdy pro aktivní renderer — aktivní
  // vykreslování historie řídí výhradně _globalResultDisplayMode.
  HistoryExactFormat _historyExactFormat = HistoryExactFormat.numeric;

  // --- Editing draft (oddělení aktivace × editace) ---
  String? _editingProfileId;
  AccessibilityProfile? _editingDraft;
  AccessibilitySettings? _editingPreviewSnapshot;

  // Editing getters (pro UI / testy)
  AccessibilityProfile? get editingProfile => _editingDraft;
  String? get editingProfileId => _editingProfileId;

  // Aktivní nastavení – jediný zdroj pravdy (s preview když se edituje aktivní)
  AccessibilitySettings get activeAccessibilitySettings {
    if (_editingDraft != null && _editingProfileId == _activeProfileId) {
      return _editingDraft!.settings;
    }
    final p = _getActiveAccessibilityProfile();
    return p.settings;
  }

  // Bezpečné rozlišení aktivního profilu (s fallbackem)
  AccessibilityProfile _getActiveAccessibilityProfile() {
    for (final p in _profiles) {
      if (p.id == _activeProfileId) return p;
    }
    if (_profiles.isNotEmpty) return _profiles.first;
    try {
      final defaults = _defaultAccessibilityProfiles();
      for (final p in defaults) {
        if (p.id == _activeProfileId) return p;
      }
      if (defaults.isNotEmpty) return defaults.first;
    } catch (_) {}
    return _fallbackStandardProfile();
  }

  // Aktualizace nastavení aktivního profilu – jediný zápisový bod (zachován pro rychlé toggly mimo editor)
  // Pokud je otevřen draft aktivního profilu, přesměruje se do draftu aby nevznikla desynchronizace
  void updateActiveAccessibilitySettings(
    AccessibilitySettings Function(AccessibilitySettings current) update,
  ) {
    if (!_globalSettingsReady) return;
    if (_editingDraft != null && _editingProfileId == _activeProfileId) {
      updateEditingSettings(update);
      return;
    }
    final idx = _profiles.indexWhere((p) => p.id == _activeProfileId);
    if (idx == -1) return;
    final current = _profiles[idx].settings;
    final updated = update(current);
    // deep copy ochrana je v copyWith
    setState(() {
      _profiles[idx] = _profiles[idx].copyWith(settings: updated);
    });
    _applyProfileSettingsToRuntime(updated);
    _saveProfilesV2();
  }

  void _applyProfileSettingsToRuntime(AccessibilitySettings updated) {
    _dialogFontScaleNotifier.value = updated.dialogFontScale;
  }

  Future<bool> _persistGlobalSettings(GlobalSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    final json = settings.toJson()..remove('themeMode');
    return prefs.setString('globalSettingsV3', jsonEncode(json));
  }

  /// Zařadí zápis snapshotu na konec fronty. Ve frontě se zapíše nejprve
  /// `globalSettingsV3` a teprve poté (pokud se motiv změnil oproti
  /// `previous`) samostatný klíč motivu přes callback – obě části jsou
  /// serializované vůči ostatním zápisům, takže pořadí dokončení odpovídá
  /// pořadí volání.
  Future<bool> _enqueueGlobalSettingsWrite(
    GlobalSettings snapshot,
    GlobalSettings previous,
  ) {
    final task = _globalPersistTail.then((_) async {
      if (!await _persistGlobalSettings(snapshot)) return false;
      if (snapshot.themeMode != previous.themeMode) {
        await widget.onThemeModeChanged(snapshot.themeMode);
      }
      return true;
    });
    _globalPersistTail = task.then((_) {}, onError: (_) {});
    return task;
  }

  Future<bool> _updateGlobalSettings(GlobalSettings updated) async {
    if (!_globalSettingsReady || !_isValidGlobalSettings(updated)) return false;
    final previous = _globalSettings;
    final revision = ++_globalSettingsRevision;
    // Optimistická aktualizace: UI (i runtime TTS) reflektuje volbu ihned,
    // bez čekání na SharedPreferences. Persist běží serializovaně ve frontě.
    if (mounted) {
      setState(() => _globalSettings = updated);
    } else {
      _globalSettings = updated;
    }
    _applyGlobalSettingsToRuntime(updated, previous: previous);
    try {
      if (!await _enqueueGlobalSettingsWrite(updated, previous)) {
        throw StateError('Unable to persist global settings.');
      }
      return true;
    } catch (error) {
      debugPrint('Global settings save failed: $error');
      if (revision != _globalSettingsRevision) {
        // Novější volba už mezitím převzala stav i frontu – její zápis
        // dokončí uložení správné hodnoty. Rollback by ji přepsal starou.
        return true;
      }
      // Vrátíme poslední úspěšně známý stav (paměť, runtime i úložiště)
      // a chyba se ohlásí uživateli právě jednou (centrální kanál).
      if (mounted) {
        setState(() => _globalSettings = previous);
      } else {
        _globalSettings = previous;
      }
      _applyGlobalSettingsToRuntime(previous, previous: updated);
      try {
        await _enqueueGlobalSettingsWrite(previous, updated);
      } catch (rollbackError) {
        debugPrint('Global settings rollback failed: $rollbackError');
      }
      unawaited(
        announceEvent(
          _s(
            'Nastavení se nepodařilo uložit. Změna byla vrácena zpět.',
            'Settings could not be saved. The change was reverted.',
          ),
          category: SpeechCategory.settings,
          interruptCurrentSpeech: true,
        ),
      );
      return false;
    }
  }

  /// Updater-forma: nová hodnota se spočítá z **aktuálního** stavu
  /// v okamžiku volání (včetně předchozí optimistické změny), takže dvě
  /// rychlé změny různých polí se nesmažou navzájem ze zastaralého
  /// snapshotu zachyceného při build.
  Future<bool> _updateGlobalSettingsWith(
    GlobalSettings Function(GlobalSettings current) update,
  ) => _updateGlobalSettings(update(_globalSettings));

  bool _isValidGlobalSettings(GlobalSettings settings) =>
      settings.speechRate.isFinite &&
      settings.speechRate >= 0.1 &&
      settings.speechRate <= 1.0 &&
      settings.speechVolume.isFinite &&
      settings.speechVolume >= 0.0 &&
      settings.speechVolume <= 1.0;

  void _applyGlobalSettingsToRuntime(
    GlobalSettings updated, {
    GlobalSettings? previous,
  }) {
    final prev = previous;
    if (prev == null || updated.screenReaderMode != prev.screenReaderMode) {
      unawaited(_refreshAccessibilityState());
    }
    if (prev == null || updated.speechRate != prev.speechRate) {
      unawaited(
        _ttsRun(() => tts.setSpeechRate(updated.speechRate)).catchError((e) {
          debugPrint('TTS setSpeechRate Error: $e');
        }),
      );
    }
    if (prev == null || updated.speechVolume != prev.speechVolume) {
      unawaited(
        _ttsRun(() => tts.setVolume(updated.speechVolume)).catchError((e) {
          debugPrint('TTS setVolume Error: $e');
        }),
      );
    }
    if (prev == null || updated.ttsEngine != prev.ttsEngine) {
      if (!Platform.isWindows && updated.ttsEngine != null) {
        unawaited(
          _ttsRun(() => tts.setEngine(updated.ttsEngine!)).catchError((e) {
            debugPrint('TTS setEngine Error: $e');
          }),
        );
      }
    }
    if (prev == null || updated.ttsVoice != prev.ttsVoice) {
      if (updated.ttsVoice != null) {
        unawaited(
          _ttsRun(() => tts.setVoice(updated.ttsVoice!)).catchError((e) {
            debugPrint('TTS setVoice Error: $e');
          }),
        );
      } else if (prev == null || prev.ttsVoice != null) {
        unawaited(_ttsRun(() => tts.clearVoice()));
      }
    }
  }

  // === Editing draft API – 8 operací ===

  bool startEditingProfile(String id) {
    if (!_profilesLoaded || !_globalSettingsReady) {
      debugPrint('startEditingProfile: profiles not loaded yet, id=$id');
      _showAccessibleSnackBar(
        _s(
          'Profily se ještě načítají, zkuste to znovu.',
          'Profiles are still loading, please try again.',
        ),
      );
      return false;
    }
    final idx = _profiles.indexWhere((p) => p.id == id);
    if (idx == -1) {
      debugPrint('startEditingProfile: id not found: $id');
      _showAccessibleSnackBar(
        _s('Profil $id neexistuje.', 'Profile $id does not exist.'),
      );
      return false;
    }
    final src = _profiles[idx];
    _editingProfileId = src.id;
    _editingDraft = src.copyWith();
    if (src.id == _activeProfileId) {
      _editingPreviewSnapshot = src.settings.copyWith();
    } else {
      _editingPreviewSnapshot = null;
    }
    if (mounted) setState(() {});
    return true;
  }

  void updateEditingSettings(
    AccessibilitySettings Function(AccessibilitySettings current) update,
  ) {
    if (_editingDraft == null || _editingProfileId == null) return;
    final prevDraftSettings = _editingDraft!.settings;
    final updated = update(prevDraftSettings);
    _editingDraft = _editingDraft!.copyWith(settings: updated);
    if (_editingProfileId == _activeProfileId) {
      _applyProfileSettingsToRuntime(updated);
      if (mounted) setState(() {});
    } else {
      if (mounted) setState(() {});
    }
  }

  Future<bool> saveEditingProfile() async {
    if (!_globalSettingsReady) return false;
    if (_editingDraft == null || _editingProfileId == null) {
      debugPrint('saveEditingProfile: no draft');
      return false;
    }
    final idx = _profiles.indexWhere((p) => p.id == _editingProfileId);
    if (idx == -1) {
      debugPrint('saveEditingProfile: id not found: $_editingProfileId');
      _showAccessibleSnackBar(
        _s(
          'Uložení selhalo – profil neexistuje.',
          'Save failed – profile does not exist.',
        ),
      );
      return false;
    }
    if (_profiles[idx].id != _editingProfileId) {
      debugPrint('saveEditingProfile: id mismatch');
      _showAccessibleSnackBar(
        _s(
          'Uložení selhalo – nesoulad profilu.',
          'Save failed – profile mismatch.',
        ),
      );
      return false;
    }
    final savedId = _editingProfileId!;
    final wasActive = savedId == _activeProfileId;
    final oldProfile = _profiles[idx];
    setState(() {
      _profiles[idx] = _editingDraft!;
    });
    final success = await _saveProfilesV2();
    if (!success) {
      setState(() {
        _profiles[idx] = oldProfile;
      });
      debugPrint('saveEditingProfile: SharedPreferences save failed');
      return false;
    }
    if (wasActive) {
      _applyProfileSettingsToRuntime(_editingDraft!.settings);
      _applyActiveProfileToState();
    }
    _editingDraft = null;
    _editingProfileId = null;
    _editingPreviewSnapshot = null;
    if (mounted) setState(() {});
    return true;
  }

  void discardEditingProfile() {
    if (_editingProfileId == _activeProfileId &&
        _editingPreviewSnapshot != null) {
      _applyProfileSettingsToRuntime(_editingPreviewSnapshot!);
      _dialogFontScaleNotifier.value = _editingPreviewSnapshot!.dialogFontScale;
      if (mounted) setState(() {});
    }
    _editingDraft = null;
    _editingProfileId = null;
    _editingPreviewSnapshot = null;
    if (mounted) setState(() {});
  }

  Future<void> renameProfile(String id, String newName) async {
    if (!_globalSettingsReady) return;
    final idx = _profiles.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    if (_profiles[idx].isBuiltIn) return;
    if (newName.trim().isEmpty) return;
    setState(
      () => _profiles[idx] = _profiles[idx].copyWith(name: newName.trim()),
    );
    await _saveProfilesV2();
    if (mounted) setState(() {});
  }

  Future<void> resetProfile(String id) async {
    if (!_globalSettingsReady) return;
    final idx = _profiles.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    if (_editingProfileId == id && _editingDraft != null) {
      AccessibilitySettings defaults;
      if (id == 'blind') {
        defaults = AccessibilitySettings.defaultsBlind();
      } else if (id == 'lowvision') {
        defaults = AccessibilitySettings.defaultsLowVision();
      } else if (id == 'standard') {
        defaults = AccessibilitySettings.defaultsStandard();
      } else {
        defaults = AccessibilitySettings.defaultsStandard();
      }
      _editingDraft = _editingDraft!.copyWith(settings: defaults.copyWith());
      if (id == _activeProfileId) {
        _applyProfileSettingsToRuntime(defaults);
      }
      // Snapshot zůstává původní před editací – Cancel vrátí původní stav (dokumentováno).
      // Save po resetu uloží defaults. Runtime již odpovídá draftu (defaults).
      if (mounted) setState(() {});
      return;
    }
    AccessibilitySettings defaults;
    if (id == 'blind') {
      defaults = AccessibilitySettings.defaultsBlind();
    } else if (id == 'lowvision') {
      defaults = AccessibilitySettings.defaultsLowVision();
    } else if (id == 'standard') {
      defaults = AccessibilitySettings.defaultsStandard();
    } else {
      defaults = AccessibilitySettings.defaultsStandard();
    }
    if (id == _activeProfileId) {
      updateActiveAccessibilitySettings((_) => defaults.copyWith());
    } else {
      setState(
        () => _profiles[idx] = _profiles[idx].copyWith(
          settings: defaults.copyWith(),
        ),
      );
      await _saveProfilesV2();
      if (mounted) setState(() {});
    }
  }

  void _applyActiveProfileToState() {
    final s = activeAccessibilitySettings;
    _dialogFontScaleNotifier.value = s.dialogFontScale;
  }

  // Read-only aliasy pro minimalizaci diffu (všechna čtení zůstanou funkční)
  AccessibilityType get _accessibilityType =>
      activeAccessibilitySettings.accessibilityType;
  ScreenReaderMode get _screenReaderMode => _globalSettings.screenReaderMode;
  double get _fontSizeMultiplier =>
      activeAccessibilitySettings.fontSizeMultiplier;
  double get _keyboardFontScale => _fontSizeMultiplier;
  double get _dotMatrixZoom => activeAccessibilitySettings.dotMatrixZoom;
  double get _resultZoom => activeAccessibilitySettings.resultZoom;
  ThousandGroupGap get _thousandGroupGap =>
      activeAccessibilitySettings.thousandGroupGap;
  double _thousandGroupGapBase() {
    switch (_thousandGroupGap) {
      case ThousandGroupGap.small:
        return 1.5;
      case ThousandGroupGap.medium:
        return 3.0;
      case ThousandGroupGap.large:
        return 6.0;
    }
  }

  double get _overlineThickness =>
      activeAccessibilitySettings.overlineThickness;
  double get _overlineHeight => activeAccessibilitySettings.overlineHeight;
  bool get _alignInputLeft => activeAccessibilitySettings.alignInputLeft;
  double get _dialogFontScale => activeAccessibilitySettings.dialogFontScale;
  late final ValueNotifier<double> _dialogFontScaleNotifier =
      ValueNotifier<double>(1.0);
  double get _speechRate => _globalSettings.speechRate;
  double get _speechVolume => _globalSettings.speechVolume;
  String? get _ttsEngine => _globalSettings.ttsEngine;
  Map<String, String>? get _ttsVoice => _globalSettings.ttsVoice;
  String? get _ttsVoiceName => _globalSettings.ttsVoiceName;
  int? get _inverseFormatPreference =>
      activeAccessibilitySettings.inverseFormatPreference;
  bool get _useSixteenSegment => activeAccessibilitySettings.useSixteenSegment;
  // Globál je jediný zdroj pravdy — profilová hodnota se ignoruje.
  ResultDisplayMode get _resultDisplayMode => _globalResultDisplayMode;

  void setGlobalResultDisplayMode(ResultDisplayMode m) {
    if (_globalSettings.resultDisplayMode == m) return;
    unawaited(
      _updateGlobalSettingsWith((s) => s.copyWith(resultDisplayMode: m)),
    );
  }

  void setHistoryExactFormat(HistoryExactFormat f) {
    if (_historyExactFormat == f) return;
    setState(() => _historyExactFormat = f);
    unawaited(_saveGlobalSettings());
  }

  String _resultDisplayModeName(ResultDisplayMode m) {
    switch (m) {
      case ResultDisplayMode.segment:
        return _s('Segmentový', 'Segment');
      case ResultDisplayMode.text:
        return _s('Matematický text', 'Math text');
      case ResultDisplayMode.auto:
        return _s('Automatický', 'Automatic');
    }
  }

  String _historyExactFormatName(HistoryExactFormat f) {
    switch (f) {
      case HistoryExactFormat.numeric:
        return _s('Číselně', 'Numeric');
      case HistoryExactFormat.exact:
        return _s('Exaktně (6√2)', 'Exact (6√2)');
    }
  }

  /// Jednotné přístupné oznámení: čtečka -> Semantics kanál, jinak vlastní TTS.
  /// Nikdy obojí (prevence duplicit na TalkBacku/NVDA).
  /// Tenká obálka nad [announceEvent] pro zpětnou kompatibilitu.
  void _announceCollapsibleSectionToggle(String title, bool expanded) {
    unawaited(
      announceEvent(
        _s(
          '$title, ${expanded ? "rozbaleno" : "sbaleno"}.',
          '$title, ${expanded ? "expanded" : "collapsed"}.',
        ),
        category: SpeechCategory.actionConfirm,
        interruptCurrentSpeech: true,
      ),
    );
  }

  void say(String message, [BuildContext? ctx]) {
    if (message.isEmpty || !mounted) return;
    unawaited(announceEvent(message, category: SpeechCategory.actionConfirm));
  }

  bool get _announceExpression =>
      activeAccessibilitySettings.announceExpression;
  bool get _showIntermediateStepsAutomatically =>
      _globalSettings.showIntermediateStepsAutomatically;
  bool get _readStatsMemoryValues =>
      activeAccessibilitySettings.readStatsMemoryValues;
  bool get _autoReadStatsSummary =>
      activeAccessibilitySettings.autoReadStatsSummary;
  bool get _showStatsNavigationHint =>
      activeAccessibilitySettings.showStatsNavigationHint;
  DialogSize get _dialogSize => activeAccessibilitySettings.dialogSize;
  bool get ttsEnabled => _globalSettings.ttsEnabled;
  // pro zpětnou kompatibilitu s testy / starým voláním setteru
  set _keyboardFontScale(double v) => updateActiveAccessibilitySettings(
    (s) => s.copyWith(fontSizeMultiplier: v),
  );

  /// Detekce čtečky (R5): null = UNKNOWN (ještě neproběhla detekce).
  /// Při UNKNOWN se vlastní TTS nespouští, aby nemohlo dojít k double-speech.
  bool? _accessibleNavigation;
  int _srRefreshSeq = 0;
  bool? _lastMqAccessibleNavigation;
  StreamSubscription<bool>? _accessibilityEventsSubscription;

  /// Dedikovaný oznamovací liveRegion (primární kanál při aktivní čtečce
  /// na Androidu; fallback na Windows).
  final _TransientAnnouncementController _globalAnnouncementController =
      _TransientAnnouncementController();
  Timer? _modeAnnouncementTimer;

  /// Fokusové uzly čipů přepínače režimů. Sémantika chipu má
  /// `excludeSemantics`, takže framework příznak `focused` od potomků
  /// nepřebírá – musíme ho svázat s uzlem ručně. Bez toho čtečka vidí
  /// „není zaměřený“, i když na chipu skutečně fokus je. Stejný vzor jako
  /// u [_displayA11yFocusNode]: listener pouze překreslí, hodnotu fokusu
  /// framework čte z uzlu – nic se nepředstírá.
  final Map<CalculatorMode, FocusNode> _modeChipFocusNodes = {
    for (final mode in CalculatorMode.values)
      mode: FocusNode(debugLabel: 'modeChip-${mode.name}'),
  };

  /// Odložená tichá aktualizace kurzů ČNB (2 s po startu). Držíme referenci,
  /// aby šla při zániku widgetu zrušit – jinak po dispose zůstane viset
  /// nedokončený časovač (ve widget testech kvůli tomu padají invarianty,
  /// v produkci by si pamatoval neživý widget).
  Timer? _currencyUpdateTimer;

  /// Poslední publikované oznámení bez ohledu na kanál (i pro testy).
  String _lastPublishedAnnouncement = '';

  /// Počet publikování Semantics kanálem (Z3-krok 0, pouze pro testy).
  /// Inkrementuje se při každém zveřejnění v [_publishSemanticsAnnouncement],
  /// včetně opakovaného zveřejnění stejného textu. Nemá vliv na výběr
  /// kanálu, obsah zpráv ani chování čtečky — měří publikování na straně
  /// aplikace, nikoli skutečný počet vyslovení NVDA/TalkBack.
  int _publishedAnnouncementCount = 0;

  /// Zásobník oznamovacích oblastí právě otevřených dialogů.
  /// Poslední prvek = nejvýše otevřený (aktivní) dialog. Otevření vnořeného
  /// dialogu ho přidá na vrchol, jeho zavření ho podle identity odebere a
  /// vrátí se rodičovský dialog; po zavření posledního dialogu je zásobník
  /// prázdný a oznámení jde do globální oblasti (viz
  /// [_publishSemanticsAnnouncement]).
  final List<({Object owner, void Function(String) publish})>
  _dialogAnnouncementStack = [];

  bool _scientificFunctionsPage = false;
  List<String> _quickAccessFunctions = ['SIN', 'x²', '√', 'π', 'e'];
  static const List<String> _quickAccessCandidates = [
    'SIN',
    'COS',
    'TAN',
    'ASIN',
    'ACOS',
    'ATAN',
    '√',
    '∛',
    'ⁿ√',
    '!',
    'x²',
    'x³',
    '^',
    'LOG',
    'LN',
    'π',
    'e',
    'DMS',
    '°→\'',
    '\'→°',
    '°→RAD',
    'RAD→°',
    '1/x',
    'ANS',
  ];
  final _TransientAnnouncementController _scientificAnnouncementController =
      _TransientAnnouncementController();

  DisplayFormat _displayFormat = DisplayFormat.standard;

  // Vývojářský režim (skrytý)
  bool _devModeEnabled = false;
  bool _devAutoDiagnosticEnabled = false;
  int _devDiagnosticDurationMs = 700;
  String? _devPinCode;
  int _devTapCount = 0;
  Timer? _devTapTimer;
  int _devPinFails = 0;
  DateTime? _devPinLockUntil;
  bool _devAutoDiagShown = false;

  double _responsiveScale(BuildContext context) {
    final shortest = MediaQuery.of(context).size.shortestSide;
    final s = shortest / 360.0;
    // Horní mez 1.15 (dříve 1.7): na desktopovém okně je nejmenší strana
    // VÝŠKA okna (685+), takže starý clamp 1.7 inflated rám displeje
    // (margin 8*s + padding 8*s + border + název 12*s + mezera 4*s ≈ 93 log)
    // nad skutečný slot displeje ≈ 92,5 log -> availableH ≈ 0 a obsah
    // displeje (bodová mřížka + segmentový výsledek) se nevykreslil.
    // Telefony se stranou <= 414 dp (414/360 = 1.15) zůstávají beze změny.
    return s.clamp(1.0, 1.15);
  }

  void _scheduleInputAutoscroll() {
    if (!_alignInputLeft) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollControllerH.hasClients) return;
      final pos = _scrollControllerH.position;
      if (pos.maxScrollExtent <= 0) return;
      // Scroll to cursor position proportionally; if cursor at end -> maxExtent
      // For visual thousands grouping we use a gap-aware estimate so that
      // extra spacing between digit groups shifts the target correctly.
      final totalLen = display.length + 1; // +1 for cursor marker
      double progress;
      if (_cursorPosition == display.length) {
        progress = 1.0;
      } else {
        // Estimate visual width proportion accounting for thousand gaps.
        final gaps = computeThousandGapIndicesForDisplay(display);
        final gapsBeforeCursor = gaps.where((g) => g < _cursorPosition).length;
        final totalGaps = gaps.length;
        // Each gap adds extra visual width: approximate as 0.6 of a char
        // width for the default (medium) gap (calibrated for base 3.0);
        // scale linearly with the selected group-gap base.
        final gapWeight = 0.6 * _thousandGroupGapBase() / 3.0;
        final visualCursor = _cursorPosition + gapsBeforeCursor * gapWeight;
        final visualTotal = totalLen + totalGaps * gapWeight;
        progress = visualTotal == 0 ? 1.0 : visualCursor / visualTotal;
      }
      final target = (pos.maxScrollExtent * progress).clamp(
        0.0,
        pos.maxScrollExtent,
      );
      // Prefer maxExtent when cursor at end for typical typing
      final finalTarget = _cursorPosition == display.length
          ? pos.maxScrollExtent
          : target;
      if ((pos.pixels - finalTarget).abs() > 1) {
        _scrollControllerH.animateTo(
          finalTarget,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool get _usePeriodicNotation =>
      activeAccessibilitySettings.usePeriodicNotation;
  int _precision = 2;
  double? _lastNumericValue;

  /// Průběžný výsledek aktuálního (nepotvrzeného) výrazu zobrazený na
  /// dolním displeji bez stisku „=“. Nikdy nepřepíše _lastResult, ANS ani
  /// exaktní metadata. null = žádný platný průběžný výsledek.
  String? _pendingResultString;

  /// Mluvená podoba [_pendingResultString] pro Semantics.value výsledku.
  String? _pendingResultSpeech;

  /// Naposledy úspěšně vypočtený průběžný výsledek. Používá se jako fallback,
  /// když je výraz dočasně neúplný (např. „2+“), aby dolní řádek neskočil zpět
  /// k _lastResult (např. „0.“) uprostřed psaní.
  String? _lastValidPendingString;
  // Monotónní generace výsledku: razítko platnosti _lastExact a zlomkového
  // override. NENÍ zdrojem hodnoty — hodnota žije v _lastExact, resp.
  // v _lastNumericValue. Každý zápis nového výsledku/chyby/vymazání generaci
  // inkrementuje; čistě formátová změna (dialog přesnosti) ji nemění a pouze
  // překlíčuje _lastExactKey.
  int _resultGeneration = 0;
  int _lastExactGeneration = -1;
  // Kompletní hlasová podoba posledního elektrotechnického výsledku.
  // Generace brání použití po chybě, vymazání nebo obnovení zadání.
  String? _electricianResultSpeech;
  int _electricianResultSpeechGeneration = -1;
  FinancialMethod _selectedFinancialMethod = FinancialMethod.compound;
  String? _financialResultSpeech;
  int _financialResultSpeechGeneration = -1;
  // --- Prezentační zlomkový náhled (DEC <-> a/b) ---
  // Čistě prezentační stav: _fractionOverride nikdy nepřepisuje _lastResult,
  // _lastNumericValue, ANS, historii ani exact metadata. Význam:
  // null = řídit se základem režimu (segment vždy desetinně, text/auto
  // ukazují platný netriviální RationalValue jako n/d), true = vynutit
  // zlomek, false = vynutit desetinné. Zastaralý override (jiný klíč nebo
  // generace výsledku) se chová jako null — samotné false bez platného
  // klíče nikdy nevynucuje zastaralou reprezentaci.
  // _fractionViewKey + _fractionViewGeneration vážou override ke konkrétnímu
  // výsledku, takže jakýkoliv nový výsledek záměr automaticky zneplatní.
  bool? _fractionOverride;
  String _fractionViewKey = '';
  int _fractionViewGeneration = -1;
  bool _mixedFractionView = false;
  String _mixedFractionViewKey = '';
  int _mixedFractionViewGeneration = -1;
  // Stavový příznak způsobilosti: true pouze pro běžný numerický výsledek
  // (basic/scientific, standardní formát, bez DMS/jednotek/měny/času).
  // Nikdy se neodvozuje parsováním textu _lastResult.
  bool _lastResultIsPlainNumeric = false;
  bool _lastResultIsApproxFractionStat = false;
  bool _lastResultIsApproxStatFraction = false;

  /// Nový (nestatistický) výsledek ruší příznaky přibližného zlomku ze
  /// statistiky (MEAN/WMEAN). Bez tohoto volání by příznaky přežily na
  /// dalším výsledku (stale flag): zlomek by byl chybně způsobilý u měny,
  /// DMS, převodů či procent (tam, kde se záměrně nastavuje jen
  /// _lastResultIsPlainNumeric = false) a _fractionString by prefixoval
  /// pozdější výsledky znakem „≈“. Volá se vždy vedle zápisu
  /// _lastResultIsPlainNumeric mimo statistický blok; ten si příznaky
  /// nastavuje sám podle přesnosti výpočtu.
  void _invalidateApproxStatFractionFlags() {
    _lastResultIsApproxFractionStat = false;
    _lastResultIsApproxStatFraction = false;
  }

  ElectricianCalculation _selectedElectricianCalculation =
      ElectricianCalculation.resistance;

  /// Výchozí volba se nastavuje před oznámením; null zůstává dostupné pro
  /// bezpečné obnovení historického záznamu bez varianty.
  _ElectricianPowerCombination? _electricianPowerCombination;

  /// Výchozí volba střídavého výkonu; historie bez varianty nastaví null.
  _ElectricianAcPowerType? _electricianAcPowerType;

  /// Výchozí způsob výpočtu odporu. Null zůstává pro nejednoznačnou historii.
  _ElectricianResistanceType? _electricianResistanceType;

  // --- Měnový režim ---
  Map<String, double> _currencyRates = {
    'CZK': 1.0,
    'EUR': 24.55,
    'USD': 22.10,
    'GBP': 28.30,
    'PLN': 5.60,
    'HUF': 0.064,
    'CHF': 26.00,
    'JPY': 0.15,
  };
  String _currencyFrom = 'CZK';
  String _currencyTo = 'EUR';
  DateTime? _currencyLastUpdate;
  bool _currencyLoading = false;

  final Map<String, Map<String, dynamic>> _currencySpeechData = {
    'CZK': {
      'base': 'koruna',
      'forms': ['koruna', 'koruny', 'korun', 'koruny'],
    },
    'EUR': {
      'base': 'euro',
      'forms': ['euro', 'eura', 'eur', 'eura'],
    },
    'USD': {
      'base': 'dolar',
      'forms': ['dolar', 'dolary', 'dolarů', 'dolaru'],
    },
    'GBP': {
      'base': 'libra',
      'forms': ['libra', 'libry', 'liber', 'libry'],
    },
    'PLN': {
      'base': 'zlotý',
      'forms': ['zlotý', 'zloté', 'zlotých', 'zlotého'],
    },
    'HUF': {
      'base': 'forint',
      'forms': ['forint', 'forinty', 'forintů', 'forintu'],
    },
    'CHF': {
      'base': 'frank',
      'forms': ['frank', 'franky', 'franků', 'franku'],
    },
    'JPY': {
      'base': 'jen',
      'forms': ['jen', 'jeny', 'jenů', 'jenu'],
    },
    'AUD': {
      'base': 'australský dolar',
      'forms': [
        'australský dolar',
        'australské dolary',
        'australských dolarů',
        'australského dolaru',
      ],
    },
    'BGN': {
      'base': 'bulharský lev',
      'forms': [
        'bulharský lev',
        'bulharské leva',
        'bulharských leva',
        'bulharského leva',
      ],
    },
    'BRL': {
      'base': 'brazilský real',
      'forms': [
        'brazilský real',
        'brazilské realy',
        'brazilských realů',
        'brazilského realu',
      ],
    },
    'CAD': {
      'base': 'kanadský dolar',
      'forms': [
        'kanadský dolar',
        'kanadské dolary',
        'kanadských dolarů',
        'kanadského dolaru',
      ],
    },
    'CNY': {
      'base': 'čínský jüan',
      'forms': [
        'čínský jüan',
        'čínské jüany',
        'čínských jüanů',
        'čínského jüanu',
      ],
    },
    'DKK': {
      'base': 'dánská koruna',
      'forms': [
        'dánská koruna',
        'dánské koruny',
        'dánských korun',
        'dánské koruny',
      ],
    },
    'HKD': {
      'base': 'hongkongský dolar',
      'forms': [
        'hongkongský dolar',
        'hongkongské dolary',
        'hongkongských dolarů',
        'hongkongského dolaru',
      ],
    },
    'IDR': {
      'base': 'indoneská rupie',
      'forms': [
        'indoneská rupie',
        'indoneské rupie',
        'indoneských rupií',
        'indoneské rupie',
      ],
    },
    'ILS': {
      'base': 'izraelský šekel',
      'forms': [
        'izraelský šekel',
        'izraelské šekely',
        'izraelských šekelů',
        'izraelského šekelu',
      ],
    },
    'INR': {
      'base': 'indická rupie',
      'forms': [
        'indická rupie',
        'indické rupie',
        'indických rupií',
        'indické rupie',
      ],
    },
    'ISK': {
      'base': 'islandská koruna',
      'forms': [
        'islandská koruna',
        'islandské koruny',
        'islandských korun',
        'islandské koruny',
      ],
    },
    'KRW': {
      'base': 'jihokorejský won',
      'forms': [
        'jihokorejský won',
        'jihokorejské wony',
        'jihokorejských wonů',
        'jihokorejského wonu',
      ],
    },
    'MXN': {
      'base': 'mexické peso',
      'forms': [
        'mexické peso',
        'mexická pesa',
        'mexických pes',
        'mexického pesa',
      ],
    },
    'MYR': {
      'base': 'malajsijský ringgit',
      'forms': [
        'malajsijský ringgit',
        'malajsijské ringgity',
        'malajsijských ringgitů',
        'malajsijského ringgitu',
      ],
    },
    'NOK': {
      'base': 'norská koruna',
      'forms': [
        'norská koruna',
        'norské koruny',
        'norských korun',
        'norské koruny',
      ],
    },
    'NZD': {
      'base': 'novozélandský dolar',
      'forms': [
        'novozélandský dolar',
        'novozélandské dolary',
        'novozélandských dolarů',
        'novozélandského dolaru',
      ],
    },
    'PHP': {
      'base': 'filipínské peso',
      'forms': [
        'filipínské peso',
        'filipínská pesa',
        'filipínských pes',
        'filipínského pesa',
      ],
    },
    'RON': {
      'base': 'rumunský leu',
      'forms': [
        'rumunský leu',
        'rumunské lei',
        'rumunských lei',
        'rumunského leu',
      ],
    },
    'SEK': {
      'base': 'švédská koruna',
      'forms': [
        'švédská koruna',
        'švédské koruny',
        'švédských korun',
        'švédské koruny',
      ],
    },
    'SGD': {
      'base': 'singapurský dolar',
      'forms': [
        'singapurský dolar',
        'singapurské dolary',
        'singapurských dolarů',
        'singapurského dolaru',
      ],
    },
    'THB': {
      'base': 'thajský baht',
      'forms': [
        'thajský baht',
        'thajské bahty',
        'thajských bahtů',
        'thajského bahtu',
      ],
    },
    'TRY': {
      'base': 'turecká lira',
      'forms': [
        'turecká lira',
        'turecké liry',
        'tureckých lir',
        'turecké liry',
      ],
    },
    'XDR': {
      'base': 'zvláštní právo čerpání',
      'forms': [
        'zvláštní právo čerpání',
        'zvláštní práva čerpání',
        'zvláštních práv čerpání',
        'zvláštního práva čerpání',
      ],
    },
    'ZAR': {
      'base': 'jihoafrický rand',
      'forms': [
        'jihoafrický rand',
        'jihoafrické randy',
        'jihoafrických randů',
        'jihoafrického randu',
      ],
    },
  };

  final Map<String, Map<String, String>> _currencySpeechDataEn = {
    'CZK': {'base': 'koruna', 'plural': 'korunas'},
    'EUR': {'base': 'euro', 'plural': 'euros'},
    'USD': {'base': 'dollar', 'plural': 'dollars'},
    'GBP': {'base': 'pound', 'plural': 'pounds'},
    'PLN': {'base': 'zloty', 'plural': 'zlotys'},
    'HUF': {'base': 'forint', 'plural': 'forints'},
    'CHF': {'base': 'franc', 'plural': 'francs'},
    'JPY': {'base': 'yen', 'plural': 'yen'},
    'AUD': {'base': 'Australian dollar', 'plural': 'Australian dollars'},
    'BGN': {'base': 'Bulgarian lev', 'plural': 'Bulgarian leva'},
    'BRL': {'base': 'Brazilian real', 'plural': 'Brazilian reals'},
    'CAD': {'base': 'Canadian dollar', 'plural': 'Canadian dollars'},
    'CNY': {'base': 'Chinese yuan', 'plural': 'Chinese yuan'},
    'DKK': {'base': 'Danish krone', 'plural': 'Danish kroner'},
    'HKD': {'base': 'Hong Kong dollar', 'plural': 'Hong Kong dollars'},
    'IDR': {'base': 'Indonesian rupiah', 'plural': 'Indonesian rupiahs'},
    'ILS': {'base': 'Israeli new shekel', 'plural': 'Israeli new shekels'},
    'INR': {'base': 'Indian rupee', 'plural': 'Indian rupees'},
    'ISK': {'base': 'Icelandic króna', 'plural': 'Icelandic krónur'},
    'KRW': {'base': 'South Korean won', 'plural': 'South Korean won'},
    'MXN': {'base': 'Mexican peso', 'plural': 'Mexican pesos'},
    'MYR': {'base': 'Malaysian ringgit', 'plural': 'Malaysian ringgits'},
    'NOK': {'base': 'Norwegian krone', 'plural': 'Norwegian kroner'},
    'NZD': {'base': 'New Zealand dollar', 'plural': 'New Zealand dollars'},
    'PHP': {'base': 'Philippine peso', 'plural': 'Philippine pesos'},
    'RON': {'base': 'Romanian leu', 'plural': 'Romanian lei'},
    'SEK': {'base': 'Swedish krona', 'plural': 'Swedish kronor'},
    'SGD': {'base': 'Singapore dollar', 'plural': 'Singapore dollars'},
    'THB': {'base': 'Thai baht', 'plural': 'Thai baht'},
    'TRY': {'base': 'Turkish lira', 'plural': 'Turkish liras'},
    'XDR': {
      'base': 'special drawing right',
      'plural': 'special drawing rights',
    },
    'ZAR': {'base': 'South African rand', 'plural': 'South African rand'},
  };

  String? _lastTtsLocale;

  /// Kanonický seznam všech paměťových proměnných A–Z.
  /// Jediné autoritativní místo, kde je definováno, které znaky jsou
  /// platné paměťové proměnné. Používá se pro inicializaci _memory,
  /// _memoryOrder, filtraci při načítání/ukládání prefs a pro dialogy.
  static const List<String> kMemoryVariables = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
  ];

  final Map<String, double> _memory = {
    for (final v in kMemoryVariables) v: 0,
  };

  /// Evidence obsazenosti paměťových proměnných (včetně explicitně uložené 0).
  /// Samotná číselná hodnota v [_memory] prázdnou proměnnou od uložené nuly
  /// nerozliší, proto se při každém úspěšném uložení přidá jméno proměnné sem.
  /// Maže se společně s [_memory]. Persistuje se samostatným klíčem
  /// 'memoryOccupied' (formát `memoryVariables` se nemění).
  final Set<String> _memoryOccupied = {};

  /// Kanonické pořadí paměťových proměnných — shodné s [kMemoryVariables].
  static const List<String> _memoryOrder = kMemoryVariables;

  // Přesná metadata paměťových proměnných jsou uložena odděleně od
  // zpětně kompatibilní mapy double v memoryVariables.
  final Map<String, Rational> _rationalMemory = {};

  final List<StatisticsSet> _statsSets = [];
  final List<StatisticsFolder> _statsFolders = [];
  int _currentStatsSetIndex = 0;
  DirectImportService? _directImportService;
  bool _directImportInProgress = false;
  int _selectedFieldIndex = 0;
  List<StatisticsRecord> _lastAddedBatch = [];
  bool _statsSummaryInitialized = false;
  _VoiceSetCreationSession? _voiceCreationSession;

  // --- Organizace sad: barvy, ikony, složky ---
  static const List<Color> _statsPalette = [
    Color(0xFF42A5F5), // modrá
    Color(0xFF66BB6A), // zelená
    Color(0xFFFFA726), // oranžová
    Color(0xFFEF5350), // červená
    Color(0xFFAB47BC), // fialová
    Color(0xFF26C6DA), // tyrkysová
    Color(0xFFFFCA28), // žlutá
    Color(0xFF8D6E63), // hnědá
  ];
  static const List<String> _statsIconNames = [
    'dataset',
    'school',
    'work',
    'home',
    'lab',
    'chart',
    'folder',
    'star',
  ];
  static const Map<String, IconData> _statsIconMap = {
    'dataset': Icons.dataset,
    'school': Icons.school,
    'work': Icons.work,
    'home': Icons.home,
    'lab': Icons.science,
    'chart': Icons.bar_chart,
    'folder': Icons.folder,
    'star': Icons.star,
  };
  Color _statsColorFor(int idx) =>
      _statsPalette[idx.clamp(0, _statsPalette.length - 1)];
  IconData _statsIconFor(String name) => _statsIconMap[name] ?? Icons.dataset;
  String _statsFolderName(String? folderId) {
    if (folderId == null) return _s('Bez složky', 'No folder');
    final f = _statsFolders.where((e) => e.id == folderId).toList();
    if (f.isEmpty) return _s('Bez složky', 'No folder');
    return f.first.name;
  }

  bool get _hasStatsSet => _statsSets.isNotEmpty;

  List<StatisticsRecord> get _statsMemory {
    if (_statsSets.isEmpty) return const [];
    return _statsSets[_currentStatsSetIndex].records;
  }

  int get _currentFieldCount {
    if (_statsSets.isEmpty) return 1;
    return _statsSets[_currentStatsSetIndex].fieldNames.length;
  }

  List<double> _getFieldValues(int fieldIndex) {
    return _statsMemory.map((r) => r.values[fieldIndex]).toList();
  }

  /// Hodnoty daného pole, nebo `null` když některý záznam nemá tolik
  /// hodnot – vážené výpočty nesmějí spadnout na RangeError.
  List<double>? _tryGetFieldValues(int fieldIndex) {
    final out = <double>[];
    for (final r in _statsMemory) {
      if (r.values.length <= fieldIndex) return null;
      out.add(r.values[fieldIndex]);
    }
    return out;
  }

  /// Jediné místo, odkud vážené charakteristiky WMEAN/WVAR/WSD/WCV
  /// berou data: první pole = hodnoty, druhé pole = váhy, bez ohledu na
  /// aktuálně vybrané pole v souhrnu. Vrací `null`, když sada nemá
  /// alespoň 2 pole; jinak výsledek se společnou validací.
  WeightedStatsResult? _computeWeightedStats() {
    if (_currentFieldCount < 2) return null;
    final values = _tryGetFieldValues(0);
    final weights = _tryGetFieldValues(1);
    if (values == null || weights == null) {
      return const WeightedStatsResult(
        failure: WeightedStatsFailure.missingRecord,
      );
    }
    return computeWeightedStats(values, weights);
  }

  /// Lokalizovaná hláška pro důvod selhání váženého výpočtu.
  ///
  /// [label] rozlišuje tlačítko: u WMEAN zůstávají obě dlouhodobé hlášky
  /// beze změny, ostatní tlačítka sdílejí společné klíče.
  String _weightedStatsFailureMessage(
    WeightedStatsFailure failure,
    String label,
  ) {
    if (label == 'WMEAN' && failure == WeightedStatsFailure.zeroWeightSum) {
      return _s(
        'Součet vah je nulový, nelze vypočítat vážený průměr.',
        'Sum of weights is zero, cannot calculate weighted mean.',
      );
    }
    switch (failure) {
      case WeightedStatsFailure.missingRecord:
        return _l10n.statsWeightedMissingRecord;
      case WeightedStatsFailure.nonFinite:
        return _l10n.statsWeightedNonFinite;
      case WeightedStatsFailure.negativeWeight:
        return _l10n.statsWeightedNegativeWeight;
      case WeightedStatsFailure.zeroWeightSum:
        return _l10n.statsWeightedZeroWeightSum;
      case WeightedStatsFailure.overflow:
        return _l10n.statsWeightedOverflow;
    }
  }

  final Map<String, Map<String, double>> _unitCategories = {
    'Délka': {
      'm': 1.0,
      'km': 1000.0,
      'cm': 0.01,
      'mm': 0.001,
      'mi': 1609.344,
      'yd': 0.9144,
      'ft': 0.3048,
      'in': 0.0254,
    },
    'Hmotnost': {
      'kg': 1.0,
      'g': 0.001,
      'mg': 0.000001,
      't': 1000.0,
      'lb': 0.45359237,
      'oz': 0.028349523125,
    },
    'Plocha': {
      'm²': 1.0,
      'km²': 1000000.0,
      'ha': 10000.0,
      'cm²': 0.0001,
      'akr': 4046.856,
    },
    'Objem': {
      'l': 1.0,
      'ml': 0.001,
      'm³': 1000.0,
      'gal': 3.78541,
      'pt': 0.473176,
    },
    'Tlak': {
      'Pa': 1.0,
      'hPa': 100.0,
      'kPa': 1000.0,
      'bar': 100000.0,
      'atm': 101325.0,
      'psi': 6894.76,
    },
    'Čas': {'s': 1.0, 'min': 60.0, 'h': 3600.0, 'd': 86400.0},
    'Napětí': {
      'V': 1.0,
      'mV': 0.001,
      'µV': 0.000001,
      'kV': 1000.0,
      'MV': 1000000.0,
    },
    'Proud': {'A': 1.0, 'mA': 0.001, 'µA': 0.000001, 'kA': 1000.0},
    'Odpor': {'Ω': 1.0, 'mΩ': 0.001, 'kΩ': 1000.0, 'MΩ': 1000000.0},
    'Výkon': {
      'W': 1.0,
      'mW': 0.001,
      'kW': 1000.0,
      'MW': 1000000.0,
      'GW': 1000000000.0,
    },
    'Teplota': {'°C': 1.0, '°F': 1.0, 'K': 1.0},
    'Rychlost': {
      'm/s': 1.0,
      'km/h': 1.0 / 3.6,
      'mph': 0.44704,
      'kn': 1852.0 / 3600.0,
    },
  };

  final ScrollController _scrollControllerH = ScrollController();
  final ScrollController _scrollControllerResultH = ScrollController();
  final ScrollController _scrollControllerV = ScrollController();

  final Map<String, Map<String, dynamic>> _unitSpeechData = {
    'm': {
      'base': 'metr',
      'z': 'metrů',
      'na': 'metry',
      'forms': ['metr', 'metry', 'metrů', 'metru'],
    },
    'km': {
      'base': 'kilometr',
      'z': 'kilometrů',
      'na': 'kilometry',
      'forms': ['kilometr', 'kilometry', 'kilometrů', 'kilometru'],
    },
    'cm': {
      'base': 'centimetr',
      'z': 'centimetrů',
      'na': 'centimetry',
      'forms': ['centimetr', 'centimetry', 'centimetrů', 'centimetru'],
    },
    'mm': {
      'base': 'milimetr',
      'z': 'milimetrů',
      'na': 'milimetry',
      'forms': ['milimetr', 'milimetry', 'milimetrů', 'milimetru'],
    },
    'mi': {
      'base': 'míle',
      'z': 'mil',
      'na': 'míle',
      'forms': ['míle', 'míle', 'mil', 'míle'],
    },
    'yd': {
      'base': 'yard',
      'z': 'yardů',
      'na': 'yardy',
      'forms': ['yard', 'yardy', 'yardů', 'yardu'],
    },
    'ft': {
      'base': 'stopa',
      'z': 'stop',
      'na': 'stopy',
      'forms': ['stopa', 'stopy', 'stop', 'stopy'],
    },
    'in': {
      'base': 'palec',
      'z': 'palců',
      'na': 'palce',
      'forms': ['palec', 'palce', 'palců', 'palce'],
    },
    'kg': {
      'base': 'kilogram',
      'z': 'kilogramů',
      'na': 'kilogramy',
      'forms': ['kilogram', 'kilogramy', 'kilogramů', 'kilogramu'],
    },
    'g': {
      'base': 'gram',
      'z': 'gramů',
      'na': 'gramy',
      'forms': ['gram', 'gramy', 'gramů', 'gramu'],
    },
    'mg': {
      'base': 'miligram',
      'z': 'miligramů',
      'na': 'miligramy',
      'forms': ['miligram', 'miligramy', 'miligramů', 'miligramu'],
    },
    't': {
      'base': 'tuna',
      'z': 'tun',
      'na': 'tuny',
      'forms': ['tuna', 'tuny', 'tun', 'tuny'],
    },
    'lb': {
      'base': 'libra',
      'z': 'liber',
      'na': 'libry',
      'forms': ['libra', 'libry', 'liber', 'libry'],
    },
    'oz': {
      'base': 'unce',
      'z': 'uncí',
      'na': 'unce',
      'forms': ['unce', 'unce', 'uncí', 'unce'],
    },
    'm²': {
      'base': 'metr čtvereční',
      'z': 'metrů čtverečních',
      'na': 'metry čtvereční',
      'forms': [
        'metr čtvereční',
        'metry čtvereční',
        'metrů čtverečních',
        'metru čtverečního',
      ],
    },
    'km²': {
      'base': 'kilometr čtvereční',
      'z': 'kilometrů čtverečních',
      'na': 'kilometry čtvereční',
      'forms': [
        'kilometr čtvereční',
        'kilometry čtvereční',
        'kilometrů čtverečních',
        'kilometru čtverečního',
      ],
    },
    'ha': {
      'base': 'hektar',
      'z': 'hektarů',
      'na': 'hektary',
      'forms': ['hektar', 'hektary', 'hektarů', 'hektaru'],
    },
    'cm²': {
      'base': 'centimetr čtvereční',
      'z': 'centimetrů čtverečních',
      'na': 'centimetry čtvereční',
      'forms': [
        'centimetr čtvereční',
        'centimetry čtvereční',
        'centimetrů čtverečních',
        'centimetru čtverečního',
      ],
    },
    'akr': {
      'base': 'akr',
      'z': 'akrů',
      'na': 'akry',
      'forms': ['akr', 'akry', 'akrů', 'akru'],
    },
    'l': {
      'base': 'litr',
      'z': 'litrů',
      'na': 'litry',
      'forms': ['litr', 'litry', 'litrů', 'litru'],
    },
    'ml': {
      'base': 'mililitr',
      'z': 'mililitrů',
      'na': 'mililitry',
      'forms': ['mililitr', 'mililitry', 'mililitrů', 'mililitru'],
    },
    'm³': {
      'base': 'metr krychlový',
      'z': 'metrů krychlových',
      'na': 'metry krychlové',
      'forms': [
        'metr krychlový',
        'metry krychlové',
        'metrů krychlových',
        'metru krychlového',
      ],
    },
    'gal': {
      'base': 'galon',
      'z': 'galonů',
      'na': 'galony',
      'forms': ['galon', 'galony', 'galonů', 'galonu'],
    },
    'pt': {
      'base': 'pinta',
      'z': 'pint',
      'na': 'pinty',
      'forms': ['pinta', 'pinty', 'pint', 'pinty'],
    },
    'Pa': {
      'base': 'pascal',
      'z': 'pascalů',
      'na': 'pascaly',
      'forms': ['pascal', 'pascaly', 'pascalů', 'pascalu'],
    },
    'hPa': {
      'base': 'hektopascal',
      'z': 'hektopascalů',
      'na': 'hektopascaly',
      'forms': ['hektopascal', 'hektopascaly', 'hektopascalů', 'hektopascalu'],
    },
    'kPa': {
      'base': 'kilopascal',
      'z': 'kilopascalů',
      'na': 'kilopascaly',
      'forms': ['kilopascal', 'kilopascaly', 'kilopascalů', 'kilopascalu'],
    },
    'bar': {
      'base': 'bar',
      'z': 'barů',
      'na': 'bary',
      'forms': ['bar', 'bary', 'barů', 'baru'],
    },
    'atm': {
      'base': 'atmosféra',
      'z': 'atmosfér',
      'na': 'atmosféry',
      'forms': ['atmosféra', 'atmosféry', 'atmosfér', 'atmosféry'],
    },
    'psi': {
      'base': 'libra na čtvereční palec',
      'z': 'liber na čtvereční palec',
      'na': 'libry na čtvereční palec',
      'forms': [
        'libra na čtvereční palec',
        'libry na čtvereční palec',
        'liber na čtvereční palec',
        'libry na čtvereční palec',
      ],
    },
    's': {
      'base': 'sekunda',
      'z': 'sekund',
      'na': 'sekundy',
      'forms': ['sekunda', 'sekundy', 'sekund', 'sekundy'],
    },
    'min': {
      'base': 'minuta',
      'z': 'minut',
      'na': 'minuty',
      'forms': ['minuta', 'minuty', 'minut', 'minuty'],
    },
    'h': {
      'base': 'hodina',
      'z': 'hodin',
      'na': 'hodiny',
      'forms': ['hodina', 'hodiny', 'hodin', 'hodiny'],
    },
    'd': {
      'base': 'den',
      'z': 'dní',
      'na': 'dny',
      'forms': ['den', 'dny', 'dní', 'dne'],
    },
    'V': {
      'base': 'volt',
      'z': 'voltů',
      'na': 'volty',
      'forms': ['volt', 'volty', 'voltů', 'voltu'],
    },
    'mV': {
      'base': 'milivolt',
      'z': 'milivoltů',
      'na': 'milivolty',
      'forms': ['milivolt', 'milivolty', 'milivoltů', 'milivoltu'],
    },
    'µV': {
      'base': 'mikrovolt',
      'z': 'mikrovoltů',
      'na': 'mikrovolty',
      'forms': ['mikrovolt', 'mikrovolty', 'mikrovoltů', 'mikrovoltu'],
    },
    'kV': {
      'base': 'kilovolt',
      'z': 'kilovoltů',
      'na': 'kilovolty',
      'forms': ['kilovolt', 'kilovolty', 'kilovoltů', 'kilovoltu'],
    },
    'MV': {
      'base': 'megavolt',
      'z': 'megavoltů',
      'na': 'megavolty',
      'forms': ['megavolt', 'megavolty', 'megavoltů', 'megavoltu'],
    },
    'A': {
      'base': 'ampér',
      'z': 'ampérů',
      'na': 'ampéry',
      'forms': ['ampér', 'ampéry', 'ampérů', 'ampéru'],
    },
    'mA': {
      'base': 'miliampér',
      'z': 'miliampérů',
      'na': 'miliampéry',
      'forms': ['miliampér', 'miliampéry', 'miliampérů', 'miliampéru'],
    },
    'µA': {
      'base': 'mikroampér',
      'z': 'mikroampérů',
      'na': 'mikroampéry',
      'forms': ['mikroampér', 'mikroampéry', 'mikroampérů', 'mikroampéru'],
    },
    'kA': {
      'base': 'kiloampér',
      'z': 'kiloampérů',
      'na': 'kiloampéry',
      'forms': ['kiloampér', 'kiloampéry', 'kiloampérů', 'kiloampéru'],
    },
    'Ω': {
      'base': 'ohm',
      'z': 'ohmů',
      'na': 'ohmy',
      'forms': ['ohm', 'ohmy', 'ohmů', 'ohmu'],
    },
    'mΩ': {
      'base': 'miliohm',
      'z': 'miliohmů',
      'na': 'miliohmy',
      'forms': ['miliohm', 'miliohmy', 'miliohmů', 'miliohmu'],
    },
    'kΩ': {
      'base': 'kiloohm',
      'z': 'kiloohmů',
      'na': 'kiloohmy',
      'forms': ['kiloohm', 'kiloohmy', 'kiloohmů', 'kiloohmu'],
    },
    'MΩ': {
      'base': 'megaohm',
      'z': 'megaohmů',
      'na': 'megaohmy',
      'forms': ['megaohm', 'megaohmy', 'megaohmů', 'megaohmu'],
    },
    'W': {
      'base': 'watt',
      'z': 'wattů',
      'na': 'watty',
      'forms': ['watt', 'watty', 'wattů', 'wattu'],
    },
    'mW': {
      'base': 'miliwatt',
      'z': 'miliwattů',
      'na': 'miliwatty',
      'forms': ['miliwatt', 'miliwatty', 'miliwattů', 'miliwattu'],
    },
    'kW': {
      'base': 'kilowatt',
      'z': 'kilowattů',
      'na': 'kilowatty',
      'forms': ['kilowatt', 'kilowatty', 'kilowattů', 'kilowattu'],
    },
    'MW': {
      'base': 'megawatt',
      'z': 'megawattů',
      'na': 'megawatty',
      'forms': ['megawatt', 'megawatty', 'megawattů', 'megawattu'],
    },
    'GW': {
      'base': 'gigawatt',
      'z': 'gigawattů',
      'na': 'gigawatty',
      'forms': ['gigawatt', 'gigawatty', 'gigawattů', 'gigawattu'],
    },
    '°C': {
      'base': 'stupeň Celsia',
      'z': 'stupňů Celsia',
      'na': 'stupně Celsia',
      'forms': [
        'stupeň Celsia',
        'stupně Celsia',
        'stupňů Celsia',
        'stupně Celsia',
      ],
    },
    '°F': {
      'base': 'stupeň Fahrenheita',
      'z': 'stupňů Fahrenheita',
      'na': 'stupně Fahrenheita',
      'forms': [
        'stupeň Fahrenheita',
        'stupně Fahrenheita',
        'stupňů Fahrenheita',
        'stupně Fahrenheita',
      ],
    },
    'K': {
      'base': 'kelvin',
      'z': 'kelvinů',
      'na': 'kelviny',
      'forms': ['kelvin', 'kelviny', 'kelvinů', 'kelvinu'],
    },
    'm/s': {
      'base': 'metr za sekundu',
      'z': 'metrů za sekundu',
      'na': 'metry za sekundu',
      'forms': [
        'metr za sekundu',
        'metry za sekundu',
        'metrů za sekundu',
        'metru za sekundu',
      ],
    },
    'km/h': {
      'base': 'kilometr za hodinu',
      'z': 'kilometrů za hodinu',
      'na': 'kilometry za hodinu',
      'forms': [
        'kilometr za hodinu',
        'kilometry za hodinu',
        'kilometrů za hodinu',
        'kilometru za hodinu',
      ],
    },
    'mph': {
      'base': 'míle za hodinu',
      'z': 'mil za hodinu',
      'na': 'míle za hodinu',
      'forms': [
        'míle za hodinu',
        'míle za hodinu',
        'mil za hodinu',
        'míle za hodinu',
      ],
    },
    'kn': {
      'base': 'uzel',
      'z': 'uzlů',
      'na': 'uzly',
      'forms': ['uzel', 'uzly', 'uzlů', 'uzlu'],
    },
  };

  final Map<String, Map<String, String>> _unitSpeechDataEn = {
    'm': {'base': 'meter', 'plural': 'meters'},
    'km': {'base': 'kilometer', 'plural': 'kilometers'},
    'cm': {'base': 'centimeter', 'plural': 'centimeters'},
    'mm': {'base': 'millimeter', 'plural': 'millimeters'},
    'mi': {'base': 'mile', 'plural': 'miles'},
    'yd': {'base': 'yard', 'plural': 'yards'},
    'ft': {'base': 'foot', 'plural': 'feet'},
    'in': {'base': 'inch', 'plural': 'inches'},
    'kg': {'base': 'kilogram', 'plural': 'kilograms'},
    'g': {'base': 'gram', 'plural': 'grams'},
    'mg': {'base': 'milligram', 'plural': 'milligrams'},
    't': {'base': 'tonne', 'plural': 'tonnes'},
    'lb': {'base': 'pound', 'plural': 'pounds'},
    'oz': {'base': 'ounce', 'plural': 'ounces'},
    'm²': {'base': 'square meter', 'plural': 'square meters'},
    'km²': {'base': 'square kilometer', 'plural': 'square kilometers'},
    'ha': {'base': 'hectare', 'plural': 'hectares'},
    'cm²': {'base': 'square centimeter', 'plural': 'square centimeters'},
    'akr': {'base': 'acre', 'plural': 'acres'},
    'l': {'base': 'liter', 'plural': 'liters'},
    'ml': {'base': 'milliliter', 'plural': 'milliliters'},
    'm³': {'base': 'cubic meter', 'plural': 'cubic meters'},
    'gal': {'base': 'gallon', 'plural': 'gallons'},
    'pt': {'base': 'pint', 'plural': 'pints'},
    'Pa': {'base': 'pascal', 'plural': 'pascals'},
    'hPa': {'base': 'hectopascal', 'plural': 'hectopascals'},
    'kPa': {'base': 'kilopascal', 'plural': 'kilopascals'},
    'bar': {'base': 'bar', 'plural': 'bars'},
    'atm': {'base': 'atmosphere', 'plural': 'atmospheres'},
    'psi': {'base': 'psi', 'plural': 'psi'},
    's': {'base': 'second', 'plural': 'seconds'},
    'min': {'base': 'minute', 'plural': 'minutes'},
    'h': {'base': 'hour', 'plural': 'hours'},
    'd': {'base': 'day', 'plural': 'days'},
    'V': {'base': 'volt', 'plural': 'volts'},
    'mV': {'base': 'millivolt', 'plural': 'millivolts'},
    'µV': {'base': 'microvolt', 'plural': 'microvolts'},
    'kV': {'base': 'kilovolt', 'plural': 'kilovolts'},
    'MV': {'base': 'megavolt', 'plural': 'megavolts'},
    'A': {'base': 'ampere', 'plural': 'amperes'},
    'mA': {'base': 'milliampere', 'plural': 'milliamperes'},
    'µA': {'base': 'microampere', 'plural': 'microamperes'},
    'kA': {'base': 'kiloampere', 'plural': 'kiloamperes'},
    'Ω': {'base': 'ohm', 'plural': 'ohms'},
    'mΩ': {'base': 'milliohm', 'plural': 'milliohms'},
    'kΩ': {'base': 'kilohm', 'plural': 'kilohms'},
    'MΩ': {'base': 'megohm', 'plural': 'megohms'},
    'W': {'base': 'watt', 'plural': 'watts'},
    'mW': {'base': 'milliwatt', 'plural': 'milliwatts'},
    'kW': {'base': 'kilowatt', 'plural': 'kilowatts'},
    'MW': {'base': 'megawatt', 'plural': 'megawatts'},
    'GW': {'base': 'gigawatt', 'plural': 'gigawatts'},
    '°C': {'base': 'degree Celsius', 'plural': 'degrees Celsius'},
    '°F': {'base': 'degree Fahrenheit', 'plural': 'degrees Fahrenheit'},
    'K': {'base': 'kelvin', 'plural': 'kelvins'},
    'm/s': {'base': 'meter per second', 'plural': 'meters per second'},
    'km/h': {'base': 'kilometer per hour', 'plural': 'kilometers per hour'},
    'mph': {'base': 'mile per hour', 'plural': 'miles per hour'},
    'kn': {'base': 'knot', 'plural': 'knots'},
  };

  String _selectedUnitCategory = 'Délka';
  String _unitFrom = 'm';
  String _unitTo = 'km';
  List<CalculationHistoryEntry> _history = [];
  Future<void>? _historyDialogCompletion;
  bool _isStoreMode = false;
  bool _isRecallMode = false;
  bool _hasResult = false;
  bool _timeDecimalMinutesEnabled = false;

  final Map<String, List<String>> _buttonNames = {
    'SIN': ['Sinus', 'Sine'],
    'COS': ['Kosinus', 'Cosine'],
    'TAN': ['Tangens', 'Tangent'],
    'ASIN': ['Arkus sinus', 'Arcsine'],
    'ACOS': ['Arkus kosinus', 'Arccosine'],
    'ATAN': ['Arkus tangens', 'Arctangent'],
    'ABS': ['Absolutní hodnota', 'Absolute value'],
    '°→\'': ['Převod na DMS', 'Convert to DMS'],
    '\'→°': ['Převod na stupně', 'Convert to degrees'],
    '°→RAD': ['Převod stupňů na radiány', 'Convert degrees to radians'],
    'RAD→°': ['Převod radiánů na stupně', 'Convert radians to degrees'],
    'DMS': ['Vložit DMS', 'Insert DMS'],
    '=': ['Rovná se', 'Equals'],
    '/': ['Lomeno', 'Over'],
    '*': ['Krát', 'Times'],
    '-': ['Mínus', 'Minus'],
    '+': ['Plus', 'Plus'],
    '(': ['Závorka otevřená', 'Open parenthesis'],
    ')': ['Závorka zavřená', 'Close parenthesis'],
    '.': ['Tečka', 'Decimal point'],
    '…': ['Periodické číslo', 'Repeating decimal'],
    '^': ['Mocnina', 'Power'],
    '√': ['Odmocnina', 'Square root'],
    'ⁿ√': ['En-tá odmocnina', 'Nth root'],
    'x²': ['Na druhou', 'Squared'],
    'x³': ['Na třetí', 'Cubed'],
    '²': ['Na druhou', 'Squared'],
    '³': ['Na třetí', 'Cubed'],
    '∛': ['Třetí odmocnina', 'Cube root'],
    '1/x': ['Převrácená hodnota', 'Reciprocal'],
    'LOG': ['Logaritmus', 'Logarithm'],
    'LN': ['Přirozený logaritmus', 'Natural logarithm'],
    'π': ['Pí', 'Pi'],
    'e': ['Eulerovo číslo', 'Euler number'],
    'X': ['Proměnná X', 'Variable X'],
    'Y': ['Proměnná Y', 'Variable Y'],
    'A': ['Proměnná A', 'Variable A'],
    'B': ['Proměnná B', 'Variable B'],
    'D': ['Proměnná D', 'Variable D'],
    'E': ['Proměnná E', 'Variable E'],
    'F': ['Proměnná F', 'Variable F'],
    'M': ['Proměnná M', 'Variable M'],
    'ANS': ['Poslední výsledek', 'Last answer'],
    'STO': ['Uložit do paměti', 'Store in memory'],
    'DEL': ['Smazat poslední', 'Delete last'],
    'RCL': ['Vyvolat z paměti', 'Recall from memory'],
    'CLR': ['Smazat celou paměť', 'Clear memory'],
    'C': ['Smazat displej', 'Clear display'],
    'DEG': ['Stupně', 'Degrees'],
    'RAD': ['Radiány', 'Radians'],
    '%': ['Procenta', 'Percent'],
    'SD': ['Směrodatná odchylka', 'Standard deviation'],
    'VAR': ['Rozptyl', 'Variance'],
    'MEAN': ['Průměr', 'Mean'],
    'STATS': ['Statistický souhrn', 'Statistics summary'],
    'M+': ['Přidat do statistické paměti', 'Add to statistics memory'],
    'MC': ['Smazat statistickou paměť', 'Clear statistics memory'],
    'MR': ['Vyvolat ze statistické paměti', 'Recall statistics memory'],
    'MED': ['Medián', 'Median'],
    'MODE': ['Modus', 'Mode'],
    'CV': ['Variační koeficient', 'Coefficient of variation'],
    'WMEAN': ['Vážený průměr', 'Weighted mean'],
    'WVAR': ['Vážený rozptyl', 'Weighted variance'],
    'WSD': ['Vážená směrodatná odchylka', 'Weighted standard deviation'],
    'WCV': ['Vážený variační koeficient', 'Weighted coefficient of variation'],
    'MIN': ['Minimum', 'Minimum'],
    'MAX': ['Maximum', 'Maximum'],
    'SETS': ['Správa sad', 'Manage sets'],
    'PCT': ['Kolik procent', 'What percent'],
    'SUM': ['Součet hodnot', 'Sum of values'],
    ';': ['Oddělovač dat', 'Data separator'],
    '!': ['Faktoriál', 'Factorial'],
    '(-)': ['Záporné číslo se závorkou', 'Negative in parentheses'],
    '±': ['Záporné číslo', 'Negative number'],
    'EXP': ['krát deset na', 'times ten to'],
    'OHM_V': ['Napětí', 'Voltage'],
    'OHM_I': ['Proud', 'Current'],
    'OHM_R': ['Odpor', 'Resistance'],
    'PWR_P': ['Výkon', 'Power'],
    'AC_PWR': ['Střídavý výkon', 'AC power'],
    'REACT_XC': ['Kapacitní reaktance', 'Capacitive reactance'],
    'REACT_XL': ['Induktivní reaktance', 'Inductive reactance'],
    'PAR': ['Paralelně', 'In parallel'],
    'SER': ['Sériově', 'In series'],
    'Hz': ['Hertz', 'Hertz'],
    'μ': ['Mikro', 'Micro'],
    'n': ['Nano', 'Nano'],
    'p': ['Piko', 'Pico'],
    ':': ['Dvojtečka', 'Colon'],
    'NOW': ['Aktuální čas', 'Current time'],
    'TEĎ': ['Aktuální čas', 'Current time'],
    'DIFF': ['Rozdíl časů', 'Time difference'],
    'ROZDÍL': ['Rozdíl časů', 'Time difference'],
    'TO_SEC': ['Na sekundy', 'To seconds'],
    'NA SEKUNDY': ['Na sekundy', 'To seconds'],
    'TO_HMS': ['Na čas', 'To time'],
    'NA ČAS': ['Na čas', 'To time'],
  };

  double _factorial(int n) {
    if (n < 0) return double.nan;
    if (n == 0) return 1;
    if (n > 20)
      return double.infinity; // Omezení pro double přesnost a prevenci záseku
    double res = 1;
    for (int i = 1; i <= n; i++) {
      res *= i;
    }
    return res;
  }

  Map<String, dynamic> _getScaledValueAndPrefix(double value) {
    double absValue = value.abs();
    if (absValue == 0) return {'value': value, 'prefix': ''};
    if (absValue >= 1e9) return {'value': value / 1e9, 'prefix': 'giga'};
    if (absValue >= 1e6) return {'value': value / 1e6, 'prefix': 'mega'};
    if (absValue >= 1e3) return {'value': value / 1e3, 'prefix': 'kilo'};
    if (absValue >= 1) return {'value': value, 'prefix': ''};
    if (absValue >= 1e-3) return {'value': value * 1e3, 'prefix': 'mili'};
    if (absValue >= 1e-6) return {'value': value * 1e6, 'prefix': 'mikro'};
    if (absValue >= 1e-9) return {'value': value * 1e9, 'prefix': 'nano'};
    return {'value': value * 1e12, 'prefix': 'piko'};
  }

  String _getStatsCountForm(int count) {
    if (_isEnglish()) {
      return count == 1 ? 'value' : 'values';
    }
    if (count == 1) {
      return 'hodnota';
    } else if (count >= 2 && count <= 4) {
      return 'hodnoty';
    } else {
      return 'hodnot';
    }
  }

  bool _statsRecordsEqual(StatisticsRecord a, StatisticsRecord b) {
    if (a.values.length != b.values.length) return false;
    for (int i = 0; i < a.values.length; i++) {
      if (a.values[i] != b.values[i]) return false;
    }
    return true;
  }

  List<List<int>> _groupStatsRecords(List<StatisticsRecord> records) {
    final groups = <List<int>>[];
    final reps = <StatisticsRecord>[];
    for (int i = 0; i < records.length; i++) {
      int? match;
      for (int g = 0; g < groups.length; g++) {
        if (_statsRecordsEqual(reps[g], records[i])) {
          match = g;
          break;
        }
      }
      if (match == null) {
        groups.add([i]);
        reps.add(records[i]);
      } else {
        groups[match].add(i);
      }
    }
    return groups;
  }

  String _statsEmptyMessage() {
    if (_statsSets.isEmpty) {
      return _s(
        'Není vytvořena žádná statistická sada.',
        'No statistics set created.',
      );
    }
    final setName = _statsSets[_currentStatsSetIndex].name;
    return _s(
      'Statistická sada "$setName" je prázdná. Přidejte data pomocí tlačítka M plus.',
      'Statistics set "$setName" is empty. Add data using the M+ button.',
    );
  }

  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  bool _isEnglish([BuildContext? ctx]) {
    final code = ctx != null
        ? Localizations.localeOf(ctx).languageCode
        : WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return code == 'en';
  }

  String _s(String cs, String en) => _isEnglish() ? en : cs;

  String _getModeSpeechNameForL10n(CalculatorMode mode, AppLocalizations l10n) {
    switch (mode) {
      case CalculatorMode.basic:
        return l10n.modeSpeechBasic;
      case CalculatorMode.scientific:
        return l10n.modeSpeechScientific;
      case CalculatorMode.statistics:
        return l10n.modeSpeechStatistics;
      case CalculatorMode.electrician:
        return l10n.modeSpeechElectrician;
      case CalculatorMode.unitConversion:
        return l10n.modeSpeechUnitConversion;
      case CalculatorMode.time:
        return l10n.modeSpeechTime;
      case CalculatorMode.currency:
        return l10n.modeSpeechCurrency;
      case CalculatorMode.financial:
        return l10n.modeSpeechFinancial;
    }
  }

  void _updateTtsLanguage() {
    if (!mounted) return;
    final lang = _isEnglish() ? 'en-US' : 'cs-CZ';
    if (_lastTtsLocale == lang) return;
    _lastTtsLocale = lang;
    unawaited(
      _ttsRun(() => tts.setLanguage(lang)).catchError((e) {
        debugPrint('TTS setLanguage Error: $e');
      }),
    );
    if (_ttsVoice != null) {
      unawaited(
        _updateGlobalSettingsWith(
          (s) => s.copyWith(clearTtsVoice: true, clearTtsVoiceName: true),
        ),
      );
    }
  }

  _StatisticsSnapshot? _computeStatisticsSnapshot([int fieldIndex = -1]) {
    if (fieldIndex < 0) fieldIndex = _selectedFieldIndex;
    if (_statsMemory.isEmpty) return null;
    final data = List<double>.from(_getFieldValues(fieldIndex));
    if (data.isEmpty) return null;
    final computed = StatisticsMath.compute(data);

    // Vážené charakteristiky: vždy z prvního a druhého pole, společná
    // validace i výpočet pro WMEAN, WVAR, WSD a WCV (viz
    // computeWeightedStats). Při chybě zůstanou poloznamy null – souhrn
    // takové řádky nezobrazí.
    WeightedStatsResult? weighted;
    if (_currentFieldCount >= 2) {
      weighted = _computeWeightedStats();
    }

    return _StatisticsSnapshot(
      sum: computed.sum,
      mean: computed.mean,
      variance: computed.populationVariance,
      sd: computed.populationStandardDeviation,
      median: computed.median,
      min: computed.min,
      max: computed.max,
      modes: computed.modes,
      modeOccurrenceCount: computed.modeOccurrenceCount,
      modeExists: computed.modeExists,
      cv: computed.coefficientOfVariation,
      wmean: weighted?.wmean,
      weightedVariance: weighted?.wvar,
      weightedSd: weighted?.wsd,
      weightedCv: weighted?.wcv,
      frequencies: computed.frequencies,
      sampleVariance: computed.sampleVariance,
      sampleSd: computed.sampleStandardDeviation,
      range: computed.range,
      q1: computed.q1,
      q3: computed.q3,
      iqr: computed.interquartileRange,
      meanAbsoluteDeviation: computed.meanAbsoluteDeviation,
      geometricMean: computed.geometricMean,
      harmonicMean: computed.harmonicMean,
      populationSkewness: computed.populationSkewness,
      sampleSkewness: computed.sampleSkewness,
      populationExcessKurtosis: computed.populationExcessKurtosis,
      sampleExcessKurtosis: computed.sampleExcessKurtosis,
      customPercentiles: {
        for (final percentile in _statsDisplayConfig.percentiles)
          percentile.id: StatisticsMath.percentile(
            List<double>.of(data)..sort(),
            percentile.p,
          ),
      },
    );
  }

  List<StatsOrderEntry> get _visibleStatsOrderEntries {
    final visibleItems = _statsDisplayConfig.visibleItems;
    final visiblePercentileIds = _statsDisplayConfig.visiblePercentiles
        .map((item) => item.id)
        .toSet();
    return _statsDisplayConfig.order
        .where(
          (entry) =>
              (entry.fixedItem != null &&
                  visibleItems.contains(entry.fixedItem)) ||
              (entry.percentileId != null &&
                  visiblePercentileIds.contains(entry.percentileId)),
        )
        .toList();
  }

  String _toBarNotation(String text) {
    const bar = '\u0305';
    return text.replaceAllMapped(RegExp(r'(\d+)([.,])(\d*)\((\d+)\)'), (m) {
      final intPart = m.group(1)!;
      final sep = m.group(2)!;
      final nonRepeating = m.group(3) ?? '';
      final period = m.group(4)!;
      final periodBars = period.split('').map((d) => '$d$bar').join();
      return '$intPart$sep$nonRepeating$periodBars';
    });
  }

  String? _czechExponentOrdinal(int absExp) {
    switch (absExp) {
      case 0:
        return 'nultou';
      case 1:
        return 'první';
      case 2:
        return 'druhou';
      case 3:
        return 'třetí';
      case 4:
        return 'čtvrtou';
      case 5:
        return 'pátou';
      case 6:
        return 'šestou';
      case 7:
        return 'sedmou';
      case 8:
        return 'osmou';
      case 9:
        return 'devátou';
      case 10:
        return 'desátou';
      case 11:
        return 'jedenáctou';
      case 12:
        return 'dvanáctou';
      case 13:
        return 'třináctou';
      case 14:
        return 'čtrnáctou';
      case 15:
        return 'patnáctou';
      case 16:
        return 'šestnáctou';
      case 17:
        return 'sedmnáctou';
      case 18:
        return 'osmnáctou';
      case 19:
        return 'devatenáctou';
      case 20:
        return 'dvacátou';
      case 30:
        return 'třicátou';
      default:
        if (absExp > 20 && absExp < 30) {
          // 21-29: dvacátou první etc. – fallback to kardinál + ordinál sufix approximation
          return null;
        }
        return null;
    }
  }

  String _speakExponentialPart(String mantissa, String sign, String expDigits) {
    final l10n = _l10n;
    final exp = int.tryParse(expDigits) ?? 0;
    final isEnglishLocale = l10n.localeName.startsWith('en');
    if (isEnglishLocale) {
      return '$mantissa ${l10n.timesTenTo} ${sign == '-' ? '${l10n.minusWord} ' : ''}$exp';
    }
    final ordinal = _czechExponentOrdinal(exp.abs());
    if (ordinal != null) {
      final minusPart = sign == '-' ? '${l10n.minusWord} ' : '';
      return '$mantissa ${l10n.timesTenTo} $minusPart$ordinal';
    }
    return '$mantissa ${l10n.timesTenTo} ${sign == '-' ? '${l10n.minusWord} ' : ''}$exp';
  }

  /// Centrální převod exponenciálního zápisu pro češtinu/angličtinu.
  /// Používá strukturovaná data když jsou k dispozici, jinak parsuje display string.
  String _speakForAutoExpValue(double value) {
    final dec = _decomposeAutoExp(value);
    if (dec != null) {
      final mantissa = (dec.negative ? '-' : '') + dec.mantissa;
      final sign = dec.exponent >= 0 ? '+' : '-';
      final expDigits = dec.exponent.abs().toString().padLeft(1, '0');
      // R6: desetinný oddělovač mantisy podle jazyka.
      final mantissaSpoken = _localizeDecimalSeparator(mantissa);
      return _speakExponentialPart(mantissaSpoken, sign, expDigits);
    }
    return '';
  }

  /// Číselný formatter: číslo / matematický zápis → slova pro řeč (R6).
  /// Jediné místo, kde se smí převádět desetinné oddělovače, periodický
  /// zápis a exponent. Idempotentní – opakovaný průchod výstup nemění.
  String _numberToSpeech(String text) {
    // Částečně odmocněné tvary ("6√2", "3∛2", "2⁴√3"): čtou se slovně,
    // např. "šest odmocnina ze dvou". Nejdřív celý řetězec ...
    final surdSpeech = _trySpeakSurd(text);
    if (surdSpeech != null) return surdSpeech;
    // ... pak i surd vložený do delšího zápisu ("2+6√2", "Výsledek je 6√2").
    // Znaky √/∛ se v běžných větách nevyskytují, takže je to bezpečné.
    String result = _speakSurdsInSentence(text);
    if (_usePeriodicNotation) {
      result = result.replaceAllMapped(
        RegExp(r'(\d+)(?:[.,](\d*))?\((\d+)\)'),
        (m) {
          final intPart = m.group(1)!;
          final nonRepeating = m.group(2) ?? '';
          final period = m.group(3)!;
          final suffix = _s('periodických', 'repeating');
          if (nonRepeating.isEmpty) return '$intPart,$period $suffix';
          return '$intPart,$nonRepeating, $period $suffix';
        },
      );
    }
    // Centrální exponenciální převod (mantisa E±exponent) – používá ordinál
    // pro češtinu. Mantisa s tečkou i čárkou ("1.5E+03" i "1,5E+03").
    result = result.replaceAllMapped(RegExp(r"(\d+(?:[.,]\d+)?)E([+-])(\d+)"), (
      m,
    ) {
      final mantissa = _localizeDecimalSeparator(m.group(1)!);
      return _speakExponentialPart(mantissa, m.group(2)!, m.group(3)!);
    });
    return _localizeDecimalSeparator(result);
  }

  /// Původní název zachován pro zpětnou kompatibilitu (volající, testy).
  String _spokenForDisplay(String text) => _numberToSpeech(text);

  /// Větný formatter: běžná věta → řeč (R6).
  /// NESMÍ měnit tečky/čárky/exponenty – pouze symboly, které TTS neumí (π).
  String _sentenceToSpeech(String text) {
    return text.replaceAll('\u03C0', _l10n.piSpoken);
  }

  /// Desetinný oddělovač pouze v číselném kontextu (číslice-oddělovač-číslice)
  /// a podle jazyka: CZ čárka, EN tečka. Větná interpunkce se nikdy nemění.
  String _localizeDecimalSeparator(String text) {
    if (_isEnglish()) {
      return text.replaceAllMapped(
        RegExp(r'(\d),(\d)'),
        (m) => '${m.group(1)}.${m.group(2)}',
      );
    }
    return text.replaceAllMapped(
      RegExp(r'(\d)\.(\d)'),
      (m) => '${m.group(1)},${m.group(2)}',
    );
  }

  /// Surd vložený do delšího textu ("2+6√2" → "2+ šest odmocnina ze dvou").
  /// Pořadí: nejdřív n-tá odmocnina (obsahuje √), pak ∛, pak √.
  String _speakSurdsInSentence(String text) {
    var result = text.replaceAllMapped(
      RegExp(r'(\d*)([⁰¹²³⁴⁵⁶⁷⁸⁹]+)√(\d+)'),
      (m) =>
          ' ${_speakSurd(coef: m.group(1)!, radicand: m.group(3)!, index: _desuperscript(m.group(2)!))} ',
    );
    result = result.replaceAllMapped(
      RegExp(r'(\d*)∛(\d+)'),
      (m) =>
          ' ${_speakSurd(coef: m.group(1)!, radicand: m.group(2)!, index: 3)} ',
    );
    result = result.replaceAllMapped(
      RegExp(r'(\d*)√(\d+)'),
      (m) =>
          ' ${_speakSurd(coef: m.group(1)!, radicand: m.group(2)!, index: 2)} ',
    );
    return result;
  }

  /// Vrátí slovní podobu částečně odmocněného tvaru ("6√2" ->
  /// "šest odmocnina ze dvou"), nebo null když [text] není surd.
  /// Používá existující [_s] lokalizační helper, žádný paralelní TTS systém.
  String? _trySpeakSurd(String text) {
    final compact = text.replaceAll(' ', '');
    final parenthesizedSqrt = RegExp(r'^√\((\d+)\)$').firstMatch(compact);
    final t = parenthesizedSqrt == null
        ? compact
        : '√${parenthesizedSqrt.group(1)}';
    final sqrt = RegExp(r'^(\d*)√(\d+)$').firstMatch(t);
    if (sqrt != null) {
      return _speakSurd(
        coef: sqrt.group(1)!,
        radicand: sqrt.group(2)!,
        index: 2,
      );
    }
    final cbrt = RegExp(r'^(\d*)∛(\d+)$').firstMatch(t);
    if (cbrt != null) {
      return _speakSurd(
        coef: cbrt.group(1)!,
        radicand: cbrt.group(2)!,
        index: 3,
      );
    }
    final nth = RegExp(r'^(\d*)([⁰¹²³⁴⁵⁶⁷⁸⁹]+)√(\d+)$').firstMatch(t);
    if (nth != null) {
      return _speakSurd(
        coef: nth.group(1)!,
        radicand: nth.group(3)!,
        index: _desuperscript(nth.group(2)!),
      );
    }
    return null;
  }

  int _desuperscript(String s) {
    const map = {
      '⁰': '0',
      '¹': '1',
      '²': '2',
      '³': '3',
      '⁴': '4',
      '⁵': '5',
      '⁶': '6',
      '⁷': '7',
      '⁸': '8',
      '⁹': '9',
    };
    return int.tryParse(s.split('').map((c) => map[c] ?? '').join()) ?? 0;
  }

  String _speakSurd({
    required String coef,
    required String radicand,
    required int index,
  }) {
    final c = coef.isEmpty ? 1 : int.tryParse(coef) ?? 0;
    final r = int.tryParse(radicand) ?? 0;
    final coefWord = _czechCardinal(c);
    final radWord = _czechGenitive(r);
    final rootCs = index == 2
        ? 'odmocnina'
        : index == 3
        ? 'třetí odmocnina'
        : index == 4
        ? 'čtvrtá odmocnina'
        : '$index-tá odmocnina';
    final rootEn = index == 2
        ? 'square root'
        : index == 3
        ? 'cube root'
        : index == 4
        ? 'fourth root'
        : '$index-th root';
    final coefEn = c == 1 ? '' : '$c ';
    final coefCs = c == 1 ? '' : '$coefWord ';
    return _s('$coefCs$rootCs ze $radWord', '$coefEn$rootEn of $r');
  }

  // Malá čísla slovně (1-10 + 0), větší čísla číslicemi. Stačí pro
  // reálné surd koeficienty/radikandy; nejde o obecný číslovkový systém.
  String _czechCardinal(int n) {
    const words = {
      0: 'nula',
      1: 'jedna',
      2: 'dvě',
      3: 'tři',
      4: 'čtyři',
      5: 'pět',
      6: 'šest',
      7: 'sedm',
      8: 'osm',
      9: 'devět',
      10: 'deset',
    };
    return words[n] ?? '$n';
  }

  String _czechGenitive(int n) {
    const words = {
      1: 'jedné',
      2: 'dvou',
      3: 'tří',
      4: 'čtyř',
      5: 'pěti',
      6: 'šesti',
      7: 'sedmi',
      8: 'osmi',
      9: 'devíti',
      10: 'deseti',
    };
    return words[n] ?? '$n';
  }

  String _expressionToSpeech(String expr) {
    final surdSpeech = _trySpeakSurd(expr);
    if (surdSpeech != null) return surdSpeech;
    return _expressionSpeechMapping(expr).speech;
  }

  ({String speech, List<int> sourceToSpeechOffsets}) _expressionSpeechMapping(
    String expr,
  ) {
    final tokenPattern = RegExp(
      r'''x²|x³|²|³|ⁿ√|\(-\)|°→'|'→°|√|∛|π|ANS|ASIN|ACOS|ATAN|SIN|COS|TAN|ABS|LOG|LN|\d+(?:[.,]\d*)?\(\d+\)|\d+[.,]\d+|\d+|[+\-*/^%!()°'";]|[A-Za-z]''',
      caseSensitive: false,
    );
    final output = StringBuffer();
    final sourceOffsets = List<int>.filled(expr.length + 1, 0);

    void mapUnspokenSource(int start, int end) {
      final outputOffset = output.length;
      for (var offset = start; offset <= end; offset++) {
        sourceOffsets[offset] = outputOffset;
      }
    }

    int sourceOffset = 0;
    for (final match in tokenPattern.allMatches(expr)) {
      mapUnspokenSource(sourceOffset, match.start);

      final token = match[0]!;
      final isMemoryOperand =
          token.length == 1 &&
          _memory.containsKey(token) &&
          !(token == 'E' &&
              match.start > 0 &&
              match.end + 1 < expr.length &&
              RegExp(r'\d').hasMatch(expr[match.start - 1]) &&
              RegExp(r'[+-]\d').hasMatch(expr.substring(match.end)));
      final spoken = isMemoryOperand
          ? _spokenForDisplay(_memoryOperandDisplay(token))
          : _expressionTokenToSpeech(token, expr, match.start);
      final outputStart = output.length;
      output
        ..write(' ')
        ..write(spoken);
      final outputEnd = output.length;
      final sourceLength = match.end - match.start;
      for (var offset = 0; offset <= sourceLength; offset++) {
        sourceOffsets[match.start + offset] =
            outputStart +
            ((outputEnd - outputStart) * offset / sourceLength).round();
      }
      sourceOffset = match.end;
    }
    mapUnspokenSource(sourceOffset, expr.length);

    final untrimmedSpeech = output.toString();
    final trimStart =
        untrimmedSpeech.length - untrimmedSpeech.trimLeft().length;
    final speech = untrimmedSpeech.trim();
    for (var offset = 0; offset < sourceOffsets.length; offset++) {
      sourceOffsets[offset] = (sourceOffsets[offset] - trimStart).clamp(
        0,
        speech.length,
      );
    }
    return (speech: speech, sourceToSpeechOffsets: sourceOffsets);
  }

  String _expressionTokenToSpeech(String token, String expr, int sourceStart) {
    if (RegExp(r'^\d').hasMatch(token)) {
      return _spokenForDisplay(token);
    }
    if (token == '\u03C0') {
      return _l10n.piSpoken;
    }

    final upper = token.toUpperCase();
    if (upper == 'E' &&
        sourceStart > 0 &&
        RegExp(r'\d').hasMatch(expr[sourceStart - 1])) {
      return _getButtonName('EXP');
    }
    switch (token) {
      case '°':
        return _l10n.degreesUnit;
      case "'":
        return _l10n.minutesUnit;
      case '"':
        return _l10n.secondsUnit;
      default:
        final name = _getButtonName(token);
        final spoken = name == token ? _getButtonName(upper) : name;
        return const {'+', '-', '*', '/', '^', '%'}.contains(token)
            ? spoken.toLowerCase()
            : spoken;
    }
  }

  ({int num, int den})? _rationalFromDouble(double x) {
    if (x.isNaN || x.isInfinite || x <= 0) return null;
    double pPrev = 0, p = 1;
    double qPrev = 1, q = 0;
    double xi = x;
    for (int i = 0; i < 100; i++) {
      final a = xi.floorToDouble();
      final pNext = a * p + pPrev;
      final qNext = a * q + qPrev;
      if (qNext > 1e9) return null;
      pPrev = p;
      p = pNext;
      qPrev = q;
      q = qNext;
      if ((x - p / q).abs() < 1e-10) {
        return (num: p.round(), den: q.round());
      }
      final frac = xi - a;
      if (frac < 1e-12) return null;
      xi = 1.0 / frac;
    }
    return null;
  }

  String? _tryFormatRepeating(double value) {
    if (value.isNaN || value.isInfinite || value == 0) return null;
    final neg = value < 0;
    final absVal = value.abs();
    final frac = _rationalFromDouble(absVal);
    if (frac == null) return null;
    final num = frac.num;
    final den = frac.den;

    int d = den;
    int x = 0, y = 0;
    while (d % 2 == 0) {
      d ~/= 2;
      x++;
    }
    while (d % 5 == 0) {
      d ~/= 5;
      y++;
    }
    if (d == 1) return null; // konečné desetinné číslo

    final nonRepCount = math.max(x, y);
    final intPart = num ~/ den;
    int rem = num % den;
    final nonRep = <int>[];
    for (int i = 0; i < nonRepCount; i++) {
      rem *= 10;
      nonRep.add(rem ~/ den);
      rem = rem % den;
    }
    final rep = <int>[];
    final startRem = rem;
    var guard = 0;
    do {
      rem *= 10;
      rep.add(rem ~/ den);
      rem = rem % den;
      guard++;
    } while (rem != startRem && rem != 0 && guard < 1000);
    if (rep.length > 9) return null;

    final sign = neg ? '-' : '';
    final np = nonRep.join();
    final rp = rep.join();
    return '$sign$intPart.${np.isEmpty ? '' : np}($rp)';
  }

  String _formatSpokenNumber(double value) {
    if (_displayFormat == DisplayFormat.standard && _usePeriodicNotation) {
      final repeating = _tryFormatRepeating(value);
      if (repeating != null) return _spokenForDisplay(repeating);
    }
    // Auto-exponenciální hodnoty: centrální speech přes strukturovaná data (ne jen parsování stringu)
    final autoExp = _tryAutoExponential(value);
    if (autoExp != null) {
      final spoken = _speakForAutoExpValue(value);
      if (spoken.isNotEmpty) return spoken;
      return _spokenForDisplay(autoExp);
    }
    final raw = _formatNumber(value);
    // Fallback: pokud format vrátil E-notaci (např. z sci), projde centrálním speech
    if (raw.contains('E')) {
      return _spokenForDisplay(raw);
    }
    // R6: desetinný oddělovač podle jazyka, pouze v číselném kontextu.
    return _localizeDecimalSeparator(raw);
  }

  String _getButtonName(String label) {
    if (label == ';' && _currentMode == CalculatorMode.scientific) {
      return _isEnglish() ? 'Argument separator' : 'Oddělovač argumentů';
    }
    if (label == ';' && _currentMode == CalculatorMode.financial) {
      return _isEnglish() ? 'Value separator' : 'Oddělovač hodnot';
    }
    final pair = _buttonNames[label];
    if (pair != null) {
      return _isEnglish() ? pair[1] : pair[0];
    }
    return label;
  }

  String _getCategorySpeech(String category) {
    switch (category) {
      case 'Délka':
        return _s('Délka', 'Length');
      case 'Hmotnost':
        return _s('Hmotnost', 'Mass');
      case 'Plocha':
        return _s('Plocha', 'Area');
      case 'Objem':
        return _s('Objem', 'Volume');
      case 'Tlak':
        return _s('Tlak', 'Pressure');
      case 'Čas':
        return _s('Čas', 'Time');
      case 'Napětí':
        return _s('Napětí', 'Voltage');
      case 'Proud':
        return _s('Proud', 'Current');
      case 'Odpor':
        return _s('Odpor', 'Resistance');
      case 'Výkon':
        return _s('Výkon', 'Power');
      case 'Teplota':
        return _s('Teplota', 'Temperature');
      case 'Rychlost':
        return _s('Rychlost', 'Speed');
      default:
        return category;
    }
  }

  ElectricianCalculation? _electricianCalculationFromButton(String label) {
    switch (label) {
      case 'OHM_V':
        return ElectricianCalculation.voltage;
      case 'OHM_I':
        return ElectricianCalculation.current;
      case 'OHM_R':
        return ElectricianCalculation.resistance;
      case 'PWR_P':
        return ElectricianCalculation.power;
      case 'AC_PWR':
        return ElectricianCalculation.acPower;
      case 'REACT_XC':
        return ElectricianCalculation.reactanceCapacitive;
      case 'REACT_XL':
        return ElectricianCalculation.reactanceInductive;
      default:
        return null;
    }
  }

  String _getElectricianCalculationName(ElectricianCalculation calculation) {
    switch (calculation) {
      case ElectricianCalculation.voltage:
        return _l10n.calcNameVoltage;
      case ElectricianCalculation.current:
        return _l10n.calcNameCurrent;
      case ElectricianCalculation.resistance:
        switch (_electricianResistanceType) {
          case _ElectricianResistanceType.wire:
            return _l10n.calcNameWireResistance;
          case _ElectricianResistanceType.ohmLaw:
          case null:
            return _l10n.calcNameResistance;
        }
      case ElectricianCalculation.power:
        return _l10n.calcNamePower;
      case ElectricianCalculation.acPower:
        switch (_electricianAcPowerType) {
          case _ElectricianAcPowerType.active:
            return _l10n.calcNameAcActivePower;
          case _ElectricianAcPowerType.apparent:
            return _l10n.calcNameAcApparentPower;
          case _ElectricianAcPowerType.reactive:
            return _l10n.calcNameAcReactivePower;
          case null:
            return _getButtonName('AC_PWR');
        }
      case ElectricianCalculation.reactanceCapacitive:
        return _l10n.calcNameReactanceCapacitive;
      case ElectricianCalculation.reactanceInductive:
        return _l10n.calcNameReactanceInductive;
    }
  }

  String _getElectricianCalculationCategoryName(
    ElectricianCalculation calculation,
  ) {
    switch (calculation) {
      case ElectricianCalculation.voltage:
        return _l10n.calcNameVoltage;
      case ElectricianCalculation.current:
        return _l10n.calcNameCurrent;
      case ElectricianCalculation.resistance:
        return _l10n.calcNameResistance;
      case ElectricianCalculation.power:
        return _l10n.calcNamePower;
      case ElectricianCalculation.acPower:
        return _getButtonName('AC_PWR');
      case ElectricianCalculation.reactanceCapacitive:
        return _l10n.calcNameReactanceCapacitive;
      case ElectricianCalculation.reactanceInductive:
        return _l10n.calcNameReactanceInductive;
    }
  }

  String _getElectricianHistoryName(ElectricianCalculation calculation) {
    switch (calculation) {
      case ElectricianCalculation.voltage:
        return 'OHM_V';
      case ElectricianCalculation.current:
        return 'OHM_I';
      case ElectricianCalculation.resistance:
        switch (_electricianResistanceType) {
          case _ElectricianResistanceType.wire:
            return 'WIRE_R';
          case _ElectricianResistanceType.ohmLaw:
          case null:
            return 'OHM_R';
        }
      case ElectricianCalculation.power:
        return 'PWR_P';
      case ElectricianCalculation.acPower:
        switch (_electricianAcPowerType) {
          case _ElectricianAcPowerType.active:
            return 'AC_P';
          case _ElectricianAcPowerType.apparent:
            return 'AC_S';
          case _ElectricianAcPowerType.reactive:
            return 'AC_Q';
          case null:
            return 'AC_PWR';
        }
      case ElectricianCalculation.reactanceCapacitive:
        return 'REACT_XC';
      case ElectricianCalculation.reactanceInductive:
        return 'REACT_XL';
    }
  }

  String _electricianVariantHistoryKey() {
    if (_selectedElectricianCalculation == ElectricianCalculation.power) {
      return _electricianPowerCombination?.name ?? '';
    }
    if (_selectedElectricianCalculation == ElectricianCalculation.acPower) {
      return _electricianAcPowerType?.name ?? '';
    }
    if (_selectedElectricianCalculation == ElectricianCalculation.resistance) {
      return _electricianResistanceType?.name ?? '';
    }
    return '';
  }

  bool _restoreElectricianVariant(
    CalculationHistoryEntry entry, {
    String? operation,
  }) {
    final resolvedOperation = operation ?? entry.electricianOperation;
    final key = entry.electricianVariant;
    switch (resolvedOperation) {
      case 'PWR_P':
        final value = _ElectricianPowerCombination.values
            .where((v) => v.name == key)
            .firstOrNull;
        _electricianPowerCombination = value;
        return value != null;
      case 'AC_PWR':
      case 'AC_P':
      case 'AC_S':
      case 'AC_Q':
        final inferredFromStableOperation =
            switch (resolvedOperation) {
              'AC_P' => _ElectricianAcPowerType.active,
              'AC_S' => _ElectricianAcPowerType.apparent,
              'AC_Q' => _ElectricianAcPowerType.reactive,
              _ => null,
            };
        final value =
            _ElectricianAcPowerType.values
                .where((v) => v.name == key)
                .firstOrNull ??
            inferredFromStableOperation;
        _electricianAcPowerType = value;
        return value != null;
      case 'OHM_R':
      case 'WIRE_R':
        final value = _ElectricianResistanceType.values
            .where((v) => v.name == key)
            .firstOrNull ??
            ((key == null || key.isEmpty) && resolvedOperation == 'WIRE_R'
                ? _ElectricianResistanceType.wire
                : null);
        _electricianResistanceType = value;
        return value != null;
      default:
        return true;
    }
  }

  Future<void> _restoreCalculationFromHistory(
    CalculationHistoryEntry entry,
  ) async {
    if (entry.mode == 'financial') {
      final method = entry.financialMethod == FinancialMethod.simple.name
          ? FinancialMethod.simple
          : FinancialMethod.compound;
      setState(() {
        _currentMode = CalculatorMode.financial;
        _selectedFinancialMethod = method;
        display = (entry.originalInput ?? '').replaceAll(',', '.');
        _cursorPosition = display.length;
        _pendingNegOpens.clear();
        _hasResult = false;
        _lastResult = '';
        _lastResultIsPlainNumeric = false;
        _invalidateApproxStatFractionFlags();
        _fractionOverride = null;
        _lastExact = null;
        _lastExactKey = '';
        _resultGeneration++;
        _lastExactGeneration = _resultGeneration;
        _electricianResultSpeech = null;
        _electricianResultSpeechGeneration = -1;
        _financialResultSpeech = null;
        _financialResultSpeechGeneration = -1;
        _recomputePendingResult();
        _lastValidPendingString = null;
      });
      final dialogCompletion = _historyDialogCompletion;
      Navigator.pop(context);
      if (dialogCompletion != null) await dialogCompletion;
      await _waitForHistoryRestoreFocus();
      if (!mounted) return;
      final restoredExpression = _financialHistoryExpressionToSpeech(
        entry.originalInput ?? entry.expression,
        method: method,
      );
      final message = entry.success
          ? _l10n.historyCalculationRestored(restoredExpression)
          : _l10n.historyFailedInputRestored(restoredExpression);
      await announceEvent(message, category: SpeechCategory.actionConfirm);
      return;
    }
    final operation =
        entry.electricianOperation ??
        _matchElectricianHistoryIdentifier(entry.expression)?.group(1);
    if (operation == null) {
      final conversionMeta = _resolveConversionMetadata(entry);
      if (conversionMeta != null) {
        setState(() {
          if (conversionMeta.mode == 'currency') {
            _currentMode = CalculatorMode.currency;
            if (_currencyRates.containsKey(conversionMeta.from)) {
              _currencyFrom = conversionMeta.from;
            }
            if (_currencyRates.containsKey(conversionMeta.to)) {
              _currencyTo = conversionMeta.to;
            }
          } else {
            _currentMode = CalculatorMode.unitConversion;
            String? targetCategory =
                (conversionMeta.category != null &&
                    _unitCategories.containsKey(conversionMeta.category))
                ? conversionMeta.category
                : null;
            targetCategory ??= _unitCategories.entries
                .where(
                  (e) =>
                      e.value.containsKey(conversionMeta.from) &&
                      e.value.containsKey(conversionMeta.to),
                )
                .map((e) => e.key)
                .firstOrNull;
            if (targetCategory != null) {
              _selectedUnitCategory = targetCategory;
              final units = _unitCategories[targetCategory]!;
              if (units.containsKey(conversionMeta.from)) {
                _unitFrom = conversionMeta.from;
              }
              if (units.containsKey(conversionMeta.to)) {
                _unitTo = conversionMeta.to;
              }
            }
          }
          display = _formatNumber(conversionMeta.inputValue);
          _cursorPosition = display.length;
          _pendingNegOpens.clear();
          _hasResult = false;
          _lastResult = '';
          _lastResultIsPlainNumeric = false;
          _invalidateApproxStatFractionFlags();
          _fractionOverride = null;
          _lastExact = null;
          _lastExactKey = '';
          _resultGeneration++;
          _lastExactGeneration = _resultGeneration;
          _electricianResultSpeech = null;
          _electricianResultSpeechGeneration = -1;
          _financialResultSpeech = null;
          _financialResultSpeechGeneration = -1;
          _recomputePendingResult();
          _lastValidPendingString = null;
        });
        final dialogCompletion = _historyDialogCompletion;
        Navigator.pop(context);
        if (dialogCompletion != null) await dialogCompletion;
        await _waitForHistoryRestoreFocus();
        if (!mounted) return;
        final restoredExpression =
            _conversionHistoryToSpeech(entry, trailingPeriod: false) ??
            _expressionToSpeech(entry.expression);
        final message = _l10n.historyCalculationRestored(restoredExpression);
        await announceEvent(message, category: SpeechCategory.actionConfirm);
        return;
      }

      setState(() {
        display = (entry.originalInput ?? entry.expression).replaceAll(
          ',',
          '.',
        );
        _cursorPosition = display.length;
        _pendingNegOpens.clear();
        _hasResult = false;
        _lastResult = '';
        _lastResultIsPlainNumeric = false;
        _invalidateApproxStatFractionFlags();
        _fractionOverride = null;
        _lastExact = null;
        _lastExactKey = '';
        _resultGeneration++;
        _lastExactGeneration = _resultGeneration;
        _electricianResultSpeech = null;
        _electricianResultSpeechGeneration = -1;
        _financialResultSpeech = null;
        _financialResultSpeechGeneration = -1;
        _recomputePendingResult();
        _lastValidPendingString = null;
      });
      final dialogCompletion = _historyDialogCompletion;
      Navigator.pop(context);
      if (dialogCompletion != null) await dialogCompletion;
      await _waitForHistoryRestoreFocus();
      if (!mounted) return;
      final restoredExpression = _expressionToSpeech(entry.expression);
      final message = entry.success
          ? _l10n.historyCalculationRestored(restoredExpression)
          : _l10n.historyFailedInputRestored(restoredExpression);
      await announceEvent(message, category: SpeechCategory.actionConfirm);
      return;
    }
    late final bool variantRestored;
    setState(() {
      _currentMode = CalculatorMode.electrician;
      _selectedElectricianCalculation = switch (operation) {
        'OHM_V' => ElectricianCalculation.voltage,
        'OHM_I' => ElectricianCalculation.current,
        'OHM_R' || 'WIRE_R' => ElectricianCalculation.resistance,
        'PWR_P' => ElectricianCalculation.power,
        'AC_P' ||
        'AC_S' ||
        'AC_Q' ||
        'AC_PWR' => ElectricianCalculation.acPower,
        'REACT_XC' => ElectricianCalculation.reactanceCapacitive,
        'REACT_XL' => ElectricianCalculation.reactanceInductive,
        _ => _selectedElectricianCalculation,
      };
      display =
          (entry.originalInput ?? _historyInputFromExpression(entry.expression))
              .replaceAll(',', '.');
      _cursorPosition = display.length;
      _pendingNegOpens.clear();
      _hasResult = false;
      _lastResult = '';
      _lastResultIsPlainNumeric = false;
      _invalidateApproxStatFractionFlags();
      _fractionOverride = null;
      _lastExact = null;
      _lastExactKey = '';
      _resultGeneration++;
      _lastExactGeneration = _resultGeneration;
      _electricianResultSpeech = null;
      _electricianResultSpeechGeneration = -1;
      _financialResultSpeech = null;
      _financialResultSpeechGeneration = -1;
      _recomputePendingResult();
      _lastValidPendingString = null;
      variantRestored = _restoreElectricianVariant(entry, operation: operation);
    });
    final dialogCompletion = _historyDialogCompletion;
    Navigator.pop(context);
    if (dialogCompletion != null) await dialogCompletion;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    String? selectionInstruction;
    if (!variantRestored) {
      switch (operation) {
        case 'PWR_P':
          await _showPowerCombinationDialog(announceInstruction: false);
          final selected = _electricianPowerCombination;
          if (selected != null) {
            selectionInstruction = _powerInstruction(selected);
          }
          break;
        case 'AC_PWR':
          await _showAcPowerTypeDialog(announceInstruction: false);
          final selected = _electricianAcPowerType;
          if (selected != null) {
            selectionInstruction = _acPowerTypeInstruction(selected);
          }
          break;
        case 'OHM_R':
          await _showResistanceTypeDialog(announceInstruction: false);
          final selected = _electricianResistanceType;
          if (selected != null) {
            selectionInstruction = _resistanceInstruction(selected);
          }
          break;
      }
    }

    await _waitForHistoryRestoreFocus();
    if (!mounted) return;
    final variant = _electricianVariantHistoryKey();
    final restoredExpression = _electricianHistoryExpressionToSpeech(
      entry.expression,
      operation: operation,
      variant: variant.isEmpty ? null : variant,
      includeArguments: !entry.success,
    );
    var message = entry.success
        ? _l10n.historyCalculationRestored(restoredExpression)
        : _l10n.historyFailedInputRestored(restoredExpression);
    if (selectionInstruction != null) {
      message = '$message $selectionInstruction';
    }
    await announceEvent(message, category: SpeechCategory.actionConfirm);
  }

  Future<void> _waitForHistoryRestoreFocus() async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    _mainFocusNode.requestFocus();
    await WidgetsBinding.instance.endOfFrame;
  }

  String _historyInputFromExpression(String expression) {
    final match = _matchElectricianHistoryIdentifier(expression);
    if (match == null) return expression;
    final open = expression.indexOf('(', match.start);
    final close = expression.lastIndexOf(')');
    return open >= 0 && close > open
        ? expression.substring(open + 1, close)
        : expression;
  }

  RegExpMatch? _matchElectricianHistoryIdentifier(String expression) {
    return RegExp(
      r'^(OHM_V|OHM_I|OHM_R|WIRE_R|PWR_P|AC_P|AC_S|AC_Q|AC_PWR|REACT_XC|REACT_XL)\(',
    ).firstMatch(expression);
  }

  String _electricianHistoryIdentifierToSpeechName(
    String identifier, {
    String? variant,
  }) {
    final acPowerVariantName = switch (variant) {
      'active' => _l10n.calcNameAcActivePower,
      'apparent' => _l10n.calcNameAcApparentPower,
      'reactive' => _l10n.calcNameAcReactivePower,
      _ => null,
    };
    switch (identifier) {
      case 'OHM_V':
        return _l10n.calcNameVoltage;
      case 'OHM_I':
        return _l10n.calcNameCurrent;
      case 'OHM_R':
        if (variant == 'ohmLaw') return _l10n.resistanceLabelOhmLaw;
        if (variant == 'wire') return _l10n.calcNameWireResistance;
        return _l10n.calcNameResistance;
      case 'WIRE_R':
        return variant == 'ohmLaw'
            ? _l10n.resistanceLabelOhmLaw
            : _l10n.calcNameWireResistance;
      case 'PWR_P':
        final combination = switch (variant) {
          'voltageCurrent' => _l10n.calcInputPowerVoltageCurrent,
          'currentResistance' => _l10n.calcInputPowerCurrentResistance,
          'voltageResistance' => _l10n.calcInputPowerVoltageResistance,
          _ => null,
        };
        return combination == null
            ? _l10n.calcNamePower
            : '${_l10n.calcNamePower}, $combination';
      case 'AC_P':
        return acPowerVariantName ?? _l10n.calcNameAcActivePower;
      case 'AC_S':
        return acPowerVariantName ?? _l10n.calcNameAcApparentPower;
      case 'AC_Q':
        return acPowerVariantName ?? _l10n.calcNameAcReactivePower;
      case 'AC_PWR':
        return acPowerVariantName ?? _getButtonName('AC_PWR');
      case 'REACT_XC':
        return _l10n.calcNameReactanceCapacitive;
      case 'REACT_XL':
        return _l10n.calcNameReactanceInductive;
      default:
        return identifier;
    }
  }

  String _electricianHistoryExpressionToSpeech(
    String expression, {
    String? operation,
    String? variant,
    bool includeArguments = true,
  }) {
    final identifierMatch = _matchElectricianHistoryIdentifier(expression);
    final identifier = operation ?? identifierMatch?.group(1);
    if (identifier == null) {
      return _spokenForDisplay(expression);
    }
    final name = _electricianHistoryIdentifierToSpeechName(
      identifier,
      variant: variant,
    );
    if (!includeArguments) return name;
    final openIndex = expression.indexOf('(');
    final closeIndex = expression.lastIndexOf(')');
    if (openIndex < 0 || closeIndex <= openIndex) {
      return name;
    }
    final args = expression.substring(openIndex + 1, closeIndex);
    final spokenArgs = <String>[];
    for (final arg in args.split(';')) {
      final trimmed = arg.trim();
      if (trimmed.isEmpty) continue;
      if (RegExp(r'^\d').hasMatch(trimmed)) {
        spokenArgs.add(_spokenForDisplay(trimmed));
      } else {
        spokenArgs.add(_expressionToSpeech(trimmed));
      }
    }
    return spokenArgs.isEmpty ? name : '$name, ${spokenArgs.join(', ')}';
  }

  _ElectricianAcPowerType? _inferAcPowerTypeFromDisplay(String displayResult) {
    final parsed = _parseElectricianDisplayResult(displayResult);
    return switch (parsed?.unitSymbol) {
      'VA' => _ElectricianAcPowerType.apparent,
      'var' => _ElectricianAcPowerType.reactive,
      'W' => _ElectricianAcPowerType.active,
      _ => null,
    };
  }

  ({String numberPart, String prefix, String unitSymbol})?
  _parseElectricianDisplayResult(String displayResult) {
    final trimmed = displayResult.trim();
    if (trimmed.isEmpty) return null;

    const unitSymbols = <String>['VA', 'var', 'V', 'A', '\u03A9', 'W'];
    const prefixes = <String>[
      'mili',
      'mikro',
      'nano',
      'piko',
      'kilo',
      'mega',
      'giga',
    ];

    for (final unit in unitSymbols) {
      if (!trimmed.endsWith(unit)) continue;
      final beforeUnit = trimmed.substring(0, trimmed.length - unit.length);
      var prefix = '';
      var beforePrefix = beforeUnit;
      for (final p in prefixes) {
        if (beforeUnit.endsWith(p)) {
          prefix = p;
          beforePrefix = beforeUnit.substring(0, beforeUnit.length - p.length);
          break;
        }
      }
      // Mezi číslem a jednotkou (s případnou předponou) musí být mezera,
      // aby se např. běžný text omylem nerozdělil.
      if (beforePrefix.isEmpty ||
          !RegExp(r'\s$').hasMatch(beforePrefix)) {
        continue;
      }
      final numberPart = beforePrefix.trimRight();
      if (numberPart.isEmpty) continue;
      return (numberPart: numberPart, prefix: prefix, unitSymbol: unit);
    }
    return null;
  }

  ({ElectricianCalculation calculation, _ElectricianAcPowerType? acPowerType})?
  _resolveElectricianHistoryTarget(
    String operation, {
    String? variant,
    String? displayResult,
  }) {
    switch (operation) {
      case 'OHM_V':
        return (calculation: ElectricianCalculation.voltage, acPowerType: null);
      case 'OHM_I':
        return (calculation: ElectricianCalculation.current, acPowerType: null);
      case 'OHM_R':
      case 'WIRE_R':
        return (
          calculation: ElectricianCalculation.resistance,
          acPowerType: null,
        );
      case 'PWR_P':
        return (calculation: ElectricianCalculation.power, acPowerType: null);
      case 'AC_P':
        return (
          calculation: ElectricianCalculation.acPower,
          acPowerType: _ElectricianAcPowerType.active,
        );
      case 'AC_S':
        return (
          calculation: ElectricianCalculation.acPower,
          acPowerType: _ElectricianAcPowerType.apparent,
        );
      case 'AC_Q':
        return (
          calculation: ElectricianCalculation.acPower,
          acPowerType: _ElectricianAcPowerType.reactive,
        );
      case 'AC_PWR':
        final resolvedAcType =
            _ElectricianAcPowerType.values
                .where((v) => v.name == variant)
                .firstOrNull ??
            (displayResult != null
                ? _inferAcPowerTypeFromDisplay(displayResult)
                : null);
        return (
          calculation: ElectricianCalculation.acPower,
          acPowerType: resolvedAcType,
        );
      case 'REACT_XC':
        return (
          calculation: ElectricianCalculation.reactanceCapacitive,
          acPowerType: null,
        );
      case 'REACT_XL':
        return (
          calculation: ElectricianCalculation.reactanceInductive,
          acPowerType: null,
        );
      default:
        return null;
    }
  }

  /// Převede výsledek elektrotechnického záznamu historie na přirozenou řeč
  /// podle vlastních metadat záznamu (nezávisle na aktuálním stavu UI).
  /// Pro ne-elektrotechnické nebo neúspěšné záznamy vrací null.
  String? _electricianHistoryResultToSpeech(
    CalculationHistoryEntry entry,
    String displayResult,
  ) {
    if (!entry.success) return null;
    final rawOp = entry.electricianOperation;
    final operation = (rawOp != null && rawOp.isNotEmpty)
        ? rawOp
        : _matchElectricianHistoryIdentifier(entry.expression)?.group(1);
    if (operation == null) return null;

    final target = _resolveElectricianHistoryTarget(
      operation,
      variant: entry.electricianVariant,
      displayResult: displayResult,
    );
    if (target == null) return null;

    final numericValue = entry.resultDouble;
    if (numericValue != null && numericValue.isFinite) {
      final scaledData = _getScaledValueAndPrefix(numericValue);
      final scaledValue = scaledData['value'] as double;
      final prefix = scaledData['prefix'] as String;
      final spokenNumber = _formatSpokenNumber(scaledValue);
      final unitSpeech = _getElectricianUnitSpeech(
        target.calculation,
        scaledValue,
        prefix,
        acPowerType: target.acPowerType,
      );
      return '$spokenNumber $unitSpeech';
    }

    // Zpětná kompatibilita pro starší záznamy bez resultDouble.
    final parsed = _parseElectricianDisplayResult(displayResult);
    if (parsed != null) {
      final numericForGrammar =
          double.tryParse(
            parsed.numberPart.replaceAll(',', '.').replaceAll(' ', ''),
          ) ??
          0.0;
      final spokenNumber = _spokenForDisplay(parsed.numberPart);
      final unitSpeech = _getElectricianUnitSpeech(
        target.calculation,
        numericForGrammar,
        parsed.prefix,
        acPowerType: target.acPowerType,
      );
      return '$spokenNumber $unitSpeech';
    }

    final trimmed = displayResult.trim();
    if (trimmed.isNotEmpty) {
      final plainNumber = double.tryParse(
        trimmed.replaceAll(',', '.').replaceAll(' ', ''),
      );
      if (plainNumber != null) {
        final spokenNumber = _spokenForDisplay(trimmed);
        final unitSpeech = _getElectricianUnitSpeech(
          target.calculation,
          plainNumber,
          '',
          acPowerType: target.acPowerType,
        );
        return '$spokenNumber $unitSpeech';
      }
    }
    return null;
  }

  String _getElectricianInputDescription(ElectricianCalculation calculation) {
    switch (calculation) {
      case ElectricianCalculation.voltage:
        return _l10n.calcInputVoltage;
      case ElectricianCalculation.current:
        return _l10n.calcInputCurrent;
      case ElectricianCalculation.resistance:
        switch (_electricianResistanceType) {
          case _ElectricianResistanceType.wire:
            return _l10n.calcInputWireResistance;
          case _ElectricianResistanceType.ohmLaw:
          case null:
            return _l10n.calcInputResistance;
        }
      case ElectricianCalculation.power:
        switch (_electricianPowerCombination) {
          case _ElectricianPowerCombination.voltageCurrent:
            return _l10n.calcInputPowerVoltageCurrent;
          case _ElectricianPowerCombination.currentResistance:
            return _l10n.calcInputPowerCurrentResistance;
          case _ElectricianPowerCombination.voltageResistance:
            return _l10n.calcInputPowerVoltageResistance;
          case null:
            return _l10n.calcInputPowerVoltageCurrent;
        }
      case ElectricianCalculation.acPower:
        switch (_electricianAcPowerType) {
          case _ElectricianAcPowerType.active:
            return _l10n.calcInputAcActivePower;
          case _ElectricianAcPowerType.apparent:
            return _l10n.calcInputAcApparentPower;
          case _ElectricianAcPowerType.reactive:
            return _l10n.calcInputAcReactivePower;
          case null:
            return _l10n.calcInputAcActivePower;
        }
      case ElectricianCalculation.reactanceCapacitive:
        return _l10n.calcInputReactanceCapacitive;
      case ElectricianCalculation.reactanceInductive:
        return _l10n.calcInputReactanceInductive;
    }
  }

  String _getElectricianUnitSpeech(
    ElectricianCalculation calculation,
    double value,
    String prefix, {
    _ElectricianAcPowerType? acPowerType,
  }) {
    // Prefix je např. 'mili', 'kilo', ''
    // value je jiż přeškálovaná hodnota
    final absValue = value.abs();
    final isWholeNumber = absValue == absValue.roundToDouble();
    final wholeValue = absValue.toInt();

    if (_isEnglish()) {
      String unit;
      switch (calculation) {
        case ElectricianCalculation.voltage:
          unit = 'volt';
          break;
        case ElectricianCalculation.current:
          unit = 'ampere';
          break;
        case ElectricianCalculation.resistance:
          unit = 'ohm';
          break;
        case ElectricianCalculation.power:
          unit = 'watt';
          break;
        case ElectricianCalculation.acPower:
          switch (acPowerType) {
            case _ElectricianAcPowerType.apparent:
              unit = 'volt-ampere';
              break;
            case _ElectricianAcPowerType.reactive:
              unit = 'var';
              break;
            case _ElectricianAcPowerType.active:
            case null:
              unit = 'watt';
              break;
          }
          break;
        case ElectricianCalculation.reactanceCapacitive:
        case ElectricianCalculation.reactanceInductive:
          unit = 'ohm';
          break;
      }
      switch (prefix) {
        case 'mili':
          unit = 'milli$unit';
          break;
        case 'mikro':
          unit = 'micro$unit';
          break;
        case 'nano':
          unit = 'nano$unit';
          break;
        case 'piko':
          unit = 'pico$unit';
          break;
        case 'kilo':
          unit = 'kilo$unit';
          break;
        case 'mega':
          unit = 'mega$unit';
          break;
        case 'giga':
          unit = 'giga$unit';
          break;
      }
      if (isWholeNumber && wholeValue == 1) {
        return unit;
      }
      return '${unit}s';
    }

    String unit = '';
    switch (calculation) {
      case ElectricianCalculation.voltage:
        unit = 'volt';
        break;
      case ElectricianCalculation.current:
        unit = 'ampér';
        break;
      case ElectricianCalculation.resistance:
        unit = 'ohm';
        break;
      case ElectricianCalculation.power:
        unit = 'watt';
        break;
      case ElectricianCalculation.acPower:
        switch (acPowerType) {
          case _ElectricianAcPowerType.apparent:
            unit = 'voltampér';
            break;
          case _ElectricianAcPowerType.reactive:
            unit = 'var';
            break;
          case _ElectricianAcPowerType.active:
          case null:
            unit = 'watt';
            break;
        }
        break;
      case ElectricianCalculation.reactanceCapacitive:
      case ElectricianCalculation.reactanceInductive:
        unit = 'ohm';
        break;
    }

    // Aplikace prefixu na základní jednotku
    if (prefix == 'mili')
      unit = 'mili${unit == 'ohm' ? 'ohm' : unit}';
    else if (prefix == 'mikro')
      unit = 'mikro${unit == 'ohm' ? 'ohm' : unit}';
    else if (prefix == 'nano')
      unit = 'nano${unit == 'ohm' ? 'ohm' : unit}';
    else if (prefix == 'piko')
      unit = 'piko${unit == 'ohm' ? 'ohm' : unit}';
    else if (prefix == 'kilo')
      unit = 'kilo${unit == 'ohm' ? 'ohm' : unit}';
    else if (prefix == 'mega')
      unit = 'mega${unit == 'ohm' ? 'ohm' : unit}';
    else if (prefix == 'giga')
      unit = 'giga${unit == 'ohm' ? 'ohm' : unit}';

    // Gramatické tvary
    if (isWholeNumber && wholeValue == 1) {
      // Základní jednotka, např. 1 volt, 1 kiloampér
      return unit;
    }

    if (isWholeNumber && wholeValue >= 2 && wholeValue <= 4) {
      // Plural 2-4, např. 2 volty, 2 kiloampéry
      if (unit.endsWith('volt')) return '${unit}y';
      if (unit.endsWith('ampér')) return '${unit}y';
      if (unit.endsWith('ohm')) return '${unit}y';
      return '${unit}y'; // Default
    }

    // Genitiv plural, např. 5 voltů, 5 kiloampérů
    if (unit.endsWith('volt')) return '${unit}ů';
    if (unit.endsWith('ampér')) return '${unit}ů';
    if (unit.endsWith('ohm')) return '${unit}ů';
    return '${unit}ů';
  }

  void _selectElectricianCalculation(ElectricianCalculation calculation) {
    setState(() {
      _selectedElectricianCalculation = calculation;
    });
    if (calculation == ElectricianCalculation.power) {
      say(_l10n.powerCalculationAnnouncement);
      unawaited(_showPowerCombinationDialog());
      return;
    }
    if (calculation == ElectricianCalculation.acPower) {
      unawaited(_showAcPowerTypeDialog());
      return;
    }
    if (calculation == ElectricianCalculation.resistance) {
      unawaited(_showResistanceTypeDialog());
      return;
    }
    final calculationName = _getElectricianCalculationName(calculation);
    final inputDescription = _getElectricianInputDescription(calculation);
    say(_l10n.calcIntro(calculationName, inputDescription));
  }

  List<double> _parseElectricianInputValues(
    String input, {
    int expectedCount = 2,
  }) {
    final parts = <String>[];
    var depth = 0;
    var start = 0;
    for (var i = 0; i < input.length; i++) {
      final char = input[i];
      if (char == '(') depth++;
      if (char == ')') {
        depth--;
        if (depth < 0) throw _ElectricianInputException(_l10n.elecFormatError);
      }
      if (char == ';' && depth == 0) {
        parts.add(input.substring(start, i));
        start = i + 1;
      }
    }
    if (depth != 0) throw _ElectricianInputException(_l10n.elecFormatError);
    parts.add(input.substring(start));
    if (parts.length != expectedCount ||
        parts.any((part) => part.trim().isEmpty)) {
      throw _ElectricianInputException(
        expectedCount == 3
            ? _l10n.elecThreeValuesError
            : _l10n.elecTwoValuesError,
      );
    }

    try {
      return parts.map((part) => _evaluateExpression(part.trim())).toList();
    } catch (e) {
      throw _ElectricianInputException(_l10n.elecFormatError);
    }
  }

  double _calculateElectricianResult(String input) {
    if (_selectedElectricianCalculation == ElectricianCalculation.acPower) {
      final acType = _electricianAcPowerType;
      if (acType == null) {
        throw _ElectricianInputException(_l10n.acPowerSelectionTitle);
      }
      final expectedCount = acType == _ElectricianAcPowerType.apparent ? 2 : 3;
      final values = _parseElectricianInputValues(
        input,
        expectedCount: expectedCount,
      );
      try {
        switch (acType) {
          case _ElectricianAcPowerType.active:
            return activePower(values[0], values[1], values[2]);
          case _ElectricianAcPowerType.apparent:
            return apparentPower(values[0], values[1]);
          case _ElectricianAcPowerType.reactive:
            return reactivePower(values[0], values[1], values[2]);
        }
      } on ElectricianInputException catch (e) {
        throw _ElectricianInputException(e.message);
      }
    }

    if (_selectedElectricianCalculation == ElectricianCalculation.resistance &&
        _electricianResistanceType == _ElectricianResistanceType.wire) {
      final values = _parseElectricianInputValues(input, expectedCount: 3);
      // Doménové chyby se hlásí lokalizovaně ze skutečných hodnot; služba
      // zůstává autoritativní validace pro přímé volání. Do catch níže pak
      // smí spadnout už jen přetečení výsledku z konečných vstupů.
      if (values.any((v) => !v.isFinite)) {
        throw _ElectricianInputException(_l10n.elecFormatError);
      }
      if (values[2] == 0) {
        throw _ElectricianInputException(_l10n.elecSectionZeroError);
      }
      if (values.any((v) => v < 0)) {
        throw _ElectricianInputException(_l10n.elecWireNegativeError);
      }
      try {
        return wireResistance(values[0], values[1], values[2]);
      } on ElectricianInputException catch (_) {
        throw _ElectricianInputException(_l10n.elecInvalidResult);
      }
    }

    final values = _parseElectricianInputValues(input);
    final first = values[0];
    final second = values[1];

    switch (_selectedElectricianCalculation) {
      case ElectricianCalculation.acPower:
        throw StateError('acPower is handled above');
      case ElectricianCalculation.voltage:
        return first * second;
      case ElectricianCalculation.current:
        if (second == 0) {
          throw const _ElectricianInputException(
            'Odpor nesmí být nula při výpočtu proudu.',
          );
        }
        return first / second;
      case ElectricianCalculation.resistance:
        if (second == 0) {
          throw const _ElectricianInputException(
            'Proud nesmí být nula při výpočtu odporu.',
          );
        }
        return first / second;
      case ElectricianCalculation.power:
        final combo = _electricianPowerCombination;
        if (combo == null) {
          throw const _ElectricianInputException(
            'Pro výpočet výkonu nejprve vyberte kombinaci známých veličin.',
          );
        }
        if (combo == _ElectricianPowerCombination.voltageResistance &&
            second == 0) {
          throw const _ElectricianInputException(
            'Odpor nesmí být nula při výpočtu výkonu z napětí a odporu.',
          );
        }
        try {
          switch (combo) {
            case _ElectricianPowerCombination.voltageCurrent:
              return powerUI(first, second);
            case _ElectricianPowerCombination.currentResistance:
              return powerIR(first, second);
            case _ElectricianPowerCombination.voltageResistance:
              return powerUR(first, second);
          }
        } on ElectricianInputException catch (e) {
          throw _ElectricianInputException(e.message);
        }
      case ElectricianCalculation.reactanceCapacitive:
        try {
          return reactanceCapacitive(first, second);
        } on ElectricianInputException catch (e) {
          throw _ElectricianInputException(e.message);
        }
      case ElectricianCalculation.reactanceInductive:
        try {
          return reactanceInductive(first, second);
        } on ElectricianInputException catch (e) {
          throw _ElectricianInputException(e.message);
        }
    }
  }

  bool _isSelectedElectricianButton(String label) {
    final calculation = _electricianCalculationFromButton(label);
    return calculation != null &&
        calculation == _selectedElectricianCalculation;
  }

  String? _getElectricianButtonSemanticLabel(String label) {
    final calculation = _electricianCalculationFromButton(label);
    if (calculation == null) {
      return null;
    }

    final baseLabel = _getButtonName(label);
    if (calculation == _selectedElectricianCalculation) {
      return '${baseLabel}, ${_s('vybráno', 'selected')}';
    }
    return baseLabel;
  }

  /// Dialog s výběrem kombinace známých veličin pro výpočet výkonu (PWR_P).
  /// RadioListTile zajistí, že výběr je slyšitelný a ovladatelný i bez
  /// barevného zvýraznění (klávesnice, TalkBack, NVDA). Po volbě se dialog
  /// zavře a vrátí se primární fokus kalkulačce.
  Future<void> _showPowerCombinationDialog({
    bool announceInstruction = true,
  }) async {
    final currentCombination = _electricianPowerCombination;
    String? instructionToAnnounce;
    await showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.powerSelectionTitle,
      // Spolehlivý přístupný název: bez něj by čtečka na Androidu/Windows
      // přečetla jen výchozí roli „Upozornění“ (viz Dialog.semanticLabel).
      announceRouteNameOnWindows: false,
      builder: (dialogContext) => AlertDialog(
        semanticLabel: _l10n.powerSelectionTitle,
        title: Semantics(header: true, child: Text(_l10n.powerSelectionTitle)),
        // Nadpis i obsah se scrollovají společně, tlačítka zůstanou dole.
        // S výchozím `scrollable: false` má obsah jen zbytek výšky
        // obrazovky a při velkém písma (čtečka, škála písma dialogů) by
        // byl oříznutý – u střídavého výkonu navíc nadpis sám zabere
        // celou výšku dialogu a obsah by nedostal žádné místo.
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Nadpis je už v `title` – v obsahu se nesmí opakovat.
            const SizedBox(height: 16),
            Text(
              currentCombination == null
                  ? _l10n.electricianNothingSelectedYet
                  : _l10n.electricianCurrentlySelected(
                      _powerComboLabel(currentCombination),
                    ),
            ),
            for (final combo in _ElectricianPowerCombination.values)
              RadioListTile<_ElectricianPowerCombination>(
                title: Text(_powerComboLabel(combo)),
                subtitle: Text(_powerComboFormula(combo)),
                value: combo,
                groupValue: currentCombination,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (v) {
                  if (v == null) return;
                  final previous = _electricianPowerCombination;
                  setState(() {
                    _electricianPowerCombination = v;
                    // Již zadané hodnoty se při změně kombinace tiše
                    // nepřepočítávají na jiné veličiny.
                    if (previous != null &&
                        previous != v &&
                        display.isNotEmpty) {
                      display = '';
                      _cursorPosition = 0;
                    }
                  });
                  Navigator.of(dialogContext).pop();
                  instructionToAnnounce = _powerInstruction(v);
                },
              ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: currentCombination == null
                ? null
                : () {
                    Navigator.of(dialogContext).pop();
                    instructionToAnnounce = _powerInstruction(
                      currentCombination,
                    );
                  },
            child: Text(_l10n.electricianUseSelectedCalculation),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(_s('Zavřít', 'Close')),
          ),
        ],
      ),
    );
    if (instructionToAnnounce != null && mounted && announceInstruction) {
      // Na Windows může NVDA ještě směrovat oznámení do dialogové live
      // region během zavírací animace. Android oznámení funguje bez čekání.
      if (defaultTargetPlatform == TargetPlatform.windows) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      say(instructionToAnnounce!);
    }
  }

  String _powerComboLabel(_ElectricianPowerCombination combo) {
    switch (combo) {
      case _ElectricianPowerCombination.voltageCurrent:
        return _l10n.powerLabelVoltageCurrent;
      case _ElectricianPowerCombination.currentResistance:
        return _l10n.powerLabelCurrentResistance;
      case _ElectricianPowerCombination.voltageResistance:
        return _l10n.powerLabelVoltageResistance;
    }
  }

  String _powerComboFormula(_ElectricianPowerCombination combo) {
    switch (combo) {
      case _ElectricianPowerCombination.voltageCurrent:
        return _l10n.powerFormulaVoltageCurrent;
      case _ElectricianPowerCombination.currentResistance:
        return _l10n.powerFormulaCurrentResistance;
      case _ElectricianPowerCombination.voltageResistance:
        return _l10n.powerFormulaVoltageResistance;
    }
  }

  String _powerInstruction(_ElectricianPowerCombination combo) {
    switch (combo) {
      case _ElectricianPowerCombination.voltageCurrent:
        return _l10n.powerInstructionVoltageCurrent;
      case _ElectricianPowerCombination.currentResistance:
        return _l10n.powerInstructionCurrentResistance;
      case _ElectricianPowerCombination.voltageResistance:
        return _l10n.powerInstructionVoltageResistance;
    }
  }

  /// Dialog s výběrem druhu jednofázového střídavého výkonu (AC_PWR).
  Future<void> _showAcPowerTypeDialog({bool announceInstruction = true}) async {
    final currentType = _electricianAcPowerType;
    String? instructionToAnnounce;
    await showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.acPowerSelectionTitle,
      announceRouteNameOnWindows: false,
      builder: (dialogContext) => AlertDialog(
        semanticLabel: _l10n.acPowerSelectionTitle,
        title: Semantics(
          header: true,
          child: Text(_l10n.acPowerSelectionTitle),
        ),
        // Stejně jako u výkonu výše: nadpis i obsah se scrollovají spolu.
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SizedBox(height: 16),
            Text(
              currentType == null
                  ? _l10n.electricianNothingSelectedYet
                  : _l10n.electricianCurrentlySelected(
                      _acPowerTypeLabel(currentType),
                    ),
            ),
            for (final type in _ElectricianAcPowerType.values)
              RadioListTile<_ElectricianAcPowerType>(
                title: Text(_acPowerTypeLabel(type)),
                subtitle: Text(_acPowerTypeFormula(type)),
                value: type,
                groupValue: currentType,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (v) {
                  if (v == null) return;
                  final previous = _electricianAcPowerType;
                  setState(() {
                    _electricianAcPowerType = v;
                    if (previous != null &&
                        previous != v &&
                        display.isNotEmpty) {
                      display = '';
                      _cursorPosition = 0;
                    }
                  });
                  Navigator.of(dialogContext).pop();
                  instructionToAnnounce = _acPowerTypeInstruction(v);
                },
              ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: currentType == null
                ? null
                : () {
                    Navigator.of(dialogContext).pop();
                    instructionToAnnounce = _acPowerTypeInstruction(
                      currentType,
                    );
                  },
            child: Text(_l10n.electricianUseSelectedCalculation),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(_s('Zavřít', 'Close')),
          ),
        ],
      ),
    );
    if (instructionToAnnounce != null && mounted && announceInstruction) {
      // Na Windows může NVDA ještě směrovat oznámení do dialogové live
      // region během zavírací animace. Android oznámení funguje bez čekání.
      if (defaultTargetPlatform == TargetPlatform.windows) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      say(instructionToAnnounce!);
    }
  }

  String _acPowerTypeLabel(_ElectricianAcPowerType type) {
    switch (type) {
      case _ElectricianAcPowerType.active:
        return _l10n.acPowerLabelActive;
      case _ElectricianAcPowerType.apparent:
        return _l10n.acPowerLabelApparent;
      case _ElectricianAcPowerType.reactive:
        return _l10n.acPowerLabelReactive;
    }
  }

  String _acPowerTypeFormula(_ElectricianAcPowerType type) {
    switch (type) {
      case _ElectricianAcPowerType.active:
        return _l10n.acPowerFormulaActive;
      case _ElectricianAcPowerType.apparent:
        return _l10n.acPowerFormulaApparent;
      case _ElectricianAcPowerType.reactive:
        return _l10n.acPowerFormulaReactive;
    }
  }

  String _acPowerTypeInstruction(_ElectricianAcPowerType type) {
    switch (type) {
      case _ElectricianAcPowerType.active:
        return _l10n.acPowerInstructionActive;
      case _ElectricianAcPowerType.apparent:
        return _l10n.acPowerInstructionApparent;
      case _ElectricianAcPowerType.reactive:
        return _l10n.acPowerInstructionReactive;
    }
  }

  /// Dialog s výběrem způsobu výpočtu odporu (OHM_R): z Ohmova zákona,
  /// nebo odpor vodiče. Stejný vzor jako dialogy výkonu – po volbě se
  /// dialog zavře, zazní instrukce a fokus se vrátí kalkulačce.
  Future<void> _showResistanceTypeDialog({
    bool announceInstruction = true,
  }) async {
    final currentType = _electricianResistanceType;
    String? instructionToAnnounce;
    await showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.resistanceSelectionTitle,
      announceRouteNameOnWindows: false,
      builder: (dialogContext) => AlertDialog(
        semanticLabel: _l10n.resistanceSelectionTitle,
        title: Semantics(
          header: true,
          child: Text(_l10n.resistanceSelectionTitle),
        ),
        // Stejně jako u výkonu výše: nadpis i obsah se scrollovají spolu.
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SizedBox(height: 16),
            Text(
              currentType == null
                  ? _l10n.electricianNothingSelectedYet
                  : _l10n.electricianCurrentlySelected(
                      _resistanceTypeLabel(currentType),
                    ),
            ),
            for (final type in _ElectricianResistanceType.values)
              RadioListTile<_ElectricianResistanceType>(
                title: Text(_resistanceTypeLabel(type)),
                subtitle: Text(_resistanceTypeFormula(type)),
                value: type,
                groupValue: currentType,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (v) {
                  if (v == null) return;
                  final previous =
                      _electricianResistanceType ??
                      _ElectricianResistanceType.ohmLaw;
                  setState(() {
                    _electricianResistanceType = v;
                    if (previous != v && display.isNotEmpty) {
                      display = '';
                      _cursorPosition = 0;
                    }
                  });
                  Navigator.of(dialogContext).pop();
                  instructionToAnnounce = _resistanceInstruction(v);
                },
              ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: currentType == null
                ? null
                : () {
                    setState(() => _electricianResistanceType = currentType);
                    Navigator.of(dialogContext).pop();
                    instructionToAnnounce = _resistanceInstruction(currentType);
                  },
            child: Text(_l10n.electricianUseSelectedCalculation),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(_s('Zavřít', 'Close')),
          ),
        ],
      ),
    );
    if (instructionToAnnounce != null && mounted && announceInstruction) {
      // Na Windows může NVDA ještě směrovat oznámení do dialogové live
      // region během zavírací animace. Android oznámení funguje bez čekání.
      if (defaultTargetPlatform == TargetPlatform.windows) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      say(instructionToAnnounce!);
    }
  }

  String _resistanceTypeLabel(_ElectricianResistanceType type) {
    switch (type) {
      case _ElectricianResistanceType.ohmLaw:
        return _l10n.resistanceLabelOhmLaw;
      case _ElectricianResistanceType.wire:
        return _l10n.resistanceLabelWire;
    }
  }

  String _resistanceTypeFormula(_ElectricianResistanceType type) {
    switch (type) {
      case _ElectricianResistanceType.ohmLaw:
        return _l10n.resistanceFormulaOhmLaw;
      case _ElectricianResistanceType.wire:
        return _l10n.resistanceFormulaWire;
    }
  }

  String _resistanceInstruction(_ElectricianResistanceType type) {
    switch (type) {
      case _ElectricianResistanceType.ohmLaw:
        return _l10n.resistanceInstructionOhmLaw;
      case _ElectricianResistanceType.wire:
        return _l10n.resistanceInstructionWireNatural;
    }
  }

  String? _getTimeButtonSemanticLabel(String label) {
    if (_currentMode == CalculatorMode.time && label == '.') {
      return _s('Desetinná čárka', 'Decimal comma');
    }
    return null;
  }

  // --- Čas helpers ---
  int _parseHmsToSeconds(String input) {
    final s = input.trim();
    if (s.isEmpty) throw _TimeInputException(_l10n.timeInvalidFormat);
    if (!s.contains(':')) {
      // Single number = seconds or decimal minutes
      final v = double.tryParse(s.replaceAll(',', '.'));
      if (v == null) throw _TimeInputException(_l10n.timeInvalidFormat);
      if (_timeDecimalMinutesEnabled) {
        return (v * 60).round();
      }
      return v.round();
    }
    final parts = s.split(':');
    if (parts.length == 2 || parts.length == 3) {
      final nums = parts.map((p) => int.tryParse(p.trim())).toList();
      if (nums.any((n) => n == null))
        throw _TimeInputException(_l10n.timeInvalidFormat);
      if (parts.length == 2) {
        final h = nums[0]!;
        final m = nums[1]!;
        if (m < 0 || m >= 60 || h < 0)
          throw _TimeInputException(_l10n.timeInvalidFormat);
        return h * 3600 + m * 60;
      } else {
        final h = nums[0]!;
        final m = nums[1]!;
        final sec = nums[2]!;
        if (m < 0 || m >= 60 || sec < 0 || sec >= 60 || h < 0) {
          throw _TimeInputException(_l10n.timeInvalidFormat);
        }
        return h * 3600 + m * 60 + sec;
      }
    }
    throw _TimeInputException(_l10n.timeInvalidFormat);
  }

  String _formatSecondsToHms(int totalSeconds) {
    final neg = totalSeconds < 0;
    int sec = totalSeconds.abs();
    final h = sec ~/ 3600;
    sec %= 3600;
    final m = sec ~/ 60;
    final s = sec % 60;
    final hms =
        '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    return neg ? '-$hms' : hms;
  }

  String _formatSecondsToSpeech(int totalSeconds) {
    final neg = totalSeconds < 0;
    int sec = totalSeconds.abs();
    final h = sec ~/ 3600;
    sec %= 3600;
    final m = sec ~/ 60;
    final s = sec % 60;
    final parts = <String>[];
    if (h > 0) parts.add(_getTimeUnitSpeech('h', h.toDouble()));
    if (m > 0 || h > 0) parts.add(_getTimeUnitSpeech('min', m.toDouble()));
    parts.add(_getTimeUnitSpeech('s', s.toDouble()));
    // Build spoken number + unit
    final buffer = StringBuffer();
    if (neg) buffer.write('${_s('mínus ', 'minus ')}');
    // We need to inject numbers: e.g. "2 hodiny 15 minut 30 sekund"
    // _getTimeUnitSpeech returns declension form, we need to prepend number
    // But for simplicity construct manually
    String speech = '';
    if (h > 0)
      speech +=
          '${_formatSpokenNumber(h.toDouble())} ${_getTimeUnitSpeech('h', h.toDouble(), context: 'base')} ';
    if (m > 0 || h > 0) {
      speech +=
          '${_formatSpokenNumber(m.toDouble())} ${_getTimeUnitSpeech('min', m.toDouble(), context: 'base')} ';
    }
    speech +=
        '${_formatSpokenNumber(s.toDouble())} ${_getTimeUnitSpeech('s', s.toDouble(), context: 'base')}';
    if (neg) speech = '${_s('mínus ', 'minus ')}$speech';
    return speech.trim();
  }

  /// Pro hlášky TO_SEC / TO_HMS určuje hodnotu a jednotku první části
  /// věty podle formátu vstupu a přepínače desetinných minut:
  /// - vstup obsahuje dvojtečku (HH:MM[:SS]) -> přepočtené sekundy,
  ///   protože časový zápis není sám o sobě sekundami,
  /// - holé číslo s zapnutým přepínačem -> desetinné minuty,
  /// - jinak -> sekundy (případně s desetinnou částí).
  ///
  /// Skloňování jednotky řeší `[_getUnitSpeech]` (slovník jednotek),
  /// takže hlášky zůstávají konzistentní s ostatními částmi aplikace.
  ({String value, String unit}) _timeSourcePhrase(
    String src,
    int totalSeconds,
  ) {
    if (src.trim().isEmpty) {
      return (
        value: totalSeconds.toString(),
        unit: _getUnitSpeech('s', value: totalSeconds.toDouble()),
      );
    }
    final dv = double.tryParse(src.replaceAll(',', '.'));
    if (src.contains(':')) {
      return (
        value: totalSeconds.toString(),
        unit: _getUnitSpeech('s', value: totalSeconds.toDouble()),
      );
    }
    if (_timeDecimalMinutesEnabled) {
      return (
        value: src,
        unit: dv == null
            ? _getUnitSpeech('min', context: 'z')
            : _getUnitSpeech('min', value: dv),
      );
    }
    return (
      value: src,
      unit: dv == null
          ? _getUnitSpeech('s', context: 'z')
          : _getUnitSpeech('s', value: dv),
    );
  }

  String _getTimeUnitSpeech(
    String unit,
    double value, {
    String context = 'base',
  }) {
    // Reuse _unitSpeechData for s/min/h
    return _getUnitSpeech(unit, value: value, context: context);
  }

  String _getCurrentTimeHms() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
  }

  Future<void> _insertCurrentTime() async {
    final hms = _getCurrentTimeHms();
    setState(() {
      display =
          display.substring(0, _cursorPosition) +
          hms +
          display.substring(_cursorPosition);
      _cursorPosition += hms.length;
      _hasResult = false;
    });
    final spoken = _formatSecondsToSpeech(_parseHmsToSeconds(hms));
    speak(_l10n.timeCurrentIs(spoken));
  }

  String _calculateTimeResult(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) throw _TimeInputException(_l10n.timeInvalidFormat);
    // Check for single time -> normalize
    if (!trimmed.contains('+') &&
        !trimmed.contains('-') &&
        !trimmed.contains(';')) {
      // _parseHmsToSeconds zvládne jak HH:MM[:SS], tak holé číslo –
      // to se chová podle přepínače desetinných minut (sekundy/minuty).
      final sec = _parseHmsToSeconds(trimmed);
      return _formatSecondsToHms(sec);
    }
    // Split by + or - or ; (treat ; as diff)
    if (trimmed.contains(';')) {
      final parts = trimmed.split(';');
      if (parts.length != 2) throw _TimeInputException(_l10n.timeInvalidFormat);
      final a = _parseHmsToSeconds(parts[0].trim());
      final b = _parseHmsToSeconds(parts[1].trim());
      final diff = (a - b).abs();
      return _formatSecondsToHms(diff);
    }
    // Find operator + or - (last occurrence, but simple)
    int plusIdx = trimmed.lastIndexOf('+');
    int minusIdx = trimmed.lastIndexOf('-');
    // Skip leading minus
    if (minusIdx == 0) minusIdx = trimmed.indexOf('-', 1);
    int opIdx = -1;
    String op = '+';
    if (plusIdx > 0 && minusIdx > 0) {
      opIdx = plusIdx > minusIdx ? plusIdx : minusIdx;
      op = plusIdx > minusIdx ? '+' : '-';
    } else if (plusIdx > 0) {
      opIdx = plusIdx;
      op = '+';
    } else if (minusIdx > 0) {
      opIdx = minusIdx;
      op = '-';
    }
    if (opIdx < 0) throw _TimeInputException(_l10n.timeInvalidFormat);
    final left = trimmed.substring(0, opIdx).trim();
    final right = trimmed.substring(opIdx + 1).trim();
    final a = _parseHmsToSeconds(left);
    final b = _parseHmsToSeconds(right);
    final res = op == '+' ? a + b : a - b;
    return _formatSecondsToHms(res);
  }

  // --- Měna helpers ---
  String _getCurrencySpeech(
    String code,
    double value, {
    String context = 'base',
  }) {
    final absVal = value.abs();
    final isWhole = absVal == absVal.roundToDouble();
    final intVal = absVal.round();
    if (_isEnglish()) {
      final en = _currencySpeechDataEn[code];
      if (en == null) return code;
      if (isWhole && intVal == 1) return en['base']!;
      return en['plural']!;
    } else {
      final cs = _currencySpeechData[code];
      if (cs == null) return code;
      final forms = (cs['forms'] as List<String>);
      if (!isWhole) return forms[3];
      if (intVal == 1) return forms[0];
      if (intVal >= 2 && intVal <= 4) return forms[1];
      return forms[2];
    }
  }

  String _formatCurrencyRate(double rate) {
    return _formatNumber(rate).replaceAll('.', ',');
  }

  Future<void> _convertCurrency() async {
    try {
      double value;
      if (display.trim().isNotEmpty) {
        value = _evaluateExpression(display.trim());
      } else if (_hasResult) {
        value = double.parse(_lastResult.replaceAll(',', '.'));
      } else {
        throw Exception('no value');
      }
      final fromRate = _currencyRates[_currencyFrom]!;
      final toRate = _currencyRates[_currencyTo]!;
      if (fromRate == 0 || toRate == 0) throw Exception('zero rate');
      final result = value * (fromRate / toRate);
      if (result.isNaN || result.isInfinite) throw Exception('invalid');
      final resStr = _formatNumber(result);
      final spokenValue = _formatSpokenNumber(value);
      final spokenResult = _formatSpokenNumber(result);
      final fromSpeech = _getCurrencySpeech(_currencyFrom, value);
      final toSpeech = _getCurrencySpeech(_currencyTo, result);
      final rateStr = _formatCurrencyRate(
        toRate / fromRate,
      ); // 1 from = X to? Actually show CZK per 1, simpler show course
      // Show course as 1 from = X to  OR use stored rate display
      setState(() {
        _lastResult = resStr;
        display = '';
        _hasResult = true;
        _lastNumericValue = result;
        // Měnový výsledek je speciální kontext: zlomek nevhodný.
        _lastResultIsPlainNumeric = false;
        _invalidateApproxStatFractionFlags();
        _fractionOverride = null;
        // Nový výsledek ruší přesná metadata (klíč + generace).
        _lastExact = null;
        _lastExactKey = '';
        _resultGeneration++;
        _lastExactGeneration = _resultGeneration;
      });
      _addToHistory(
        '${value.toString()} $_currencyFrom → $_currencyTo',
        resStr,
        numericValue: result,
        mode: 'currency',
        conversionFrom: _currencyFrom,
        conversionTo: _currencyTo,
        conversionInputValue: value,
      );
      // R4: jedna hláška jednotným kanálem (dříve force-bypass přes SR).
      unawaited(
        announceEvent(
          _l10n.currencyConverted(
            spokenValue,
            fromSpeech,
            toSpeech,
            spokenResult,
            toSpeech,
            rateStr,
          ),
          category: SpeechCategory.actionConfirm,
          isNumeric: true,
          interruptCurrentSpeech: true,
        ),
      );
    } catch (_) {
      // R9: jedna chybová hláška (dříve speak(force) + announce SnackBaru).
      unawaited(
        announceEvent(
          _l10n.conversionError,
          category: SpeechCategory.error,
          interruptCurrentSpeech: true,
        ),
      );
      _showAccessibleSnackBar(_l10n.conversionError, announce: false);
    }
  }

  String _formatCurrencyDate(DateTime? dt) {
    if (dt == null) return '-';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.$y $hh:$mm';
  }

  Future<void> _updateCurrencyRatesOnline({bool silent = false}) async {
    if (_currencyLoading) return;
    setState(() => _currencyLoading = true);
    if (!silent) {
      unawaited(
        announceEvent(
          _l10n.currencyUpdating,
          category: SpeechCategory.actionConfirm,
        ),
      );
    }
    final service = CurrencyService();
    final result = await service.fetchCnbRates();
    service.close();
    if (!mounted) return;
    setState(() => _currencyLoading = false);
    if (result != null) {
      // Merge: keep CZK 1.0, update others, keep manual currencies not in CNB
      setState(() {
        for (final e in result.rates.entries) {
          _currencyRates[e.key] = e.value;
        }
        _currencyLastUpdate = DateTime.now();
      });
      await _saveCurrencyRates();
      if (!silent) {
        // R9: oznamuje pouze SnackBar (dříve speak(force) + announce).
        _showAccessibleSnackBar(_l10n.currencyUpdated);
      }
    } else {
      if (!silent) {
        // R9: oznamuje pouze SnackBar (dříve speak(force) + announce).
        _showAccessibleSnackBar(_l10n.currencyOfflineError);
      }
    }
  }

  Future<void> _saveCurrencyRates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('currencyRates', jsonEncode(_currencyRates));
      await prefs.setString('currencyFrom', _currencyFrom);
      await prefs.setString('currencyTo', _currencyTo);
      if (_currencyLastUpdate != null) {
        await prefs.setString(
          'currencyLastUpdate',
          _currencyLastUpdate!.toIso8601String(),
        );
      }
    } catch (_) {}
  }

  void _showCurrencyManagerDialog() {
    showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.currencyManageTitle,
      builder: (ctx) => _CurrencyManagerDialog(parent: this),
    );
  }

  @override
  void initState() {
    super.initState();
    _initializeDefaultElectricianSelections();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_handlePrimaryFocusChanged);
    // Počáteční fokus + režim Z1 nezávisí na načtení verze (dříve visely na
    // dokončení PackageInfo v _initAppVersion). Viz [_initPrimaryFocus].
    _initPrimaryFocus();
    _listenForAccessibilityStateChanges();
    _refreshAccessibilityState();
    _initTts();
    _initAppVersion();
    _directImportService = DirectImportService(onImport: _handleDirectImport);
    unawaited(
      _directImportService!.start().catchError((Object error) {
        debugPrint('Direct import service start failed: $error');
      }),
    );
    // Jednotný Quick Setup: plánování nezávislé na stats/TTS načítání,
    // aby visící I/O nemohlo zablokovat onboarding. Draft se staví až po
    // dokončení _configLoaded (globály + profily), viz _maybeShowQuickSetup.
    final setupDelay = _sayWelcome
        ? const Duration(milliseconds: 2200)
        : const Duration(milliseconds: 1000);
    // Timer (místo Future.delayed): lze zrušit v dispose, aby testy
    // nekončily s pending timerem. _quickSetupShown navíc brání duplicitě.
    _quickSetupTimer = Timer(setupDelay, () async {
      if (mounted) await _maybeShowQuickSetup();
    });
    _dialogFontScaleNotifier.value = _dialogFontScale;
    _readingOrderFocusNode.addListener(() {
      if (mounted) setState(() {});
    });
    // Z6: rebuild při změně klávesnicového fokusu vstupní proxy. SDK při
    // ZÍSKÁNÍ fokusu samo `setState` nevolá
    // (`EditableTextState._handleFocusChanged` volá `setState` jen při
    // ztrátě fokusu), takže by `RenderEditable` nikdy nedostal
    // `hasFocus: true` a do sémantiky by se nedostal skutečný `isFocused`
    // ani akce `setSelection` (oba se publikují POUZE při fokusu, viz
    // `rendering/editable.dart`). Listener pouze zajistí překreslení;
    // hodnotu fokusu stále čte framework z [_displayA11yFocusNode] —
    // žádný fokusový stav se nepředstírá. Stejný vzor jako výše u
    // [_readingOrderFocusNode]; uzel je vlastní a dispozuje se v [dispose].
    _displayA11yFocusNode.addListener(_handleA11yProxyFocusChanged);
    for (final node in _modeChipFocusNodes.values) {
      node.addListener(_handleModeChipFocusChanged);
    }
  }

  /// Přepínač režimů: pouze rebuild, aby sémantika chipu přečetla
  /// skutečný `focused` ze svého FocusNode (viz [_modeChipFocusNodes]).
  void _handleModeChipFocusChanged() {
    if (mounted) setState(() {});
  }

  /// Z6: viz poznámka v [initState] — pouze rebuild, aby `RenderEditable`
  /// publikoval skutečné `isFocused`/`setSelection` po získání fokusu.
  void _handleA11yProxyFocusChanged() {
    if (!mounted) return;
    setState(() {});
  }

  /// Jediné místo počátečního nastavení klávesnicového fokusu a režimu
  /// ovládání výrazu (Z1). Volá se synchronně z [initState], NEZÁVISLE na
  /// načtení verze ([_initAppVersion]): `requestFocus()` na ještě
  /// nepřipojeném uzlu SDK odloží a udělí fokus při prvním buildu
  /// (`FocusNode._doRequestFocus` → `_requestFocusWhenReparented`,
  /// focus_manager.dart), takže fokus je nastaven hned při prvním attachi —
  /// nejčasnější bezpečný okamžik a bez závislosti na platform kanálu.
  /// Opakované volání je zbytečné (requestFocus je idempotentní); protože
  /// jde o jediné volací místo, nemůže vzniknout duplicitní inicializace.
  void _initPrimaryFocus() {
    // Z1: requestFocus PŘED zapnutím režimu, aby jej listener fokusu
    // nemohl předčasně vypnout (při rovnosti s _mainFocusNode nic
    // neshazuje — viz _handlePrimaryFocusChanged).
    _mainFocusNode.requestFocus();
    _expressionControlActive = true;
    _expressionControlOffReason = _ExpressionControlOffReason.none;
  }

  /// Načtení verze aplikace. Pouze verze — počáteční fokus ani Z1 zde NEJSOU
  /// (viz [_initPrimaryFocus], volané z [initState]). Chyba načtení verze
  /// nesmí bránit běžnému používání kalkulačky: zůstane prázdná verze a
  /// guardy v [_checkForUpdates], [_checkForNews] i
  /// [_maybeRunDevAutodiagnostics] ji bezpečně přeskočí.
  Future<void> _initAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      // Jediný zápis verze (notifier je zdroj pravdy; getter ji jen čte).
      _appVersionNotifier.value = '${info.version}+${info.buildNumber}';
    } catch (_) {
      // Verze se nepodařila načíst — kalkulačka pokračuje bez verze.
    }
    if (mounted) {
      unawaited(_runStartupNetworkChecks());
    }
  }

  /// Poskytovatel aktualizací pro tuto build variantu.
  ///
  /// Při rozporu Dart ↔ `BuildConfig.DIST_CHANNEL` ([DistRuntimeCheck.mismatch])
  /// se vždy vrací [DisabledUpdaterProvider] – chyba konfigurace nesmí
  /// nikdy spustit aktualizační flow jiné varianty.
  UpdaterProvider get _updaterProvider {
    if (_distRuntimeCheck == DistRuntimeCheck.mismatch) {
      return const DisabledUpdaterProvider();
    }
    return activeUpdaterProvider;
  }

  Future<void> _runStartupNetworkChecks() async {
    await _welcomeFinished.future;
    await _quickSetupFinished.future;
    if (!mounted) return;
    // Nejdřív ověřit shodu Gradle ↔ Dart; až potom cokoli kontrolovat.
    _distRuntimeCheck = await checkDistRuntimeChannel();
    _checkForUpdates();
    _checkForNews();
    _maybeRunDevAutodiagnostics();
  }

  void _maybeRunDevAutodiagnostics() {
    if (_devAutoDiagShown) return;
    if (!_devModeEnabled || !_devAutoDiagnosticEnabled) return;
    if (!mounted) return;
    // Vyžaduje načtenou verzi – pokud ještě není, odloží se
    // (voláno znovu po dokončení _initAppVersion i po načtení nastavení).
    if (_currentAppVersion.isEmpty) {
      return;
    }
    _devAutoDiagShown = true;
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted && _devModeEnabled && _devAutoDiagnosticEnabled) {
        _runDisplayDiagnostics();
      }
    });
  }

  String get _currentNumericVersion {
    return _currentAppVersion.split('+').first;
  }

  Future<void> _checkForNews() async {
    if (CalculatorScreen.skipNetworkUpdatesForTest ||
        !mounted ||
        _updateDialogShown) {
      return;
    }
    // Bez načtené verze nelze porovnávat – odloží se na dokončení loadu.
    if (_currentAppVersion.isEmpty) {
      return;
    }
    if (_lastSeenNewsVersion == null) {
      return;
    }
    final currentNumeric = _currentNumericVersion;
    if (_lastSeenNewsVersion == currentNumeric) {
      return;
    }

    final checker = GitHubReleaseChecker();
    final result = await checker.fetchRecentReleasesWithResult(
      owner: 'Johny45-open',
      repo: 'Mluvici_kalkulacka',
      perPage: 30,
      page: 1,
    );
    checker.close();
    if (!mounted) return;

    // Uložit cache při úspěchu, i když currentRelease není nalezena
    if (result.isSuccess && result.releases.isNotEmpty) {
      await _saveNewsCache(result.releases);
    }

    final currentRelease = _findReleaseForVersion(
      result.releases,
      currentNumeric,
    );
    if (currentRelease == null) {
      return;
    }

    await _markNewsSeen(currentNumeric);

    await _showNewsDialog(initialFocusVersion: currentRelease);
  }

  Future<void> _saveNewsCache(List<GitHubReleaseInfo> releases) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = releases
          .map(
            (r) => {
              'tag_name': r.tagName,
              'html_url': r.htmlUrl,
              'body': r.body,
            },
          )
          .toList();
      await prefs.setString('news_cache_json', jsonEncode(jsonList));
      await prefs.setString(
        'news_cache_timestamp',
        DateTime.now().toIso8601String(),
      );
    } catch (_) {}
  }

  GitHubReleaseInfo? _findReleaseForVersion(
    List<GitHubReleaseInfo> releases,
    String numericVersion,
  ) {
    for (final release in releases) {
      if (release.normalizedVersion == numericVersion) {
        return release;
      }
    }
    return null;
  }

  @override
  void dispose() {
    final directImportService = _directImportService;
    _directImportService = null;
    if (directImportService != null) {
      unawaited(directImportService.stop());
    }
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeListener(_handlePrimaryFocusChanged);
    _dialogAnnouncementStack.clear();
    _globalAnnouncementController.dispose();
    _scientificAnnouncementController.dispose();
    final accessibilityEventsSubscription = _accessibilityEventsSubscription;
    _accessibilityEventsSubscription = null;
    if (accessibilityEventsSubscription != null) {
      unawaited(accessibilityEventsSubscription.cancel());
    }
    _quickSetupTimer?.cancel();
    _devTapTimer?.cancel();
    _modeAnnouncementTimer?.cancel();
    _currencyUpdateTimer?.cancel();
    for (final node in _modeChipFocusNodes.values) {
      node.removeListener(_handleModeChipFocusChanged);
      node.dispose();
    }
    _voiceCreationSession?.dispose();
    _mainFocusNode.dispose();
    _displayA11yFocusNode.dispose();
    _resultFocusNode.dispose();
    _displayA11yController.dispose();
    _readingOrderFocusNode.dispose();
    _scrollControllerH.dispose();
    _scrollControllerResultH.dispose();
    _scrollControllerV.dispose();
    _dialogFontScaleNotifier.dispose();
    _appVersionNotifier.dispose();
    super.dispose();
  }

  void _startVoiceSetCreation() {
    final session = _voiceCreationSession;
    if (session != null && !session.finished) {
      session.cancelByUser();
      return;
    }
    _voiceCreationSession = _VoiceSetCreationSession(this)..start();
  }

  void _onVoiceSessionEnded() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAccessibilityFeatures() {
    _refreshAccessibilityState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sekundární signál pro R5: změna accessibleNavigation se projeví
    // přes rebuild i tam, kde engine nevyvolá didChangeAccessibilityFeatures.
    bool mq = false;
    try {
      mq = MediaQuery.accessibleNavigationOf(context);
    } catch (_) {
      mq = false;
    }
    if (_lastMqAccessibleNavigation != mq) {
      _lastMqAccessibleNavigation = mq;
      _refreshAccessibilityState();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kDebugMode) {
      debugPrint('TTS-Diag: AppLifecycleState changed to $state');
    }
    if (state == AppLifecycleState.resumed) {
      _refreshAccessibilityState();
      final service = _directImportService;
      if (service != null && !service.isRunning) {
        unawaited(
          service.start().catchError((Object error) {
            debugPrint('Direct import service resume failed: $error');
          }),
        );
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      final service = _directImportService;
      if (service != null) {
        unawaited(service.stop());
      }
    }
  }

  Future<void> _checkForUpdates() async {
    // Auto-kontrola jen tam, kde ji distribuční kanál připouští (github).
    // Play varianta má aktualizace přes Play, disabled je bezpečný výchozí.
    if (!_updaterProvider.autoCheckOnStartup) return;
    if (CalculatorScreen.skipNetworkUpdatesForTest ||
        _updateDialogShown ||
        !mounted) {
      return;
    }
    // Bez načtené verze nelze porovnávat (prázdná by se jevila starší
    // než jakákoli release). Auto-cesta běží až po loadu; guard pro jistotu.
    if (_currentAppVersion.isEmpty) {
      return;
    }

    final checker = GitHubReleaseChecker();
    final release = await checker.checkForUpdates(
      owner: 'Johny45-open',
      repo: 'Mluvici_kalkulacka',
      currentVersion: _currentAppVersion,
    );

    if (!mounted || release == null || _updateDialogShown) {
      return;
    }

    await _showUpdateDialog(release);
  }

  Future<void> _checkForUpdatesManually() async {
    if (!mounted) return;

    // Rozpor Gradle ↔ Dart: fail-safe jako disabled, ale uživateli to
    // aspoň řekneme (jinak by vypadalo, že se kontrola jen zasekla).
    if (_distRuntimeCheck == DistRuntimeCheck.mismatch) {
      _showAccessibleSnackBar(
        _s(
          'Konfigurace aktualizací je nekonzistentní, kontrola je vypnuta.',
          'Update configuration is inconsistent, the check is disabled.',
        ),
      );
      return;
    }

    final provider = _updaterProvider;

    // Play varianta: žádná vlastní kontrola a žádné stahování APK –
    // jen otevřít stránku aplikace v Google Play.
    if (provider is PlayStoreUpdaterProvider) {
      final opened = await provider.openStorePage();
      if (!mounted) return;
      if (!opened) {
        _showAccessibleSnackBar(
          _s(
            'Stránku v Google Play se nepodařilo otevřít.',
            'Could not open the Google Play page.',
          ),
        );
      }
      return;
    }

    // Disabled (bezpečný výchozí stav): žádné aktualizace.
    if (provider is DisabledUpdaterProvider) {
      _showAccessibleSnackBar(
        _s(
          'Aktualizace nejsou v této sestavě aplikace dostupné.',
          'Updates are not available in this build.',
        ),
      );
      return;
    }

    // Ruční kontrola před dokončením loadu: dříve LateInitializationError,
    // s prázdnou verzí falešný update dialog – proto slušné odmítnutí
    // jediným standardním kanálem.
    if (_currentAppVersion.isEmpty) {
      _showAccessibleSnackBar(
        _s(
          'Verze se ještě načítá, zkuste to za chvíli.',
          'Version is still loading, please try again in a moment.',
        ),
      );
      return;
    }
    final checker = GitHubReleaseChecker();
    final release = await checker.checkForUpdates(
      owner: 'Johny45-open',
      repo: 'Mluvici_kalkulacka',
      currentVersion: _currentAppVersion,
    );
    checker.close();
    if (!mounted) return;
    if (release != null) {
      await _showUpdateDialog(release);
    } else {
      // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
      _showAccessibleSnackBar(_l10n.appIsCurrent);
    }
  }

  @visibleForTesting
  void showUpdateDialogForTest(GitHubReleaseInfo release) {
    unawaited(_showUpdateDialog(release));
  }

  Future<void> _showUpdateDialog(GitHubReleaseInfo release) async {
    setState(() {
      _updateDialogShown = true;
    });

    final updater = AppUpdater();
    List<String> abis = const [];
    if (Platform.isAndroid) {
      try {
        abis = await updater.getSupportedAbis();
      } catch (_) {
        abis = const [];
      }
    }

    final apkAsset = Platform.isAndroid
        ? GitHubReleaseChecker.selectApkAsset(
            release,
            owner: 'Johny45-open',
            repo: 'Mluvici_kalkulacka',
            supportedAbis: abis,
          )
        : null;

    if (!mounted) {
      updater.close();
      return;
    }

    await showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.updateAvailableTitle,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        semanticLabel: _l10n.updateAvailableTitle,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(header: true, child: Text(_l10n.updateAvailableTitle)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                label: _l10n.newVersionSemantics(
                  release.normalizedVersion,
                  _currentAppVersion,
                ),
                child: Text(
                  _l10n.newVersionText(
                    release.normalizedVersion,
                    _currentAppVersion,
                  ),
                ),
              ),
              if (release.releaseSummary.isNotEmpty) ...[
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    _l10n.whatIsNew,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                Text(release.releaseSummary),
              ],
            ],
          ),
        ),
        actions: [
          Semantics(
            label: _l10n.later,
            child: TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(_l10n.later),
            ),
          ),
          Semantics(
            label: _l10n.showRelease,
            child: TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final url = release.htmlUrl;
                if (url != null) {
                  final uri = Uri.parse(url);
                  try {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } catch (e) {
                    if (!mounted) return;
                    _showAccessibleSnackBar(
                      _s(
                        'Nelze otevřít prohlížeč: $e',
                        'Could not open browser: $e',
                      ),
                    );
                  }
                }
              },
              child: Text(_l10n.showRelease),
            ),
          ),
          // Instalace APK jen tam, kde ji build umí (github). Play varianta
          // tlačítko nemá – aktualizace zajišťuje Play.
          if (apkAsset != null && _updaterProvider.supportsInAppInstall)
            Semantics(
              label: _l10n.downloadAndInstall,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  unawaited(
                    _startAndroidUpdateFlow(release, apkAsset, updater),
                  );
                },
                child: Text(_l10n.downloadAndInstall),
              ),
            ),
        ],
      ),
    );
    if (apkAsset == null) {
      updater.close();
    }
  }

  Future<void> _startAndroidUpdateFlow(
    GitHubReleaseInfo release,
    GitHubReleaseAsset apkAsset,
    AppUpdater updater,
  ) async {
    if (!mounted) {
      updater.close();
      return;
    }

    final allowed = await updater.canRequestPackageInstalls();
    if (!mounted) {
      updater.close();
      return;
    }

    if (!allowed) {
      await showAppDialog<void>(
        context: context,
        dialogLabel: _l10n.updateInstallPermissionTitle,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          semanticLabel: _l10n.updateInstallPermissionTitle,
          insetPadding: _dialogInsetPadding(),
          title: Semantics(
            header: true,
            child: Text(_l10n.updateInstallPermissionTitle),
          ),
          content: SingleChildScrollView(
            child: Text(_l10n.updateInstallPermissionBody),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(_l10n.later),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await updater.openUnknownSourcesSettings();
              },
              child: Text(_l10n.openSettings),
            ),
          ],
        ),
      );
      updater.close();
      return;
    }

    var cancelled = false;
    double progress = 0.0;
    String statusText = _l10n.downloadingUpdate;
    int lastAnnouncedMilestone = -1;
    DateTime? _lastProgressUpdate;
    StateSetter? dialogSetState;
    BuildContext? progressDialogContext;

    unawaited(
      showAppDialog<void>(
        context: context,
        dialogLabel: _l10n.downloadingUpdate,
        barrierDismissible: false,
        builder: (ctx) {
          progressDialogContext = ctx;
          return StatefulBuilder(
            builder: (context, setDialogState) {
              dialogSetState = setDialogState;
              final percent = (progress * 100).round();
              return AlertDialog(
                semanticLabel: _l10n.downloadingUpdate,
                insetPadding: _dialogInsetPadding(),
                title: Semantics(
                  header: true,
                  child: Text(_l10n.downloadingUpdate),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(statusText),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: progress > 0 ? progress : null,
                    ),
                    const SizedBox(height: 8),
                    Text(_l10n.downloadProgressPercent(percent)),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      cancelled = true;
                      if (progressDialogContext != null &&
                          Navigator.of(progressDialogContext!).canPop()) {
                        Navigator.of(progressDialogContext!).pop();
                      }
                    },
                    child: Text(_l10n.cancelDownload),
                  ),
                ],
              );
            },
          );
        },
      ),
    );

    try {
      final checker = GitHubReleaseChecker();
      final expectedSha256 = await checker.resolveExpectedSha256(
        release,
        apkAsset,
        owner: 'Johny45-open',
        repo: 'Mluvici_kalkulacka',
      );
      checker.close();

      if (expectedSha256 == null) {
        if (progressDialogContext != null &&
            Navigator.of(progressDialogContext!).canPop()) {
          Navigator.of(progressDialogContext!).pop();
        }
        if (mounted) {
          _showAccessibleSnackBar(_l10n.updateChecksumFailed);
        }
        return;
      }

      statusText = _l10n.verifyingUpdate;
      dialogSetState?.call(() {});

      final apkFile = await updater.downloadAndVerifyApk(
        asset: apkAsset,
        expectedSha256: expectedSha256,
        isCancelled: () => cancelled,
        onProgress: (p) {
          progress = p;
          final percent = (p * 100).round();
          final milestone = (percent ~/ 25) * 25;
          if (milestone > lastAnnouncedMilestone && milestone > 0) {
            lastAnnouncedMilestone = milestone;
            if (mounted) {
              SemanticsService.sendAnnouncement(
                View.of(context),
                _l10n.downloadProgressPercent(milestone),
                Directionality.of(context),
              );
            }
          }
          // Throttlování překreslení dialogu: maximálně jednou za 200 ms.
          final now = DateTime.now();
          if (_lastProgressUpdate == null ||
              now.difference(_lastProgressUpdate!) >=
                  const Duration(milliseconds: 200)) {
            _lastProgressUpdate = now;
            dialogSetState?.call(() {});
          }
        },
      );

      if (cancelled) {
        if (await apkFile.exists()) {
          await apkFile.delete();
        }
        return;
      }

      statusText = _l10n.startingInstaller;
      dialogSetState?.call(() {});

      final installResult = await updater.installApk(apkFile.path);
      if (progressDialogContext != null &&
          Navigator.of(progressDialogContext!).canPop()) {
        Navigator.of(progressDialogContext!).pop();
      }

      if (!mounted) return;
      switch (installResult.status) {
        case AppInstallStatus.success:
          break;
        case AppInstallStatus.cancelled:
          _showAccessibleSnackBar(_l10n.updateInstallCancelled);
          break;
        case AppInstallStatus.permissionRequired:
          _showAccessibleSnackBar(_l10n.updateInstallPermissionBody);
          break;
        case AppInstallStatus.error:
          switch (installResult.errorCode) {
            case 'signature_conflict':
              _showAccessibleSnackBar(_l10n.updateSignatureError);
              break;
            case 'invalid_version_code':
              final details = installResult.message;
              final errorText = (details != null && details.isNotEmpty)
                  ? '${_l10n.updateInvalidVersionError} ($details)'
                  : _l10n.updateInvalidVersionError;
              _showAccessibleSnackBar(errorText);
              break;
            case 'insufficient_storage':
              _showAccessibleSnackBar(_l10n.updateInsufficientStorage);
              break;
            default:
              _showAccessibleSnackBar(_l10n.updateInstallFailed);
              break;
          }
          break;
      }
    } on AppUpdateDownloadException catch (e) {
      debugPrint('Update download error: code=${e.code}, details=${e.details}');
      if (progressDialogContext != null &&
          Navigator.of(progressDialogContext!).canPop()) {
        Navigator.of(progressDialogContext!).pop();
      }
      if (!mounted) return;
      switch (e.code) {
        case AppUpdateErrorCode.cancelled:
          _showAccessibleSnackBar(_l10n.updateDownloadCancelled);
          break;
        case AppUpdateErrorCode.checksumMismatch:
          _showAccessibleSnackBar(_l10n.updateChecksumFailed);
          break;
        case AppUpdateErrorCode.insufficientStorage:
          _showAccessibleSnackBar(_l10n.updateInsufficientStorage);
          break;
        case AppUpdateErrorCode.invalidSize:
          _showAccessibleSnackBar(_l10n.updateInvalidSize);
          break;
        case AppUpdateErrorCode.timeout:
          _showAccessibleSnackBar(_l10n.updateDownloadTimeout);
          break;
        case AppUpdateErrorCode.connectionLost:
          _showAccessibleSnackBar(_l10n.updateConnectionLost);
          break;
        case AppUpdateErrorCode.httpError:
          _showAccessibleSnackBar(_l10n.updateHttpError);
          break;
        case AppUpdateErrorCode.writeError:
          _showAccessibleSnackBar(_l10n.updateWriteError);
          break;
      }
    } catch (e, st) {
      debugPrint('Update download failed: $e\n$st');
      if (progressDialogContext != null &&
          Navigator.of(progressDialogContext!).canPop()) {
        Navigator.of(progressDialogContext!).pop();
      }
      if (mounted) {
        _showAccessibleSnackBar(_l10n.updateNetworkError);
      }
    } finally {
      updater.close();
    }
  }

  Future<void> _showNewsDialog({GitHubReleaseInfo? initialFocusVersion}) async {
    if (!mounted) return;

    await showAppDialog<void>(
      context: context,
      dialogLabel: _s('Novinky', 'What is new'),
      builder: (dialogContext) =>
          _NewsDialog(parent: this, initialFocusVersion: initialFocusVersion),
    );
  }

  Future<void> _initTts() async {
    bool ttsReadySuccess = false;
    try {
      // 1. Deterministické načtení: globál → profily v2 → active apply → TTS
      await _loadGlobalSettings();
      try {
        await _loadProfilesV2();
      } catch (e) {
        debugPrint('Profiles preload Error: $e');
      }
      // Konfigurace (globály + profily) je načtena – uvolni startup draft.
      // Schválně PŘED stats/TTS, aby jejich visící I/O neblokovalo onboarding.
      _markConfigLoaded();
      // Statistiky a historie nejsou podmínkou prvního pozdravu. Načítají se
      // souběžně, aby pomalé I/O nezdržovalo první hlasovou odezvu.
      unawaited(
        _loadStatsData().catchError((e) {
          debugPrint('Stats preload Error: $e');
        }),
      );
      unawaited(_loadHistory());
      // 3. Inicializace TTS (engine, jazyk, hlas, rychlost, hlasitost).
      final locale = WidgetsBinding.instance.platformDispatcher.locale;
      final l10n = lookupAppLocalizations(locale);
      _lastTtsLocale = locale.languageCode == 'en' ? 'en-US' : 'cs-CZ';
      // Windows backend nepodporuje setEngine – vynechat.
      if (!Platform.isWindows && _ttsEngine != null) {
        try {
          await tts.setEngine(_ttsEngine!);
        } catch (e) {
          debugPrint('TTS setEngine Error: $e');
        }
      }
      // Nastavení jazyka s kontrolou dostupnosti hlasů na Windows.
      bool languageSetOk = true;
      try {
        await tts.setLanguage(_lastTtsLocale!);
      } catch (e) {
        languageSetOk = false;
        debugPrint('TTS setLanguage Error for $_lastTtsLocale: $e');
        if (Platform.isWindows && _lastTtsLocale == 'cs-CZ') {
          debugPrint('TTS: český hlas cs-CZ není ve Windows dostupný.');
        }
      }
      // Windows readiness kontrola – ověřit dostupné hlasy před prvním speak.
      if (Platform.isWindows) {
        try {
          final voices = await tts.getVoices;
          if (voices != null && voices is List && voices.isNotEmpty) {
            final voiceList = voices.cast<Map<dynamic, dynamic>>();
            final hasDesiredLocale = voiceList.any(
              (v) =>
                  (v['locale']?.toString().toLowerCase() ==
                      _lastTtsLocale!.toLowerCase()) ||
                  (v['name']?.toString().toLowerCase().contains('cs-cz') ??
                      false) ||
                  (v['name']?.toString().toLowerCase().contains('czech') ??
                      false),
            );
            if (!hasDesiredLocale) {
              debugPrint('TTS: český hlas cs-CZ není ve Windows dostupný.');
              // Technický fallback pouze pro diagnostiku – ne automatický přepis
              // českého textu na angličtinu jako běžné chování.
              // Zkusit najít jakýkoli hlas s locale obsahujícím 'cs', jinak první dostupný.
              Map<dynamic, dynamic>? fallback;
              try {
                fallback = voiceList.firstWhere(
                  (v) =>
                      v['locale']?.toString().toLowerCase().contains('cs') ??
                      false,
                );
              } catch (_) {
                fallback = null;
              }
              fallback ??= voiceList.first;
              final fbLocale = fallback['locale']?.toString() ?? 'unknown';
              final fbName = fallback['name']?.toString() ?? 'unknown';
              debugPrint(
                'TTS: cs-CZ není dostupné, použit fallback $fbName ($fbLocale).',
              );
              // Fallback setLanguage pouze pokud původní selhalo a fallback je jiný.
              if (!languageSetOk &&
                  fbLocale.toLowerCase() != _lastTtsLocale!.toLowerCase()) {
                try {
                  await tts.setLanguage(fbLocale);
                } catch (e) {
                  debugPrint('TTS fallback setLanguage Error: $e');
                }
              }
            }
          } else {
            debugPrint('TTS: getVoices vrátil prázdný seznam na Windows.');
            if (_lastTtsLocale == 'cs-CZ') {
              debugPrint('TTS: český hlas cs-CZ není ve Windows dostupný.');
            }
          }
        } catch (e) {
          debugPrint('TTS Windows voice check Error: $e');
          if (_lastTtsLocale == 'cs-CZ') {
            debugPrint('TTS: český hlas cs-CZ není ve Windows dostupný.');
          }
        }
      }
      if (_ttsVoice != null) {
        try {
          await tts.setVoice(_ttsVoice!);
        } catch (e) {
          debugPrint('TTS setVoice Error: $e');
        }
      }
      try {
        await tts.setSpeechRate(_speechRate);
      } catch (e) {
        debugPrint('TTS setSpeechRate Error: $e');
      }
      try {
        await tts.setVolume(_speechVolume);
      } catch (e) {
        debugPrint('TTS setVolume Error: $e');
      }
      try {
        await tts.setQueueMode(0);
      } catch (e) {
        debugPrint('TTS setQueueMode Error: $e');
      }
      ttsReadySuccess = true;
      // _announceWelcomeOnce čeká na tento marker; musí být hotový ještě
      // před jeho zavoláním, jinak by čekal až do timeoutu.
      if (!_ttsReady.isCompleted) _ttsReady.complete(true);
      // 4. Aktuální stav screen readeru – await, aby volba
      //    announce-vs-speak nevycházela ze zastaralé hodnoty.
      //    (Samotná detekce v _isScreenReaderEnabled se nemění.)
      try {
        await _refreshAccessibilityState().timeout(
          const Duration(milliseconds: 500),
        );
      } catch (_) {}
      // 5. Až po všem výše – právě jednou – sestavit a oznámit uvítání.
      if (_sayWelcome && !_welcomeAnnounced) {
        String welcome = l10n.welcomeMessage(
          _getModeSpeechNameForL10n(_currentMode, l10n),
        );
        if (_currentMode == CalculatorMode.statistics) {
          // Stejná metoda jako při ručním přepnutí (_changeMode),
          // aby startup a přepnutí hlásily konzistentní informace.
          welcome += _statsModeAnnouncement();
        }
        await _announceWelcomeOnce(welcome);
      }
      await _checkAutoImportAtStartup();
      // Auto-aktualizace kurzů ČNB (silent, max 1× za 24h)
      try {
        final needsUpdate =
            _currencyLastUpdate == null ||
            DateTime.now().difference(_currencyLastUpdate!).inHours >= 24;
        if (needsUpdate && mounted) {
          _currencyUpdateTimer?.cancel();
          _currencyUpdateTimer = Timer(const Duration(seconds: 2), () {
            if (mounted) _updateCurrencyRatesOnline(silent: true);
          });
        }
      } catch (_) {}
    } catch (e) {
      debugPrint('TTS Error: $e');
    } finally {
      if (!_ttsReady.isCompleted) {
        _ttsReady.complete(ttsReadySuccess);
      }
      if (!_welcomeFinished.isCompleted) _welcomeFinished.complete();
      // Pojistka: startup draft nesmí čekat věčně, ani kdyby selhalo
      // samotné načtení konfigurace.
      _markConfigLoaded();
    }
  }

  /// Jediný startup flow rychlého nastavení. Nahrazuje předchozí dva
  /// nezávislé povinné dialogy (_showInitialAccessibilityDialog +
  /// _showInitialModeDialog). Nezobrazí se nikdy dvakrát po sobě a pro
  /// staré validní instalace se neptá vůbec (migrace markeru).
  bool _quickSetupShown = false;
  bool _quickSetupInProgress = false;
  final Completer<void> _quickSetupFinished = Completer<void>();
  Timer? _quickSetupTimer;

  Future<void> _maybeShowQuickSetup() async {
    if (_quickSetupShown || _quickSetupInProgress || !mounted) return;
    _quickSetupInProgress = true;
    // Draft se smí stavět teprve z načtené konfigurace (globály + profily),
    // jinak by Apply přepsal skutečnou konfiguraci výchozími hodnotami.
    try {
      await _configLoaded.future.timeout(const Duration(seconds: 10));
    } catch (_) {
      _quickSetupInProgress = false;
      _quickSetupTimer = Timer(const Duration(milliseconds: 100), () {
        if (mounted) unawaited(_maybeShowQuickSetup());
      });
      return;
    }
    // První Quick Setup dialog se smí otevřít až po bezpečném odeslání
    // úvodního uvítání, aby nedošlo k souběhu s live regionem při změně trasy.
    try {
      await _welcomeFinished.future.timeout(const Duration(seconds: 10));
    } catch (_) {}
    if (!mounted) return;
    bool firstRun;
    try {
      final prefs = await SharedPreferences.getInstance();
      firstRun = await isQuickSetupFirstRun(prefs);
    } catch (_) {
      _quickSetupInProgress = false;
      return;
    }
    if (!firstRun || !mounted) {
      _quickSetupInProgress = false;
      if (!_quickSetupFinished.isCompleted) _quickSetupFinished.complete();
      return;
    }
    _quickSetupShown = true;
    _globalAnnouncementController.clear();
    final draft = QuickSetupDraft.fromRuntime(
      settings: _getActiveAccessibilityProfile().settings,
      globalSettings: _globalSettings,
      isDegreeMode: _isDegreeMode,
      defaultMode: _defaultMode,
      resultNotationPreference: _globalResultNotationPreference,
    );
    await showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      dialogLabel: _s('Rychlé nastavení kalkulačky', 'Quick calculator setup'),
      builder: (dialogContext) => QuickSetupDialog(
        initialDraft: draft,
        availableVoices: _loadAvailableVoices(),
        tr: _s,
        isFirstRun: true,
        announce: (msg) => say(msg, dialogContext),
        onCancel: () => _cancelQuickSetup(dialogContext),
        onApply: (next) => _applyQuickSetup(next, dialogContext),
      ),
    );
    _quickSetupInProgress = false;
    if (!_quickSetupFinished.isCompleted) _quickSetupFinished.complete();
  }

  /// Ruční otevření rychlého nastavení z menu (nepovinné, zavíratelné).
  void _openQuickSetupManually() {
    final draft = QuickSetupDraft.fromRuntime(
      settings: _getActiveAccessibilityProfile().settings,
      globalSettings: _globalSettings,
      isDegreeMode: _isDegreeMode,
      defaultMode: _defaultMode,
      resultNotationPreference: _globalResultNotationPreference,
    );
    showAppDialog<void>(
      context: context,
      barrierDismissible: true,
      dialogLabel: _s('Rychlé nastavení kalkulačky', 'Quick calculator setup'),
      builder: (dialogContext) => QuickSetupDialog(
        initialDraft: draft,
        availableVoices: _loadAvailableVoices(),
        tr: _s,
        isFirstRun: false,
        announce: (msg) => say(msg, dialogContext),
        onCancel: () => Navigator.of(dialogContext).pop(),
        onApply: (next) => _applyQuickSetup(next, dialogContext),
      ),
    );
  }

  /// Normalizovaný seznam dostupných TTS hlasů. Nikdy nevyhodí.
  Future<List<Map<String, String>>> _loadAvailableVoices() async {
    try {
      final raw = await tts.getVoices;
      if (raw == null) return [];
      final out = <Map<String, String>>[];
      for (final v in raw) {
        final norm = normalizeVoiceMap(
          v is Map ? Map<String, dynamic>.from(v as Map) : v,
        );
        if (norm != null) out.add(norm);
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  /// Storno: NESMÍ změnit settings/profiles/globals/theme/contract.
  /// Smí pouze uložit `quickSetupCompleted = true`.
  Future<void> _cancelQuickSetup(BuildContext dialogContext) async {
    Navigator.of(dialogContext).pop();
    try {
      final prefs = await SharedPreferences.getInstance();
      await markQuickSetupSeen(prefs);
    } catch (_) {}
  }

  /// Apply: draft → validate → canonical snapshot → persist → teprve pak
  /// runtime apply → completion marker. Při chybě persistu se runtime
  /// NESMÍ změnit a marker se NESMÍ nastavit.
  Future<void> _applyQuickSetup(
    QuickSetupDraft draft,
    BuildContext dialogContext,
  ) async {
    if (!_globalSettingsReady) {
      _showAccessibleSnackBar(
        _s(
          'Globální nastavení se ještě obnovují. Rychlé nastavení nebylo použito.',
          'Global settings are still being restored. Quick setup was not applied.',
        ),
      );
      return;
    }
    // Voice resolution proti skutečně dostupným hlasům zařízení.
    QuickSetupDraft effective = draft;
    try {
      final available = await _loadAvailableVoices();
      final requested = draft.globalSettings.ttsVoice;
      if (requested != null) {
        final resolved = resolveVoice(requested, available);
        if (resolved == null) {
          effective = draft.copyWith(
            globalSettings: draft.globalSettings.copyWith(
              clearTtsVoice: true,
              clearTtsVoiceName: true,
            ),
          );
        } else if (resolved['name'] != requested['name'] ||
            resolved['locale'] != requested['locale']) {
          effective = draft.copyWith(
            globalSettings: draft.globalSettings.copyWith(
              ttsVoice: resolved,
              ttsVoiceName: resolved['name'],
            ),
          );
        }
      }
    } catch (_) {}
    // Canonical snapshot + validace.
    late Map<String, dynamic> contract;
    try {
      contract = buildQuickSetupContract(
        draft: effective,
        profiles: _profiles,
        activeProfileId: _activeProfileId,
        statsSummaryOrder: _statsSummaryOrder,
        statsComputedOrder: _statsComputedOrder,
        statsDisplayConfig: _statsDisplayConfig,
        currencyFrom: _currencyFrom,
        currencyTo: _currencyTo,
        devEnabled: _devModeEnabled,
        devAutoDiagnostic: _devAutoDiagnosticEnabled,
        devDiagnosticDurationMs: _devDiagnosticDurationMs,
        devPinCode: _devPinCode,
        historyExactFormat: _historyExactFormat,
      );
      final vr = validateQuickSetupContract(contract);
      if (!vr.ok) throw StateError('Neplatná konfigurace rychlého nastavení');
    } catch (e) {
      debugPrint('QuickSetup build/validate Error: $e');
      if (mounted) {
        _showAccessibleSnackBar(
          _s(
            'Rychlé nastavení se nepodařilo připravit',
            'Quick setup could not be prepared',
          ),
        );
      }
      return;
    }
    // Persist PŘED jakoukoli změnou runtime.
    try {
      final prefs = await SharedPreferences.getInstance();
      await persistCanonicalContract(prefs, contract);
    } catch (e) {
      debugPrint('QuickSetup persist Error: $e');
      if (mounted) {
        _showAccessibleSnackBar(
          _s(
            'Nastavení se nepodařilo uložit, původní konfigurace zůstává',
            'Settings could not be saved, previous configuration kept',
          ),
        );
      }
      return;
    }
    // Teprve po úspěšné persistenci: runtime apply.
    final parsed = parseContract(contract);
    if (!mounted) return;
    setState(() {
      _profiles = parsed.profiles;
      _activeProfileId = parsed.activeProfileId;
      _globalResultNotationPreference = parsed.resultNotationPreference;
      _globalSettings = parsed.globalSettings;
      _globalSettingsReady = true;
      _isDegreeMode = parsed.isDegreeMode;
      _defaultMode = parsed.defaultMode;
      _currentMode = parsed.defaultMode;
    });
    await widget.onThemeModeChanged(parsed.themeMode);
    final activeSettings = _getActiveAccessibilityProfile().settings;
    _applyProfileSettingsToRuntime(activeSettings);
    _applyGlobalSettingsToRuntime(parsed.globalSettings);
    _dialogFontScaleNotifier.value = activeSettings.dialogFontScale;
    if (mounted) setState(() {});
    try {
      final prefs = await SharedPreferences.getInstance();
      await markQuickSetupSeen(prefs);
    } catch (_) {}
    Navigator.of(dialogContext).pop();
    say(_s('Nastavení použito', 'Settings applied'), dialogContext);
  }

  /// Startupové uvítání – doručí se právě jednou, až po prvním vykreslení.
  ///
  /// Při aktivní čtečce jde zpráva přes `SemanticsService.announce`
  /// (vlastní TTS by `speak()` stejně potlačilo a vznikla by duplicita).
  /// Bez čtečky jde přes vlastní TTS až po skutečném dokončení
  /// inicializace (Completer + postFrame), 350ms delay již není
  /// mechanismus připravenosti.
  Future<void> _announceWelcomeOnce(String welcome) async {
    if (_welcomeAnnounced || _welcomeInProgress || welcome.isEmpty) return;
    _welcomeInProgress = true;
    try {
      // 1. Počkat na připravenost TTS (Completer z _initTts, max 5s, neblokuje UI).
      await _waitForTtsReady;
      if (!mounted || _welcomeAnnounced || welcome.isEmpty) return;
      // 2. Počkat na vhodný okamžik po vykreslení UI.
      final completer = Completer<void>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!completer.isCompleted) completer.complete();
      });
      // Pokud již proběhl frame, addPostFrameCallback se zavolá v příštím frame.
      // Pojistit timeoutem aby neuvízl navždy.
      try {
        await completer.future.timeout(const Duration(seconds: 2));
      } catch (_) {}
      if (!mounted || _welcomeAnnounced) return;
      // 3. Zjistit stav screen readeru.
      // _refreshAccessibilityState již proběhl v _initTts, ale pro jistotu
      // re-check pokud ještě není rozhodnuto (neblokuje dlouho).
      // 4. Pokud je aktivní screen reader → Semantics kanál.
      // UNKNOWN se chová jako aktivní (žádné vlastní TTS → žádný double-speech).
      if (_isScreenReaderActive != false) {
        _announce(welcome);
        _welcomeAnnounced = true;
        return;
      }
      // 5. Bez screen readeru → vlastní TTS s lokálním awaitSpeakCompletion.
      // Pouze pro welcome dočasně zapnout čekání na dokončení, ne globálně.
      try {
        try {
          await tts.awaitSpeakCompletion(true);
        } catch (_) {}
        final result = await speak(welcome);
        // 6. Zkontrolovat výsledek tts.speak()
        if (result == 1) {
          _welcomeAnnounced = true;
        } else {
          debugPrint('TTS welcome speak failed, result=$result');
          // Neoznačovat jako přehrané – umožní případný retry (např. po změně hlasu),
          // ale chránit proti duplicitě v rámci tohoto startu.
          // Pokud speak selhal kvůli chybějícímu českému hlasu, log již proběhl v _initTts.
        }
      } finally {
        try {
          await tts.awaitSpeakCompletion(false);
        } catch (_) {}
      }
    } finally {
      _welcomeInProgress = false;
    }
  }

  String _getModeName(CalculatorMode mode) {
    switch (mode) {
      case CalculatorMode.basic:
        return _l10n.modeBasic;
      case CalculatorMode.scientific:
        return _l10n.modeScientific;
      case CalculatorMode.statistics:
        return _l10n.modeStatistics;
      case CalculatorMode.electrician:
        return _l10n.modeElectrician;
      case CalculatorMode.unitConversion:
        return _l10n.modeUnitConversion;
      case CalculatorMode.time:
        return _l10n.modeTime;
      case CalculatorMode.currency:
        return _l10n.modeCurrency;
      case CalculatorMode.financial:
        return _l10n.modeFinancial;
    }
  }

  String _getModeSpeechName(CalculatorMode mode) {
    return _getModeSpeechNameForL10n(mode, _l10n);
  }

  /// Sjednocená detekce aktivního screen readeru.
  ///
  /// Android -> nativní `isTalkBackEnabled` (AccessibilityManager).
  /// Windows -> nativní `isScreenReaderEnabled` (SPI_GETSCREENREADER ||
  ///   UiaClientsAreListening), generická pro NVDA / JAWS / Narrator.
  /// Ostatní platformy nebo selhání nativu -> Flutter fallback
  /// `accessibleNavigation` (pouze jako fallback, ne hlavní detekce).
  Future<bool> _isScreenReaderEnabled() async {
    if (Platform.isAndroid) {
      try {
        final result = await _accessibilityChannel.invokeMethod<bool>(
          'isTalkBackEnabled',
        );
        if (result != null) return result;
      } catch (_) {
        // Propadne na fallback níže.
      }
    } else if (Platform.isWindows) {
      try {
        final result = await _accessibilityChannel.invokeMethod<bool>(
          'isScreenReaderEnabled',
        );
        if (result != null) return result;
      } catch (_) {
        // Propadne na fallback níže.
      }
    }
    return WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .accessibleNavigation;
  }

  void _listenForAccessibilityStateChanges() {
    if (defaultTargetPlatform != TargetPlatform.android) return;

    _accessibilityEventsSubscription = _accessibilityEventsChannel
        .receiveBroadcastStream()
        .cast<bool>()
        .listen(
          (enabled) => _updateAccessibleNavigation(enabled, fromEvent: true),
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Accessibility event stream error: $error');
            unawaited(_refreshAccessibilityState());
          },
        );
  }

  void _updateAccessibleNavigation(bool enabled, {bool fromEvent = false}) {
    if (fromEvent) {
      // Nativní událost je novější než každý právě probíhající jednorázový dotaz.
      _srRefreshSeq++;
    }
    if (!mounted || _accessibleNavigation == enabled) return;
    setState(() {
      _accessibleNavigation = enabled;
    });
  }

  Future<void> _refreshAccessibilityState() async {
    // R5: sekvenční token – starší výsledek nesmí přepsat novější stav.
    final seq = ++_srRefreshSeq;
    final enabled = await _isScreenReaderEnabled();
    if (!mounted || seq != _srRefreshSeq) return;
    _updateAccessibleNavigation(enabled);
  }

  /// Stav detekce čtečky (R5): true = aktivní, false = neaktivní,
  /// null = UNKNOWN (detekce ještě nedoběhla, režim auto).
  /// Při UNKNOWN se vlastní TTS nespouští – prevence double-speech.
  bool? get _isScreenReaderActive {
    switch (_screenReaderMode) {
      case ScreenReaderMode.on:
        return true;
      case ScreenReaderMode.off:
        return false;
      case ScreenReaderMode.auto:
        return _accessibleNavigation;
    }
  }

  /// Zajistí, aby režim čtečky v režimu `auto` nezůstal neznámý. Při
  /// timeoutu vrátí `null`; volající musí zvolit bezpečný fallback (nikoli
  /// tiché pokračování ani vlastní TTS při možné čtečce).
  Future<bool?> waitForScreenReaderDetection({
    Duration timeout = const Duration(seconds: 2),
  }) async {
    if (_screenReaderMode != ScreenReaderMode.auto) {
      return _isScreenReaderActive;
    }
    if (_accessibleNavigation != null) return _accessibleNavigation;
    try {
      await _refreshAccessibilityState().timeout(timeout);
    } catch (_) {
      // Zůstane UNKNOWN; volající rozhodne o bezpečném fallbacku.
    }
    return _accessibleNavigation;
  }

  /// Centrální accessibility mechanismus (R-architektura):
  /// jedna událost → jedno oznámení právě jedním kanálem.
  /// - [isNumeric]: true = číslo/matematický zápis (číselný formatter),
  ///   false = běžná věta (větný formatter, interpunkce se nemění).
  /// - [interruptCurrentSpeech]: zda přerušit právě mluvené vlastní TTS.
  ///   NIKDY neobchází ochranu aktivní čtečky (na rozdíl od starého force).
  /// - [semanticsWhenUnknown]: při `auto` a ještě neznámém stavu publikovat
  ///   do Semantics místo tichého návratu. Používá se jen bezpečný fallback,
  ///   když nelze zajistit resoluti detekce a není možné použít vlastní TTS.
  Future<void> announceEvent(
    String message, {
    required SpeechCategory category,
    bool isNumeric = false,
    bool interruptCurrentSpeech = false,
    bool semanticsWhenUnknown = false,
  }) async {
    if (message.isEmpty || !mounted) return;
    // R6: číselná zpráva projde číselným formatterem a pak větným
    // (ten doplní jen π → slovo); věta projde pouze větným.
    final formatted = isNumeric
        ? _sentenceToSpeech(_numberToSpeech(message))
        : _sentenceToSpeech(message);
    if (_isScreenReaderActive == true) {
      // Při aktivní čtečce jede VŠET přes Semantics kanál (dedikovaný
      // oznamovací liveRegion) – včetně `valueChange`. Záměrně zde NENÍ
      // výjimka pro valueChange: původní předpoklad, že změnu editované
      // hodnoty automaticky oznamuje displej, neplatí – displej nese
      // hodnotu v proxi (RenderEditable), která není live region, a
      // vnější obálka je záměrně pass-through bez label/value. Bez
      // explicitního publikování by stisk číslice/operátoru zůstal němý.
      // Duplicita nevzniká: jediné živé oznamování v této ploše je tento
      // dedikovaný uzel (R1: jedna událost = právě jedno oznámení).
      _publishSemanticsAnnouncement(formatted);
      return;
    }
    // UNKNOWN (auto + nedoběhlá detekce): vlastní TTS by mohlo způsobit
    // double-speech souběžně s čtečkou – raději mlčet (R5), pokud volající
    // nepovolí explicitní bezpečný Semantics fallback.
    if (_isScreenReaderActive == null &&
        _screenReaderMode == ScreenReaderMode.auto) {
      if (semanticsWhenUnknown) {
        _publishSemanticsAnnouncement(formatted);
        return;
      }
      return;
    }
    await _speakTts(formatted, interrupt: interruptCurrentSpeech);
  }

  /// Vlastní TTS – jediná cesta k tts.speak mimo testy.
  Future<int?> _speakTts(String formatted, {bool interrupt = false}) async {
    if (!ttsEnabled || !mounted) return null;
    try {
      return await _ttsRun(() async {
        if (interrupt) await tts.stop();
        final result = await tts.speak(formatted);
        return result;
      });
    } catch (e) {
      debugPrint('TTS Error: $e');
      return 0;
    }
  }

  /// Publikace oznámení Semantics kanálem (při aktivní čtečce).
  /// Windows vždy používá SemanticsService.sendAnnouncement (jasná
  /// jednorázová událost, včetně opakování stejného textu); při selhání
  /// přejde na live region právě otevřeného dialogu nebo globální oblasti.
  /// Android/iOS používá live region nejvýše otevřeného dialogu, případně
  /// globální oblast. Tím dialogová bariéra neblokuje události mimo dialog.
  /// Nikdy současně s vlastním TTS stejné události.
  void _publishSemanticsAnnouncement(String formatted) {
    if (formatted.isEmpty || !mounted) return;
    final stack = _dialogAnnouncementStack;
    _lastPublishedAnnouncement = formatted;
    _publishedAnnouncementCount++;
    if (stack.isNotEmpty) {
      if (defaultTargetPlatform == TargetPlatform.windows) {
        // NVDA does not reliably speak label updates from a live region
        // inside a modal route. Send one explicit Windows accessibility event;
        // retain the top dialog region only as an error fallback.
        try {
          final view = View.of(context);
          final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
          // ignore: deprecated_member_use_from_same_package
          unawaited(
            SemanticsService.sendAnnouncement(view, formatted, direction)
                .catchError((_) {
                  if (mounted && _dialogAnnouncementStack.isNotEmpty) {
                    _dialogAnnouncementStack.last.publish(formatted);
                  }
                }),
          );
        } catch (_) {
          stack.last.publish(formatted);
        }
        return;
      }
      // Nejvýše otevřený dialog má vlastní live region – použít ho
      // na Androidu, aby oznámení zůstalo uvnitř aktivní trasy. Windows
      // používá výše jednorázovou systémovou událost.
      stack.last.publish(formatted);
      return;
    }
    // Žádný dialogový publisher – fallback podle platformy.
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
        // ignore: deprecated_member_use_from_same_package
        unawaited(
          SemanticsService.sendAnnouncement(view, formatted, dir).catchError((
            _,
          ) {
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
    // Android/iOS bez dialogového publisheru.
    _globalAnnouncementController.publish(formatted);
  }

  void _registerDialogAnnouncementPublisher(
    Object owner,
    void Function(String) publisher,
  ) {
    // Idempotentní: při opětovné registraci téhož ownera (přestavba
    // dialogu za běhu) se jen přesune na vrchol, nikdy nepřibude dvakrát.
    _dialogAnnouncementStack.removeWhere(
      (slot) => identical(slot.owner, owner),
    );
    _dialogAnnouncementStack.add((owner: owner, publish: publisher));
  }

  void _unregisterDialogAnnouncementPublisher(Object owner) {
    // Odebrání PODLE IDENTITY, nikdy „poslední prvek": zavřený dialog může
    // být kdekoli ve stohu (vnořený se zavírá dřív než rodič) a nesmí
    // smazat aktivní publisher dialogu, který zůstává otevřený.
    _dialogAnnouncementStack.removeWhere(
      (slot) => identical(slot.owner, owner),
    );
  }

  Future<int?> speak(String text, {bool force = false}) async {
    // R4/R7: force znamená pouze "přeruš aktuální vlastní TTS"
    // (interrupt). NIKDY neobchází ochranu aktivní čtečky.
    // Vstup prochází větným formatterem – čísla musí být předformátována
    // volajícím (R6), aby se větám neměnila interpunkce.
    if (text.isEmpty ||
        !ttsEnabled ||
        !mounted ||
        _isScreenReaderActive == true) {
      return null;
    }
    if (_isScreenReaderActive == null &&
        _screenReaderMode == ScreenReaderMode.auto) {
      return null;
    }
    // QUEUE_FLUSH zajistí, že nová mluva okamžitě přeruší tu aktuální.
    try {
      return await _ttsRun(() async {
        if (force) await tts.stop();
        final result = await tts.speak(_formatForSpeech(text));
        return result;
      });
    } catch (e) {
      debugPrint('TTS Error: $e');
      return 0;
    }
  }

  void _announce(String message, [BuildContext? ctx]) {
    if (message.isEmpty || !mounted) return;
    // R-architektura: jednotný kanál přes announceEvent.
    // (ctx se ignoruje – směr se čte z vlastního contextu.)
    unawaited(announceEvent(message, category: SpeechCategory.actionConfirm));
  }

  void _showAccessibleSnackBar(
    String message, {
    Widget? visualContent,
    Duration duration = const Duration(seconds: 4),
    BuildContext? scaffoldContext,
    String? announceMessage,
    // R9: false = pouze vizuál, oznámení už proběhlo jinde (žádná duplicita).
    bool announce = true,
  }) {
    if (!mounted || message.isEmpty) return;
    final c = scaffoldContext ?? context;
    ScaffoldMessenger.of(c).showSnackBar(
      SnackBar(
        content: visualContent ?? Text(message),
        duration: duration,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(12),
        dismissDirection: DismissDirection.horizontal,
      ),
    );
    // Oznámení jde jednotným kanálem (při SR liveRegion/sendAnnouncement,
    // jinak TTS) – nikdy současně s paralelním speak() stejné zprávy.
    if (!announce) return;
    final toAnnounce = announceMessage ?? message;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        announceEvent(toAnnounce, category: SpeechCategory.actionConfirm),
      );
    });
  }

  String _formatForSpeech(String text) {
    // R6: TTS vstupem prochází pouze větný formatter. Čísla musí být
    // předformátována volajícím (_numberToSpeech/_formatSpokenNumber/...),
    // aby se větám neměnila interpunkce a exponenty.
    return _sentenceToSpeech(text);
  }

  String _formatDmsSpeech(String dmsStr) {
    if (_isEnglish()) {
      return dmsStr
          .replaceAll('°', ', degrees, ')
          .replaceAll("'", ' minutes and ')
          .replaceAll('"', ' seconds');
    }
    // R6: desetinný oddělovač podle jazyka, pouze v číselném kontextu.
    return _localizeDecimalSeparator(
      dmsStr
          .replaceAll('°', ' stupňů, ')
          .replaceAll("'", ' minut a ')
          .replaceAll('"', ' sekund'),
    );
  }

  /// Z1-dokončení: reaktivace režimu prvním stiskem šipky/Home/End po
  /// návratu primárního fokusu (po Tab-navigaci i po úplném zavření
  /// dialogů). Proběhne pouze, když není otevřený žádný dialog
  /// (`_dialogDepth == 0`) — za otevřeným dialogem se ovládání výrazu
  /// armovat nesmí (požadavek: klávesa nesmí dialog obejít). Návrat fokusu
  /// sám nic nezapíná; zapíná až tento výslovný stisk. Při reaktivaci se
  /// kurzor NEPOSOUVÁ, režim se oznámí právě jednou
  /// ([_announceExpressionControl]); volající vrátí `handled`.
  /// V NVDA Browse Mode šipky do aplikace nedorazí, takže běžná navigace
  /// odečítače zůstává nedotčena. Nemění `_cursorPosition`, fokus ani
  /// traversál; nespouští softwarovou klávesnici.
  /// Vrací true, právě když reaktivace proběhla.
  bool _tryReactivateExpressionControl() {
    if (_expressionControlActive || !_mainFocusNode.hasPrimaryFocus) {
      return false;
    }
    if (_dialogDepth > 0) {
      return false;
    }
    _expressionControlActive = true;
    _expressionControlOffReason = _ExpressionControlOffReason.none;
    _announceExpressionControl();
    return true;
  }

  /// Z1: klávesový handler s konzumací (`Focus.onKeyEvent`). `handled` vrací
  /// VÝHRADNĚ za šipky/Home/End, jimiž aplikace v režimu ovládání výrazu
  /// skutečně pohnula kurzorem. Všechny ostatní cesty vracejí `ignored`
  /// (tedy propagaci shodnou s předchozím `void` handlerem): kořenový uzel
  /// je PŘEDKEM tlačítek, a konzumace např. Enteru by spolkla aktivační
  /// intent fokusovaného potomka (zpracovává jej až Shortcuts nad kořenem —
  /// viz fraction_toggle testy K/J). Šipky/Home/End navíc vyžadují režim
  /// ovládání výrazu (`_expressionControlActive`) a primární fokus na
  /// [_mainFocusNode] — samotné `hasFocus` by pouštělo šipky i při
  /// fokusovaném tlačítku klávesnice (předek ve stromu).
  /// Zpracovává pouze `KeyDownEvent`; `KeyRepeatEvent`/`KeyUpEvent` kurzor
  /// neposouvají (držení klávesy dnes nic neopakovalo — zachováno).
  KeyEventResult _handleKeyboardInput(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      final char = event.character;
      final isControl = HardwareKeyboard.instance.isControlPressed;
      final isShift = HardwareKeyboard.instance.isShiftPressed;

      // Desetinná čárka -> interní tečka. Normalizuje se TU, ještě před
      // jakýmkoli filtrem (před filtrou pro aktivní odečítač níže i před
      // obecnou filtrací znaků). Na českém rozložení Windows vydá fyzická
      // desetinná klávesa znak ','; ten by jinak odmítl filtr pro aktivní
      // odečítač a znak by se zahodil dřív, než se dostal k
      // _handleButtonPressed. Bez odečítače stejnou normalizaci už dělala
      // spodní větev — chování obou cest se tím sjednocuje, nemění.
      String? effectiveChar = char == ',' ? '.' : char;

      // Numerická desetinná klávesa (numpadDecimal). Windows posílá znak
      // přes WM_CHAR podle aktivního rozložení (','/'.') — ten se normalizuje
      // výše. Android/Google klávesnice však numerické klávesy často posílají
      // BEZ znaku; pak rozhoduje logická klávesa. S Ctrl/Shift se chování
      // záměrně nemění, aby se nezachytila žádná dosud nezpracovaná kombinace
      // (Ctrl+NumpadDesetinná dosud nedělá nic) a aby AltGr fake-Ctrl
      // nevypadl. Protože fallback běží jen při char == null, nikdy se
      // tentýž stisk nezpracuje dvakrát.
      if (char == null &&
          !isControl &&
          !isShift &&
          event.logicalKey == LogicalKeyboardKey.numpadDecimal) {
        effectiveChar = '.';
      }

      // Pohyb kurzoru ve výrazu — musí fungovat i při aktivním screen
      // readeru, proto před SR filtrem níže (šípky/Home/End nenesou znak).
      // Shift/Ctrl modifikátory se prozatím ignorují (žádný výběr textu).
      // Brána režimu (Z1): mimo režim ovládání výrazu nebo bez primárního
      // fokusu patří šipky odečítači/traversálu (ignored), kurzor se nemění.
      if (!isControl && event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        if (_expressionControlActive && _mainFocusNode.hasPrimaryFocus) {
          _moveCursorBy(-1);
          return KeyEventResult.handled;
        }
        // Z1-dokončení: reaktivace po Tab-návratu (bez pohybu kurzoru).
        if (_tryReactivateExpressionControl()) {
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      }
      if (!isControl && event.logicalKey == LogicalKeyboardKey.arrowRight) {
        if (_expressionControlActive && _mainFocusNode.hasPrimaryFocus) {
          _moveCursorBy(1);
          return KeyEventResult.handled;
        }
        // Z1-dokončení: reaktivace po Tab-návratu (bez pohybu kurzoru).
        if (_tryReactivateExpressionControl()) {
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      }
      if (!isControl && event.logicalKey == LogicalKeyboardKey.home) {
        if (_expressionControlActive && _mainFocusNode.hasPrimaryFocus) {
          _moveCursorTo(0);
          return KeyEventResult.handled;
        }
        // Z1-dokončení: reaktivace po Tab-návratu (bez pohybu kurzoru).
        if (_tryReactivateExpressionControl()) {
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      }
      if (!isControl && event.logicalKey == LogicalKeyboardKey.end) {
        if (_expressionControlActive && _mainFocusNode.hasPrimaryFocus) {
          _moveCursorTo(display.length);
          return KeyEventResult.handled;
        }
        // Z1-dokončení: reaktivace po Tab-návratu (bez pohybu kurzoru).
        if (_tryReactivateExpressionControl()) {
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      }

      // Když je aktivní screen reader (NVDA, JAWS, TalkBack),
      // jednoznakové klávesy (S, C, T, A, P, atd.) se předávají čtečce.
      // Zpracovávají se pouze Ctrl+ kombinace, čísla, operátory a navigační klávesy.
      if (_isScreenReaderActive == true &&
          effectiveChar != null &&
          !isControl) {
        if (effectiveChar == '±') {
          _handleNegativeButton();
          return KeyEventResult.ignored;
        }
        // effectiveChar už nese interní tečku (čárka byla normalizována
        // na začátku handleru), takže čárka projde stejně jako tečka.
        final String singleChar = effectiveChar.toUpperCase();
        // Povolit číslice, desetinnou tečku, středník a operátory + - * / ^ %
        if (RegExp(r'^[0-9.+\-*/^%;]$').hasMatch(singleChar)) {
          _handleButtonPressed(singleChar, silent: true);
          return KeyEventResult.ignored;
        }
        // Všechny ostatní jednoznakové klávesy nechat projít do screen readeru
        return KeyEventResult.ignored;
      }

      if (event.logicalKey == LogicalKeyboardKey.enter ||
          event.logicalKey == LogicalKeyboardKey.numpadEnter) {
        calculateResult();
        return KeyEventResult.ignored;
      } else if (event.logicalKey == LogicalKeyboardKey.backspace) {
        backspace();
        return KeyEventResult.ignored;
      } else if (event.logicalKey == LogicalKeyboardKey.escape ||
          event.logicalKey == LogicalKeyboardKey.delete) {
        clear();
        return KeyEventResult.ignored;
      } else if (isControl &&
          isShift &&
          event.logicalKey == LogicalKeyboardKey.keyD) {
        // Zachovat původní '→° a zároveň umožnit dev režim přes Ctrl+Shift+Alt+D
        if (HardwareKeyboard.instance.isAltPressed) {
          _handleDevShortcut();
        } else {
          _handleButtonPressed("'→°");
        }
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.keyD) {
        _handleButtonPressed("°→'");
        return KeyEventResult.ignored;
      } else if (isControl &&
          isShift &&
          event.logicalKey == LogicalKeyboardKey.keyJ) {
        _handleDevShortcut();
        return KeyEventResult.ignored;
      } else if (!isControl && event.logicalKey == LogicalKeyboardKey.keyS) {
        _handleButtonPressed(isShift ? "ASIN" : "SIN");
        return KeyEventResult.ignored;
      } else if (!isControl && event.logicalKey == LogicalKeyboardKey.keyC) {
        _handleButtonPressed(isShift ? "ACOS" : "COS");
        return KeyEventResult.ignored;
      } else if (!isControl && event.logicalKey == LogicalKeyboardKey.keyT) {
        _handleButtonPressed(isShift ? "ATAN" : "TAN");
        return KeyEventResult.ignored;
      } else if (event.logicalKey == LogicalKeyboardKey.keyQ) {
        _handleButtonPressed("√");
        return KeyEventResult.ignored;
      } else if (event.logicalKey == LogicalKeyboardKey.keyA) {
        _handleButtonPressed("ABS");
        return KeyEventResult.ignored;
      } else if (isControl &&
          isShift &&
          event.logicalKey == LogicalKeyboardKey.keyP) {
        _togglePeriod();
        return KeyEventResult.ignored;
      } else if (event.logicalKey == LogicalKeyboardKey.keyP) {
        _handleButtonPressed("\u03C0");
      } else if (event.logicalKey == LogicalKeyboardKey.keyR) {
        _handleButtonPressed("ANS");
        return KeyEventResult.ignored;
      } else if (event.logicalKey == LogicalKeyboardKey.keyD) {
        _insertDegree();
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.keyM) {
        if (_currentMode == CalculatorMode.statistics) {
          _handleMultipleStatisticsAddition();
        } else {
          _handleButtonPressed('M+');
        }
        return KeyEventResult.ignored;
      } else if (event.logicalKey == LogicalKeyboardKey.keyM) {
        if (_currentMode == CalculatorMode.statistics) {
          _addSingleValueToStats();
        } else {
          _insertMinute();
        }
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.digit1) {
        _changeMode(CalculatorMode.basic);
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.digit2) {
        _changeMode(CalculatorMode.scientific);
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.digit3) {
        _changeMode(CalculatorMode.statistics);
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.digit4) {
        _changeMode(CalculatorMode.electrician);
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.digit5) {
        _changeMode(CalculatorMode.unitConversion);
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.digit6) {
        _changeMode(CalculatorMode.time);
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.digit7) {
        _changeMode(CalculatorMode.currency);
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.digit8) {
        _changeMode(CalculatorMode.financial);
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.comma) {
        _showAccessibilityDialog();
        return KeyEventResult.ignored;
      } else if (isControl && event.logicalKey == LogicalKeyboardKey.tab) {
        if (isShift) {
          _cycleMode(-1);
        } else {
          _cycleMode(1);
        }
        return KeyEventResult.ignored;
      } else if (isControl &&
          (event.logicalKey == LogicalKeyboardKey.pageDown ||
              event.logicalKey == LogicalKeyboardKey.pageUp)) {
        if (_currentMode == CalculatorMode.scientific) {
          _toggleScientificFunctionsPage();
          return KeyEventResult.ignored;
        }
      } else if (isControl &&
          isShift &&
          event.logicalKey == LogicalKeyboardKey.keyF) {
        // Přepínač fokusu mezi Displejem a Výsledkem (Ctrl+Shift+F).
        if (_displayA11yFocusNode.hasFocus) {
          _resultFocusNode.requestFocus();
          if (_isScreenReaderActive != true) {
            say(_currentResultSpeech());
          }
        } else {
          _displayA11yFocusNode.requestFocus();
          if (_isScreenReaderActive != true) {
            say(
              display.isEmpty
                  ? _l10n.displayEmpty
                  : _expressionToSpeech(display),
            );
          }
        }
        return KeyEventResult.ignored;
      } else if (isControl &&
          event.logicalKey == LogicalKeyboardKey.semicolon) {
        // Vložení středníku ve vědeckém, statistickém, elektrotechnickém a finančním režimu.
        if (_currentMode == CalculatorMode.scientific ||
            _currentMode == CalculatorMode.statistics ||
            _currentMode == CalculatorMode.electrician ||
            _currentMode == CalculatorMode.financial) {
          _handleButtonPressed(';');
        }
        return KeyEventResult.ignored;
      } else if (char == '±') {
        _handleNegativeButton();
        return KeyEventResult.ignored;
      } else if (effectiveChar != null) {
        // effectiveChar už nese interní tečku (čárka normalizovaná na
        // začátku handleru) a případnou zálohu numpadDecimal, takže tato
        // větev nemusí normalizovat znovu.
        String toAppend = effectiveChar;
        if (RegExp(r'''[0-9.+\-*/^%()eE°'":;a-zA-Z]''').hasMatch(toAppend)) {
          _handleButtonPressed(toAppend.toUpperCase(), silent: true);
          return KeyEventResult.ignored;
        }
      }
      return KeyEventResult.ignored;
    }
    return KeyEventResult.ignored;
  }

  void _insertDegree() {
    append('°', silent: true);
    unawaited(
      announceEvent(_l10n.degreesUnit, category: SpeechCategory.actionConfirm),
    );
  }

  void _insertMinute() {
    // Pokud je kurzor na konci a poslední znak je číslo, doplníme '
    RegExp lastDigit = RegExp(r'\d$');
    if (display.isNotEmpty &&
        lastDigit.hasMatch(display.substring(0, _cursorPosition))) {
      append("'", silent: true);
      unawaited(
        announceEvent(
          _l10n.minutesUnit,
          category: SpeechCategory.actionConfirm,
        ),
      );
      return;
    }
    append("'", silent: true);
    unawaited(
      announceEvent(_l10n.minutesUnit, category: SpeechCategory.actionConfirm),
    );
  }

  void backspace() {
    _deleteAtCursor();
  }

  void clear() {
    setState(() {
      display = '';
      _lastCalculatedExpression = '';
      _cursorPosition = 0;
      _lastResult = '0.';
      _isStoreMode = false;
      _isRecallMode = false;
      _hasResult = false;
      _pendingNegOpens.clear();
      _lastResultIsPlainNumeric = false;
      _invalidateApproxStatFractionFlags();
      _fractionOverride = null;
      // Vymazání ruší přesná metadata (klíč + generace).
      _lastExact = null;
      _lastExactKey = '';
      _resultGeneration++;
      _lastExactGeneration = _resultGeneration;
      _electricianResultSpeech = null;
      _electricianResultSpeechGeneration = -1;
      _financialResultSpeech = null;
      _financialResultSpeechGeneration = -1;
      _recomputePendingResult();
      _lastValidPendingString = null;
    });
    unawaited(
      announceEvent(_l10n.cleared, category: SpeechCategory.actionConfirm),
    );
  }

  void append(String value, {bool silent = false}) {
    _insertAtCursor(value);
    if (!silent) {
      // R-architektura: právě jedno oznámení právě jedním kanálem.
      // Při aktivní čtečce Semantics kanál (dedikovaný oznamovací
      // liveRegion), jinak vlastní TTS — nikdy obojí (žádná duplicita).
      // `speak()` sem záměrně NEPATŘÍ: by ho při aktivní čtečce potlačilo
      // a stisk zůstal němý. `valueChange` = změna editované hodnoty
      // (číslice, operátor) — i při aktivní čtečce se explicitně publikuje,
      // protože displej sám žádnou hodnotu neoznamuje (proxi nese value,
      // vnější obálka je pass-through bez label/value).
      unawaited(
        announceEvent(
          _getButtonName(value),
          category: SpeechCategory.valueChange,
        ),
      );
    }
  }

  /// Společný entry point pro uložení aktuální hodnoty do proměnné.
  /// Znovu používá jedinou business logiku: vyhodnocení [display],
  /// fallback na [_lastResult], kontrolu finite hodnoty, zápis do [_memory],
  /// persistenci přes [_saveStatsData] a hlasové potvrzení.
  /// Vrací true při úspěchu, false při chybě (neplatný výraz / NaN / Infinity).
  /// Jednotné oznámení neúspěšného uložení do paměti
  /// (R9: jedna hláška — announceEvent + vizuální SnackBar bez duplicity).
  void _announceStoreFailure(String message) {
    unawaited(
      announceEvent(
        message,
        category: SpeechCategory.error,
        interruptCurrentSpeech: true,
      ),
    );
    if (mounted) {
      _showAccessibleSnackBar(message, announce: false);
    }
  }

  bool storeCurrentValueToMemory(String name) {
    late double val;
    if (display.isNotEmpty) {
      try {
        final evaluated = _evaluateExpression(display);
        if (!evaluated.isFinite) {
          // Strukturální kontrola uvnitř _evaluateExpression nenašla důkaz
          // dělení nulou ani domény — jde o přetečení / neplatnou operaci.
          _announceStoreFailure(
            _messageForCalcError(
              _classifyResidualNonFinite(evaluated, display),
            ),
          );
          setState(() => _isStoreMode = false);
          return false;
        }
        val = evaluated;
      } on CalcError catch (e) {
        // Původní důvod chyby se zachovává — přesná hláška, ne generická.
        _announceStoreFailure(_messageForCalcError(e));
        setState(() => _isStoreMode = false);
        return false;
      } catch (e) {
        debugPrint('Unexpected store error: $e');
        _announceStoreFailure(_l10n.cannotStoreExpression);
        setState(() => _isStoreMode = false);
        return false;
      }
    } else {
      // Zdroj numerické pravdy je _lastNumericValue, nikdy prezentační
      // text _lastResult (může být 'Error', DMS či jiný speciální formát).
      // Není-li platná hodnota, nic se neukládá — nikdy tiše 0.
      final last = _lastNumericValue;
      if (last == null || !last.isFinite || _lastResult == 'Error') {
        _announceStoreFailure(_l10n.cannotStoreExpression);
        setState(() => _isStoreMode = false);
        return false;
      }
      val = last;
    }
    final String valStrVis = _formatNumberSmart(val).replaceAll('.', ',');
    final String valStrSpoken = _formatSpokenNumber(val);
    // Racionální vazba: exaktní výraz z displeje, jinak platný RationalValue
    // posledního výsledku, jinak nic (vazba se maže — nikdy zastaralá).
    Rational? storedRational;
    if (display.isNotEmpty) {
      final expanded = _expandAnsForRational(display);
      if (expanded != null) {
        final rr = tryEvaluateRational(expanded, symbols: _rationalMemory);
        if (rr is RationalOk) storedRational = rr.value;
      }
    } else {
      storedRational = _validRational;
    }
    setState(() {
      _memory[name] = val;
      _memoryOccupied.add(name);
      _isStoreMode = false;
      if (storedRational != null) {
        _rationalMemory[name] = storedRational;
      } else {
        _rationalMemory.remove(name);
      }
    });
    _saveStatsData();
    // R9: jedno potvrzení (dříve speak + announce SnackBaru).
    unawaited(
      announceEvent(
        _l10n.savedToVariable(name, valStrSpoken),
        category: SpeechCategory.actionConfirm,
      ),
    );
    if (mounted) {
      _showAccessibleSnackBar(
        _l10n.savedToVariable(name, valStrVis),
        visualContent: _PeriodicText(
          _l10n.savedToVariable(name, valStrVis),
          overlineThickness: _overlineThickness,
          overlineHeight: _overlineHeight,
        ),
        announce: false,
      );
    }
    return true;
  }

  /// Společný entry point pro vyvolání proměnné (RCL logika):
  /// vloží číselnou hodnotu do výrazu přes [_insertAtCursor],
  /// hlasově potvrdí, persistenci nemění.
  void recallMemoryVariable(String name) {
    String valStrVis = _formatNumberSmart(_memory[name]!).replaceAll('.', ',');
    String valStrSpoken = _formatSpokenNumber(_memory[name]!);
    // Vložit symbol proměnné místo jejího double či pevně zvoleného textu.
    // Evaluátor tak použije přesné metadata i pro periodické hodnoty a
    // prezentace výsledku zůstává řízena globální volbou.
    append(name, silent: true);
    // R9: jedno potvrzení (dříve speak + announce SnackBaru).
    unawaited(
      announceEvent(
        _l10n.recalledFromVariable(name, valStrSpoken),
        category: SpeechCategory.actionConfirm,
      ),
    );
    if (mounted) {
      _showAccessibleSnackBar(
        _l10n.recalledFromVariable(name, valStrVis),
        visualContent: _PeriodicText(
          _l10n.recalledFromVariable(name, valStrVis),
          overlineThickness: _overlineThickness,
          overlineHeight: _overlineHeight,
        ),
        announce: false,
      );
    }
    _isRecallMode = false;
  }

  /// Vloží symbol proměnné (např. 'A') do výrazu — nikoli její hodnotu.
  /// Výraz zůstává symbolický ('A*5'), dosazení proběhne až při výpočtu
  /// substitucí v _evaluateExpression. Žádný STO/RCL režim se nemění.
  void insertMemorySymbol(String name) {
    append(name, silent: true);
    unawaited(
      announceEvent(
        _l10n.variableName(name),
        category: SpeechCategory.actionConfirm,
      ),
    );
  }

  void _handleMemoryVariable(String name) {
    if (_isStoreMode) {
      storeCurrentValueToMemory(name);
    } else if (_isRecallMode) {
      recallMemoryVariable(name);
    } else {
      insertMemorySymbol(name);
    }
  }

  void _insertAtCursor(String text, {int cursorOffset = 0}) {
    final insertLen = text.length;
    final oldPos = _cursorPosition;
    setState(() {
      display =
          display.substring(0, _cursorPosition) +
          text +
          display.substring(_cursorPosition);
      _cursorPosition = (_cursorPosition + text.length + cursorOffset).clamp(
        0,
        display.length,
      );
      // Posuň pending pozice za místem vložení
      for (int i = 0; i < _pendingNegOpens.length; i++) {
        if (_pendingNegOpens[i] >= oldPos) {
          _pendingNegOpens[i] += insertLen;
        }
      }
      _recomputePendingResult();
    });
    // Event kontext (mimo build): proxy lze syncnout okamžitě; zbytek cest
    // kryje post-frame [_scheduleA11yProxySync] z buildu.
    _syncA11yProxy();
  }

  static const List<String> _smartDeleteFunctions = [
    'ASIN',
    'ACOS',
    'ATAN',
    'SIN',
    'COS',
    'TAN',
    'ABS',
    'LOG',
    'LN',
    '√',
    '∛',
  ];

  int? _matchFunctionNameBefore(String expr, int openParenIndex) {
    for (final fn in _smartDeleteFunctions) {
      if (openParenIndex < fn.length) continue;
      final start = openParenIndex - fn.length;
      if (expr.substring(start, openParenIndex) != fn) continue;
      final isAsciiAlpha = RegExp(r'^[A-Z]+$').hasMatch(fn);
      if (isAsciiAlpha &&
          start > 0 &&
          RegExp(r'[A-Za-z]').hasMatch(expr[start - 1])) {
        continue;
      }
      return start;
    }
    return null;
  }

  /// Najde počáteční index úseku před [cursor] pro inteligentní mazání.
  /// Vrací `null`, pokud se má smazat pouze jeden znak.
  int? _findFunctionDeletionStart(String expr, int cursor) {
    if (cursor <= 0 || cursor > expr.length) return null;
    if (cursor >= 2 && expr.substring(cursor - 2, cursor) == 'ⁿ√') {
      return cursor - 2;
    }
    final lastChar = expr[cursor - 1];
    if (lastChar == '(') {
      return _matchFunctionNameBefore(expr, cursor - 1);
    }
    if (lastChar == ')') {
      var depth = 0;
      for (var i = cursor - 1; i >= 0; i--) {
        if (expr[i] == ')') {
          depth++;
        } else if (expr[i] == '(') {
          depth--;
          if (depth == 0) {
            return _matchFunctionNameBefore(expr, i);
          }
        }
      }
    }
    return null;
  }

  void _deleteAtCursor() {
    if (_cursorPosition > 0) {
      final start =
          _findFunctionDeletionStart(display, _cursorPosition) ??
          (_cursorPosition - 1);
      final deletedCount = _cursorPosition - start;
      setState(() {
        display =
            display.substring(0, start) + display.substring(_cursorPosition);
        _cursorPosition = start;
        _syncPendingNegOnDelete(start, count: deletedCount);
        _recomputePendingResult();
      });
      _syncA11yProxy();
      // R-architektura: jedno potvrzení přes sdílený kanál (při čtečce
      // Semantics, jinak TTS) — `speak()` by tu při aktivní čtečce mlčel.
      unawaited(
        announceEvent(_l10n.deleted, category: SpeechCategory.actionConfirm),
      );
    }
  }

  /// Pohyb kurzoru o [delta] znaků bez změny [display].
  /// Jediný zdroj pravdy zůstává [_cursorPosition]. Po skutečné změně se
  /// synchronizuje a11y proxy ([_syncA11yProxy]), zachová autoscroll a právě
  /// jednou se oznámí nová pozice jedním kanálem ([_announceCursorPosition]).
  /// Clamp-noop (za hranicí) je tichý — negeneruje žádné hlášení.
  void _moveCursorBy(int delta) {
    if (delta == 0) return;
    final target = (_cursorPosition + delta).clamp(0, display.length);
    if (target == _cursorPosition) return;
    setState(() {
      _cursorPosition = target;
    });
    _syncA11yProxy();
    _scheduleInputAutoscroll();
    _announceCursorPosition();
  }

  /// Přímé nastavení kurzoru na [position] (clamp do 0..display.length).
  /// Bez změny [display]; feedback viz [_moveCursorBy].
  void _moveCursorTo(int position) {
    final target = position.clamp(0, display.length);
    if (target == _cursorPosition) return;
    setState(() {
      _cursorPosition = target;
    });
    _syncA11yProxy();
    _scheduleInputAutoscroll();
    _announceCursorPosition();
  }

  /// Odvodí slovní hodnotu proxy a její textovou pozici ze zdrojového
  /// `display` + `_cursorPosition`. Samostatný zápis `text` by resetoval
  /// selection. Při shodě nic nedělá; volat synchronně z `build()` se nesmí.
  void _syncA11yProxy() {
    final mapping = _expressionSpeechMapping(display);
    final pos = _cursorPosition.clamp(0, display.length);
    final targetOffset = mapping.sourceToSpeechOffsets[pos];
    final value = TextEditingValue(
      text: mapping.speech,
      selection: TextSelection.collapsed(offset: targetOffset),
    );
    _a11yProxySelectionOffset = targetOffset;
    if (_displayA11yController.value != value) {
      _displayA11yController.value = value;
    }
  }

  /// Naplánuje post-frame sync proxy. Kryje VŠECHNY cesty měnící `display`
  /// (vkládání, mazání, ANS, historie, NEG, DMS, perioda, výpočet, ...) bez
  /// nutnosti sahat do desítek míst: každá mutace volá `setState` → rebuild →
  /// tento hook → jeden post-frame sync (guard `_a11ySyncScheduled`).
  void _scheduleA11yProxySync() {
    if (_a11ySyncScheduled) return;
    _a11ySyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _a11ySyncScheduled = false;
      if (!mounted) return;
      _syncA11yProxy();
    });
  }

  /// Převádí pozici ve slovní hodnotě proxy zpět na offset zdrojového výrazu.
  /// Rozšířenou selection sjednotí na kurzor podle extentu.
  void _handleA11ySelectionChanged(
    TextSelection selection,
    SelectionChangedCause? cause,
  ) {
    final mapping = _expressionSpeechMapping(display);
    if (selection.isCollapsed) {
      final speechDelta = selection.extentOffset - _a11yProxySelectionOffset;
      if (speechDelta.abs() == 1) {
        final target = (_cursorPosition + (speechDelta > 0 ? 1 : -1)).clamp(
          0,
          display.length,
        );
        if (target != _cursorPosition) {
          _moveCursorTo(target);
        } else {
          _syncA11yProxy();
        }
        return;
      }
    }
    final target = _sourceOffsetForSpeechOffset(
      selection.extentOffset,
      mapping.sourceToSpeechOffsets,
    );
    if (selection.isCollapsed && target == _cursorPosition) return;
    _moveCursorTo(target);
    _syncA11yProxy();
  }

  int _sourceOffsetForSpeechOffset(int speechOffset, List<int> sourceOffsets) {
    final target = speechOffset.clamp(0, sourceOffsets.last);
    var closestSourceOffset = 0;
    var closestDistance = (sourceOffsets.first - target).abs();
    for (
      var sourceOffset = 1;
      sourceOffset < sourceOffsets.length;
      sourceOffset++
    ) {
      final distance = (sourceOffsets[sourceOffset] - target).abs();
      if (distance < closestDistance) {
        closestSourceOffset = sourceOffset;
        closestDistance = distance;
      }
    }
    return closestSourceOffset;
  }

  /// Lidská věta o pozici kurzoru (CS/EN přes [_s] + [_getButtonName]).
  /// Hrany: začátek / konec výrazu. Uvnitř: před kterým znakem + absolutní
  /// pozice (1-based, `pos+1 z len+1`), aby bylo jasné kde kurzor je i bez
  /// počítání.
  String _cursorPositionSpeech() {
    final len = display.length;
    final pos = _cursorPosition.clamp(0, len);
    if (len == 0) return _s('Prázdno', 'Empty');
    if (pos == 0) return _s('Začátek výrazu', 'Start of expression');
    if (pos >= len) return _s('Konec výrazu', 'End of expression');
    final ch = display[pos];
    final String name;
    if (_isDigitChar(ch)) {
      name = _s('číslem $ch', 'digit $ch');
    } else {
      name = _getButtonName(ch);
    }
    return _s(
      'Před $name, pozice ${pos + 1} z ${len + 1}',
      'Before $name, position ${pos + 1} of ${len + 1}',
    );
  }

  /// Jediný aplikační kanál pro feedback kurzoru: centrální
  /// [announceEvent] s `actionConfirm` (nikoli potlačovaný `valueChange`,
  /// žádné přímé TTS, žádný extra SnackBar). Volat pouze při skutečné změně.
  void _announceCursorPosition() {
    unawaited(
      announceEvent(
        _cursorPositionSpeech(),
        category: SpeechCategory.actionConfirm,
      ),
    );
  }

  /// Z1-dokončení: jednorázové oznámení reaktivace režimu ovládání výrazu.
  /// Voláno výhradně při přechodu OFF→ON prvním stiskem (viz
  /// [_tryReactivateExpressionControl]) — nikdy opakovaně, jedním kanálem
  /// ([announceEvent], žádný paralelní TTS ani SnackBar).
  void _announceExpressionControl() {
    unawaited(
      announceEvent(
        _s(
          'Režim ovládání výrazu zapnut. Šipky nyní pohybují kurzorem.',
          'Expression control mode on. Arrows now move the cursor.',
        ),
        category: SpeechCategory.actionConfirm,
      ),
    );
  }

  /// Vizuálně neviditelná, sémanticky přítomná proxy vstupního výrazu.
  /// Proxy sama o sobě neurčuje svou velikost: rodič ji vkládá jako
  /// `Positioned.fill` překryv POUZE horního vstupního řádku (viz displej
  /// v `build`), takže `SemanticsNode.rect` odpovídá skutečné ploše horního
  /// výpočetního displeje, nikoli rohu kontejneru. Žádné `Opacity(0)` bez
  /// `alwaysIncludeSemantics`, žádné `Offstage`. `readOnly: true` +
  /// `TextInputType.none` = žádná soft klávesnice.
  /// Proxy je ve stromě VŽDY (i při prázdném výrazu), aby byl displej
  /// dosažitelný lineární navigací TalkBacku hned po startu bez nutnosti
  /// nejprve navštívit tlačítko.
  /// Proxy nese slovní podobu horního výrazu; její textové pozice se mapují
  /// na offsety zdrojového `display`. Při prázdném výrazu nese hodnotu
  /// prázdného stavu (`_l10n.displayEmpty`). Řeč výsledku sem NEPATŘÍ — tu
  /// nese samostatný uzel dolního řádku (viz [_buildResultA11yNode]).
  /// Obalující `Semantics` nese popisek displeje a aktivační `onTap`:
  /// bez `container: true` se slévá s `RenderEditable` do JEDINÉHO uzlu
  /// `textField` (label + value + selection + pohybové akce + tap —
  /// ověřeno `scratch_semantics_merge_test` V1/V4).
  /// Záměrně ŽÁDNÝ `hint` s instrukcí zoomu — ta nesmí zdržovat při každém
  /// průchodu (zoom zůstává gestem, dvojitým klepem a posuvníky v nastavení).
  /// Z6: viditelná indikace klávesnicového fokusu vstupního řádku bílým
  /// obrysem — stejný vzor jako u výsledku (viz [_buildResultA11yNode]):
  /// `Stack` + překryv přes celou plochu NEMĚNÍ layout (velikost určuje
  /// `SizedBox.expand` s těsnými konstrainty, EditableText dostává stejné
  /// jako dřív); obrys se maluje přes okraj plochy. Zdrojem stavu je
  /// VÝHRADNĚ skutečný `_displayA11yFocusNode.hasFocus` přes
  /// `ListenableBuilder` (žádné umělé `Semantics(focused:)`, žádný druhý
  /// zdroj pravdy). `ExcludeSemantics` + `IgnorePointer` zaručují, že
  /// překryv netvoří sémantickou zastávku ani nekonzumuje doteky (celá
  /// proxy je navíc hit-test transparentní přes `_A11yHitTestTransparent`).
  /// Průhledný rámeček je ve stromu trvale — stejná geometrie při zapnutém
  /// i vypnutém fokusu, žádný skok layoutu.
  Widget _buildDisplayA11yProxy() {
    final bool isEmpty = display.isEmpty;
    return Semantics(
      label: _l10n.displayLabel,
      value: isEmpty ? _l10n.displayEmpty : null,
      // The spoken proxy maps its selection back to source-expression offsets.
      onTap: () {
        // Z1: explicitní aktivace režimu ovládání výrazu (před fokusem).
        _expressionControlActive = true;
        _expressionControlOffReason = _ExpressionControlOffReason.none;
        _mainFocusNode.requestFocus();
        speak(isEmpty ? _l10n.displayEmpty : _expressionToSpeech(display));
      },
      // Z1: doplňkový signál — odchod přístupného fokusu z proxy vypíná
      // režim. Není jediným mechanismem (TalkBack ano, NVDA/Windows
      // neprokázáno); autoritativní zůstává primární fokus + dialogy.
      // Nemění kurzor, selection ani fokus.
      onDidLoseAccessibilityFocus: () {
        _expressionControlActive = false;
      },
      // Velikost dává výhradně rodič (`Positioned.fill` přes horní řádek):
      // expanduje na celou překryvou plochu, nic sama nezmenšuje na 1×1.
      // Z6: `StackFit.expand` zachová těsné konstrainty pro EditableText
      // (stejné jako dřívější přímé `SizedBox.expand`), překryv obrysu je
      // čistě vizuální sourozenec bez vlivu na layout i sémantiku.
      child: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            EditableText(
              controller: _displayA11yController,
              focusNode: _displayA11yFocusNode,
              style: const TextStyle(fontSize: 1, color: Colors.transparent),
              cursorColor: Colors.transparent,
              backgroundCursorColor: Colors.transparent,
              selectionColor: Colors.transparent,
              readOnly: true,
              showCursor: false,
              showSelectionHandles: false,
              enableInteractiveSelection: true,
              enableIMEPersonalizedLearning: false,
              autocorrect: false,
              autofocus: false,
              minLines: 1,
              maxLines: 1,
              keyboardType: TextInputType.none,
              onSelectionChanged: _handleA11ySelectionChanged,
            ),
            // Z6: obrys klávesnicového fokusu vstupního řádku (viz doc
            // výše). Stav čte přímo z fokusového uzlu proxy.
            ListenableBuilder(
              listenable: _displayA11yFocusNode,
              builder: (context, _) => ExcludeSemantics(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _displayA11yFocusNode.hasFocus
                            ? Colors.white
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Samostatná přístupná reprezentace dolního výsledkového řádku.
  /// Jediný statický uzel (nikoli textové pole): `label` + `value` z
  /// [_currentResultSpeech] (desetinná čísla, zlomky, surd tvary i chybové
  /// stavy — stejný kontrakt jako dřívější prázdný stav proxy).
  /// Rodič v `build` tento uzel roztahuje přes skutečnou plochu dolního
  /// řádku, takže TalkBack ho najde dotykovým průzkumem i swipem nezávisle
  /// na horním kurzorovém poli. Výsledek je VŽDY viditelný (minimálně
  /// `0.`), proto je uzel ve stromě trvale — nikdy prázdný.
  /// Z5: uzel je zároveň zastávkou klávesnicového traversálu (Tab/Shift+Tab)
  /// přes [_resultFocusNode]. `Focus(includeSemantics: false)` sem nepřidává
  /// žádný vlastní sémantický uzel — stav fokusu publikuje tento existující
  /// uzel přes `focused: _resultHasFocus` (žádné zastaralé
  /// `Semantics.focusable`). Vlastní `onKeyEvent` záměrně NENÍ: událost
  /// nejprve dostane fokusovaný [_resultFocusNode] (nic nekonzumuje) a pak
  /// propadne kořenovému [_handleKeyboardInput] na [_mainFocusNode] (předek
  /// celého stromu). Důsledky ověřené auditem handleru: číslice/operátory
  /// dál píší do vstupního displeje i při fokusu výsledku; šipky/Home/End
  /// vyžadují `_mainFocusNode.hasPrimaryFocus`, takže při fokusu výsledku
  /// kurzorem výrazu nehýbou; mezerník handler ignoruje; Enter globálně
  /// přepočítá stejně jako při fokusu kteréhokoli tlačítka (výraz ani kurzor
  /// nemění), proto se zde neošetřuje.
  Widget _buildResultA11yNode({required Widget child}) {
    final String speech = _currentResultSpeech();
    return Focus(
      focusNode: _resultFocusNode,
      includeSemantics: false,
      onFocusChange: (hasFocus) {
        if (!mounted) return;
        setState(() => _resultHasFocus = hasFocus);
        // Konvence tlačítek (viz buildButton): při neaktivní čtečce ohlásí
        // fokus TTS; při aktivní čtečce čte NVDA/TalkBack ze sémantiky sám.
        if (hasFocus && _isScreenReaderActive != true) speak(speech);
      },
      child: Semantics(
        container: true,
        label: _l10n.resultLabel,
        value: speech,
        focused: _resultHasFocus,
        onTap: () {
          // Z5: aktivace při klávesnicovém fokusu výsledku nesmí krást fokus
          // zpět na vstup (jinak by Tab-zastávka ztrácela smysl). Dotyk
          // a TalkBack (fokus jinde) dál vracejí řízení klávesnici.
          if (!_resultFocusNode.hasPrimaryFocus) {
            _mainFocusNode.requestFocus();
          }
          speak(speech);
        },
        // Viditelná indikace klávesnicového fokusu tvarem (vznik rámečku),
        // ne pouze barvou. Překryv přes `Stack` + `Positioned.fill` NEMĚNÍ
        // layout (velikost určuje výhradně vizuální potomek) — obyčejný
        // obalový `Container` s rámečkem by přidal 4 px na výšku a rozbil
        // napjaté layoutové/viewportové testy. Rámeček se maluje přes okraj
        // plochy výsledku (pozadí, ne glyfy — ty jsou centrované s rezervou),
        // obsah ani horizontální scroll nezakrývá. `IgnorePointer` propouští
        // dotyky i táhnutí na scroller a `GestureDetector` pod ním;
        // `ExcludeSemantics` garantuje, že překryv netvoří sémantickou
        // zastávku (nese žádné akce, sourozenecký uzel výsledku nedotčen —
        // na rozdíl od proxy se zde `IgnorePointer` smí použít).
        child: Stack(
          children: [
            child,
            Positioned.fill(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _resultHasFocus
                            ? Colors.white
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // === NEG (±) helpers ===
  bool _isDigitChar(String c) =>
      c.length == 1 && c.codeUnitAt(0) >= 0x30 && c.codeUnitAt(0) <= 0x39;

  bool _canAutoClosePendingNeg(int openPos) {
    if (openPos < 0 || openPos >= display.length) return false;
    if (display[openPos] != '(') return false;
    // Ověř, že '(' patří k NEG: musí být "(-" (tj. následující znak '-')
    if (openPos + 1 >= display.length || display[openPos + 1] != '-') {
      return false;
    }
    final inner = display.substring(openPos + 2, _cursorPosition);
    if (inner.isEmpty) return false;
    // Musí obsahovat alespoň jednu číslici, nesmí končit '.' nebo '-' nebo '('
    if (!RegExp(r'\d').hasMatch(inner)) return false;
    final last = inner[inner.length - 1];
    if (last == '.' ||
        last == '-' ||
        last == '(' ||
        last == 'E' ||
        last == 'e') {
      return false;
    }
    // Pokud je těsně před kurzorem již ')', neuzavírat duplicitně
    if (_cursorPosition < display.length && display[_cursorPosition] == ')') {
      return false;
    }
    // Pokud poslední otevřená NEG již má uzavření těsně před kurzorem, ne
    return true;
  }

  void _autoClosePendingNegIfNeeded({bool force = false}) {
    if (_pendingNegOpens.isEmpty) return;
    final pos = _pendingNegOpens.last;
    // Pokud kurzor není za otevřením, neuzavírat
    if (_cursorPosition <= pos + 2) return;
    if (force || _canAutoClosePendingNeg(pos)) {
      // Zkontroluj, zda již není uzavřeno ručně – spočti závorky mezi pos a cursor
      int openCnt = 0;
      for (int i = pos; i < _cursorPosition; i++) {
        if (display[i] == '(') openCnt++;
        if (display[i] == ')') openCnt--;
      }
      if (openCnt <= 0) {
        // Již vyvážené – jen vyprázdni stack
        _pendingNegOpens.removeLast();
        return;
      }
      setState(() {
        display =
            display.substring(0, _cursorPosition) +
            ')' +
            display.substring(_cursorPosition);
        _cursorPosition++;
        _pendingNegOpens.removeLast();
        // Posuň pozice zbývajících pending, které jsou za kurzorem
        for (int i = 0; i < _pendingNegOpens.length; i++) {
          if (_pendingNegOpens[i] >= _cursorPosition) {
            _pendingNegOpens[i]++;
          }
        }
      });
    }
  }

  void _closeAllPendingNegBeforeEval() {
    // Uzavři všechny NEG které lze bezpečně uzavřít (obsahují číslo)
    while (_pendingNegOpens.isNotEmpty) {
      final pos = _pendingNegOpens.last;
      if (_cursorPosition <= pos + 2) break;
      if (_canAutoClosePendingNeg(pos)) {
        _autoClosePendingNegIfNeeded(force: true);
      } else {
        break;
      }
    }
    // Vyčisti neplatné (prázdné) pending
    _pendingNegOpens.removeWhere(
      (p) => p < 0 || p >= display.length || display[p] != '(',
    );
  }

  void _handleNegativeButton() {
    // Guard: zabránit duplicitě uvnitř stejné NEG závorky
    if (_pendingNegOpens.isNotEmpty) {
      final last = _pendingNegOpens.last;
      if (_cursorPosition > last && _cursorPosition <= last + 2) {
        unawaited(
          announceEvent(
            _s('Záporné číslo již otevřeno', 'Negative number already open'),
            category: SpeechCategory.error,
          ),
        );
        return;
      }
      // Pokud je kurzor uvnitř pending a před kurzorem je již "(-", neotevírat znovu
      if (_cursorPosition > last + 1) {
        final inner = display.substring(last + 2, _cursorPosition);
        if (inner.isEmpty) {
          unawaited(
            announceEvent(
              _s(
                'Dokončete zadávání záporného čísla',
                'Finish entering negative number',
              ),
              category: SpeechCategory.error,
            ),
          );
          return;
        }
      }
    }
    // Guard: prázdné "(-)" – nedovolit další NEG pokud těsně před kurzorem je "(-"
    if (_cursorPosition >= 2 &&
        display.substring(_cursorPosition - 2, _cursorPosition) == '(-') {
      unawaited(
        announceEvent(
          _s(
            'Dokončete zadávání záporného čísla',
            'Finish entering negative number',
          ),
          category: SpeechCategory.error,
        ),
      );
      return;
    }
    // Guard: za číslicí / ')' bez operátoru nevkládat "(-" (vyžaduje operátor)
    // – povolíme pouze pokud před kurzorem není číslice/')' nebo je operátor
    // Pro jednoduchost povolíme vždy, ale pokud je předchozí char digit/')', vložíme implicitní '*'?
    // Spec chce bezpečné – povolíme jen na začátku, po operátoru nebo '('
    if (_cursorPosition > 0) {
      final prev = display[_cursorPosition - 1];
      if (_isDigitChar(prev) || prev == ')' || prev == '.') {
        // Vyžaduje operátor – auto-uzavři případné pending před operátorem a pak dovol?
        // Zde zablokujeme a poradíme
        // Ale pro "5^(-2)" je před "(-" znak '(' – to je OK
        // Takže blokuj pouze digit/')'/'.'
        unawaited(
          announceEvent(
            _s('Nejprve vložte operátor', 'Insert operator first'),
            category: SpeechCategory.error,
          ),
        );
        return;
      }
    }
    final insertPos = _cursorPosition;
    _insertAtCursor('(-');
    _pendingNegOpens.add(insertPos);
    unawaited(
      announceEvent(
        _s(
          'Záporné číslo, otevřena závorka',
          'Negative number, parenthesis opened',
        ),
        category: SpeechCategory.actionConfirm,
      ),
    );
  }

  void _syncPendingNegOnDelete(int deletedPos, {int count = 1}) {
    // Po smazání posuň / odstraň pending pozice
    for (int i = _pendingNegOpens.length - 1; i >= 0; i--) {
      final p = _pendingNegOpens[i];
      if (p >= deletedPos && p < deletedPos + count) {
        // Smazán '(' patřící k NEG – odstraň i '-' pokud existuje
        _pendingNegOpens.removeAt(i);
      } else if (p >= deletedPos + count) {
        _pendingNegOpens[i] = p - count;
      }
    }
    // Odstraň pending které již neukazuje na "(-"
    _pendingNegOpens.removeWhere((p) {
      if (p < 0 || p + 1 >= display.length) return true;
      return !(display[p] == '(' && display[p + 1] == '-');
    });
  }

  String? _findShortestPeriod(String digits) {
    for (int len = 1; len <= digits.length ~/ 2; len++) {
      final candidate = digits.substring(digits.length - len);
      if (digits.length % len != 0) continue;
      final builder = StringBuffer();
      for (int i = 0; i < digits.length ~/ len; i++) {
        builder.write(candidate);
      }
      if (builder.toString() == digits) return candidate;
    }
    return null;
  }

  void _applyPeriodText(
    String text,
    int matchStart,
    String newText,
    bool useResult,
  ) {
    setState(() {
      if (useResult) {
        display = newText;
        _cursorPosition = newText.length;
        _hasResult = false;
      } else {
        display =
            display.substring(0, matchStart) +
            newText +
            display.substring(_cursorPosition);
        _cursorPosition = matchStart + newText.length;
      }
    });
  }

  void _togglePeriod() {
    final bool useResult = display.isEmpty && _hasResult;
    final String text = useResult
        ? _lastResult
        : display.substring(0, _cursorPosition);
    if (text.isEmpty) {
      unawaited(
        announceEvent(
          _s('Nejprve zadejte číslo.', 'Enter a number first.'),
          category: SpeechCategory.error,
        ),
      );
      return;
    }
    final match = RegExp(r'(\d+)(?:\.(\d*))?(?:\((\d+)\))?$').firstMatch(text);
    if (match == null) {
      unawaited(
        announceEvent(
          _s(
            'Nelze najít číslo pro označení periody.',
            'Cannot find a number to mark as repeating.',
          ),
          category: SpeechCategory.error,
        ),
      );
      return;
    }
    final intPart = match.group(1)!;
    final fracPart = match.group(2) ?? '';
    final existingPeriod = match.group(3);

    if (existingPeriod != null) {
      // Cyklování periody: každý stisk rozšíří periodu o jednu číslici vlevo, po dosažení celé desetinné části se smaže
      if (fracPart.isEmpty) {
        // Případ "3.(3)" – celá desetinná část je perioda -> odstranění
        final newText = intPart;
        _applyPeriodText(text, match.start, newText, useResult);
        unawaited(
          announceEvent(
            _s(
              'Perioda odstraněna, číslo je ${_spokenForDisplay(newText)}',
              'Period removed, the number is ${_spokenForDisplay(newText)}',
            ),
            category: SpeechCategory.actionConfirm,
          ),
        );
        return;
      }
      // Ověření limitu 9 číslic periody
      if (existingPeriod.length >= 9) {
        final newText = '$intPart${fracPart.isEmpty ? '' : '.$fracPart'}';
        _applyPeriodText(text, match.start, newText, useResult);
        unawaited(
          announceEvent(
            _s(
              'Perioda odstraněna, číslo je ${_spokenForDisplay(newText)}',
              'Period removed, the number is ${_spokenForDisplay(newText)}',
            ),
            category: SpeechCategory.actionConfirm,
          ),
        );
        return;
      }
      final newNonRepeating = fracPart.substring(0, fracPart.length - 1);
      final newPeriod =
          fracPart.substring(fracPart.length - 1) + existingPeriod;
      final newText =
          '$intPart.${newNonRepeating.isEmpty ? '' : newNonRepeating}($newPeriod)';
      _applyPeriodText(text, match.start, newText, useResult);
      unawaited(
        announceEvent(
          _spokenForDisplay(newText),
          category: SpeechCategory.actionConfirm,
        ),
      );
      return;
    }

    if (fracPart.isEmpty) {
      unawaited(
        announceEvent(
          _s(
            'Nejprve zadejte desetinnou část.',
            'Enter the decimal part first.',
          ),
          category: SpeechCategory.error,
        ),
      );
      return;
    }

    final period = _findShortestPeriod(fracPart);
    final String nonRepeating;
    final String repeating;
    if (period != null) {
      nonRepeating = fracPart.substring(0, fracPart.length - period.length);
      repeating = period;
    } else {
      nonRepeating = fracPart.substring(0, fracPart.length - 1);
      repeating = fracPart.substring(fracPart.length - 1);
    }
    final newText =
        '$intPart.${nonRepeating.isEmpty ? '' : nonRepeating}($repeating)';
    _applyPeriodText(text, match.start, newText, useResult);
    unawaited(
      announceEvent(
        _spokenForDisplay(newText),
        category: SpeechCategory.valueChange,
      ),
    );
  }

  Future<void> _showPeriodEditDialog() async {
    final bool useResult = display.isEmpty && _hasResult;
    final String text = useResult
        ? _lastResult
        : display.substring(0, _cursorPosition);
    if (text.isEmpty) {
      unawaited(
        announceEvent(
          _s('Nejprve zadejte číslo.', 'Enter a number first.'),
          category: SpeechCategory.error,
        ),
      );
      return;
    }
    final match = RegExp(r'(\d+)(?:\.(\d*))?(?:\((\d+)\))?$').firstMatch(text);
    if (match == null) {
      unawaited(
        announceEvent(
          _s(
            'Nelze najít číslo pro úpravu periody.',
            'Cannot find a number to edit period.',
          ),
          category: SpeechCategory.error,
        ),
      );
      return;
    }
    final intPart = match.group(1)!;
    final fracPart = match.group(2) ?? '';
    final existingPeriod = match.group(3) ?? '';
    // Rozložit na neperiodickou a periodickou část
    final String nonRepeating = existingPeriod.isEmpty ? fracPart : fracPart;
    final String period = existingPeriod;
    final nonCtrl = TextEditingController(text: nonRepeating);
    final periodCtrl = TextEditingController(text: period);

    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Upravit periodu', 'Edit period'),
      builder: (ctx) => AlertDialog(
        semanticLabel: _s('Upravit periodu', 'Edit period'),
        scrollable: false,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(_s('Upravit periodu', 'Edit period')),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: _s('Celá část', 'Integer part'),
                child: TextFormField(
                  initialValue: intPart,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: _s('Celá část', 'Integer part'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Semantics(
                label: _s('Neperiodická část', 'Non-repeating part'),
                child: TextField(
                  controller: nonCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: _s('Neperiodická část', 'Non-repeating part'),
                    hintText: _s('např. 23', 'e.g. 23'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Semantics(
                label: _s('Perioda (1-9 číslic)', 'Period (1-9 digits)'),
                child: TextField(
                  controller: periodCtrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  decoration: InputDecoration(
                    labelText: _s(
                      'Perioda (1-9 číslic)',
                      'Period (1-9 digits)',
                    ),
                    hintText: _s('např. 45', 'e.g. 45'),
                    helperText: _s(
                      'Povolené znaky: pouze číslice, max. 9',
                      'Allowed: digits only, max. 9',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                container: true,
                label: _s('Náhled', 'Preview'),
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: periodCtrl,
                  builder: (_, __, ___) =>
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: nonCtrl,
                        builder: (_, __, ___) {
                          final n = nonCtrl.text.trim();
                          final p = periodCtrl.text.trim();
                          final preview = p.isEmpty
                              ? '$intPart.${n.isEmpty ? fracPart : n}'
                              : '$intPart.${n}($p)';
                          final spokenPreview = p.isEmpty
                              ? preview
                              : _spokenForDisplay(preview);
                          return Semantics(
                            liveRegion: true,
                            label: _s(
                              'Náhled $spokenPreview',
                              'Preview $spokenPreview',
                            ),
                            child: Text(
                              _s('Náhled: $preview', 'Preview: $preview'),
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          );
                        },
                      ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final n = nonCtrl.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
              final p = periodCtrl.text.trim().replaceAll(
                RegExp(r'[^0-9]'),
                '',
              );
              if (p.isEmpty) {
                unawaited(
                  announceEvent(
                    _s(
                      'Perioda nesmí být prázdná.',
                      'Period must not be empty.',
                    ),
                    category: SpeechCategory.error,
                  ),
                );
                return;
              }
              if (p.length > 9) {
                unawaited(
                  announceEvent(
                    _s(
                      'Perioda může mít maximálně 9 číslic.',
                      'Period can have at most 9 digits.',
                    ),
                    category: SpeechCategory.error,
                  ),
                );
                return;
              }
              final newText = p.isEmpty
                  ? '$intPart${n.isEmpty ? '' : '.$n'}'
                  : '$intPart.$n($p)';
              // Validace že neperiodická+perioda nejsou prázdné obě
              _applyPeriodText(text, match.start, newText, useResult);
              unawaited(
                announceEvent(
                  _spokenForDisplay(newText),
                  category: SpeechCategory.actionConfirm,
                ),
              );
              Navigator.pop(ctx);
            },
            child: Text(_l10n.confirmAction),
          ),
        ],
      ),
    );
  }

  /// Přepočítá průběžný výsledek z aktuálního [display] pomocí stávajícího
  /// _evaluateExpression(). V případě neúplného/chybového výrazu ponechá null
  /// (nedospěje k zobrazení předchozího potvrzeného výsledku). Nevolá
  /// announceEvent/speak, nemění _lastResult/_lastNumericValue/ANS/historie.
  void _recomputePendingResult() {
    _pendingResultString = null;
    _pendingResultSpeech = null;
    if (_currentMode != CalculatorMode.basic &&
        _currentMode != CalculatorMode.scientific)
      return;
    if (display.isEmpty) return;
    try {
      final val = _evaluateExpression(display);
      if (!val.isFinite) return;
      Rational? rational;
      SurdValue? surd;
      if (_displayFormat == DisplayFormat.standard &&
          (_currentMode == CalculatorMode.basic ||
              _currentMode == CalculatorMode.scientific)) {
        final expanded = _expandAnsForRational(display);
        if (expanded != null) {
          final re = tryEvaluateRational(expanded, symbols: _rationalMemory);
          if (re is RationalOk) rational = re.value;
        }
      }
      if (rational == null) {
        final s = trySurdFromExpression(display);
        if (s != null) surd = s;
      }
      final mode = _globalResultDisplayMode;
      final useExact =
          (_globalResultNotationPreference ==
                  ResultNotationPreference.fraction &&
              rational != null) ||
          mode == ResultDisplayMode.text ||
          (mode == ResultDisplayMode.auto &&
              (surd != null || rational != null));
      final disp = useExact
          ? (surd != null
                ? formatSurd(surd)
                : (rational != null &&
                          _globalResultNotationPreference ==
                              ResultNotationPreference.fraction
                      ? rational.toDisplayString()
                      : _formatNumber(val)))
          : _formatNumber(val);
      _pendingResultString = disp;
      _pendingResultSpeech = _spokenForDisplay(disp);
      _lastValidPendingString = disp;
    } catch (_) {
      // neúplný/chybový výraz (např. "2+", "(", "1/0") -> ponechat null
    }
  }

  void calculateResult() {
    try {
      // Auto-uzavři NEG před vyhodnocením
      if (_pendingNegOpens.isNotEmpty) {
        _closeAllPendingNegBeforeEval();
        // Pokud stále zbývá neuzavřené (prázdné), vyčisti
        if (_pendingNegOpens.isNotEmpty) {
          // Pokud je poslední "(-" prázdné, odstraň je (prevence "(-)" chyby)
          final pos = _pendingNegOpens.last;
          if (pos + 2 >= _cursorPosition ||
              !RegExp(
                r'\d',
              ).hasMatch(display.substring(pos + 2, _cursorPosition))) {
            setState(() {
              // odstraň prázdné "(-" – dvě znaky
              if (pos + 1 < display.length &&
                  display.substring(pos, pos + 2) == '(-') {
                display =
                    display.substring(0, pos) + display.substring(pos + 2);
                if (_cursorPosition > pos + 1) _cursorPosition -= 2;
                if (_cursorPosition > pos) _cursorPosition = pos;
              }
              _pendingNegOpens.removeLast();
            });
          }
        }
      }
      if (display.isEmpty) return;
      String currentExpression =
          display; // Uložíme výraz před vymazáním displeje
      final String originalInput = display;

      String resStr = '0';
      String spoken = '';
      // Exaktní metadata pro historii: vyplní pouze větev běžného
      // výpočtu (RationalValue nebo trySurdFromExpression); ostatní větve
      // nechají null = autoritativní "žádný exaktní tvar".
      SurdValue? historyExact;
      Rational? historyRational;
      // Stavová způsobilost pro zlomkový náhled: true pouze pro běžný
      // numerický výsledek (basic/scientific, standard, bez DMS). Nikdy
      // se neodvozuje parsováním textu výsledku.
      bool plainResult = false;

      bool statIsMeanExact = false;
      bool statMeanEligible = false;

      if (_currentMode == CalculatorMode.statistics) {
        if (_statsMemory.isEmpty) {
          speak(_statsEmptyMessage());
          return;
        }
        List<double> data = List<double>.from(
          _getFieldValues(_selectedFieldIndex),
        );

        double sum = data.reduce((a, b) => a + b);
        double mean = sum / data.length;
        double variance =
            data.map((x) => math.pow(x - mean, 2)).reduce((a, b) => a + b) /
            data.length;
        double sd = math.sqrt(variance);

        resStr = _formatNumberSmart(mean);
        _lastNumericValue = mean;

        Rational? statMeanExactRat;
        if (data.isNotEmpty) {
          final bool allIntegers = data.every(
            (x) =>
                x.isFinite &&
                x == x.roundToDouble() &&
                x.abs() <= 9007199254740992.0,
          );
          if (allIntegers) {
            try {
              BigInt sumBig = BigInt.zero;
              for (final x in data) {
                sumBig += BigInt.from(x.round());
              }
              final countBig = BigInt.from(data.length);
              final rat = Rational(sumBig, countBig);
              if (rat.denominator != BigInt.one) {
                statMeanExactRat = rat;
                statIsMeanExact = true;
              }
            } catch (_) {}
          }
        }
        final fracMean = decimalToNonTrivialFraction(mean);
        statMeanEligible = statIsMeanExact || fracMean != null;

        if (statIsMeanExact && statMeanExactRat != null) {
          historyRational = statMeanExactRat;
          plainResult = true;
        }

        final bool showFractionDirectly =
            _globalResultNotationPreference ==
                ResultNotationPreference.fraction &&
            statIsMeanExact &&
            statMeanExactRat != null;
        final spokenMean = showFractionDirectly
            ? statMeanExactRat!.toDisplayString().replaceAll(
                '/',
                _s(' lomeno ', ' over '),
              )
            : _formatSpokenNumber(mean);

        spoken = _s(
          'Průměr z paměti je $spokenMean, směrodatná odchylka je ${_formatSpokenNumber(sd)}',
          'Mean from memory is $spokenMean, standard deviation is ${_formatSpokenNumber(sd)}',
        );
      } else if (_currentMode == CalculatorMode.electrician) {
        final result = _calculateElectricianResult(display);
        if (!result.isFinite) {
          throw _ElectricianInputException(_l10n.elecInvalidResult);
        }

        final calculation = _selectedElectricianCalculation;

        final scaledData = _getScaledValueAndPrefix(result);
        final scaledValue = scaledData['value'] as double;
        final prefix = scaledData['prefix'] as String;

        // Formátování pro zobrazení s předponou
        String formattedValue = _formatNumberSmart(scaledValue);
        String unit = '';
        switch (calculation) {
          case ElectricianCalculation.voltage:
            unit = 'V';
            break;
          case ElectricianCalculation.current:
            unit = 'A';
            break;
          case ElectricianCalculation.resistance:
            unit = '\u03A9';
            break; // Omega symbol
          case ElectricianCalculation.power:
            unit = 'W';
            break;
          case ElectricianCalculation.acPower:
            switch (_electricianAcPowerType) {
              case _ElectricianAcPowerType.apparent:
                unit = 'VA';
                break;
              case _ElectricianAcPowerType.reactive:
                unit = 'var';
                break;
              case _ElectricianAcPowerType.active:
              case null:
                unit = 'W';
                break;
            }
            break;
          case ElectricianCalculation.reactanceCapacitive:
          case ElectricianCalculation.reactanceInductive:
            unit = '\u03A9';
            break;
        }
        resStr = '$formattedValue $prefix$unit';

        final spokenResult = _formatSpokenNumber(scaledValue);
        final calculationName = _getElectricianCalculationName(calculation);
        final unitSpeech = _getElectricianUnitSpeech(
          calculation,
          scaledValue,
          prefix,
          acPowerType: _electricianAcPowerType,
        );
        spoken = _l10n.elecResult(calculationName, spokenResult, unitSpeech);
        currentExpression =
            '${_getElectricianHistoryName(calculation)}($display)';
        _lastNumericValue = result;
      } else if (_currentMode == CalculatorMode.time) {
        try {
          final timeRes = _calculateTimeResult(display);
          resStr = timeRes;
          // Determine speech variant
          final trimmed = display.trim();
          if (trimmed.contains(';')) {
            spoken = _l10n.timeDiffResult(
              _formatSecondsToSpeech(_parseHmsToSeconds(timeRes)),
            );
          } else {
            spoken = _l10n.timeResult(
              _formatSecondsToSpeech(_parseHmsToSeconds(timeRes)),
            );
          }
          _lastNumericValue = _parseHmsToSeconds(timeRes).toDouble();
        } on _TimeInputException catch (e) {
          throw _TimeInputException(e.message);
        }
      } else if (_currentMode == CalculatorMode.unitConversion) {
        // Stejná výpočetní logika jako tlačítko PŘEVÉST (žádná duplicita).
        _convertUnits();
        return;
      } else if (_currentMode == CalculatorMode.currency) {
        _convertCurrency();
        return;
      } else if (_currentMode == CalculatorMode.financial) {
        final inputs = parseFinancialInput(display);
        final result = _selectedFinancialMethod == FinancialMethod.simple
            ? simpleInterest(
                principal: inputs.principal,
                taxPercent: inputs.taxPercent,
                annualInterestPercent: inputs.annualInterestPercent,
                years: inputs.years,
              )
            : compoundInterest(
                principal: inputs.principal,
                taxPercent: inputs.taxPercent,
                annualInterestPercent: inputs.annualInterestPercent,
                years: inputs.years,
              );
        resStr = _formatFinancialDisplayResult(result);
        final spokenAmount = _formatFinancialSpokenAmount(result);
        spoken = _selectedFinancialMethod == FinancialMethod.simple
            ? _l10n.financialResultSimple(spokenAmount)
            : _l10n.financialResultCompound(spokenAmount);
        currentExpression =
            '${_financialMethodHistoryKey(_selectedFinancialMethod)}($display)';
        _lastNumericValue = result;
      } else {
        bool isDms = RegExp(r'''\d+(?:\.\d+)?[°'"]''').hasMatch(display);
        bool isTrig =
            display.toUpperCase().contains('SIN') ||
            display.toUpperCase().contains('COS') ||
            display.toUpperCase().contains('TAN');
        bool isInverse =
            display.toUpperCase().contains('ASIN') ||
            display.toUpperCase().contains('ACOS') ||
            display.toUpperCase().contains('ATAN');

        if (_hasResult && display.toUpperCase().contains('ANS')) {
          isInverse = true;
        }

        // Přesná racionální větev (V1): pouze basic/scientific ve standardním
        // formátu, jinak beze změny numerická cesta. Úspěch dává strukturovaný
        // Rational (nikdy aproximaci double); nepodporovaný výraz padá do
        // _evaluateExpression; chyba vyhazuje mapovaný CalcError.
        Rational? exactRational;
        if ((_currentMode == CalculatorMode.basic ||
                _currentMode == CalculatorMode.scientific) &&
            _displayFormat == DisplayFormat.standard) {
          final rationalInput = _expandAnsForRational(display);
          if (rationalInput != null) {
            final rationalEval = tryEvaluateRational(
              rationalInput,
              symbols: _rationalMemory,
            );
            if (rationalEval is RationalOk) {
              exactRational = rationalEval.value;
            } else if (rationalEval is RationalFailure) {
              if (rationalEval.kind != RationalFailureKind.limitExceeded) {
                throw _mapRationalFailure(rationalEval.kind);
              }
            }
          }
        }

        double result =
            exactRational?.toDouble() ?? _evaluateExpression(display);
        // Strukturální kontrola už proběhla uvnitř _evaluateExpression:
        // každé prokázané dělení nulou vyhodilo CalcError(divisionByZero).
        // Zbytkový non-finite výsledek bez takového důkazu proto nikdy
        // není dělení nulou — je to přetečení, resp. neplatná operace.
        if (!result.isFinite) {
          throw _classifyResidualNonFinite(result, display);
        }
        _lastNumericValue = result;

        bool userWantsDms = (_inverseFormatPreference == 0 && _isDegreeMode);
        // DMS formát použijeme pouze pokud:
        // 1. Uživatel to má v nastavení (userWantsDms)
        // 2. A ZÁROVEŇ: buď jde o inverzní funkci (výsledek je úhel), nebo šlo o čistý DMS bez SIN/COS/TAN
        if (userWantsDms && (isInverse || (isDms && !isTrig))) {
          resStr = _formatAsDMS(result);
        } else {
          resStr =
              (_displayFormat == DisplayFormat.standard && _usePeriodicNotation)
              ? (_tryFormatRepeating(result) ?? _formatNumber(result))
              : _formatNumber(result);
        }
        plainResult =
            (_currentMode == CalculatorMode.basic ||
                _currentMode == CalculatorMode.scientific) &&
            _displayFormat == DisplayFormat.standard &&
            !resStr.contains('°') &&
            result.isFinite;

        // Exaktní metadata výsledku: RationalValue pro racionální výpočet,
        // jinak částečně odmocněný surd pro jednoduchou odmocninu celého
        // čísla (např. "√72" -> 6√2). _lastResult zůstává VŽDY numerický
        // string; přesnost žije strukturovaně v _lastExact s platností
        // klíč + generace. Ostatní větve nechávají null = autoritativní
        // "žádný exaktní tvar". Vzájemně se vylučují.
        SurdValue? spokenSurd;
        if (exactRational != null) {
          historyRational = exactRational;
        } else {
          // Částečné odmocňování: bezpečně detekuj jednoduchou odmocninu
          // celého čísla (např. "√72" -> 6√2, "∛54" -> 3∛2, "4ⁿ√48" -> 2⁴√3).
          // Numerický resStr, _lastNumericValue i historie zůstávají zdrojem
          // pravdy; surd je pouze exaktní prezentační metadata. Záporné/
          // desetinné vstupy, perfektní mocniny a prvočísla vrací null ->
          // dnešní chování. Zápis metadat probíhá až ve společném commitu
          // níže (jednotná invalidace pro všechny větve).
          final surd = trySurdFromExpression(display);
          if (surd != null) {
            historyExact = surd;
            spokenSurd = surd;
          }
        }

        final bool showFractionDirectly =
            _globalResultNotationPreference ==
                ResultNotationPreference.fraction &&
            exactRational != null &&
            exactRational.denominator != BigInt.one;
        final bool showSurdDirectly =
            (_globalResultDisplayMode == ResultDisplayMode.text ||
                _globalResultDisplayMode == ResultDisplayMode.auto) &&
            spokenSurd != null;
        final bool speakSurdDirectly = showSurdDirectly;

        if (showFractionDirectly) {
          final spokenFraction = exactRational!.toDisplayString().replaceAll(
            '/',
            _s(' lomeno ', ' over '),
          );
          spoken = _l10n.resultIs(spokenFraction);
        } else if (speakSurdDirectly) {
          spoken = _l10n.resultIs(_spokenForDisplay(formatSurd(spokenSurd!)));
        } else if (resStr.contains('°')) {
          spoken = _l10n.resultIs(_formatDmsSpeech(resStr));
        } else {
          spoken = _l10n.resultIs(_spokenForDisplay(resStr));
        }

        if (_announceExpression &&
            (_currentMode == CalculatorMode.basic ||
                _currentMode == CalculatorMode.scientific)) {
          spoken = _l10n.expressionResultIs(
            _expressionToSpeech(currentExpression),
            spoken,
          );
        }
      }

      // Ulož zdrojový výraz před zveřejněním výsledku. Automatické otevření
      // mezivýpočtů se spouští bezprostředně po tomto setState a nesmí číst
      // jen displej, který už byl vymazán na výsledek.
      _lastCalculatedExpression = currentExpression;
      setState(() {
        _lastResult = resStr;
        _hasResult = true;
        display = '';
        _recomputePendingResult();
        _lastValidPendingString = null;
        _cursorPosition = 0;
        _pendingNegOpens.clear();
        // Nový výpočet začíná bez vynuceného pohledu (override null).
        // Generace se inkrementuje vždy: platnost exaktních metadat hlídá
        // klíč + generace (viz _isLastExactValid a _isShowingFraction).
        // Větve bez vlastních metadat (statistika, elektro, čas) tím
        // zastaralý RationalValue/SurdValue automaticky zneplatní.
        _resultGeneration++;
        _lastExactGeneration = _resultGeneration;
        if (historyRational != null) {
          _lastExact = RationalValue(historyRational);
          _lastExactKey = resStr;
        } else if (historyExact != null) {
          _lastExact = historyExact;
          _lastExactKey = resStr;
        } else {
          _lastExact = null;
          _lastExactKey = '';
        }
        _lastResultIsPlainNumeric = plainResult;
        if (_currentMode == CalculatorMode.statistics &&
            !statIsMeanExact &&
            statMeanEligible) {
          _lastResultIsApproxFractionStat = true;
          _lastResultIsApproxStatFraction = true;
        } else {
          _invalidateApproxStatFractionFlags();
        }
        _fractionOverride = null;
      });
      // Automatické oznámení dostupnosti zlomku: pouze součást existující
      // výsledkové hlášky, žádné druhé speak()/say(). Stav je v tomto bodě
      // již komitnutý (_lastResult, _lastNumericValue,
      // _lastResultIsPlainNumeric, _hasResult), takže _fractionString je
      // finální. Při screen readeru ON vrací helper null a speech zůstává
      // beze změny. Je-li primární hláška již přesný zlomek, věta se
      // nepřipojuje (žádná duplicita).
      final bool exactAlreadySpoken =
          (_globalResultDisplayMode == ResultDisplayMode.text ||
              _globalResultDisplayMode == ResultDisplayMode.auto) &&
          historyRational != null &&
          historyRational.denominator != BigInt.one;
      final fractionSuffix = exactAlreadySpoken
          ? null
          : _fractionAvailabilitySuffix();
      if (fractionSuffix != null && fractionSuffix.isNotEmpty) {
        spoken = '$spoken $fractionSuffix';
      }

      if (_currentMode == CalculatorMode.electrician) {
        _electricianResultSpeech = spoken;
        _electricianResultSpeechGeneration = _resultGeneration;
      } else if (_currentMode == CalculatorMode.financial) {
        _financialResultSpeech = spoken;
        _financialResultSpeechGeneration = _resultGeneration;
      }

      // R2/R4: jediná výsledková hláška jednotným kanálem.
      // Při aktivní čtečce oznamuje změna displeje (liveRegion) –
      // žádné paralelní vlastní TTS přes čtečku.
      unawaited(
        announceEvent(
          spoken,
          category: SpeechCategory.actionConfirm,
          interruptCurrentSpeech: true,
        ),
      );
      _addToHistory(
        currentExpression,
        resStr,
        exact: historyExact,
        rational: historyRational,
        numericValue: _lastNumericValue,
        mode: _currentMode == CalculatorMode.electrician
            ? 'electrician'
            : _currentMode == CalculatorMode.financial
            ? 'financial'
            : null,
        originalInput:
            (_currentMode == CalculatorMode.electrician ||
                _currentMode == CalculatorMode.financial)
            ? originalInput
            : null,
        electricianOperation: _currentMode == CalculatorMode.electrician
            ? _getElectricianHistoryName(_selectedElectricianCalculation)
            : null,
        electricianVariant: _currentMode == CalculatorMode.electrician
            ? _electricianVariantHistoryKey()
            : null,
        financialMethod: _currentMode == CalculatorMode.financial
            ? _selectedFinancialMethod.name
            : null,
      );
      if (_showIntermediateStepsAutomatically &&
          (_currentMode == CalculatorMode.basic ||
              _currentMode == CalculatorMode.scientific)) {
        // Výsledek už byl oznámen standardní výsledkovou hláškou. Automaticky
        // otevřený dialog proto nesmí okamžitě spustit druhou, přerušující
        // hlasovou hlášku; jeho obsah zůstává dostupný vizuálně i čtečce.
        unawaited(_showIntermediateSteps(skipIfEmpty: true, announce: false));
      }
    } catch (e) {
      // Známý CalcError -> přesná hláška dle kind + reason.
      // TAN doménová výjimka si drží vlastní přesnou větu (beze změny).
      // ArgumentError z enginu (např. faktoriál) -> obecná doménová hláška
      // dle typu výjimky, nikdy dle jejího anglického textu.
      // Neočekávaná interní výjimka -> bezpečná obecná cesta, nikdy se
      // automaticky nepřeklasifikovává na syntax; detail jen do debug logu.
      String msg = _l10n.expressionNotUnderstood;
      if (e is _ElectricianInputException) {
        msg = e.message;
      } else if (e is FinancialInputException) {
        msg = _financialErrorMessage(e);
      } else if (e is _TimeInputException) {
        msg = e.message;
      } else if (e is CalcError) {
        msg = _messageForCalcError(e);
      } else if (e is _MathDomainException) {
        msg = e.message;
      } else if (e is ArgumentError) {
        msg = _l10n.valueOutOfRange;
      } else {
        debugPrint('Unexpected calculation error: $e');
      }

      setState(() {
        _lastResult = 'Error';
        _hasResult = true;
        _lastResultIsPlainNumeric = false;
        _invalidateApproxStatFractionFlags();
        _fractionOverride = null;
        // Chyba ruší přesná metadata: generace se inkrementuje, takže ani
        // textově shodný starší výsledek nedostane zastaralý RationalValue.
        _lastExact = null;
        _lastExactKey = '';
        _resultGeneration++;
        _lastExactGeneration = _resultGeneration;
        _electricianResultSpeech = null;
        _electricianResultSpeechGeneration = -1;
        _financialResultSpeech = null;
        _financialResultSpeechGeneration = -1;
        // Nech pending pro opravu, ale pokud byl prázdný, vyčisti
      });
      // R4: chyba jednou, jejím kanálem (při SR liveRegion, jinak TTS).
      unawaited(
        announceEvent(
          msg,
          category: SpeechCategory.error,
          interruptCurrentSpeech: true,
        ),
      );
      if (_currentMode == CalculatorMode.electrician && display.isNotEmpty) {
        final operation = _getElectricianHistoryName(
          _selectedElectricianCalculation,
        );
        final variant = _electricianVariantHistoryKey();
        final previous = _history.isEmpty ? null : _history.first;
        final duplicate =
            previous != null &&
            !previous.success &&
            previous.originalInput == display &&
            previous.electricianOperation == operation &&
            (previous.electricianVariant ?? '') == variant;
        if (!duplicate) {
          _addToHistory(
            '$operation($display)',
            '',
            mode: 'electrician',
            originalInput: display,
            electricianOperation: operation,
            electricianVariant: variant,
            success: false,
            errorMessage: msg,
          );
        }
      } else if (_currentMode == CalculatorMode.financial && display.isNotEmpty) {
        final methodKey = _financialMethodHistoryKey(_selectedFinancialMethod);
        final methodName = _selectedFinancialMethod.name;
        final previous = _history.isEmpty ? null : _history.first;
        final duplicate =
            previous != null &&
            !previous.success &&
            previous.mode == 'financial' &&
            previous.originalInput == display &&
            (previous.financialMethod ?? '') == methodName;
        if (!duplicate) {
          _addToHistory(
            '$methodKey($display)',
            '',
            mode: 'financial',
            originalInput: display,
            financialMethod: methodName,
            success: false,
            errorMessage: msg,
          );
        }
      }
    }
  }

  /// Mapuje známý [CalcError] na přesnou lokalizovanou hlášku.
  /// Neznámý důvod padá na obecnou hlášku své kategorie, nikdy na dělení
  /// nulou. Anglický text výjimky knihovny se zde nikdy nepoužívá.
  String _messageForCalcError(CalcError e) {
    switch (e.reason) {
      case CalcErrorReason.zeroDenominator:
      case CalcErrorReason.zeroToNegativePower:
        return _l10n.cannotDivideByZero;
      case CalcErrorReason.sqrtOfNegative:
        return _l10n.negativeSqrtArgument;
      case CalcErrorReason.logNonPositiveArg:
        return _l10n.logArgumentMustBePositive;
      case CalcErrorReason.logBadBase:
        return _l10n.logBaseInvalid;
      case CalcErrorReason.asinOutOfRange:
        return _l10n.asinArgumentOutOfRange;
      case CalcErrorReason.acosOutOfRange:
        return _l10n.acosArgumentOutOfRange;
      case CalcErrorReason.overflowInfinite:
        return _l10n.calculationOverflow;
      case CalcErrorReason.syntaxParens:
        return _l10n.unbalancedParentheses;
      case CalcErrorReason.syntaxGeneral:
        return _l10n.expressionSyntaxError;
      case CalcErrorReason.tanUndefined:
      case CalcErrorReason.unknown:
        switch (e.kind) {
          case CalcErrorKind.divisionByZero:
            return _l10n.cannotDivideByZero;
          case CalcErrorKind.syntax:
            return _l10n.expressionSyntaxError;
          case CalcErrorKind.overflow:
            return _l10n.calculationOverflow;
          case CalcErrorKind.domain:
          case CalcErrorKind.invalidOperation:
            return _l10n.valueOutOfRange;
        }
    }
  }

  /// Vyhodnotí podstrom stejným enginem i kontextem jako hlavní výpočet.
  /// Vrací null, pokud podstrom nelze vyhodnotit — volající pak pokračuje
  /// bez strukturálního důkazu a nikdy z null neodvozuje chybu.
  /// Žádný setState, žádná mutace stavu.
  double? _tryEvalSubtree(math_expr.Expression sub, math_expr.ContextModel cm) {
    try {
      final v = sub.evaluate(math_expr.EvaluationType.REAL, cm);
      if (v is num) return v.toDouble();
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Odobalí argument funkce: BoundVariable -> vázaný výraz, jinak beze změny.
  math_expr.Expression _unbindFuncArg(math_expr.Expression e) {
    if (e is math_expr.BoundVariable) {
      final v = e.value;
      if (v is math_expr.Expression) return v;
    }
    return e;
  }

  /// Strukturální kontrola AST: najde relevantní operátor/funkci, vyhodnotí
  /// pouze potřebný podstrom stejným RealEvaluatorem a stejným ContextModelem
  /// a vrátí [CalcError], pokud je důvod chyby spolehlivě známý.
  /// Jinak vrací null a volající pokračuje normálním výpočtem.
  /// Netvoří druhý kalkulační algoritmus, nic nemutuje (pure read-only).
  /// Pořadí: nejdřív rekurze do dětí (nejvnitřnější chyba má prioritu),
  /// pak kontrola vlastního uzlu. Doména před dělením nulou před overflow.
  CalcError? _findCalcError(
    math_expr.Expression exp,
    math_expr.ContextModel cm,
  ) {
    // Děti nejdřív (post-order).
    if (exp is math_expr.BinaryOperator) {
      final leftErr = _findCalcError(exp.first, cm);
      if (leftErr != null) return leftErr;
      final rightErr = _findCalcError(exp.second, cm);
      if (rightErr != null) return rightErr;
      if (exp is math_expr.Divide) {
        final divisor = _tryEvalSubtree(exp.second, cm);
        if (divisor != null && divisor == 0) {
          return const CalcError(
            CalcErrorKind.divisionByZero,
            CalcErrorReason.zeroDenominator,
          );
        }
      } else if (exp is math_expr.Power) {
        final base = _tryEvalSubtree(exp.first, cm);
        final exponent = _tryEvalSubtree(exp.second, cm);
        if (base != null && exponent != null) {
          if (base == 0 && exponent < 0) {
            return const CalcError(
              CalcErrorKind.divisionByZero,
              CalcErrorReason.zeroToNegativePower,
            );
          }
          // base == 0 && exponent == 0: runtime sonda prokázala 1.0
          // (Dart math.pow) — validní výsledek, žádná chyba.
        }
      }
      return null;
    }
    if (exp is math_expr.Ln) {
      final childErr = _findCalcErrorInFuncArgs(exp, cm);
      if (childErr != null) return childErr;
      // Ln ukládá bázi (e) na getParam(0), argument na getParam(1).
      final arg = _tryEvalSubtree(_unbindFuncArg(exp.getParam(1)), cm);
      if (arg != null && arg <= 0) {
        return const CalcError(
          CalcErrorKind.domain,
          CalcErrorReason.logNonPositiveArg,
        );
      }
      return null;
    }
    if (exp is math_expr.Log) {
      final childErr = _findCalcErrorInFuncArgs(exp, cm);
      if (childErr != null) return childErr;
      final number = _tryEvalSubtree(_unbindFuncArg(exp.getParam(1)), cm);
      if (number != null && number <= 0) {
        return const CalcError(
          CalcErrorKind.domain,
          CalcErrorReason.logNonPositiveArg,
        );
      }
      final base = _tryEvalSubtree(_unbindFuncArg(exp.getParam(0)), cm);
      if (base != null && (base <= 0 || base == 1)) {
        return const CalcError(
          CalcErrorKind.domain,
          CalcErrorReason.logBadBase,
        );
      }
      return null;
    }
    if (exp is math_expr.Sqrt) {
      final childErr = _findCalcErrorInFuncArgs(exp, cm);
      if (childErr != null) return childErr;
      final arg = _tryEvalSubtree(_unbindFuncArg(exp.getParam(1)), cm);
      if (arg != null && arg < 0) {
        return const CalcError(
          CalcErrorKind.domain,
          CalcErrorReason.sqrtOfNegative,
        );
      }
      return null;
    }
    if (exp is math_expr.Root) {
      // Lichá odmocnina ze záporného čísla je validní (engine rewrite),
      // sudá se chová jako sqrt — tu engine modeluje přes Power, takže
      // zde pouze rekurze do dětí bez vlastního verdiktu.
      return _findCalcErrorInFuncArgs(exp, cm);
    }
    if (exp is math_expr.Asin) {
      final childErr = _findCalcErrorInFuncArgs(exp, cm);
      if (childErr != null) return childErr;
      final arg = _tryEvalSubtree(_unbindFuncArg(exp.getParam(0)), cm);
      if (arg != null && arg.abs() > 1 + 1e-12) {
        return const CalcError(
          CalcErrorKind.domain,
          CalcErrorReason.asinOutOfRange,
        );
      }
      return null;
    }
    if (exp is math_expr.Acos) {
      final childErr = _findCalcErrorInFuncArgs(exp, cm);
      if (childErr != null) return childErr;
      final arg = _tryEvalSubtree(_unbindFuncArg(exp.getParam(0)), cm);
      if (arg != null && arg.abs() > 1 + 1e-12) {
        return const CalcError(
          CalcErrorKind.domain,
          CalcErrorReason.acosOutOfRange,
        );
      }
      return null;
    }
    if (exp is math_expr.DefaultFunction) {
      return _findCalcErrorInFuncArgs(exp, cm);
    }
    if (exp is math_expr.UnaryOperator) {
      return _findCalcError(exp.exp, cm);
    }
    return null;
  }

  /// Rekurze do vázaných argumentů DefaultFunction (BoundVariable -> výraz).
  CalcError? _findCalcErrorInFuncArgs(
    math_expr.DefaultFunction func,
    math_expr.ContextModel cm,
  ) {
    for (final param in func.args) {
      final sub = _unbindFuncArg(param);
      if (identical(sub, param) && param is! math_expr.BoundVariable) {
        // Prostá proměnná bez vazby: po substituci by neměla nastat.
        // Bez důkazu — přeskočit, nehlásit.
        continue;
      }
      final err = _findCalcError(sub, cm);
      if (err != null) return err;
    }
    return null;
  }

  /// Klasifikuje zbytkový non-finite výsledek, pro který strukturální
  /// kontrola nenašla důkaz dělení nulou ani domény.
  /// Nekonečno -> overflow; NaN -> invalidOperation. Nikdy divisionByZero.
  CalcError _classifyResidualNonFinite(double value, String debugDetail) {
    if (value.isNaN) {
      return CalcError(
        CalcErrorKind.invalidOperation,
        CalcErrorReason.unknown,
        debugDetail,
      );
    }
    return CalcError(
      CalcErrorKind.overflow,
      CalcErrorReason.overflowInfinite,
      debugDetail,
    );
  }

  /// Strukturální expanze `_CBRT_(...)`: od markeru skenuje s čítačem
  /// hloubky k párové závorce, takže zvládne vnořené závorky (na rozdíl
  /// od plochého regexu `[^()]+`), které zaručeně vznikají substitucí
  /// `ANS` (vždy zabaleno do vlastních závorek).
  ///
  /// Matematika: `math_expressions` počítá `^(1/3)` přes
  /// `math.pow(zápor, 1/3)` = NaN. Vnitřní markery se proto nejprve
  /// rekurzivně expandují zevnitř ven (např. ∛(∛(729))) a argument se pak
  /// rekurzivně vyčíslí (deterministické, bez vedlejších efektů — stejný postup jako
  /// expanze tangens ve stupních) a podle prokázaného znaménka se emituje
  /// původní argument v kladné (`((A)^(1/3))`), nulové (`(0.0)`), nebo
  /// záporné (`(-((-(A))^(1/3)))`) formě. Chyby uvnitř argumentu (např.
  /// dělení nulou) se propagují z rekurze beze změny; nefinite sonda
  /// (Infinity/NaN) zachovává původní text kvůli vnější klasifikaci.

  /// Strukturálně expanduje všechny výskyty [marker]+'(' v [input].
  ///
  /// Pro každý výskyt najde párovací ')' počítáním hloubky závorek
  /// (stejný princip jako [_expandCbrtMarkers]) a zavolá [transform]
  /// s nalezeným argumentem (obsah mezi závorkami). Zvládá:
  /// - více volání stejného markeru v jednom výrazu (oprava bug: greedy RegExp),
  /// - vnořené závorky v argumentu (např. SIN(5*(2+3))),
  /// - vnořené funkce (SIN(COS(x)) — vnitřní marker je již expandován,
  ///   protože markery se zpracovávají zevnitř ven pořadím volání).
  ///
  /// Chybové stavy jsou zachovány:
  /// - marker bez závorky → ponechán v řetězci, zachytí ho kontrola zbytkových markerů.
  /// - nevyvážená závorka → zbytek ponechán, zachytí ho kontrola závorek.
  /// - prázdný argument → ponechán jako `marker()`, zachytí kontrola zbytkových markerů.
  String _expandFuncMarker(
    String input,
    String marker,
    String Function(String arg) transform,
  ) {
    final out = StringBuffer();
    int i = 0;
    while (true) {
      final idx = input.indexOf(marker, i);
      if (idx < 0) {
        out.write(input.substring(i));
        break;
      }
      out.write(input.substring(i, idx));
      final j = idx + marker.length;
      if (j >= input.length || input[j] != '(') {
        // Marker bez závorky — ponecháme, zachytí kontrola zbytkových markerů.
        out.write(marker);
        i = j;
        continue;
      }
      // Spočítej hloubku závorek a najdi párovací ')'.
      int depth = 0;
      int k = j;
      for (; k < input.length; k++) {
        if (input[k] == '(') {
          depth++;
        } else if (input[k] == ')') {
          depth--;
          if (depth == 0) break;
        }
      }
      if (depth != 0) {
        // Nevyvážená závorka — ponecháme zbytek; druhá kontrola závorek odmítne.
        out.write(input.substring(idx));
        break;
      }
      final arg = input.substring(j + 1, k);
      if (arg.isEmpty) {
        // Prázdný argument (např. SIN()) — ponecháme jako marker+(),
        // kontrola zbytkových markerů to odmítne jako syntaxGeneral.
        out.write(input.substring(idx, k + 1));
        i = k + 1;
        continue;
      }
      out.write(transform(arg));
      i = k + 1;
    }
    return out.toString();
  }

  String _expandCbrtMarkers(String processed) {
    const marker = '_CBRT_';
    final out = StringBuffer();
    int i = 0;
    while (true) {
      final idx = processed.indexOf(marker, i);
      if (idx < 0) {
        out.write(processed.substring(i));
        break;
      }
      out.write(processed.substring(i, idx));
      final j = idx + marker.length;
      if (j >= processed.length || processed[j] != '(') {
        // Holý marker bez závorky (neúplný vstup, např. samotné `∛`).
        // Historické chování `(`; druhá kontrola závorek to odmítne
        // jako syntaxParens.
        out.write('(');
        i = j;
        continue;
      }
      int depth = 0;
      int k = j;
      for (; k < processed.length; k++) {
        if (processed[k] == '(') {
          depth++;
        } else if (processed[k] == ')') {
          depth--;
          if (depth == 0) break;
        }
      }
      if (depth != 0) {
        // Neuzavřená závorka — text se nechá nedotčený, druhá kontrola
        // závorek to odmítne jako syntaxParens.
        out.write(processed.substring(idx));
        break;
      }
      final arg = processed.substring(j + 1, k);
      if (arg.isEmpty) {
        // Prázdný argument ∛() — ponechá se markeru, pozdější kontrola
        // zbytkových markerů to odmítne jako syntaxGeneral (stejně jako SIN()).
        out.write(processed.substring(idx));
        break;
      }
      // Vnořené ∛ zevnitř ven (např. ∛(∛(729))): nejprve se expandují
      // vnitřní markery, sonda i emise pak pracují s textem bez _CBRT_.
      final expandedArg = _expandCbrtMarkers(arg);
      final v = _evaluateExpression(expandedArg);
      if (v == 0) {
        out.write('(0.0)');
      } else if (v.isNaN || v > 0) {
        out.write('(($expandedArg)^(1/3))');
      } else {
        out.write('(-((-( $expandedArg))^(1/3)))');
      }
      i = k + 1;
    }
    return out.toString();
  }

  /// Strukturální expanze markeru [_LOG_].
  /// Podporuje 1 parametr: `LOG(argument)` -> `log(10, argument)`
  /// i 2 parametry: `LOG(argument;základ)` -> `log(základ, argument)`.
  /// Zvládá vnořené logaritmy, desetinné základy i argumenty.
  /// Vyhazuje [CalcError] s důvodem [CalcErrorReason.syntaxGeneral] při
  /// chybějících parametrech `LOG(8;)` / `LOG(;2)` nebo nadbytečných střednících.
  String _expandLogMarkers(String input) {
    const marker = '_LOG_';
    final out = StringBuffer();
    int i = 0;
    while (true) {
      final idx = input.indexOf(marker, i);
      if (idx < 0) {
        out.write(input.substring(i));
        break;
      }
      out.write(input.substring(i, idx));
      final j = idx + marker.length;
      if (j >= input.length || input[j] != '(') {
        // Holý marker bez závorky — ponecháme, zachytí kontrola zbytkových markerů.
        out.write(marker);
        i = j;
        continue;
      }
      int depth = 0;
      int k = j;
      for (; k < input.length; k++) {
        if (input[k] == '(') {
          depth++;
        } else if (input[k] == ')') {
          depth--;
          if (depth == 0) break;
        }
      }
      if (depth != 0) {
        // Neuzavřená závorka — ponecháme nedotčené, zachytí kontrola závorek.
        out.write(input.substring(idx));
        break;
      }
      final rawArg = input.substring(j + 1, k);
      if (rawArg.isEmpty) {
        // Prázdný argument LOG() — ponecháme jako marker+(), zachytí kontrola zbytkových markerů.
        out.write(input.substring(idx, k + 1));
        i = k + 1;
        continue;
      }

      // Hledáme středník na nejvyšší úrovni závorek uvnitř argumentu LOG (argDepth == 0)
      final semicolons = <int>[];
      int argDepth = 0;
      for (int m = 0; m < rawArg.length; m++) {
        final c = rawArg[m];
        if (c == '(') {
          argDepth++;
        } else if (c == ')') {
          argDepth--;
        } else if (c == ';' && argDepth == 0) {
          semicolons.add(m);
        }
      }

      if (semicolons.isEmpty) {
        // 1 parametr: dekadický logaritmus LOG(arg) -> log(10, arg)
        // Vnořené logaritmy expandujeme rekurzivně zevnitř ven.
        final expandedArg = _expandLogMarkers(rawArg);
        out.write('log(10,$expandedArg)');
      } else if (semicolons.length == 1) {
        // 2 parametry: LOG(argument;základ) -> log(základ, argument)
        final argPart = rawArg.substring(0, semicolons.first);
        final basePart = rawArg.substring(semicolons.first + 1);
        if (argPart.isEmpty || basePart.isEmpty) {
          // LOG(8;) nebo LOG(;2) -> syntaktická chyba
          throw const CalcError(
            CalcErrorKind.syntax,
            CalcErrorReason.syntaxGeneral,
          );
        }
        final expandedArg = _expandLogMarkers(argPart);
        final expandedBase = _expandLogMarkers(basePart);
        out.write('log($expandedBase,$expandedArg)');
      } else {
        // Více než 1 oddělovač na nejvyšší úrovni (např. LOG(8;2;3)) -> syntaktická chyba
        throw const CalcError(
          CalcErrorKind.syntax,
          CalcErrorReason.syntaxGeneral,
        );
      }
      i = k + 1;
    }
    return out.toString();
  }

  double _evaluateExpression(String expr) {
    debugPrint("Evaluating expression: '$expr'");
    // ANS se rozvíjí z platného RationalValue strukturovaně ((n/d)),
    // jinak dosavadní numericky. Stejnou expanzi používá exaktní pokus,
    // takže řetězení zůstává přesné.
    String processed = expr
        .replaceAll('ANS', _ansExpansion())
        .replaceAll(' ', '');

    // 1. PŘÍPRAVA SYMBOLŮ
    processed = processed
        .replaceAll('x²', '^2')
        .replaceAll('x³', '^3')
        .replaceAll('²', '^2')
        .replaceAll('³', '^3');
    processed = processed.replaceAll('\u03C0', '(3.14159265358979323846)');
    // Malé e je Eulerova konstanta; velké E zůstává vědecká notace/proměnná.
    processed = processed.replaceAll(
      RegExp(r'(?<![A-Za-z0-9.])e(?![A-Za-z0-9.])'),
      '(2.71828182845904523536)',
    );
    processed = processed.replaceAll('(-)', '-');
    processed = processed.replaceAll(',', '.');
    processed = processed.replaceAll('°→\'', '').replaceAll('\'→°', '');

    // 1.2. PERIODICKÁ ČÍSLA: 3.(3) -> (3 + 3/9), 1.2(34) -> (1 + 2/10 + 34/990)
    processed = processed.replaceAllMapped(RegExp(r'(\d+)\.(\d*)\((\d+)\)'), (
      m,
    ) {
      final intPart = int.parse(m.group(1)!);
      final nonRep = m.group(2) ?? '';
      final period = m.group(3)!;
      final n = nonRep.length;
      final p = period.length;
      final intN = nonRep.isEmpty ? 0 : int.parse(nonRep);
      final intP = int.parse(period);
      final tenN = math.pow(10, n).toInt();
      final tenNP = math.pow(10, n + p).toInt();
      final denominator = tenNP - tenN;
      final numerator = intN * denominator + intP * tenN;
      final totalDenom = denominator * tenN;
      return '($intPart + $numerator/$totalDenom)';
    });

    // 1.5. N-TÁ ODMOCNINA: xⁿ√y -> (y)^(1/x) (POZOR: toto musí být před náhradou √)
    processed = processed.replaceAllMapped(
      RegExp(
        r'(\d+(?:\.\d+)?|[A-Z]|\([^)]+\))ⁿ√(\d+(?:\.\d+)?|[A-Z]|\([^)]+\))',
      ),
      (m) {
        return '(${m[2]})^(1/(${m[1]}))';
      },
    );

    // 2. FUNKCE -> MARKERY (První krok, aby názvy funkcí byly chráněny)
    final Map<String, String> markers = {
      'ASIN': '_ASIN_',
      'ACOS': '_ACOS_',
      'ATAN': '_ATAN_',
      'SIN': '_SIN_',
      'COS': '_COS_',
      'TAN': '_TAN_',
      'ABS': '_ABS_',
      'LOG': '_LOG_',
      'LN': '_LN_',
      '√': '_SQRT_',
      '∛': '_CBRT_',
    };
    markers.forEach((name, marker) {
      String pattern = (name == '√' || name == '∛') ? name : '\\b$name';
      processed = processed.replaceAll(
        RegExp(pattern, caseSensitive: false),
        marker,
      );
    });

    // 2b. OCHRANA E-NOTACE (validní tvary: mantisa E exponent)
    // Mantisa: číslo (10, 2.5) nebo vyvážená závorka ((10), (2.5), (1+2)).
    // Exponent: [+-]?\d+ nebo \([+-]?\d+\) — E5, E+5, E-5, E(5), E(+5), E(-5).
    //  Příklady platné: 10E5, 10E-5, 2.5E-3, 20E(-6), 2.5E(-3), (10)E5, (10)E(-5)
    //  Neplatné (zůstane proměnná E): E, E+2, 2*E, A+E
    // Normalizace: oba zápisy exponentu → atomické (mantisa*10^(exp)),
    //  např. 0.5/20E(-6) -> 0.5/(20*10^(-6)) = 25000.
    final expPlaceholders = <String, String>{};
    int expIdx = 0;
    final expSuffix = RegExp(r'E(?:([+-]?\d+)|\(([+-]?\d+)\))');
    int searchFrom = 0;
    while (searchFrom < processed.length) {
      final sub = processed.substring(searchFrom);
      final m = expSuffix.firstMatch(sub);
      if (m == null) break;
      final int eStart = searchFrom + m.start; // pozice 'E'
      final int eEnd = searchFrom + m.end; // za exponentem
      final String exp = m.group(1) ?? m.group(2)!;
      // Najdi mantisu těsně před 'E'.
      int tokenStart = -1;
      String? mantisaText;
      if (eStart > 0) {
        final String prev = processed[eStart - 1];
        if (RegExp(r'[0-9.]').hasMatch(prev)) {
          int s = eStart - 1;
          while (s > 0 && RegExp(r'[0-9.]').hasMatch(processed[s - 1])) {
            s--;
          }
          final candidate = processed.substring(s, eStart);
          if (RegExp(r'^\d+(?:\.\d+)?$').hasMatch(candidate)) {
            tokenStart = s;
            mantisaText = candidate;
          }
        } else if (prev == ')') {
          // Zpětně najdi párovací '(' (izolovaný helper místo matchování samotného ')').
          int depth = 0;
          int openPos = -1;
          for (int i = eStart - 1; i >= 0; i--) {
            if (processed[i] == ')') {
              depth++;
            } else if (processed[i] == '(') {
              depth--;
              if (depth == 0) {
                openPos = i;
                break;
              }
            }
          }
          if (openPos >= 0) {
            tokenStart = openPos;
            mantisaText = processed.substring(openPos, eStart);
          }
        }
      }
      if (tokenStart < 0 || mantisaText == null) {
        // Není E-notace (např. samotné E, A+E) — pokračuj za tímto 'E'.
        searchFrom = eStart + 1;
        continue;
      }
      final key = '__EXP_${expIdx}__';
      // Atomický obal: celý E-token je jeden operand.
      expPlaceholders[key] = '($mantisaText*10^($exp))';
      expIdx++;
      processed =
          processed.substring(0, tokenStart) + key + processed.substring(eEnd);
      searchFrom = tokenStart + key.length;
    }

    // 3. EXPANZE E-NOTACE z placeholderů — musí předcházet implicitnímu
    // násobení, aby se nepracovalo nad dočasnými názvy __EXP_n__:
    // podtržítko by bránilo vložení '*' (lookahead (?![^_]*_)), např.
    // u 2(10E5) by chybělo vnější násobení. Rozbalený text je čistě
    // číselný, takže jej krok 5 (dosazování) nemůže poškodit.
    expPlaceholders.forEach((k, v) {
      processed = processed.replaceAll(k, v);
    });

    // 4. ROBUSTNÍ IMPLICITNÍ NÁSOBENÍ — musí proběhnout PŘED dosazením
    // paměťových proměnných: \b v kroku 5 vyžaduje oboustrannou hranici,
    // takže sousedící proměnné (4AC, 2A, AC) by se samy o sobě nedosadily.
    // Po vložení '*' mezi sousedící tokeny mají proměnné oboustrannou
    // hranici a krok 5 je spolehlivě nahradí hodnotami. Markery funkcí
    // chrání lookahead (?![^_]*_).
    processed = processed.replaceAllMapped(
      RegExp(r'(\d|[A-Z])(?=[A-Z\(])(?![^_]*_)'),
      (m) => '${m[1]}*',
    );
    processed = processed.replaceAllMapped(
      RegExp(r'(\))(?=[\d[A-Z])(?![^_]*_)'),
      (m) => '${m[1]}*',
    );
    processed = processed.replaceAll(')(', ')*(');

    // 5. NAHRAZENÍ PROMĚNNÝCH (E-notation už je rozbalena na čísla;
    // žádné E z chráněné notace v textu není)
    _memory.forEach((key, value) {
      processed = processed.replaceAll(
        RegExp('\\b$key\\b'),
        '(${value.toString()})',
      );
    });

    // DMS ZPRACOVÁNÍ. Explicitní sekundy jsou před neoznačenými minutami,
    // aby např. 30°25" zůstalo zápisem sekund. Holé minuty se přijmou pouze
    // před operátorem nebo koncem výrazu; implicitní násobení už předtím
    // vložilo '*' před navazující operand.
    processed = processed.replaceAllMapped(
      RegExp(
        r'''(?<![\d.])(-?\d+(?:\.\d+)?)°(?:(\d+(?:\.\d+)?)\'(?:(\d+(?:\.\d+)?)\")?|(\d+(?:\.\d+)?)\"|(\d+(?:\.\d+)?)(?=$|[+\-*/^)%]))?''',
      ),
      (m) {
        double d = double.parse(m[1]!);
        double mn = double.parse(m[2] ?? m[5] ?? '0');
        double sc = double.parse(m[3] ?? m[4] ?? '0');
        double sign = d < 0 ? -1.0 : 1.0;
        return '(${sign * (d.abs() + mn / 60.0 + sc / 3600.0)})';
      },
    );

    // FAKTORIÁL (n > 20 přetéká double -> strukturální overflow,
    // nikoli syntax ani dělení nulou).
    processed = processed.replaceAllMapped(RegExp(r'(\d+)!'), (m) {
      int n = int.parse(m[1]!);
      final f = _factorial(n);
      if (!f.isFinite) {
        throw const CalcError(
          CalcErrorKind.overflow,
          CalcErrorReason.overflowInfinite,
        );
      }
      return f.toString();
    });

    if (processed.isEmpty) return 0.0;

    // (E-notace již expandována z placeholderů – druhý průchod odstraněn)

    // N-TÁ ODMOCNINA: xⁿ√y -> root(x, y)
    processed = processed.replaceAllMapped(
      RegExp(
        r'(\d+(?:\.\d+)?|[A-Z]|\([^)]+\))ⁿ√(\d+(?:\.\d+)?|[A-Z]|\([^)]+\))',
      ),
      (m) {
        return 'root(${m[1]},${m[2]})';
      },
    );

    // 6. KONTROLA ZÁVOREK (bez automatické opravy).
    // Nevyvážené závorky jsou syntaktická chyba — kalkulačka nesmí hádat
    // význam výrazu za uživatele (viz audit: '1+2)' se nesmí tiše změnit).
    int openCount = '('.allMatches(processed).length;
    int closeCount = ')'.allMatches(processed).length;
    if (openCount != closeCount) {
      throw const CalcError(CalcErrorKind.syntax, CalcErrorReason.syntaxParens);
    }

    // =========================================================================
    // 7. EXPANZE MARKERŮ A DEG/RAD KONVERZE
    // =========================================================================
    const String PI_VAL = '3.14159265358979323846';

    // KROK A: Ostatní standardní funkce musíme z markerů expandovat jako PRVNÍ!
    // Tím zmizí matoucí vnitřní závorky typu _SQRT_(5) a nahradí se za čisté sqrt(5).
    processed = processed.replaceAll('_ABS_', 'abs');
    processed = processed.replaceAll('_SQRT_', 'sqrt');
    processed = processed.replaceAll('_LN_', 'ln');

    // Vyčištění speciálních funkcí.
    // Třetí odmocnina: strukturální expanze markeru (zvládne vnořené
    // závorky, např. ∛(ANS) po substituci) se znaménkově správným
    // výpočtem pro záporné základy (viz _expandCbrtMarkers).
    processed = _expandCbrtMarkers(processed);
    processed = _expandLogMarkers(processed);

    // KROK B: Nyní zpracujeme goniometrické funkce podle zvoleného režimu úhlů
    if (_isDegreeMode) {
      // Pro sin, cos, tan: argument ve stupních * (PI/180).
      // Používáme _expandFuncMarker (strukturální párování závorek) místo greedy
      // RegExp, aby byly správně zpracovány výrazy s více funkcemi stejného
      // typu (např. SIN(65)+SIN(40)) i vnořené závorky v argumentu (SIN(5*(2+3))).
      processed = _expandFuncMarker(
        processed,
        '_SIN_',
        (arg) => 'sin($arg*($PI_VAL/180))',
      );
      processed = _expandFuncMarker(
        processed,
        '_COS_',
        (arg) => 'cos($arg*($PI_VAL/180))',
      );
      processed = _expandFuncMarker(processed, '_TAN_', (arg) {
        // Tangens není definovaný pro 90° + k*180°. Díky chybě plovoucí
        // řádové čárky by jinak vrátil obrovské číslo místo chyby.
        // arg je v tomto bodě čistý výraz (SIN/COS v argumentu jsou již
        // expandovány předchozími voláními _expandFuncMarker výše).
        final argDegrees = _evaluateExpression(arg);
        final normalized = ((argDegrees % 180) + 180) % 180;
        if ((normalized - 90).abs() < 1e-9) {
          throw _MathDomainException(
            _s(
              'Tangens není definovaný pro ${_formatNumber(argDegrees)} stupňů.',
              'Tangent is not defined for ${_formatNumber(argDegrees)} degrees.',
            ),
          );
        }
        return 'tan($arg*($PI_VAL/180))';
      });

      // Pro asin, acos, atan: ZMĚNA na arcsin, arccos, arctan pro knihovnu math_expressions!
      processed = _expandFuncMarker(
        processed,
        '_ASIN_',
        (arg) => '(arcsin($arg)*(180/$PI_VAL))',
      );
      processed = _expandFuncMarker(
        processed,
        '_ACOS_',
        (arg) => '(arccos($arg)*(180/$PI_VAL))',
      );
      processed = _expandFuncMarker(
        processed,
        '_ATAN_',
        (arg) => '(arctan($arg)*(180/$PI_VAL))',
      );
    } else {
      // RAD mód: knihovna vyžaduje arcsin, arccos, arctan i v radiánech.
      // Prosté přejmenování markerů — závorka zůstává z původního výrazu.
      processed = processed.replaceAll('_SIN_', 'sin');
      processed = processed.replaceAll('_COS_', 'cos');
      processed = processed.replaceAll('_TAN_', 'tan');
      processed = processed.replaceAll('_ASIN_', 'arcsin');
      processed = processed.replaceAll('_ACOS_', 'arccos');
      processed = processed.replaceAll('_ATAN_', 'arctan');
    }

    // Odstranění případných zdvojených závorek po dosazení ANS již není potřeba
    // a bylo odstraněno, aby nedocházelo k narušení vyváženosti závorek.

    // KONTROLA ZÁVOREK po DEG/RAD expanzi (bez automatické opravy —
    // viz bod 6 výše). Expanze přidává pouze vyvážené závorky.
    openCount = '('.allMatches(processed).length;
    closeCount = ')'.allMatches(processed).length;

    if (openCount != closeCount) {
      throw const CalcError(CalcErrorKind.syntax, CalcErrorReason.syntaxParens);
    }

    // PROCENTA: % jako postfixový operátor "/100"
    processed = processed.replaceAllMapped(RegExp(r'((?:\d+(?:\.\d+)?)|\))%'), (
      m,
    ) {
      final n = m[1]!;
      return n == ')' ? '$n/100' : '($n/100)';
    });

    debugPrint("Parsing expression: $processed");

    // 8. FINÁLNÍ VYHODNOCENÍ
    if (RegExp(r'^-?\d+(\.\d+)?$').hasMatch(processed)) {
      processed = '$processed+0';
    }

    try {
      final p = math_expr.ShuntingYardParser();
      // Zbytkový marker funkce (např. prázdné SIN()) = neúplná syntaxe.
      // Kontrolují se pouze naše vlastní sentinely (_SIN_, _LOG_, ...),
      // nikdy text výjimky knihovny. E-notační placeholdery jsou v tomto
      // bodě již expandovány (krok 3b), takže tu nemají co dělat.
      if (RegExp(r'_[A-Z]+_').hasMatch(processed)) {
        throw const CalcError(
          CalcErrorKind.syntax,
          CalcErrorReason.syntaxGeneral,
        );
      }

      debugPrint("Parsing expression: $processed");
      math_expr.Expression exp;
      try {
        exp = p.parse(processed);
      } catch (e) {
        // Nepodařený parse = potvrzená syntaktická chyba vstupu.
        debugPrint("Parse error: $e for expression: $processed");
        throw CalcError(
          CalcErrorKind.syntax,
          CalcErrorReason.syntaxGeneral,
          e.toString(),
        );
      }
      math_expr.ContextModel cm = math_expr.ContextModel();
      // Strukturální kontrola před vyhodnocením: vyhodnocený jmenovatel
      // (dělení nulou) a vyhodnocený argument (definiční obor).
      final structural = _findCalcError(exp, cm);
      if (structural != null) throw structural;

      return exp.evaluate(math_expr.EvaluationType.REAL, cm);
    } on CalcError {
      rethrow;
    } catch (e) {
      debugPrint("Evaluation error: $e for expression: $processed");
      rethrow;
    }
  }

  /// Automatická exponenciální prezentace (pouze DisplayFormat.standard).
  /// Podmínky: celé číslo, |value| >= 1e9 (alespoň 10 cifer), po první nenulové číslici jen nuly.
  /// Příklad: 1000000000 -> 1E+09, 10000000000 -> 1E+10. Nevztahuje se na 1230000000 apod.
  /// Bezpečnost double: toStringAsFixed(0) není důkaz přesnosti – provádí se round-trip check
  /// double.parse(absStr) == value; pokud nelze jednoznačně určit, vrací null.
  String? _tryAutoExponential(double value) {
    if (value.isNaN || value.isInfinite) return null;
    if (_displayFormat != DisplayFormat.standard) return null;
    if (value % 1 != 0) return null;
    final absVal = value.abs();
    if (absVal < 1e9) return null;
    // Kandidát jako celé číslo bez vědecké notace
    final absStr = absVal.toStringAsFixed(0);
    if (absStr.contains('.') || absStr.contains('e') || absStr.contains('E')) {
      return null;
    }
    if (absStr.length < 10) return null;
    // Round-trip přesnost: pokud parse nevrátí původní double, je reprezentace nejednoznačná
    final parsed = double.tryParse(absStr);
    if (parsed == null || parsed != absVal) return null;
    if (!RegExp(r'^[1-9]0+$').hasMatch(absStr)) return null;
    final exponent = absStr.length - 1;
    final mantissaDigit = absStr[0];
    final sign = value < 0 ? '-' : '';
    final expStr = exponent.toString().padLeft(2, '0');
    return '$sign${mantissaDigit}E+$expStr';
  }

  /// Rozklad na mantisu + exponent pro centrální speech (strukturovaná data, ne parsování stringu).
  ({String mantissa, int exponent, bool negative})? _decomposeAutoExp(
    double value,
  ) {
    final expStr = _tryAutoExponential(value);
    if (expStr == null) return null;
    // expStr je tvar "[-]dE+NN"
    final m = RegExp(r'^(-?)(\d)E\+(\d+)$').firstMatch(expStr);
    if (m == null) return null;
    final neg = m.group(1) == '-';
    final mant = m.group(2)!;
    final exp = int.parse(m.group(3)!);
    return (mantissa: mant, exponent: exp, negative: neg);
  }

  String _formatDisplayPrecisionAnnouncement(DisplayFormat format, int count) {
    final formatName = switch (format) {
      DisplayFormat.fix => _s(
        'zobrazení s pevným počtem desetinných míst',
        'fixed decimal places display',
      ),
      DisplayFormat.sci => _s('vědecký zápis', 'scientific notation'),
      DisplayFormat.eng => _s('inženýrský zápis', 'engineering notation'),
      DisplayFormat.standard => _s('standardní zobrazení', 'standard display'),
    };
    final places = count == 1
        ? _s('1 desetinné místo', '1 decimal place')
        : _s('$count desetinných míst', '$count decimal places');
    return _s(
      'Nastaveno $formatName: $places',
      '$formatName set: $places',
    );
  }

  String _formatNumber(double value) {
    if (value.isNaN || value.isInfinite) {
      return value.toString();
    }
    switch (_displayFormat) {
      case DisplayFormat.fix:
        return value.toStringAsFixed(_precision);
      case DisplayFormat.sci:
        return value.toStringAsExponential(_precision).toUpperCase();
      case DisplayFormat.eng:
        if (value == 0) {
          return "${(0.0).toStringAsFixed(_precision)}E+00";
        }
        int engExp =
            ((math.log(value.abs()) / math.ln10).floor() / 3).floor() * 3;
        return "${(value / math.pow(10, engExp)).toStringAsFixed(_precision)}E${engExp >= 0 ? '+' : ''}${engExp.toString().padLeft(2, '0')}";
      default:
        final auto = _tryAutoExponential(value);
        if (auto != null) return auto;
        return value.toString().contains('.')
            ? value
                  .toStringAsFixed(10)
                  .replaceAll(RegExp(r'0+$'), '')
                  .replaceAll(RegExp(r'\.$'), '')
            : value.toInt().toString();
    }
  }

  String _formatNumberSmart(double value) {
    if (_displayFormat == DisplayFormat.standard && _usePeriodicNotation) {
      final rep = _tryFormatRepeating(value);
      if (rep != null) return rep;
      final auto = _tryAutoExponential(value);
      if (auto != null) return auto;
    } else if (_displayFormat == DisplayFormat.standard) {
      final auto = _tryAutoExponential(value);
      if (auto != null) return auto;
    }
    return _formatNumber(value);
  }

  // Tenká obálka nad sdílenou čistou vrstvou (fraction.dart) pro dialog
  // „Info o čísle". Pro uživatele je dostupný pouze netriviální zlomek
  // (jmenovatel != 1); triviální n/1 hlásí jako nedostupné.
  String _decimalToFraction(double val) {
    final f = decimalToNonTrivialFraction(val);
    if (f == null) return _s('nedostupné', 'N/A');
    return formatFraction(f);
  }

  // Zlomkový řetězec aktuálního výsledku, nebo null když není způsobilý.
  // Priorita: platný netriviální RationalValue (strukturovaná přesnost),
  // jinak dosavadní aproximace z _lastNumericValue. Nikdy parsováním textu
  // _lastResult a nikdy zpětnou aproximací double jako zdrojem přesnosti:
  // aproximace slouží pouze výsledkům bez exaktních metadat.
  // Triviální n/1 (včetně 0/1) vrací null.
  String? get _fractionString {
    if (!_hasResult || _lastNumericValue == null) return null;
    if (!_lastNumericValue!.isFinite) return null;
    if (_isSurdValid) return null;
    if (!_lastResultIsPlainNumeric && !_lastResultIsApproxFractionStat)
      return null;
    if (_lastResult.toLowerCase() == 'error') return null;
    final r = _validRationalNonTrivial;
    if (r != null) return r.toDisplayString();
    final v = _lastNumericValue!;
    final f = decimalToNonTrivialFraction(v);
    if (f == null) return null;
    final baseFrac = formatFraction(f);
    if (_lastResultIsApproxFractionStat && _lastResultIsApproxStatFraction) {
      return '≈ $baseFrac';
    }
    return baseFrac;
  }

  String? get _mixedFractionString {
    final r = _validRationalNonTrivial;
    if (r != null) return r.toMixedDisplayString();
    final value = _lastNumericValue;
    final f = value == null ? null : decimalToNonTrivialFraction(value);
    if (f == null) return null;
    return Rational(
      BigInt.from(f.numerator),
      BigInt.from(f.denominator),
    ).toMixedDisplayString();
  }

  String? get _displayFractionString =>
      _mixedFractionView &&
          _mixedFractionViewKey == _lastResult &&
          _mixedFractionViewGeneration == _resultGeneration
      ? _mixedFractionString
      : _fractionString;

  // Shoda uloženého override s aktuálním výsledkem (klíč + generace).
  // Samotné true/false bez platného klíče nikdy nic nevynucuje.
  bool get _isFractionOverrideKeyValid =>
      _fractionOverride != null &&
      _fractionViewKey == _lastResult &&
      _fractionViewGeneration == _resultGeneration;

  // Skutečně zobrazovaná reprezentace (jediný zdroj pro displej, tlačítko
  // i hlas). override null = základ režimu (segment vždy desetinně,
  // text/auto ukazují platný netriviální RationalValue jako n/d);
  // explicitní override platí jen s platným klíčem, zastaralý se chová
  // jako null. Aproximace se v základu nikdy sama neukazuje.
  bool _isShowingFraction() {
    if (!_isFractionEligible) return false;
    final o = _fractionOverride;
    if (o == null || !_isFractionOverrideKeyValid) {
      return _globalResultNotationPreference ==
              ResultNotationPreference.fraction &&
          _validRationalNonTrivial != null;
    }
    return o;
  }

  // Vynucené desetinné při platném RationalValue: obchází racionální větev
  // _activeResultString(), aby vypnutí v text/auto skutečně ukázalo
  // numerický _lastResult. Používáno rendererem i hlasem, vždy s kontrolou
  // platnosti klíče — nikdy samotné `_fractionOverride == false`.
  bool get _isForceDecimalActive =>
      _fractionOverride == false &&
      _isFractionOverrideKeyValid &&
      _validRationalNonTrivial != null;

  bool get _isFractionEligible => _fractionString != null || _isSurdValid;

  // Cíl příštího stisku přepínače (jediný autoritativní zdroj pro popisek,
  // přístupný stav i hlasové oznámení; žádná část UI cíl neodhaduje
  // samostatně). Simuluje skutečné následné vykreslení: stisk uloží
  // override = !_isShowingFraction(), takže cíl fraction/surd znamená budoucí
  // override true a cíl numeric budoucí override false.
  _FractionTargetKind? _fractionTargetKindAfterNextPress() {
    if (!_isFractionEligible) return null;
    if (_isSurdValid) {
      if (!_isShowingFraction()) {
        return _FractionTargetKind.surd;
      }
      return _FractionTargetKind.numeric;
    }
    if (!_isShowingFraction()) return _FractionTargetKind.fraction;
    return _FractionTargetKind.numeric;
  }

  // Přesný operand ANS: platný RationalValue (strukturovaně, nikdy
  // z double), jinak dosavadní numerická hodnota. Stejnou expanzi používají
  // exaktní i numerická vyhodnocovací cesta, takže řetězení (např.
  // 5/6 + 1/6) zůstává přesné.
  String _ansExpansion() {
    final r = _validRational;
    if (r != null) {
      if (r.denominator == BigInt.one) return '(${r.numerator})';
      return '(${r.numerator}/${r.denominator})';
    }
    return '(${_lastNumericValue?.toString() ?? '0'})';
  }

  // Expanze ANS pro exaktní pokus: null = nelze exaktně (neplatný Rational
  // při výskytu ANS) → volat stávající numerickou cestu beze změny.
  String? _expandAnsForRational(String expr) {
    if (!expr.contains('ANS')) return expr;
    final r = _validRational;
    if (r == null) return null;
    if (r.denominator == BigInt.one) {
      return expr.replaceAll('ANS', '(${r.numerator})');
    }
    return expr.replaceAll('ANS', '(${r.numerator}/${r.denominator})');
  }

  Map<String, Rational> get _availableRationalSymbols => _rationalMemory;

  // Mapování vrstevnaté chyby do stávajícího CalcError (jediné místo).
  // Překročení limitu je chyba implementace (invalidOperation), nikdy
  // matematický výsleden ani důvod k tichému fallbacku do double.
  CalcError _mapRationalFailure(RationalFailureKind kind) {
    switch (kind) {
      case RationalFailureKind.divisionByZero:
        return const CalcError(
          CalcErrorKind.divisionByZero,
          CalcErrorReason.zeroDenominator,
        );
      case RationalFailureKind.unbalancedParens:
        return const CalcError(
          CalcErrorKind.syntax,
          CalcErrorReason.syntaxParens,
        );
      case RationalFailureKind.syntax:
        return const CalcError(
          CalcErrorKind.syntax,
          CalcErrorReason.syntaxGeneral,
        );
      case RationalFailureKind.limitExceeded:
        return const CalcError(
          CalcErrorKind.invalidOperation,
          CalcErrorReason.unknown,
          'rational-limit',
        );
    }
  }

  // Automatická věta o dostupnosti zlomku pro výsledkovou speech.
  // Pure helper: pouze čte stav a rozhoduje, jakou doplňující větu (pokud
  // vůbec nějakou) přidat ke stávající speech string. Nemění state,
  // nepřepočítává matematiku (konkrétní zlomek bere z _fractionString jako
  // zdroje pravdy), nevolá TTS, nemění focus ani UI. Surd výsledky se
  // nevylučují: řídí se stejnou logikou jako fraction toggle.
  // Vrací null = nic nepřidávat (screen reader ON nebo nerelevantní kontext).
  String? _fractionAvailabilitySuffix() {
    // UNKNOWN (=ne false) → bez doplňkové věty, výsledek oznamuje displej.
    if (_isScreenReaderActive != false) return null;
    if (!_globalAnnounceFractionAvailability) return null;
    if (_currentMode != CalculatorMode.basic &&
        _currentMode != CalculatorMode.scientific) {
      return null;
    }
    if (!_hasResult || !_lastResultIsPlainNumeric) return null;
    if (_isSurdValid) return null;
    // Již zobrazený zlomek se znovu neavizuje (žádná duplicita).
    if (_isShowingFraction()) return null;
    final fracStr = _displayFractionString;
    if (fracStr != null) {
      final spokenFraction = fracStr.replaceAll('/', _s(' lomeno ', ' over '));
      return _l10n.fractionAvailableAnnouncement(spokenFraction);
    }
    // Triviální zlomek (n/1) ani jiná nedostupnost se k výsledkové speech
    // automaticky nepřidává: výsledek zůstává pouze běžnou hláškou.
    return null;
  }

  // Mluvená podoba zlomku "3 lomeno 4" / "3 over 4".
  String _spokenFraction(Fraction f) {
    if (_isEnglish()) return '${f.numerator} over ${f.denominator}';
    return '${f.numerator} lomeno ${f.denominator}';
  }

  // Řeč aktuálního výsledku pro Semantics.value a onTap: zlomek při
  // skutečně zobrazeném zlomkovém pohledu (racionální metadata přednostně,
  // jinak aproximace), jinak reprezentace podle skutečně zvoleného
  // ResultDisplayMode (segment -> numerika, text/auto -> exaktní tvar
  // pokud validní). Zrcadlí renderer — displej a hlas se nerozcházejí.
  String _currentResultSpeech() {
    if (display.isNotEmpty && _pendingResultSpeech != null) {
      return _pendingResultSpeech!;
    }
    if (display.isNotEmpty && _lastValidPendingString != null) {
      return _spokenForDisplay(_lastValidPendingString!);
    }
    if (_isShowingFraction()) {
      final r = _validRationalNonTrivial;
      if (r != null) {
        if (_mixedFractionView &&
            _mixedFractionViewKey == _lastResult &&
            _mixedFractionViewGeneration == _resultGeneration) {
          final mixed = r.toMixedDisplayString();
          return _isEnglish()
              ? mixed.replaceAll('/', ' over ')
              : mixed.replaceAll('/', ' lomeno ');
        }
        if (_isEnglish()) {
          return '${r.numerator} over ${r.denominator}';
        }
        return '${r.numerator} lomeno ${r.denominator}';
      }
      final v = _lastNumericValue;
      final f = v == null ? null : decimalToNonTrivialFraction(v);
      if (f != null) {
        if (_lastResultIsApproxFractionStat &&
            _lastResultIsApproxStatFraction) {
          return _isEnglish()
              ? 'approximately ${f.numerator} over ${f.denominator}'
              : 'přibližně ${f.numerator} lomeno ${f.denominator}';
        }
        return _spokenFraction(f);
      }
      final s = _displayFractionString;
      if (s != null) return s.replaceAll('/', _s(' lomeno ', ' over '));
    }
    if (_electricianResultSpeech != null &&
        _electricianResultSpeechGeneration == _resultGeneration &&
        _lastResult != 'Error') {
      return _electricianResultSpeech!;
    }
    if (_financialResultSpeech != null &&
        _financialResultSpeechGeneration == _resultGeneration &&
        _lastResult != 'Error') {
      return _financialResultSpeech!;
    }
    if (_isForceDecimalActive) {
      if (_lastResult == 'Error') return _s('Chyba', 'Error');
      return _spokenForDisplay(_numericDisplayResult);
    }
    final active = _activeResultString();
    // R7: chybový stav číst lokalizovaně ("Chyba"/"Error"),
    // ne anglickým interním 'Error' v českém jazyce.
    if (active == 'Error') return _s('Chyba', 'Error');
    return _spokenForDisplay(active);
  }

  // Prezentační přepínač DEC <-> a/b. Nemění _lastResult, _lastNumericValue,
  // ANS, historii ani exact metadata. Vždy dosažitelný (i při
  // nezpůsobilosti): jedna aktivace = právě jedno oznámení stávající
  // infrastrukturou (say), nikdy paralelní TTS ani debounce. Oznámení
  // vždy odpovídá cíli stisku z _fractionTargetKindAfterNextPress.
  void toggleFractionResultView() {
    final target = _fractionTargetKindAfterNextPress();
    if (target == null) {
      say(_l10n.fractionUnavailable);
      return;
    }
    final showingAfter =
        target == _FractionTargetKind.fraction ||
        target == _FractionTargetKind.surd;
    setState(() {
      _fractionOverride = showingAfter;
      _fractionViewKey = _lastResult;
      _fractionViewGeneration = _resultGeneration;
    });
    if (showingAfter) {
      if (_isSurdValid) {
        say(
          _l10n.resultIs(
            _spokenForDisplay(formatSurd(_lastExact as SurdValue)),
          ),
        );
      } else {
        final r = _validRationalNonTrivial;
        if (r != null) {
          say(_l10n.fractionAnnounced(r.numerator, r.denominator));
        } else {
          final v = _lastNumericValue;
          final f = v == null ? null : decimalToNonTrivialFraction(v);
          if (f != null) {
            if (_lastResultIsApproxFractionStat &&
                _lastResultIsApproxStatFraction) {
              say(
                _l10n.approximateFractionAnnounced(f.numerator, f.denominator),
              );
            } else {
              say(_l10n.fractionAnnounced(f.numerator, f.denominator));
            }
          } else {
            final fracStr = _fractionString;
            say(
              _s(
                'Zlomek $fracStr.',
                'Fraction $fracStr.',
              ).replaceAll('/', _s(' lomeno ', ' over ')),
            );
          }
        }
      }
    } else {
      // Návrat ze zlomkového pohledu: oznámit reprezentaci, která je po
      // stisku skutečně aktivní (cíl z target-funkce, ne odhad).
      // Neměnit _lastResult, _lastNumericValue, _lastExact ani generace.
      if (target == _FractionTargetKind.surd && _lastExact is SurdValue) {
        say(
          _l10n.resultIs(
            _spokenForDisplay(formatSurd(_lastExact as SurdValue)),
          ),
        );
      } else {
        say(
          _l10n.resultIs(
            _spokenForDisplay(_lastResult.isEmpty ? '0.' : _lastResult),
          ),
        );
      }
    }
  }

  void toggleMixedFractionResultView() {
    final fraction = _fractionString;
    if (fraction == null || _validRationalNonTrivial == null) {
      say(
        _s(
          'Smíšený zlomek není pro tento výsledek dostupný.',
          'A mixed fraction is not available for this result.',
        ),
      );
      return;
    }
    final enable =
        !(_mixedFractionView &&
            _mixedFractionViewKey == _lastResult &&
            _mixedFractionViewGeneration == _resultGeneration);
    setState(() {
      _mixedFractionView = enable;
      _mixedFractionViewKey = _lastResult;
      _mixedFractionViewGeneration = _resultGeneration;
      if (enable) {
        _fractionOverride = true;
        _fractionViewKey = _lastResult;
        _fractionViewGeneration = _resultGeneration;
      }
    });
    final mixed = _validRationalNonTrivial!.toMixedDisplayString();
    say(
      enable
          ? (_isEnglish()
                ? mixed.replaceAll('/', ' over ')
                : mixed.replaceAll('/', ' lomeno '))
          : _l10n.fractionAnnounced(
              _validRationalNonTrivial!.numerator,
              _validRationalNonTrivial!.denominator,
            ),
    );
  }

  List<int> _primeFactors(int n) {
    List<int> factors = [];
    int m = n;
    while (m % 2 == 0) {
      factors.add(2);
      m ~/= 2;
    }
    for (int i = 3; i * i <= m; i += 2) {
      while (m % i == 0) {
        factors.add(i);
        m ~/= i;
      }
    }
    if (m > 1) {
      factors.add(m);
    }
    return factors;
  }

  List<int> _getDivisors(int n) {
    List<int> divs = [];
    for (int i = 1; i * i <= n; i++) {
      if (n % i == 0) {
        divs.add(i);
        if (i != n ~/ i) {
          divs.add(n ~/ i);
        }
      }
    }
    divs.sort();
    return divs;
  }

  String _formatAsDMS(double value) {
    double absVal = value.abs();
    double totalSeconds = absVal * 3600;
    // Normalizace zaokrouhlovacích artefaktů plovoucí řádové čárky,
    // aby např. ASIN(0,5) bylo 30°0'0", nikoli 29°59'60".
    double roundedTotal = totalSeconds.roundToDouble();
    int wholeSeconds;
    double fracSeconds;
    if ((totalSeconds - roundedTotal).abs() < 1e-6) {
      wholeSeconds = roundedTotal.toInt();
      fracSeconds = 0.0;
    } else {
      wholeSeconds = totalSeconds.floor();
      fracSeconds = totalSeconds - wholeSeconds;
    }
    int s = wholeSeconds % 60;
    int totalMinutes = wholeSeconds ~/ 60;
    int m = totalMinutes % 60;
    int d = totalMinutes ~/ 60;

    String sStr;
    if (fracSeconds > 0) {
      sStr = (s + fracSeconds)
          .toStringAsFixed(6)
          .replaceAll(RegExp(r'0+$'), '')
          .replaceAll(RegExp(r'\.$'), '');
    } else {
      sStr = s.toString();
    }

    return "${value < 0 ? '-' : ''}$d°$m'$sStr\"";
  }

  /// Převod teploty přes Kelvin s kontrolou absolutní nuly.
  double _convertTemperature(double value, String from, String to) {
    if (!value.isFinite) throw Exception('invalid temperature');
    switch (from) {
      case '°C':
        if (value < -273.15) throw Exception('below absolute zero');
      case '°F':
        if (value < -459.67) throw Exception('below absolute zero');
      case 'K':
        if (value < 0.0) throw Exception('below absolute zero');
      default:
        throw Exception('invalid temperature unit');
    }
    if (from == to) return value;
    double kelvin = switch (from) {
      '°C' => value + 273.15,
      '°F' => (value + 459.67) * 5.0 / 9.0,
      'K' => value,
      _ => throw Exception('invalid temperature unit'),
    };
    if (kelvin < 0 && kelvin > -1e-9) {
      kelvin = 0.0;
    } else if (kelvin < 0) {
      throw Exception('below absolute zero');
    }
    return switch (to) {
      '°C' => kelvin - 273.15,
      '°F' => kelvin * 9.0 / 5.0 - 459.67,
      'K' => kelvin,
      _ => throw Exception('invalid temperature unit'),
    };
  }

  void _convertUnits() {
    try {
      // Zdroj hodnoty jako u měny: displej, jinak poslední výsledek pouze
      // při platném _hasResult. Prázdný displej bez výsledku = chyba, nikdy
      // tichá nula (clear() nechává _lastResult '0.' s _hasResult false).
      // Desetinná čárka v _lastResult se převádí na tečku (defenzivně,
      // _formatNumber běžně vydává tečku).
      double value;
      if (display.trim().isNotEmpty) {
        value = _evaluateExpression(display.trim());
      } else if (_hasResult && _lastResult.toLowerCase() != 'error') {
        final parsed = double.tryParse(_lastResult.replaceAll(',', '.'));
        if (parsed == null) throw Exception('no value');
        value = parsed;
      } else {
        throw Exception('no value');
      }
      final factors = _unitCategories[_selectedUnitCategory];
      if (factors == null) throw Exception('invalid category');
      final double result;
      if (_selectedUnitCategory == 'Teplota') {
        result = _convertTemperature(value, _unitFrom, _unitTo);
      } else {
        final double? fromFactor = factors[_unitFrom];
        final double? toFactor = factors[_unitTo];
        if (fromFactor == null || toFactor == null) {
          throw Exception('invalid unit');
        }
        // Oba faktory musí být konečné a nenulové (jako nulové kurzy u měny).
        // Aktuální konstanty to splňují, kontrola je obrana proti nekonzistenci.
        if (!fromFactor.isFinite ||
            !toFactor.isFinite ||
            fromFactor == 0 ||
            toFactor == 0) {
          throw Exception('invalid factor');
        }
        result = value * (fromFactor / toFactor);
      }
      // Platná vstupní nula dává platnou nulu; neplatný je jen NaN/nekonečno.
      if (result.isNaN || result.isInfinite) throw Exception('invalid result');
      String resStr = _formatNumber(result);
      setState(() {
        _lastResult = resStr;
        display = '';
        _hasResult = true;
        // Převod jednotek je speciální prezentační kontext: zlomek nevhodný.
        _lastResultIsPlainNumeric = false;
        _invalidateApproxStatFractionFlags();
        _fractionOverride = null;
        // R10: synchronizace stavu – ANS a historie jako u měny.
        // (Matematika se nemění, pouze se ukládá již vypočtená hodnota.)
        _lastNumericValue = result;
        // Nový výsledek ruší přesná metadata (klíč + generace).
        _lastExact = null;
        _lastExactKey = '';
        _resultGeneration++;
        _lastExactGeneration = _resultGeneration;
        _electricianResultSpeech = null;
        _electricianResultSpeechGeneration = -1;
        _financialResultSpeech = null;
        _financialResultSpeechGeneration = -1;
      });
      _addToHistory(
        '${value.toString()} $_unitFrom → $_unitTo',
        resStr,
        numericValue: result,
        mode: 'unitConversion',
        conversionCategory: _selectedUnitCategory,
        conversionFrom: _unitFrom,
        conversionTo: _unitTo,
        conversionInputValue: value,
      );
      // R4: jedna hláška jednotným kanálem (dříve force-bypass přes SR).
      final grammarResult = double.tryParse(resStr) ?? result;
      unawaited(
        announceEvent(
          _l10n.unitConverted(
            _getUnitSpeech(_unitFrom, context: 'z'),
            _getUnitSpeech(_unitTo, context: 'na'),
            resStr,
            _getUnitSpeech(_unitTo, value: grammarResult),
          ),
          category: SpeechCategory.actionConfirm,
          isNumeric: true,
          interruptCurrentSpeech: true,
        ),
      );
    } catch (e) {
      // Sjednoceno s měnou: oznámení + vizuální SnackBar bez duplicity.
      unawaited(
        announceEvent(
          _l10n.conversionError,
          category: SpeechCategory.error,
          interruptCurrentSpeech: true,
        ),
      );
      _showAccessibleSnackBar(_l10n.conversionError, announce: false);
    }
  }

  /// Sdílená změna kategorie jednotek: nastaví platné výchozí jednotky
  /// (první dvě v kategorii) a ohlásí změnu. Používá panel na hlavní
  /// obrazovce i dialog Pokročilých funkcí – jediná implementace.
  void _selectUnitCategory(String category) {
    final units = _unitCategories[category];
    if (units == null || units.length < 2) return;
    setState(() {
      _selectedUnitCategory = category;
      _unitFrom = units.keys.first;
      _unitTo = units.keys.elementAt(1);
    });
    speak(
      _s(
        'Kategorie ${_getCategorySpeech(category)}',
        'Category ${_getCategorySpeech(category)}',
      ),
    );
  }

  /// Lokalizovaný název měny pro zobrazení. Neznámé kódy (vlastní měny
  /// ze Správy kurzů) vrací holý kód – nikdy visící pomlčku.
  String _localizedCurrencyName(String code) {
    final l10n = _l10n;
    switch (code) {
      case 'CZK':
        return l10n.currencyNameCZK;
      case 'EUR':
        return l10n.currencyNameEUR;
      case 'USD':
        return l10n.currencyNameUSD;
      case 'GBP':
        return l10n.currencyNameGBP;
      case 'PLN':
        return l10n.currencyNamePLN;
      case 'HUF':
        return l10n.currencyNameHUF;
      case 'CHF':
        return l10n.currencyNameCHF;
      case 'JPY':
        return l10n.currencyNameJPY;
      case 'AUD':
        return l10n.currencyNameAUD;
      case 'BGN':
        return l10n.currencyNameBGN;
      case 'BRL':
        return l10n.currencyNameBRL;
      case 'CAD':
        return l10n.currencyNameCAD;
      case 'CNY':
        return l10n.currencyNameCNY;
      case 'DKK':
        return l10n.currencyNameDKK;
      case 'HKD':
        return l10n.currencyNameHKD;
      case 'IDR':
        return l10n.currencyNameIDR;
      case 'ILS':
        return l10n.currencyNameILS;
      case 'INR':
        return l10n.currencyNameINR;
      case 'ISK':
        return l10n.currencyNameISK;
      case 'KRW':
        return l10n.currencyNameKRW;
      case 'MXN':
        return l10n.currencyNameMXN;
      case 'MYR':
        return l10n.currencyNameMYR;
      case 'NOK':
        return l10n.currencyNameNOK;
      case 'NZD':
        return l10n.currencyNameNZD;
      case 'PHP':
        return l10n.currencyNamePHP;
      case 'RON':
        return l10n.currencyNameRON;
      case 'SEK':
        return l10n.currencyNameSEK;
      case 'SGD':
        return l10n.currencyNameSGD;
      case 'THB':
        return l10n.currencyNameTHB;
      case 'TRY':
        return l10n.currencyNameTRY;
      case 'XDR':
        return l10n.currencyNameXDR;
      case 'ZAR':
        return l10n.currencyNameZAR;
      default:
        return code;
    }
  }

  /// Popisek „KÓD — název" pro výběrové seznamy a hlášky. Interní kód
  /// (value dropdownů, výpočty, kurzy, perzistence) zůstává vždy holý kód.
  String _currencyDisplayName(String code) {
    final name = _localizedCurrencyName(code);
    return name == code ? code : '$code — $name';
  }

  /// Panel převodu jednotek přímo na hlavní obrazovce (mimo 7×4 rastr,
  /// v běžné fokusové cestě). Stejná logika jako Pokročilé funkce.
  Widget _buildUnitConversionPanel() {
    final s = _responsiveScale(context);
    final l10n = _l10n;
    // Izolace od systémového škálování textu (stejný vzor jako klávesnice
    // a přepínač zlomku): zavřené pole a tlačítko drží kompaktní velikost,
    // aby se panel vešel i na malé displeje. Rozbalený seznam (overlay)
    // systémové škálování respektuje – výběr zůstává čitelný.
    final sysFactor = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.6);
    final fieldFontSize = (15.0 * s * sysFactor).clamp(13.0, 16.0);
    final fieldStyle = TextStyle(fontSize: fieldFontSize);
    const fieldPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 2);
    final units = _unitCategories[_selectedUnitCategory]!.keys.toList();
    List<DropdownMenuItem<String>> unitItems() => units
        .map(
          (u) => DropdownMenuItem(
            value: u,
            child: Text(
              _getUnitSpeech(u),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        )
        .toList();
    Widget fromField = Semantics(
      label: _s('Převod z jednotky', 'Convert from unit'),
      child: DropdownButtonFormField<String>(
        key: const ValueKey('unit_from_dropdown'),
        initialValue: _unitFrom,
        isExpanded: true,
        isDense: true,
        style: fieldStyle,
        decoration: InputDecoration(
          labelText: l10n.fromLabel,
          contentPadding: fieldPadding,
        ),
        items: unitItems(),
        onChanged: (val) {
          if (val == null) return;
          setState(() => _unitFrom = val);
          speak(
            _s(
              'Z jednotky ${_getUnitSpeech(val)}',
              'From unit ${_getUnitSpeech(val)}',
            ),
          );
        },
      ),
    );
    Widget toField = Semantics(
      label: _s('Převod na jednotku', 'Convert to unit'),
      child: DropdownButtonFormField<String>(
        key: const ValueKey('unit_to_dropdown'),
        initialValue: _unitTo,
        isExpanded: true,
        isDense: true,
        style: fieldStyle,
        decoration: InputDecoration(
          labelText: l10n.toLabel,
          contentPadding: fieldPadding,
        ),
        items: unitItems(),
        onChanged: (val) {
          if (val == null) return;
          setState(() => _unitTo = val);
          speak(
            _s(
              'Na jednotku ${_getUnitSpeech(val)}',
              'To unit ${_getUnitSpeech(val)}',
            ),
          );
        },
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8 * s),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              key: const ValueKey('unit_category_dropdown'),
              initialValue: _selectedUnitCategory,
              isExpanded: true,
              isDense: true,
              style: fieldStyle,
              decoration: InputDecoration(
                labelText: l10n.categoryLabel,
                contentPadding: fieldPadding,
              ),
              items: _unitCategories.keys
                  .map(
                    (cat) => DropdownMenuItem(
                      value: cat,
                      child: Text(
                        _getCategorySpeech(cat),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val == null) return;
                _selectUnitCategory(val);
              },
            ),
            const SizedBox(height: 4),
            LayoutBuilder(
              builder: (ctx, constraints) {
                if (constraints.maxWidth < 360) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [fromField, const SizedBox(height: 4), toField],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: fromField),
                    const ExcludeSemantics(child: Icon(Icons.arrow_forward)),
                    Expanded(child: toField),
                  ],
                );
              },
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const ValueKey('unit_convert_button'),
                onPressed: _convertUnits,
                icon: const Icon(Icons.sync),
                label: Text(l10n.convertButton, style: fieldStyle),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Panel převodu měn přímo na hlavní obrazovce (mimo 7×4 rastr,
  /// v běžné fokusové cestě). Správa kurzů zůstává v Pokročilých funkcích.
  Widget _buildCurrencyPanel() {
    final s = _responsiveScale(context);
    final l10n = _l10n;
    // Izolace od systémového škálování textu (viz panel jednotek):
    // zavřená pole a tlačítko drží kompaktní velikost, rozbalený seznam
    // systémové škálování respektuje.
    final sysFactor = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.6);
    final fieldFontSize = (15.0 * s * sysFactor).clamp(13.0, 16.0);
    final fieldStyle = TextStyle(fontSize: fieldFontSize);
    const fieldPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 2);
    List<DropdownMenuItem<String>> currencyItems() => _currencyRates.keys
        .map(
          (c) => DropdownMenuItem(
            value: c,
            child: Text(
              _currencyDisplayName(c),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        )
        .toList();
    Widget fromField = DropdownButtonFormField<String>(
      key: const ValueKey('currency_from_dropdown'),
      initialValue: _currencyFrom,
      isExpanded: true,
      isDense: true,
      style: fieldStyle,
      decoration: InputDecoration(
        labelText: l10n.currencyFromLabel,
        contentPadding: fieldPadding,
      ),
      items: currencyItems(),
      onChanged: (v) {
        if (v == null) return;
        setState(() => _currencyFrom = v);
        _saveCurrencyRates();
        unawaited(
          announceEvent(
            _s(
              'Z měny ${_currencyDisplayName(v)}',
              'From ${_currencyDisplayName(v)}',
            ),
            category: SpeechCategory.actionConfirm,
          ),
        );
      },
    );
    Widget toField = DropdownButtonFormField<String>(
      key: const ValueKey('currency_to_dropdown'),
      initialValue: _currencyTo,
      isExpanded: true,
      isDense: true,
      style: fieldStyle,
      decoration: InputDecoration(
        labelText: l10n.currencyToLabel,
        contentPadding: fieldPadding,
      ),
      items: currencyItems(),
      onChanged: (v) {
        if (v == null) return;
        setState(() => _currencyTo = v);
        _saveCurrencyRates();
        unawaited(
          announceEvent(
            _s(
              'Na měnu ${_currencyDisplayName(v)}',
              'To ${_currencyDisplayName(v)}',
            ),
            category: SpeechCategory.actionConfirm,
          ),
        );
      },
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8 * s),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LayoutBuilder(
              builder: (ctx, constraints) {
                if (constraints.maxWidth < 360) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [fromField, const SizedBox(height: 4), toField],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: fromField),
                    const ExcludeSemantics(child: Icon(Icons.arrow_forward)),
                    Expanded(child: toField),
                  ],
                );
              },
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const ValueKey('currency_convert_button'),
                onPressed: () => _convertCurrency(),
                icon: const Icon(Icons.sync),
                label: Text(l10n.convertButton, style: fieldStyle),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getUnitSpeech(
    String unitCode, {
    double? value,
    String context = 'base',
  }) {
    if (_isEnglish()) {
      final en = _unitSpeechDataEn[unitCode];
      if (en == null) {
        return unitCode;
      }
      if (value != null) {
        return value.abs() == 1 ? en['base']! : en['plural']!;
      }
      return context == 'base' ? en['base']! : en['plural']!;
    }
    final data = _unitSpeechData[unitCode];
    if (data == null) {
      return unitCode;
    }
    if (value != null) {
      double absVal = value.abs();
      if (absVal % 1 != 0) {
        return data['forms'][3];
      }
      if (absVal == 1) {
        return data['forms'][0];
      }
      if (absVal >= 2 && absVal <= 4) {
        return data['forms'][1];
      }
      return data['forms'][2];
    }
    return data[context] ?? data['base'];
  }

  String _normalizeForSegmentDisplay(String text) {
    if (text.toLowerCase() == 'error') {
      return _useSixteenSegment ? 'CHYBA' : 'Err';
    }
    const map = {
      'á': 'A',
      'č': 'C',
      'ď': 'D',
      'é': 'E',
      'ě': 'E',
      'í': 'I',
      'ň': 'N',
      'ó': 'O',
      'ř': 'R',
      'š': 'S',
      'ť': 'T',
      'ú': 'U',
      'ů': 'U',
      'ý': 'Y',
      'ž': 'Z',
    };
    String result = text;
    map.forEach(
      (key, value) => result = result
          .replaceAll(key, value)
          .replaceAll(key.toUpperCase(), value),
    );
    return result;
  }

  String _financialMethodHistoryKey(FinancialMethod method) =>
      method == FinancialMethod.simple ? 'FIN_SIMPLE' : 'FIN_COMPOUND';

  String _financialMethodLabel(FinancialMethod method) =>
      method == FinancialMethod.simple
          ? _l10n.financialSimpleLabel
          : _l10n.financialCompoundLabel;

  String _financialErrorMessage(FinancialInputException e) {
    switch (e.kind) {
      case FinancialErrorKind.invalidFormat:
        return _l10n.financialErrorInvalidFormat;
      case FinancialErrorKind.invalidNumber:
        return _l10n.financialErrorInvalidNumber;
      case FinancialErrorKind.nonFinite:
        return _l10n.financialErrorNonFinite;
      case FinancialErrorKind.negativePrincipal:
        return _l10n.financialErrorNegativePrincipal;
      case FinancialErrorKind.taxOutOfRange:
        return _l10n.financialErrorTaxOutOfRange;
      case FinancialErrorKind.negativeInterest:
        return _l10n.financialErrorNegativeInterest;
      case FinancialErrorKind.yearsNotInteger:
        return _l10n.financialErrorYearsNotInteger;
      case FinancialErrorKind.negativeYears:
        return _l10n.financialErrorNegativeYears;
      case FinancialErrorKind.overflow:
        return _l10n.financialErrorOverflow;
      case FinancialErrorKind.other:
        return _l10n.financialErrorInvalidNumber;
    }
  }

  String _formatFinancialDisplayResult(double value) {
    if ((value - value.roundToDouble()).abs() < 1e-9) {
      return value.round().toString();
    }
    return value.toStringAsFixed(2);
  }

  String _formatFinancialSpokenAmount(double value) {
    final fixed = value.toStringAsFixed(2);
    final raw = fixed.endsWith('.00')
        ? fixed.substring(0, fixed.length - 3)
        : fixed;
    final parts = raw.split('.');
    final intPart = parts[0];
    final buf = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buf.write(' ');
      }
      buf.write(intPart[i]);
    }
    if (parts.length > 1) {
      buf.write(_isEnglish() ? '.' : ',');
      buf.write(parts[1]);
    }
    return buf.toString();
  }

  String _financialHistoryExpressionToSpeech(
    String rawInput, {
    required FinancialMethod method,
  }) {
    final methodLabel = _financialMethodLabel(method);
    final parts = rawInput.split(';');
    if (parts.length == 4) {
      final k0 = _spokenForDisplay(parts[0].trim());
      final d = _spokenForDisplay(parts[1].trim());
      final u = _spokenForDisplay(parts[2].trim());
      final n = _spokenForDisplay(parts[3].trim());
      return _s(
        '$methodLabel, vklad $k0, daň $d procent, úrok $u procent, $n let',
        '$methodLabel, principal $k0, tax $d percent, interest $u percent, $n years',
      );
    }
    return '$methodLabel, ${_expressionToSpeech(rawInput)}';
  }

  /// Panel finančního režimu přímo na hlavní obrazovce (mimo 7×4 rastr,
  /// v běžné fokusové cestě).
  Widget _buildFinancialPanel() {
    final s = _responsiveScale(context);
    final l10n = _l10n;
    final sysFactor = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.6);
    final textFontSize = (13.0 * s * sysFactor).clamp(12.0, 15.0);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 2 * s),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<FinancialMethod>(
                    key: const ValueKey('financial_method_selector'),
                    segments: [
                      ButtonSegment<FinancialMethod>(
                        value: FinancialMethod.simple,
                        label: Text(
                          l10n.financialSimpleLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: textFontSize),
                        ),
                      ),
                      ButtonSegment<FinancialMethod>(
                        value: FinancialMethod.compound,
                        label: Text(
                          l10n.financialCompoundLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: textFontSize),
                        ),
                      ),
                    ],
                    selected: {_selectedFinancialMethod},
                    onSelectionChanged: (selection) {
                      if (selection.isEmpty) return;
                      final next = selection.first;
                      if (next == _selectedFinancialMethod) return;
                      setState(() {
                        _selectedFinancialMethod = next;
                      });
                      final announcement = next == FinancialMethod.simple
                          ? l10n.financialSimpleSelected
                          : l10n.financialCompoundSelected;
                      unawaited(
                        announceEvent(
                          announcement,
                          category: SpeechCategory.actionConfirm,
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(width: 4 * s),
                IconButton(
                  key: const ValueKey('financial_wizard_button'),
                  icon: const Icon(Icons.assistant),
                  tooltip: l10n.financialWizardTooltip,
                  onPressed: _showFinancialWizardDialog,
                ),
                SizedBox(width: 4 * s),
                IconButton(
                  key: const ValueKey('financial_help_button'),
                  icon: const Icon(Icons.help_outline),
                  tooltip: l10n.financialHelpTooltip,
                  onPressed: _showFinancialHelpDialog,
                ),
              ],
            ),
            SizedBox(height: 4 * s),
            Text(
              l10n.financialInputHint,
              key: const ValueKey('financial_input_hint'),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: (12.0 * s * sysFactor).clamp(11.0, 14.0),
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainResultDisplay({double fitScale = 1.0}) {
    // Zlomkový náhled má přednost před globálním ResultDisplayMode, ale NEMĚNÍ
    // ho: vždy matematický text se zlomkem, návrat obnoví skutečnou větev.
    // Vynucené desetinné (override false při platném RationalValue) základ
    // obchází a padá na numerický _lastResult (viz _isForceDecimalActive).
    final fracStr = _fractionString;
    if (_isShowingFraction() && fracStr != null) {
      return _buildMathTextDisplay(fracStr, fitScale: fitScale);
    }
    if (_isForceDecimalActive) {
      final String numericRes = _lastResult.isEmpty ? '0.' : _lastResult;
      if (numericRes.contains('°')) {
        return _buildDmsDisplay(numericRes, fitScale: fitScale);
      }
      return _buildNumericResultDisplay(numericRes, fitScale: fitScale);
    }
    String res = _lastResult.isEmpty ? '0.' : _lastResult;
    // Během editace (neprázdný display) má přednost průběžný výsledek
    // nad potvrzeným _lastResult, aby dolní řádek ukazoval číslo hned
    // bez nutnosti stisknout „=“. Při neúplném výrazu (např. „2+“) se
    // použije naposledy platný průběžný výsledek, aby displej neskočil
    // zpět k „0.“ uprostřed psaní.
    if (display.isNotEmpty && _pendingResultString != null) {
      res = _pendingResultString!;
    } else if (display.isNotEmpty && _lastValidPendingString != null) {
      res = _lastValidPendingString!;
    }
    // Nový režim vzhledu výsledku (default segment = původní chování).
    // Error zůstává vždy na segmentovém rendereru (CHYBA/Err mapování).
    // Aktivní reprezentaci určuje _activeResultString(); fraction view výše.
    if (res.toLowerCase() != 'error') {
      final mode = _resultDisplayMode;
      if (mode == ResultDisplayMode.text) {
        return _buildMathTextDisplay(_activeResultString(), fitScale: fitScale);
      }
      if (mode == ResultDisplayMode.auto) {
        final CalcValue value = _isSurdValid
            ? _lastExact!
            : (_validRationalNonTrivial != null
                  ? _lastExact!
                  : const NumericValue(0));
        if (chooseDisplayRenderer(value, res) == CalcDisplayKind.mathText) {
          return _buildMathTextDisplay(
            _activeResultString(),
            fitScale: fitScale,
          );
        }
      }
    }
    if (res.contains('°')) {
      return _buildDmsDisplay(res, fitScale: fitScale);
    }
    return _buildNumericResultDisplay(res, fitScale: fitScale);
  }

  // Čistě numerické vykreslení _lastResult (DMS / vědecké / segmentové),
  // bez text/auto exaktních větví. Používáno pro vynucené desetinné
  // (override false při platném RationalValue); matematika ani metadata
  // se nemění, pouze se obchází základ s n/d.
  Widget _buildNumericResultDisplay(String res, {double fitScale = 1.0}) {
    // Auto-exponenciální prezentace ve standard režimu (obsahuje 'E') používá stejný vědecký displej
    final isAutoExp =
        res.contains('E') && RegExp(r'^-?\dE[+-]\d+$').hasMatch(res);
    if (((_displayFormat != DisplayFormat.standard) &&
            res.toLowerCase() != 'error') ||
        isAutoExp) {
      return _buildScientificTripleDisplay(res, fitScale: fitScale);
    }
    return _buildStandardDisplay(res, fitScale: fitScale);
  }

  Widget _buildStandardDisplay(String res, {double fitScale = 1.0}) {
    final scale = _responsiveScale(context);
    return CustomSegmentDisplay(
      value: _normalizeForSegmentDisplay(_toBarNotation(res)),
      size: 16 * _resultZoom * scale * fitScale,
      characterCount: 16,
      isSixteenSegment: _useSixteenSegment,
      overlineThickness: _overlineThickness,
      overlineHeight: _overlineHeight,
      enableThousandGrouping: true,
      // Gap preference is calibrated in input LED units (3 logical px).
      // Scale it to the result's 16 px segment cells so it remains visible.
      thousandGroupGap:
          _thousandGroupGapBase() *
          (16.0 / 3.0) *
          _resultZoom *
          scale *
          fitScale,
    );
  }

  // Samostatný matematický textový renderer pro výsledky typu "6√2".
  // Není pseudo-segmentový font: používá přibalený DejaVu Sans (konzistentní
  // glyfy √ ∛ ⁿ ² ³ π na Windows i Androidu). Segmentový renderer tím není
  // dotčen a zůstává plně obnovitelný přes ResultDisplayMode.segment.
  // Bez vlastního Semantics (ExcludeSemantics): čtečka čte dál jedinou
  // vnější Semantics value, nevzniká duplicitní čtení.
  Widget _buildMathTextDisplay(String text, {double fitScale = 1.0}) {
    final scale = _responsiveScale(context);
    final gaps = computeThousandGapIndicesForDisplay(text);
    final mathStyle = TextStyle(
      fontFamily: 'MathText',
      fontFamilyFallback: const ['sans-serif'],
      fontSize: 30 * _resultZoom * scale * fitScale,
      fontWeight: FontWeight.w600,
      color: Colors.redAccent,
    );
    final spans = <InlineSpan>[];
    for (var i = 0; i < text.length; i++) {
      spans.add(TextSpan(text: text[i]));
      if (gaps.contains(i)) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: SizedBox(width: _thousandGroupGapBase() * scale * fitScale),
          ),
        );
      }
    }
    final visualText = gaps.isEmpty
        ? Text(
            text,
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.end,
            overflow: TextOverflow.visible,
            style: mathStyle,
          )
        : RichText(
            text: TextSpan(style: mathStyle, children: spans),
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.end,
            overflow: TextOverflow.visible,
          );
    return Align(
      alignment: Alignment.centerRight,
      child: ExcludeSemantics(child: visualText),
    );
  }

  Widget _buildScientificTripleDisplay(String text, {double fitScale = 1.0}) {
    List<String> parts = text.contains('E') ? text.split('E') : [text, '00'];
    String mantissa = parts[0];
    String exponent = parts[1].replaceAll('+', '');
    String formattedExp = exponent.startsWith('-')
        ? '-${exponent.substring(1).padLeft(2, '0')}'
        : exponent.padLeft(3, '0');
    final scale = _responsiveScale(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _buildStandardDisplay(mantissa, fitScale: fitScale),
        SizedBox(width: 8 * scale * fitScale),
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Dekorativní exponent-marker: pro čtečku vyloučen, aby se
            // nesléval do hodnoty samostatného uzlu výsledku
            // ([_buildResultA11yNode]) ani netvořil zastávku navíc.
            // Informaci o exponentu nese řeč výsledku sama.
            ExcludeSemantics(
              child: Text(
                'x10',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontSize: 10 * scale * fitScale,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            CustomSegmentDisplay(
              value: formattedExp,
              size: 8 * _resultZoom * scale * fitScale,
              characterCount: 3,
              isSixteenSegment: false,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDmsDisplay(String text, {double fitScale = 1.0}) {
    // DMS už zobrazujeme na jednom řádku přímo pomocí CustomSegmentDisplay
    return _buildStandardDisplay(text, fitScale: fitScale);
  }

  // Přímé ovládání kurzoru: 4 tlačítka (Začátek, Doleva, Doprava, Konec).
  // Hlavní řádek nad zlomkovým přepínačem.
  Widget _buildCursorNavigationRow() {
    final s = _responsiveScale(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4 * s),
      child: Row(
        children: [
          Expanded(
            child: buildButton(
              _s('Zač.', 'Start'),
              icon: Icons.first_page,
              semanticLabel: _s('Na začátek', 'To start'),
              onPressed: () => _moveCursorTo(0),
              expanded: false,
            ),
          ),
          Expanded(
            child: buildButton(
              _s('Zpět', 'Back'),
              icon: Icons.chevron_left,
              semanticLabel: _s('O jeden znak doleva', 'One character left'),
              onPressed: () => _moveCursorBy(-1),
              expanded: false,
            ),
          ),
          Expanded(
            child: buildButton(
              _s('Vpřed', 'Forward'),
              icon: Icons.chevron_right,
              semanticLabel: _s('O jeden znak doprava', 'One character right'),
              onPressed: () => _moveCursorBy(1),
              expanded: false,
            ),
          ),
          Expanded(
            child: buildButton(
              _s('Konec', 'End'),
              icon: Icons.last_page,
              semanticLabel: _s('Na konec', 'To end'),
              onPressed: () => _moveCursorTo(display.length),
              expanded: false,
            ),
          ),
        ],
      ),
    );
  }

  // Samostatný řádek ovládání zobrazení výsledku DEC <-> a/b v hlavním
  // vertikálním layoutu (displej -> tento řádek -> přepínač režimů ->
  // vědecká stránka -> klávesnice). Není součástí displeje, jeho Stacku
  // ani keypad_grid. Kompaktní výška (pouze padding tohoto řádku), aby
  // se nic nerozbilo na malých displejích / vysokém zoomu.
  Widget _buildFractionViewToggleRow() {
    final s = _responsiveScale(context);
    // Nulový vnější svislý padding: výšku řádku určuje pouze kompaktní
    // tlačítko (viz _buildFractionToggle). I tak zůstává řádek stabilní
    // a nerozbije malé displeje ani vysoký zoom. Vedle přepínače stojí
    // tlačítko vložení zlomku (dialog Čitatel/Jmenovatel) — stále mimo
    // displej, Stack i 7×4 rastr klávesnice.
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8 * s),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.max,
        children: [
          // Přepínač se smí zúžit (Text má ellipsis), vkládací tlačítko
          // drží plný popisek pro odečítače.
          Flexible(child: _buildFractionToggle(s)),
          SizedBox(width: 8 * s),
          _buildFractionInsertButton(s),
          SizedBox(width: 4 * s),
          buildButton(
            '',
            icon: Icons.volume_up_outlined,
            semanticLabel: _l10n.readResult,
            onPressed: _readCurrentResult,
            expanded: false,
          ),
          SizedBox(width: 4 * s),
          Flexible(
            child: buildButton(
              _s('Mezikroky', 'Steps'),
              icon: Icons.account_tree_outlined,
              semanticLabel: _s(
                'Zobrazit mezivýpočty',
                'Show intermediate steps',
              ),
              onPressed: _showIntermediateSteps,
              expanded: false,
            ),
          ),
        ],
      ),
    );
  }

  /// Znovu oznámí poslední úspěšně vypočítaný výsledek přes centrální
  /// hlasový kanál. `_hasResult` zahrnuje i chybu, proto ji odmítáme zvlášť.
  Future<void> _readCurrentResult() {
    final hasStoredElectricianResult =
        _electricianResultSpeech != null &&
        _electricianResultSpeechGeneration == _resultGeneration &&
        _lastResult != 'Error';
    final hasStoredFinancialResult =
        _financialResultSpeech != null &&
        _financialResultSpeechGeneration == _resultGeneration &&
        _lastResult != 'Error';
    final hasValidResult =
        (_hasResult || hasStoredElectricianResult || hasStoredFinancialResult) &&
        _lastResult != 'Error';
    final message = hasValidResult
        ? _currentResultSpeech()
        : _l10n.infoNoResult;
    return announceEvent(
      message,
      category: SpeechCategory.actionConfirm,
      interruptCurrentSpeech: true,
    );
  }

  // Tlačítko vložení zlomku: otevírá přístupný dialog Čitatel/Jmenovatel,
  // potvrzení vloží hotový tvar "(n/d)" výhradně přes _insertAtCursor()
  // na zapamatované pozici kurzoru. Zrušení nic nemění. Po aktivaci fokus
  // zůstává na tlačítku, dialog řeší centrální správa fokusu.
  Widget _buildFractionInsertButton(double s) {
    final sysFactor = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.6);
    final insertFontSize = (13.0 * s * sysFactor).clamp(12.0, 16.0);
    final String label = _s('Vložit zlomek', 'Insert fraction');
    final String semanticLabel = _s(
      'Vložit zlomek. Otevře zadání čitatele a jmenovatele. Volba Smíšený umožní zadat celé číslo, čitatele a jmenovatele.',
      'Insert fraction. Opens numerator and denominator fields. The Mixed option allows entering a whole part, numerator, and denominator.',
    );
    // Bez excludeSemantics: TextButton si musí uchovat vlastní Semantics
    // akci tap, jinak uzel nemá aktivaci pro odečítač (viz níže). Přístupný
    // název leží na Text.semanticsLabel UVNITŘ TextButtonu (ten je vlastní
    // sémantická hranice), takže vzniká právě JEDEN uzel s button + tap +
    // focusable. Dřívější vnější Semantics (bez container) vytvářel DRUHÝ
    // parazitní uzel „button" bez akce tap (ověřeno průchodem stromem) –
    // NVDA pak nabízel dvě tlačítkové položky a bohatý název nebyl na
    // aktivovatelném uzlu. Label se neslučuje dvakrát – vnitřní Text i
    // název jsou shodné, výsledek je právě jeden label (widget test).
    return TextButton(
      key: const ValueKey('fraction_insert'),
      onPressed: _showFractionInputDialog,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 28),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        foregroundColor: Colors.redAccent,
      ),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: Text(
          label,
          semanticsLabel: semanticLabel,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: insertFontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // Přístupný dialog Čitatel/Jmenovatel. Sbírá pouze n/d (max. 12 číslic,
  // čitatel smí mít úvodní '-', jmenovatel kladný a nenulový, 1 se odmítá),
  // validuje s lokalizovanými chybami a po potvrzení vloží "(n/d)" přes
  // _insertAtCursor. Evaluátor přijatý vstup na limitu neodmítne (dialogové
  // limity ≤ limitům Rational). Jediné hlasové potvrzení stávajícím kanálem.
  Future<void> _showFractionInputDialog() async {
    final int insertPos = _cursorPosition;
    final bool startFresh = _hasResult;
    final numCtrl = TextEditingController();
    final denCtrl = TextEditingController();
    final disposalCompleter = Completer<void>();
    try {
      await showAppDialog<void>(
        context: context,
        dialogLabel: _s('Vložit zlomek', 'Insert fraction'),
        builder: (ctx) => _FractionInputDialog(
          numCtrl: numCtrl,
          denCtrl: denCtrl,
          insertPos: insertPos,
          startFresh: startFresh,
          screenState: this,
          onDispose: () {
            if (!disposalCompleter.isCompleted) {
              disposalCompleter.complete();
            }
          },
        ),
      );
      await disposalCompleter.future;
    } finally {
      numCtrl.dispose();
      denCtrl.dispose();
    }
  }

  Future<void> _showMixedFractionInputDialog() async {
    final int insertPos = _cursorPosition;
    final bool startFresh = _hasResult;
    final wholeCtrl = TextEditingController();
    final numCtrl = TextEditingController();
    final denCtrl = TextEditingController();
    await showAppDialog<void>(
      context: context,
      dialogLabel: _s('Vložit smíšený zlomek', 'Insert mixed fraction'),
      builder: (_) => _MixedFractionInputDialog(
        wholeCtrl: wholeCtrl,
        numCtrl: numCtrl,
        denCtrl: denCtrl,
        screenState: this,
        onConfirm: (whole, numerator, denominator) {
          setState(() {
            if (startFresh) {
              display = '';
              _cursorPosition = 0;
              _hasResult = false;
              _pendingNegOpens.clear();
              _fractionOverride = null;
            } else {
              _cursorPosition = insertPos.clamp(0, display.length);
            }
          });
          final absoluteWhole = whole.abs();
          final signedNumerator = whole.isNegative
              ? -(absoluteWhole * denominator + numerator)
              : absoluteWhole * denominator + numerator;
          _insertAtCursor('($signedNumerator/$denominator)');
          speak(
            _s(
              'Vloženo $whole $numerator lomeno $denominator',
              'Inserted $whole $numerator over $denominator',
            ),
          );
        },
      ),
    );
    wholeCtrl.dispose();
    numCtrl.dispose();
    denCtrl.dispose();
  }

  // Prezentační přepínač DEC <-> a/b jako běžné tlačítko hlavního layoutu
  // (nikoli overlay displeje ani součást 7×4 rastru klávesnice). Stabilní
  // místo, plný význam v Semantics labelu (stav i akce bez použití barvy)
  // + toggled příznak. Vizuální stav je textový ("Zlomek: {fraction} ·
  // zapnuto/vypnuto/nedostupné"), tedy rozlišitelný i bez barvy. Přepínač je
  // vždy dosažitelný (nikdy disabled): nezpůsobilý stisk nic nepřepne
  // a jednou oznámí důvod. Focus order se nemění. Po aktivaci se fokus
  // nepřesouvá (žádný _mainFocusNode.requestFocus), zůstává na tlačítku.
  Widget _buildFractionToggle(double s) {
    // Přepínač je VŽDY přístupně dosažitelný (nikdy disabled): při
    // nezpůsobilosti stisk nic nepřepne a právě jednou oznámí důvod
    // stávající infrastrukturou (say). Popisek i stav se odvozují od
    // skutečně zobrazené reprezentace a cíle příštího stisku
    // (_fractionTargetKindAfterNextPress); žádná větev cíl neodhaduje.
    final bool eligible = _isFractionEligible;
    final bool showing = _isShowingFraction();
    final _FractionTargetKind? target = _fractionTargetKindAfterNextPress();

    String semanticLabel;
    String visualText;
    if (!eligible) {
      visualText = _l10n.fractionVisualUnavailable;
      semanticLabel = '$visualText. ${_l10n.fractionUnavailable}';
    } else if (showing) {
      final String fracStr = _fractionString ?? _displayedResultString;
      final bool isApprox =
          _lastResultIsApproxFractionStat && _lastResultIsApproxStatFraction;
      visualText = isApprox
          ? _l10n.fractionVisualOnApprox(fracStr.replaceFirst('≈ ', ''))
          : _l10n.fractionVisualOn(fracStr);
      // Zpět vede stisk na základ bez překryvu (cíl z target-funkce).
      final bool backExact = target == _FractionTargetKind.surd;
      final String base = backExact
          ? _l10n.fractionBaseExact
          : _l10n.fractionBaseNumeric;
      final String back = backExact
          ? _l10n.fractionSwitchToBaseExact
          : _l10n.fractionSwitchToBaseNumeric;
      semanticLabel = '$visualText. $base. $back';
    } else {
      final String fracStr = _fractionString ?? _displayedResultString;
      visualText = _l10n.fractionVisualOff(fracStr);
      final String base = _fractionBaseIsExact
          ? _l10n.fractionBaseExact
          : _l10n.fractionBaseNumeric;
      semanticLabel = '$visualText. $base. ${_l10n.fractionSwitchToFraction}';
    }
    // Stabilní kompaktní výška i při vysokém systémovém zoomu: stejný
    // izolační vzor jako přepínač režimů (noScaling + ruční sysFactor
    // s horním stropem, aby se scaler nezapočítal dvakrát). Tlačítko má
    // vždy výšku danou minimumSize a neroztáhne layout na malém displeji.
    final sysFactor = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.6);
    final toggleFontSize = (13.0 * s * sysFactor).clamp(12.0, 16.0);
    // Přístupný název se stavem je NA Text.semanticsLabel uvnitř TextButtonu –
    // jen tak se slévá do JEDINÉHO aktivovatelného uzlu (button + tap +
    // focusable). Vnější Semantics (bez container) by podle frameworku
    // vytvořil druhý „button" uzel bez akce tap, kam by se stav a název
    // přesunuly nahoru (ověřeno průchodem sémantickým stromem). Vnitřní
    // nehraniční Semantics nese pouze přepínací stav a enabled – nemá vlastní
    // label, aby nedošlo ke dvojímu oznámení (label + vizuální text).
    return TextButton(
      key: const ValueKey('fraction_toggle'),
      onPressed: toggleFractionResultView,
      onLongPress: toggleMixedFractionResultView,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 28),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        foregroundColor: Colors.redAccent,
      ),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: Semantics(
          key: const ValueKey('fraction_toggle_semantics'),
          toggled: showing,
          enabled: true,
          hint: _s(
            'Krátkým stiskem přepnete desetinné a zlomkové zobrazení. Dlouhým stiskem přepnete na smíšený zlomek.',
            'Short press switches decimal and fraction display. Long press switches to a mixed fraction.',
          ),
          child: Text(
            visualText,
            semanticsLabel: semanticLabel,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: toggleFontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  // Globální textový vstup do paměti: velké čitelné tlačítko „Paměť"
  // v hlavní pracovní ploše (nikoli v AppBaru, nikoli v 4×7 rastru
  // klávesnice). Sdílí fixní řádek s přepínačem režimů, takže nepřidává
  // ŽÁDNÝ nový vertikální řádek a neubírá místo displeji ani klávesnici
  // (geometrie 4×7 rastru a všech režimů zůstává beze změny).
  // Volá existující [_showQuickMemoryDialog], jehož hlavní obsah je přímo
  // mřížka A..M (Paměť → A bez mezikroku).
  // A11y: vlastní Semantics label (mimo kontejner „Přepínač režimů"),
  // focus order displej → fraction → Paměť → režimy → klávesnice.
  // buildButton řeší dark mode, velké písmo (sysFactor clamp + noScaling
  // + FittedBox) i TalkBack/NVDA bez duplicitních oznámení.
  // Stojí PŘED scrollovatelnými chipy jako fixní prvek – chipe zůstává
  // horizontálně scrollovatelný i na úzkých displejích.
  Widget _buildMemoryAndModeRow() {
    final scale = _responsiveScale(context);
    return Row(
      children: [
        Container(
          margin: EdgeInsets.only(
            left: 4 * scale,
            top: 4 * scale,
            bottom: 4 * scale,
          ),
          child: SizedBox(
            key: const ValueKey('memory_entry_button'),
            height: 48 * scale,
            width: 132 * scale,
            child: buildButton(
              _l10n.sectionMemory,
              semanticLabel: _s(
                'Paměť, otevře paměťové proměnné A až M',
                'Memory, opens memory variables A to M',
              ),
              color: Colors.teal,
              onPressed: _showQuickMemoryDialog,
              expanded: false,
            ),
          ),
        ),
        Expanded(child: _buildModeSelector()),
      ],
    );
  }

  void _changeMode(CalculatorMode mode) {
    final bool isActualTransition = _currentMode != mode;
    final bool expressionWasCleared = display.isNotEmpty;
    setState(() {
      _currentMode = mode;
      display = '';
      _lastCalculatedExpression = '';
      _cursorPosition = 0;
      _scientificFunctionsPage = false;
      _scientificAnnouncementController.clear();
      // Rozpracované STO/RCL nesmí přežít změnu režimu: cílová proměnná
      // by se jinak vybrala v jiném kontextu, než kde byl záměr potvrzen.
      // Zrušení je tiché – změna režimu má vlastní hlasové potvrzení
      // a clear() flagy resetuje stejně.
      _isStoreMode = false;
      _isRecallMode = false;
      _timeDecimalMinutesEnabled = false;
    });
    _modeUsageCounts[mode.index]++;
    _totalModeSwitches++;
    _saveModeUsage();
    _maybeSuggestFavoriteMode();
    String speech = expressionWasCleared
        ? _s(
            'Rozepsaný výraz byl vymazán. ',
            'The unfinished expression was cleared. ',
          )
        : '';
    speech += _l10n.switchedToMode(_getModeSpeechName(mode));
    if (mode == CalculatorMode.electrician && isActualTransition) {
      speech += ' ${_electricianModeSelectionAnnouncement()}';
    }
    speech += _statsModeAnnouncement();
    _modeAnnouncementTimer?.cancel();
    // Při aktivní čtečce (TalkBack) publikujeme oznámení až po krátkém
    // ustálení stromu a dokončení klikací / selected události na čipu,
    // aby ji čtečka nezahodila nebo nepřerušila stavovou hláškou „Vybráno“.
    if (_isScreenReaderActive == true) {
      _modeAnnouncementTimer = Timer(const Duration(milliseconds: 150), () {
        if (!mounted || _currentMode != mode) return;
        unawaited(
          announceEvent(
            speech,
            category: SpeechCategory.navigation,
            interruptCurrentSpeech: true,
          ),
        );
      });
    } else {
      unawaited(
        announceEvent(
          speech,
          category: SpeechCategory.navigation,
          interruptCurrentSpeech: true,
        ),
      );
    }
  }

  String _electricianModeSelectionAnnouncement() {
    final name = _getElectricianCalculationName(
      _selectedElectricianCalculation,
    );
    if (_selectedElectricianCalculation == ElectricianCalculation.power) {
      final combo = _electricianPowerCombination;
      return combo == null
          ? _l10n.electricianModeCalculationNotSelected(_l10n.calcNamePower)
          : _l10n.electricianModeCalculationSelected(
              '${_l10n.calcNamePower}, ${_powerComboLabel(combo)}',
            );
    }
    if (_selectedElectricianCalculation == ElectricianCalculation.acPower) {
      final type = _electricianAcPowerType;
      return type == null
          ? _l10n.electricianModeCalculationNotSelected(
              _getButtonName('AC_PWR'),
            )
          : _l10n.electricianModeCalculationSelected(_acPowerTypeLabel(type));
    }
    if (_selectedElectricianCalculation == ElectricianCalculation.resistance) {
      final type = _electricianResistanceType;
      if (type == null) {
        return _l10n.electricianModeCalculationNotSelected(
          _l10n.calcNameResistance,
        );
      }
      return _l10n.electricianModeCalculationSelected(
        _resistanceTypeLabel(type),
      );
    }
    return _l10n.electricianModeCalculationSelected(name);
  }

  /// Výchozí volby pro novou relaci. Obnova historie tuto cestu nepoužívá.
  void _initializeDefaultElectricianSelections() {
    _electricianPowerCombination ??= _ElectricianPowerCombination.voltageCurrent;
    _electricianAcPowerType ??= _ElectricianAcPowerType.active;
    _electricianResistanceType ??= _ElectricianResistanceType.ohmLaw;
  }

  String _statsModeAnnouncement() {
    if (_currentMode != CalculatorMode.statistics) return '';
    if (!_hasStatsSet) {
      return '. ' +
          _s(
            'Zatím nemáte vytvořenou žádnou statistickou sadu. Vytvořte ji stisknutím tlačítka SETS.',
            'You have no statistical sets created yet. Create one by pressing the SETS button.',
          );
    } else if (_statsMemory.isEmpty) {
      final setName = _statsSets[_currentStatsSetIndex].name;
      return '. ' +
          _s(
            'Aktivní sada "$setName" je prázdná. Přidejte data pomocí tlačítka M plus.',
            'The active set "$setName" is empty. Add data using the M+ button.',
          );
    } else {
      final set = _statsSets[_currentStatsSetIndex];
      final count = _statsMemory.length;
      final countForm = _getStatsCountForm(count);
      final fieldsLabel = set.fieldNames
          .asMap()
          .entries
          .map((e) {
            final unitCode = e.key < set.fieldUnits.length
                ? set.fieldUnits[e.key]
                : null;
            return unitCode != null
                ? '${e.value}, ${_getUnitSpeech(unitCode)}'
                : e.value;
          })
          .join(', ');
      return '. ' +
          _s(
            'Aktivní sada "${set.name}" obsahuje $count $countForm. Pole: $fieldsLabel.',
            'The active set "${set.name}" contains $count $countForm. Fields: $fieldsLabel.',
          );
    }
  }

  void _cycleMode(int direction) {
    final values = CalculatorMode.values;
    final currentIndex = values.indexOf(_currentMode);
    final newIndex = (currentIndex + direction) % values.length;
    _changeMode(values[newIndex]);
  }

  void _maybeSuggestFavoriteMode() {
    if (!mounted || _totalModeSwitches < 20) {
      return;
    }

    int topIndex = 0;
    for (var i = 1; i < _modeUsageCounts.length; i++) {
      if (_modeUsageCounts[i] > _modeUsageCounts[topIndex]) {
        topIndex = i;
      }
    }

    final topCount = _modeUsageCounts[topIndex];
    if (topIndex == _defaultMode.index || topCount <= 0) {
      return;
    }

    final sortedCounts = List<int>.from(_modeUsageCounts)
      ..sort((a, b) => b.compareTo(a));
    final secondCount = sortedCounts.length > 1 ? sortedCounts[1] : 0;

    final clearlyAhead =
        topCount >= (_totalModeSwitches * 0.4) && topCount >= secondCount * 2;

    if (!clearlyAhead || _lastSuggestedMode == topIndex) {
      return;
    }

    _showFavoriteModeSuggestionDialog(CalculatorMode.values[topIndex]);
  }

  void _showFavoriteModeSuggestionDialog(CalculatorMode mode) {
    final modeName = _getModeName(mode);
    _saveSuggestedMode(mode.index);
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Nejpoužívanější režim', 'Most used mode'),
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        semanticLabel: _s('Nejpoužívanější režim', 'Most used mode'),
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(_s('Nejpoužívanější režim', 'Most used mode')),
        ),
        content: Text(
          _s(
            'Nejvíce používáte režim $modeName.\nChcete ho nastavit jako výchozí režim po spuštění?',
            'You most often use the $modeName.\nDo you want to set it as the default mode on startup?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _saveSuggestedMode(mode.index);
            },
            child: Text(_s('Ne', 'No')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _setDefaultMode(mode);
              speak(
                _s(
                  'Výchozí režim nastaven na $modeName',
                  'Default mode set to $modeName',
                ),
              );
            },
            child: Text(_s('Ano, nastavit', 'Yes, set it')),
          ),
        ],
      ),
    );
  }

  Future<void> _loadGlobalSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final savedThemeIndex = prefs.getInt('themeMode');
    final loadedThemeMode =
        savedThemeIndex != null &&
            savedThemeIndex >= 0 &&
            savedThemeIndex < ThemeMode.values.length
        ? ThemeMode.values[savedThemeIndex]
        : widget.themeMode;
    final savedGlobalJson = prefs.getString('globalSettingsV3');
    if (savedGlobalJson != null) {
      try {
        final decoded = jsonDecode(savedGlobalJson);
        if (decoded is! Map) {
          throw const FormatException('Global settings must be an object.');
        }
        _globalSettings = GlobalSettings.fromJson(
          Map<String, dynamic>.from(decoded),
          fallbackThemeMode: loadedThemeMode,
        );
        _globalSettingsReady = true;
      } on FormatException catch (error) {
        debugPrint('Invalid saved global settings: $error');
      } on TypeError catch (error) {
        debugPrint('Invalid saved global settings: $error');
      }
    } else {
      _globalSettings = GlobalSettings.defaults(themeMode: loadedThemeMode)
          .copyWith(
            resultDisplayMode: _resultDisplayModeFromString(
              prefs.getString('resultDisplayMode'),
            ),
            announceFractionAvailability:
                prefs.getBool('announceFractionAvailability') ?? true,
          );
    }
    _selectedElectricianCalculation =
        _globalSettings.defaultElectricianCalculation;
    _initializeDefaultElectricianSelections();
    setState(() {
      _isDegreeMode = prefs.getBool('isDegreeMode') ?? true;
      final savedDefaultMode = prefs.getInt('defaultMode');
      if (savedDefaultMode != null &&
          savedDefaultMode >= 0 &&
          savedDefaultMode < CalculatorMode.values.length) {
        _defaultMode = CalculatorMode.values[savedDefaultMode];
        _currentMode = _defaultMode;
      }
      final savedUsageJson = prefs.getString('modeUsageCounts');
      if (savedUsageJson != null) {
        try {
          final counts = (jsonDecode(savedUsageJson) as List<dynamic>)
              .map((e) => e is int ? e : int.tryParse('$e') ?? 0)
              .toList();
          while (counts.length < CalculatorMode.values.length) {
            counts.add(0);
          }
          _modeUsageCounts = List<int>.from(
            counts.sublist(0, CalculatorMode.values.length),
          );
        } catch (e) {
          _modeUsageCounts = List<int>.filled(CalculatorMode.values.length, 0);
        }
      }
      _totalModeSwitches = _modeUsageCounts.fold(0, (a, b) => a + b);
      _lastSeenNewsVersion = prefs.getString('lastSeenNewsVersion');
      final savedSuggestedMode = prefs.getInt('lastSuggestedMode');
      if (savedSuggestedMode != null &&
          savedSuggestedMode >= 0 &&
          savedSuggestedMode < CalculatorMode.values.length) {
        _lastSuggestedMode = savedSuggestedMode;
      }
      _devModeEnabled = prefs.getBool('devModeEnabled') ?? false;
      _devAutoDiagnosticEnabled =
          prefs.getBool('devAutoDiagnosticEnabled') ?? false;
      _devDiagnosticDurationMs =
          (prefs.getInt('devDiagnosticDurationMs') ?? 700).clamp(200, 3000);
      _devPinCode = prefs.getString('devPinCode');
      // Pořadí statistického souhrnu
      final orderList = prefs.getStringList('statsSummaryOrder');
      if (orderList != null && orderList.isNotEmpty) {
        final parsed = <StatsSummarySection>[];
        for (final s in orderList) {
          for (final v in StatsSummarySection.values) {
            if (v.name == s) {
              parsed.add(v);
              break;
            }
          }
        }
        if (parsed.length == StatsSummarySection.values.length &&
            parsed.toSet().length == parsed.length) {
          _statsSummaryOrder = parsed;
        }
      }
      // Pořadí položek uvnitř Vypočtené statistiky
      final computedOrderList = prefs.getStringList('statsComputedOrder');
      if (computedOrderList != null && computedOrderList.isNotEmpty) {
        final parsed = <StatsComputedItem>[];
        for (final s in computedOrderList) {
          for (final v in StatsComputedItem.values) {
            if (v.name == s) {
              parsed.add(v);
              break;
            }
          }
        }
        // Stará 10položková konfigurace zůstane platná: zachová se
        // uživatelské pořadí, odstraní se duplicity a chybějící vážené
        // položky se připojí na konec.
        if (parsed.isNotEmpty) {
          _statsComputedOrder = normalizeStatsComputedOrder(parsed);
        }
      }
      final statsDisplayJson = prefs.getString('statsDisplayConfig');
      if (statsDisplayJson == null) {
        final hasLegacyStatsPreferences =
            prefs.containsKey('statsComputedOrder') ||
            prefs.containsKey('statsSummaryOrder');
        if (!hasLegacyStatsPreferences) {
          _statsDisplayConfig = StatsDisplayConfig.defaults();
        } else {
          const legacyItems = {
            StatsComputedItem.mean,
            StatsComputedItem.sum,
            StatsComputedItem.variance,
            StatsComputedItem.sd,
            StatsComputedItem.median,
            StatsComputedItem.min,
            StatsComputedItem.max,
            StatsComputedItem.mode,
            StatsComputedItem.cv,
            StatsComputedItem.wmean,
            StatsComputedItem.wvar,
            StatsComputedItem.wsd,
            StatsComputedItem.wcv,
          };
          _statsDisplayConfig = StatsDisplayConfig(
            preset: StatsDisplayPreset.custom,
            customShowN: true,
            customVisibleItems: legacyItems,
            percentiles: const [],
            order: [
              for (final item in _statsComputedOrder)
                StatsOrderEntry.fixed(item),
            ],
          );
        }
      } else {
        try {
          final decoded = jsonDecode(statsDisplayJson);
          if (decoded is! Map) {
            throw const FormatException(
              'Statistics display settings must be an object.',
            );
          }
          _statsDisplayConfig = StatsDisplayConfig.fromJson(
            Map<String, dynamic>.from(decoded),
          );
          _statsComputedOrder = normalizeStatsComputedOrder(
            _statsDisplayConfig.order
                .where((entry) => entry.fixedItem != null)
                .map((entry) => entry.fixedItem!),
          );
        } on FormatException catch (error) {
          debugPrint('Invalid saved statistics display settings: $error');
        } on TypeError catch (error) {
          debugPrint('Invalid saved statistics display settings: $error');
        }
      }
      // Měna
      final currencyJson = prefs.getString('currencyRates');
      if (currencyJson != null) {
        try {
          final Map<String, dynamic> decoded =
              jsonDecode(currencyJson) as Map<String, dynamic>;
          final map = <String, double>{};
          decoded.forEach((k, v) => map[k] = (v as num).toDouble());
          if (map.containsKey('CZK')) _currencyRates = map;
        } catch (_) {}
      }
      _globalResultNotationPreference = _resultNotationPreferenceFromString(
        prefs.getString('resultNotationPreference'),
      );
      _historyExactFormat = _historyExactFormatFromString(
        prefs.getString('historyExactFormat'),
      );
      final savedQuickAccess = prefs.getStringList('quickAccessFunctions');
      if (savedQuickAccess != null) {
        _quickAccessFunctions = savedQuickAccess
            .where(_quickAccessCandidates.contains)
            .toSet()
            .toList();
      }
      _currencyFrom = prefs.getString('currencyFrom') ?? 'CZK';
      _currencyTo = prefs.getString('currencyTo') ?? 'EUR';
      if (!_currencyRates.containsKey(_currencyFrom)) _currencyFrom = 'CZK';
      if (!_currencyRates.containsKey(_currencyTo)) _currencyTo = 'EUR';
      final currencyDateStr = prefs.getString('currencyLastUpdate');
      if (currencyDateStr != null)
        _currencyLastUpdate = DateTime.tryParse(currencyDateStr);
    });
    _dialogFontScaleNotifier.value = _dialogFontScale;
    try {
      await tts.setQueueMode(0);
    } catch (e) {
      debugPrint('TTS setQueueMode Error: $e');
    }
    if (mounted) _maybeRunDevAutodiagnostics();
  }

  Future<void> _saveGlobalSettings() async {
    // Snapshot zachycený synchronně při vstupu; zápis globalSettingsV3 jde
    // přes stejnou serializační frontu jako _updateGlobalSettings, aby se
    // souběžné zápisy nemohly proplétat ani přepsat novější volbu starší.
    final globalSnapshot = _globalSettings;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDegreeMode', _isDegreeMode);
    await _enqueueGlobalSettingsWrite(globalSnapshot, globalSnapshot);
    await prefs.setString(
      'resultNotationPreference',
      _resultNotationPreferenceToString(_globalResultNotationPreference),
    );
    await prefs.setString(
      'historyExactFormat',
      _historyExactFormatToString(_historyExactFormat),
    );
    await prefs.setInt('defaultMode', _defaultMode.index);
    await prefs.setBool('devModeEnabled', _devModeEnabled);
    await prefs.setBool('devAutoDiagnosticEnabled', _devAutoDiagnosticEnabled);
    await prefs.setInt('devDiagnosticDurationMs', _devDiagnosticDurationMs);
    if (_devPinCode != null) {
      await prefs.setString('devPinCode', _devPinCode!);
    } else {
      await prefs.remove('devPinCode');
    }
    await prefs.setString('currencyRates', jsonEncode(_currencyRates));
    await prefs.setString('currencyFrom', _currencyFrom);
    await prefs.setString('currencyTo', _currencyTo);
    if (_currencyLastUpdate != null) {
      await prefs.setString(
        'currencyLastUpdate',
        _currencyLastUpdate!.toIso8601String(),
      );
    }
    await prefs.setStringList(
      'statsSummaryOrder',
      _statsSummaryOrder.map((e) => e.name).toList(),
    );
    await prefs.setStringList(
      'statsComputedOrder',
      _statsComputedOrder.map((e) => e.name).toList(),
    );
    await prefs.setString(
      'statsDisplayConfig',
      jsonEncode(_statsDisplayConfig.toJson()),
    );
  }

  // Drží alias pro staré volání – nyní ukládá jen globál (per-profile už řeší _saveProfilesV2).
  // Rychlé toggly mimo Apply: vědomě neblokují UI, Apply/commit cesty
  // vždy awaitují _saveGlobalSettings()/persistCanonicalContract přímo.
  void _saveSettings() {
    unawaited(_saveGlobalSettings());
  }

  /// Lokalizovaný zobrazovaný název profilu (built-in via l10n, custom via name)
  String _displayProfileName(AccessibilityProfile p) {
    if (p.isBuiltIn) {
      switch (p.id) {
        case 'standard':
          return _l10n.profileStandard;
        case 'blind':
          return _l10n.profileBlind;
        case 'lowvision':
          return _l10n.profileLowVision;
      }
    }
    return p.name;
  }

  /// Lokalizovaný název profilu přístupnosti (legacy).
  String _accessibilityProfileName(AccessibilityType profile) {
    switch (profile) {
      case AccessibilityType.blind:
        return _l10n.profileBlind;
      case AccessibilityType.visuallyImpaired:
        return _l10n.profileLowVision;
      case AccessibilityType.none:
        return _l10n.profileLowVision;
    }
  }

  /// Jediný zdroj výchozích profilů přístupnosti.
  /// Vyžaduje dostupné `_l10n` (tj. kontext s lokalizací).
  List<AccessibilityProfile> _defaultAccessibilityProfiles() {
    return [
      AccessibilityProfile(
        id: 'standard',
        name: _l10n.profileStandard,
        isBuiltIn: true,
        settings: AccessibilitySettings.defaultsStandard(),
      ),
      AccessibilityProfile(
        id: 'blind',
        name: _l10n.profileBlind,
        isBuiltIn: true,
        settings: AccessibilitySettings.defaultsBlind(),
      ),
      AccessibilityProfile(
        id: 'lowvision',
        name: _l10n.profileLowVision,
        isBuiltIn: true,
        settings: AccessibilitySettings.defaultsLowVision(),
      ),
    ];
  }

  /// Syntetický nouzový profil pro situace, kdy ještě není dostupné ani
  /// `_l10n` (např. úplně první build). Nikdy nevyhodí výjimku.
  AccessibilityProfile _fallbackStandardProfile() {
    String name;
    try {
      name = _l10n.profileStandard;
    } catch (_) {
      name = _isEnglish() ? 'Standard' : 'Standardní';
    }
    return AccessibilityProfile(
      id: 'standard',
      name: name,
      isBuiltIn: true,
      settings: AccessibilitySettings.defaultsStandard(),
    );
  }

  /// Bezpečný seznam profilů pro vykreslení dialogu.
  /// Když `_profiles` ještě nejsou načtené nebo jsou prázdné,
  /// vrátí výchozí profily — nikdy prázdný seznam.
  List<AccessibilityProfile> get _effectiveProfiles {
    if (_profiles.isNotEmpty) return _profiles;
    try {
      final defaults = _defaultAccessibilityProfiles();
      if (defaults.isNotEmpty) return defaults;
    } catch (_) {}
    return [_fallbackStandardProfile()];
  }

  Future<bool> _saveProfilesV2() async {
    if (CalculatorScreen.mockSaveProfilesErrorForTest != null) {
      return await CalculatorScreen.mockSaveProfilesErrorForTest!();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final profilesJson = jsonEncode(
        _profiles.map((p) => p.toJson()).toList(),
      );
      final res1 = await prefs.setString(
        'accessibility_profiles_v2',
        profilesJson,
      );
      final res2 = await prefs.setString('activeProfileId', _activeProfileId);
      return res1 && res2;
    } catch (_) {
      return false;
    }
  }

  Future<void> _saveActiveProfileId() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('activeProfileId', _activeProfileId);
  }

  Future<void> _loadProfilesV2() async {
    List<AccessibilityProfile>? loaded;
    String? loadedActiveId;
    String? jsonStr;
    try {
      final prefs = await SharedPreferences.getInstance();
      jsonStr = prefs.getString('accessibility_profiles_v2');
      loadedActiveId = prefs.getString('activeProfileId');
      if (jsonStr != null) {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          final parsed = <AccessibilityProfile>[];
          for (final item in decoded) {
            try {
              final map = item is Map<String, dynamic>
                  ? item
                  : item is Map
                  ? Map<String, dynamic>.from(item)
                  : null;
              if (map == null) continue;
              final profile = AccessibilityProfile.fromJson(map);
              if (profile.id.isEmpty) continue;
              // ensure built-in flag for known ids
              final isBuiltIn =
                  profile.id == 'standard' ||
                  profile.id == 'blind' ||
                  profile.id == 'lowvision';
              parsed.add(
                AccessibilityProfile(
                  id: profile.id,
                  name: profile.name,
                  isBuiltIn: isBuiltIn ? true : profile.isBuiltIn,
                  settings: profile.settings,
                ),
              );
            } catch (_) {
              continue;
            }
          }
          if (parsed.isNotEmpty) loaded = parsed;
        }
      }
    } catch (_) {
      loaded = null;
    }
    if (loaded != null && loaded.isNotEmpty) {
      _profiles = loaded;
      if (loadedActiveId != null && loaded.any((p) => p.id == loadedActiveId)) {
        _activeProfileId = loadedActiveId;
      } else if (!_profiles.any((p) => p.id == _activeProfileId)) {
        _activeProfileId = _profiles.first.id;
      }
    } else {
      try {
        _profiles = _defaultAccessibilityProfiles();
      } catch (_) {
        _profiles = [_fallbackStandardProfile()];
      }
      _activeProfileId = _profiles.first.id;
      if (jsonStr == null) {
        try {
          await _saveProfilesV2();
        } catch (_) {}
      }
    }
    final migrationSucceeded = await _migrateGlobalSettingsFromLegacyProfile(
      jsonStr,
      loadedActiveId,
    );
    if (migrationSucceeded && loaded == null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        const oldKeys = [
          'accessibilityType',
          'keyboardFontScale',
          'fontSizeMultiplier',
          'dotMatrixZoom',
          'resultZoom',
          'thousandGroupGap',
          'overlineThickness',
          'overlineHeight',
          'alignInputLeft',
          'dialogFontScale',
          'usePeriodicNotation',
          'useSixteenSegment',
          'announceExpression',
          'readStatsMemoryValues',
          'autoReadStatsSummary',
          'showStatsNavigationHint',
          'screenReaderModeState',
          'dialogSize',
          'inverseFormatPreference',
          'accessibility_profiles',
        ];
        for (final key in oldKeys) {
          await prefs.remove(key);
        }
      } catch (error) {
        debugPrint('Legacy profile cleanup failed: $error');
      }
    }
    _profilesLoaded = migrationSucceeded;
    if (_globalSettingsReady) {}
    _applyActiveProfileToState();
    if (mounted) setState(() {});
    // aplikovat TTS
    try {
      final s = _globalSettings;
      await tts.setSpeechRate(s.speechRate);
      await tts.setVolume(s.speechVolume);
      if (!Platform.isWindows && s.ttsEngine != null) {
        await tts.setEngine(s.ttsEngine!);
      }
      if (s.ttsVoice != null) {
        await tts.setVoice(s.ttsVoice!);
      } else {
        tts.clearVoice();
      }
      await tts.setQueueMode(0);
    } catch (e) {
      debugPrint('TTS apply after load Error: $e');
    }
  }

  Future<bool> _migrateGlobalSettingsFromLegacyProfile(
    String? profilesJson,
    String? savedActiveId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    const snapshotKey = 'globalSettingsMigrationSnapshotV1';
    const migratedKey = 'globalSettingsMigratedV3';
    const settingsKey = 'globalSettingsV3';

    if (prefs.getBool(migratedKey) == true) {
      if (prefs.getString(settingsKey) == null) {
        debugPrint('Global settings migration marker exists without settings.');
        _globalSettingsReady = false;
        return false;
      }
      return true;
    }

    try {
      final currentSettings = prefs.getString(settingsKey);
      if (currentSettings != null) {
        final decoded = jsonDecode(currentSettings);
        if (decoded is! Map) {
          throw const FormatException('Global settings must be an object.');
        }
        final current = Map<String, dynamic>.from(decoded);
        _validateGlobalSettingsSnapshot(current);
        if (!await prefs.setBool(migratedKey, true)) {
          throw StateError(
            'Unable to mark global settings migration complete.',
          );
        }
        await prefs.remove(snapshotKey);
        _globalSettings = GlobalSettings.fromJson(
          current,
          fallbackThemeMode: widget.themeMode,
        );
        _globalSettingsReady = true;
        return true;
      }

      String snapshotJson;
      final savedSnapshot = prefs.getString(snapshotKey);
      if (savedSnapshot != null) {
        snapshotJson = savedSnapshot;
      } else {
        final legacy = GlobalSettings.defaults(
          themeMode: widget.themeMode,
        ).toJson();
        if (profilesJson != null) {
          final decoded = jsonDecode(profilesJson);
          if (decoded is! List) {
            throw const FormatException('Legacy profiles must be a list.');
          }
          final profileMaps = decoded
              .whereType<Map>()
              .map((profile) => Map<String, dynamic>.from(profile))
              .toList();
          final requestedId = savedActiveId ?? _activeProfileId;
          final selected = profileMaps.where((p) => p['id'] == requestedId);
          final profile = selected.isNotEmpty
              ? selected.first
              : profileMaps.firstWhere(
                  (p) => p['id'] == _activeProfileId,
                  orElse: () => profileMaps.isEmpty
                      ? <String, dynamic>{}
                      : profileMaps.first,
                );
          final oldSettings = profile['settings'];
          if (oldSettings is Map) {
            final old = Map<String, dynamic>.from(oldSettings);
            for (final key in [
              'screenReaderMode',
              'ttsEnabled',
              'speechRate',
              'speechVolume',
              'ttsEngine',
              'ttsVoice',
              'ttsVoiceName',
              'resultDisplayMode',
              'announceFractionAvailability',
            ]) {
              if (old.containsKey(key)) legacy[key] = old[key];
            }
          }
        } else if (savedActiveId != null) {
          throw const FormatException('Legacy profiles could not be read.');
        }

        if (legacy['screenReaderMode'] is int) {
          final index = legacy['screenReaderMode'] as int;
          if (index < 0 || index >= ScreenReaderMode.values.length) {
            throw const FormatException('Invalid legacy screen reader mode.');
          }
          legacy['screenReaderMode'] = ScreenReaderMode.values[index].name;
        }
        if (legacy['resultDisplayMode'] is int) {
          final index = legacy['resultDisplayMode'] as int;
          if (index < 0 || index >= ResultDisplayMode.values.length) {
            throw const FormatException('Invalid legacy result display mode.');
          }
          legacy['resultDisplayMode'] = ResultDisplayMode.values[index].name;
        }
        if (prefs.containsKey('screenReaderMode')) {
          final value = prefs.get('screenReaderMode');
          if (value is int &&
              value >= 0 &&
              value < ScreenReaderMode.values.length) {
            legacy['screenReaderMode'] = ScreenReaderMode.values[value].name;
          } else if (value is String) {
            legacy['screenReaderMode'] = value;
          } else {
            throw const FormatException('Invalid saved screen reader mode.');
          }
        }
        for (final key in [
          'ttsEnabled',
          'speechRate',
          'speechVolume',
          'ttsEngine',
          'ttsVoice',
          'ttsVoiceName',
          'resultDisplayMode',
          'announceFractionAvailability',
        ]) {
          if (prefs.containsKey(key)) legacy[key] = prefs.get(key);
        }
        if (legacy['resultDisplayMode'] is String) {
          final value = legacy['resultDisplayMode'] as String;
          if (!{'segment', 'text', 'auto'}.contains(value)) {
            throw const FormatException('Invalid saved result display mode.');
          }
        } else if (legacy['resultDisplayMode'] is int) {
          final index = legacy['resultDisplayMode'] as int;
          if (index < 0 || index >= ResultDisplayMode.values.length) {
            throw const FormatException('Invalid saved result display mode.');
          }
          legacy['resultDisplayMode'] = ResultDisplayMode.values[index].name;
        }

        _validateGlobalSettingsSnapshot(legacy);
        legacy.remove('themeMode');
        snapshotJson = jsonEncode(legacy);
        if (!await prefs.setString(snapshotKey, snapshotJson)) {
          throw StateError(
            'Unable to persist global settings migration snapshot.',
          );
        }
      }

      final decodedSnapshot = jsonDecode(snapshotJson);
      if (decodedSnapshot is! Map) {
        throw const FormatException(
          'Global settings snapshot must be an object.',
        );
      }
      final snapshot = Map<String, dynamic>.from(decodedSnapshot);
      _validateGlobalSettingsSnapshot(snapshot);
      if (prefs.getString(settingsKey) == null &&
          !await prefs.setString(settingsKey, jsonEncode(snapshot))) {
        throw StateError('Unable to persist migrated global settings.');
      }

      final persisted = prefs.getString(settingsKey);
      if (persisted == null) {
        throw StateError('Migrated global settings are missing.');
      }
      final persistedJson = jsonDecode(persisted);
      if (persistedJson is! Map) {
        throw const FormatException(
          'Persisted global settings must be an object.',
        );
      }
      final persistedMap = Map<String, dynamic>.from(persistedJson);
      _validateGlobalSettingsSnapshot(persistedMap);
      if (!await prefs.setBool(migratedKey, true)) {
        throw StateError('Unable to mark global settings migration complete.');
      }
      await prefs.remove(snapshotKey);
      _globalSettings = GlobalSettings.fromJson(
        persistedMap,
        fallbackThemeMode: widget.themeMode,
      );
      _globalSettingsReady = true;
      return true;
    } on FormatException catch (error) {
      debugPrint('Global settings migration paused: $error');
    } on TypeError catch (error) {
      debugPrint('Global settings migration paused: $error');
    } catch (error) {
      debugPrint('Global settings migration failed: $error');
    }
    _globalSettingsReady = false;
    return false;
  }

  void _validateGlobalSettingsSnapshot(Map<String, dynamic> value) {
    for (final key in [
      'screenReaderMode',
      'ttsEnabled',
      'speechRate',
      'speechVolume',
      'ttsEngine',
      'ttsVoice',
      'ttsVoiceName',
      'resultDisplayMode',
      'announceFractionAvailability',
    ]) {
      if (!value.containsKey(key)) {
        throw FormatException('Missing $key in global settings snapshot.');
      }
    }
    if (!{'auto', 'on', 'off'}.contains(value['screenReaderMode']) ||
        value['ttsEnabled'] is! bool ||
        value['speechRate'] is! num ||
        !(value['speechRate'] as num).toDouble().isFinite ||
        (value['speechRate'] as num) < 0.1 ||
        (value['speechRate'] as num) > 1.0 ||
        value['speechVolume'] is! num ||
        !(value['speechVolume'] as num).toDouble().isFinite ||
        (value['speechVolume'] as num) < 0.0 ||
        (value['speechVolume'] as num) > 1.0 ||
        (value['ttsEngine'] != null && value['ttsEngine'] is! String) ||
        (value['ttsVoiceName'] != null && value['ttsVoiceName'] is! String) ||
        !{'segment', 'text', 'auto'}.contains(value['resultDisplayMode']) ||
        value['announceFractionAvailability'] is! bool) {
      throw const FormatException(
        'Invalid global settings migration snapshot.',
      );
    }
    final voice = value['ttsVoice'];
    if (voice != null &&
        (voice is! Map ||
            voice['name'] is! String ||
            (voice['name'] as String).isEmpty ||
            voice['locale'] is! String ||
            (voice['locale'] as String).isEmpty)) {
      throw const FormatException('Invalid voice in global settings snapshot.');
    }
  }

  Future<void> applyAccessibilityProfile(
    AccessibilityProfile profile, {
    String? announcement,
  }) async {
    if (!_globalSettingsReady) {
      _showAccessibleSnackBar(
        _s(
          'Globální nastavení se ještě obnovují. Zkuste to znovu později.',
          'Global settings are still being restored. Try again later.',
        ),
      );
      return;
    }
    if (!_profiles.any((p) => p.id == profile.id)) {
      debugPrint('applyAccessibilityProfile: id not found: ${profile.id}');
      _showAccessibleSnackBar(
        _s(
          'Aktivace selhala – profil neexistuje.',
          'Activation failed – profile does not exist.',
        ),
      );
      return;
    }
    setState(() {
      _activeProfileId = profile.id;
    });
    _applyActiveProfileToState();
    await _saveActiveProfileId();
    if (announcement != null && announcement.isNotEmpty && mounted) {
      // R9: oznamuje pouze SnackBar jednotným kanálem
      // (dříve speak(force) + announce = duplicita při SR).
      _showAccessibleSnackBar(announcement);
    }
    if (mounted) setState(() {});
  }

  void _showProfilePreviewDialog(AccessibilityProfile profile) {
    showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.previewSettings,
      builder: (ctx) => AlertDialog(
        semanticLabel: _l10n.previewSettings,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(header: true, child: Text(_l10n.previewSettings)),
        content: Text(
          'Profil: ${profile.name}\n\n' +
              _s('Použít profil?', 'Apply profile?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              applyAccessibilityProfile(
                profile,
                announcement: _l10n.profileChangedTo(profile.name),
              );
            },
            child: Text(_l10n.confirmAction),
          ),
        ],
      ),
    );
  }

  void _showSaveProfileDialog() {
    // legacy – drženo pro zpětnou kompatibilitu, nyní se ukládá automaticky per-profile
    showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.saveSettingsToProfile,
      builder: (ctx) => AlertDialog(
        semanticLabel: _l10n.saveSettingsToProfile,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(_l10n.saveSettingsToProfile),
        ),
        content: Text(
          _s(
            'Nastavení se nyní ukládá automaticky pro každý profil zvlášť.',
            'Settings are now saved automatically per profile.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_l10n.close),
          ),
        ],
      ),
    );
  }

  void _showCreateProfileDialog() {
    final nameCtrl = TextEditingController();
    String baseId = _activeProfileId;
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Nový profil', 'New profile'),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sCtx, setLocal) {
            return AlertDialog(
              semanticLabel: _s('Nový profil', 'New profile'),
              scrollable: false,
              insetPadding: _dialogInsetPadding(),
              title: Semantics(
                header: true,
                child: Text(_s('Nový profil', 'New profile')),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      label: _s('Název nového profilu', 'New profile name'),
                      child: TextField(
                        controller: nameCtrl,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: _s('Název', 'Name'),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      label: _s('Základní profil pro kopii', 'Base profile'),
                      child: DropdownButtonFormField<String>(
                        value: baseId,
                        decoration: InputDecoration(
                          labelText: _s('Vycházet z', 'Base on'),
                        ),
                        items: _effectiveProfiles
                            .map(
                              (p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(_displayProfileName(p)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setLocal(() => baseId = v);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(_l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) {
                      speak(_s('Zadejte název profilu', 'Enter profile name'));
                      return;
                    }
                    if (_profiles.any(
                      (p) => p.name.toLowerCase() == name.toLowerCase(),
                    )) {
                      speak(
                        _s(
                          'Profil s tímto názvem již existuje',
                          'Profile with this name already exists',
                        ),
                      );
                      return;
                    }
                    final base = _profiles.firstWhere(
                      (p) => p.id == baseId,
                      orElse: () => _getActiveAccessibilityProfile(),
                    );
                    final newProfile = AccessibilityProfile(
                      id: 'custom_${DateTime.now().microsecondsSinceEpoch}_${name.hashCode.abs()}',
                      name: name,
                      isBuiltIn: false,
                      settings: base.settings.copyWith(),
                    );
                    setState(() {
                      _profiles.add(newProfile);
                      _activeProfileId = newProfile.id;
                    });
                    _applyActiveProfileToState();
                    _saveProfilesV2();
                    Navigator.pop(ctx);
                    // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
                    _showAccessibleSnackBar(
                      _s('Profil $name vytvořen', 'Profile $name created'),
                    );
                  },
                  child: Text(_s('Vytvořit', 'Create')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Legacy wrappers – deprecated, delegují na per-ID varianty
  @Deprecated('Use _showRenameProfileDialogForId instead')
  void _showRenameProfileDialog() {
    _showRenameProfileDialogForId(_activeProfileId);
  }

  @Deprecated('Use _confirmResetProfileForId instead')
  void _confirmResetActiveProfile(BuildContext dialogContext) {
    _confirmResetProfileForId(dialogContext, _activeProfileId);
  }

  @Deprecated('Use resetProfile instead')
  void _resetActiveProfile() {
    final active = _getActiveAccessibilityProfile();
    resetProfile(active.id);
    final name = _displayProfileName(active);
    // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
    _showAccessibleSnackBar(_s('Profil $name obnoven', 'Profile $name reset'));
  }

  @Deprecated('Use _confirmDeleteProfileForId instead')
  void _confirmDeleteActiveProfile(BuildContext dialogContext) {
    _confirmDeleteProfileForId(
      dialogContext,
      _activeProfileId,
      parentDialogContext: dialogContext,
    );
  }

  // Nové: operace nad libovolným id (výběr ≠ aktivace)
  void _confirmResetProfileForId(BuildContext dialogContext, String id) {
    final profile = _profiles.firstWhere(
      (p) => p.id == id,
      orElse: () => _getActiveAccessibilityProfile(),
    );
    final displayName = _displayProfileName(profile);
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Obnovit výchozí', 'Reset'),
      builder: (ctx) => AlertDialog(
        semanticLabel: _s('Obnovit výchozí', 'Reset'),
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(_s('Obnovit výchozí', 'Reset')),
        ),
        content: Text(
          _s(
            'Opravdu obnovit profil $displayName na výchozí hodnoty?',
            'Reset profile $displayName to defaults?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              resetProfile(id);
              if (mounted) setState(() {});
            },
            child: Text(_s('Obnovit', 'Reset')),
          ),
        ],
      ),
    );
  }

  void _showRenameProfileDialogForId(String id) {
    final profile = _profiles.firstWhere(
      (p) => p.id == id,
      orElse: () => _getActiveAccessibilityProfile(),
    );
    if (profile.isBuiltIn) return;
    final ctrl = TextEditingController(text: profile.name);
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Přejmenovat profil', 'Rename profile'),
      builder: (ctx) => AlertDialog(
        semanticLabel: _s('Přejmenovat profil', 'Rename profile'),
        scrollable: false,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(_s('Přejmenovat profil', 'Rename profile')),
        ),
        content: SingleChildScrollView(
          child: Semantics(
            label: _s('Nový název profilu', 'New profile name'),
            child: TextField(
              controller: ctrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: _s('Název', 'Name'),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final newName = ctrl.text.trim();
              if (newName.isEmpty) return;
              renameProfile(id, newName);
              Navigator.pop(ctx);
              speak(
                _s(
                  'Profil přejmenován na $newName',
                  'Profile renamed to $newName',
                ),
              );
            },
            child: Text(_l10n.confirmAction),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteProfileForId(
    BuildContext dialogContext,
    String id, {
    required BuildContext parentDialogContext,
  }) {
    final profile = _profiles.firstWhere(
      (p) => p.id == id,
      orElse: () => _getActiveAccessibilityProfile(),
    );
    if (profile.isBuiltIn) return;
    final name = _displayProfileName(profile);
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Smazat profil', 'Delete profile'),
      builder: (ctx) => AlertDialog(
        semanticLabel: _s('Smazat profil', 'Delete profile'),
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(_s('Smazat profil', 'Delete profile')),
        ),
        content: Text(
          _s('Opravdu smazat profil $name?', 'Really delete profile $name?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(parentDialogContext);
              _deleteProfile(id);
            },
            child: Text(_s('Smazat', 'Delete')),
          ),
        ],
      ),
    );
  }

  void _deleteProfile(String id) {
    final idx = _profiles.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    if (_profiles[idx].isBuiltIn) return;
    final wasActive = _activeProfileId == id;
    setState(() {
      _profiles.removeAt(idx);
      if (wasActive) {
        _activeProfileId = 'standard';
        _applyActiveProfileToState();
      }
    });
    _saveProfilesV2();
    speak(_s('Profil smazán', 'Profile deleted'));
  }

  void _setDefaultMode(CalculatorMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('defaultMode', mode.index);
    setState(() => _defaultMode = mode);
  }

  Future<void> _saveModeUsage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('modeUsageCounts', jsonEncode(_modeUsageCounts));
  }

  Future<void> _markNewsSeen(String version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lastSeenNewsVersion', version);
    _lastSeenNewsVersion = version;
  }

  Future<void> _saveSuggestedMode(int modeIndex) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('lastSuggestedMode', modeIndex);
    _lastSuggestedMode = modeIndex;
  }

  void _saveInversePreference(int val) async {
    updateActiveAccessibilitySettings(
      (s) => s.copyWith(inverseFormatPreference: val),
    );
  }

  Widget _wrapWithDialogFontScale(BuildContext ctx, Widget dialog) {
    // Okamžitý náhled: sleduje _dialogFontScaleNotifier, aby se otevřený dialog překreslil živě
    return ValueListenableBuilder<double>(
      valueListenable: _dialogFontScaleNotifier,
      builder: (context, scaleValue, _) {
        final sys = MediaQuery.textScalerOf(ctx);
        final sysFactor = sys.scale(1.0);
        final combined = (sysFactor * scaleValue).clamp(0.5, 3.5);
        final scaled = MediaQuery(
          data: MediaQuery.of(
            ctx,
          ).copyWith(textScaler: TextScaler.linear(combined)),
          child: dialog,
        );
        if (_dialogSize == DialogSize.fullscreen) {
          // Záměrně BEZ Dialog.fullscreen: vnořený Dialog v Dialogu by
          // zdvojil surface i viewInsets handling a TalkBack by ohlásil
          // dva dialogy. Jediným vlastníkem keyboard insetu zůstává
          // vnitřní AlertDialog; fullscreen význam (vyplnit obrazovku)
          // zajišťuje tight layout bez dalšího Dialogu.
          return SizedBox.expand(child: scaled);
        }
        return scaled;
      },
    );
  }

  Future<T?> showAppDialog<T>({
    required BuildContext context,

    /// Přístupný název dialogu – jediný zdroj pro název trasy, sémantiku
    /// dialogového uzlu a fallbackové oznámení na Windows. Má přednost
    /// před `routeSettings.name`; při současném uvedení obou se musí
    /// shodovat (hlídá assert níže).
    String? dialogLabel,
    bool barrierDismissible = true,
    RouteSettings? routeSettings,
    bool announceRouteNameOnWindows = true,
    String? announceWhenOpened,
    required WidgetBuilder builder,
  }) {
    // Jediný zdroj názvu: dialogLabel, jinak jméno trasy.
    final String? settingsName = routeSettings?.name;
    assert(
      dialogLabel == null ||
          settingsName == null ||
          dialogLabel == settingsName,
      'showAppDialog: dialogLabel ($dialogLabel) se neshoduje '
      's routeSettings.name ($settingsName).',
    );
    final String? label = dialogLabel ?? settingsName;
    final RouteSettings? effectiveRouteSettings =
        routeSettings ?? (label == null ? null : RouteSettings(name: label));
    // Z1: otevření dialogu vypíná režim ovládání výrazu (jediný škrticí
    // bod všech dialogů). Návrat fokusu po zavření jej zpětně nezapíná —
    // vyžaduje se výslovná aktivace displeje nebo reaktivace šipkou až po
    // úplném zavření (viz [_tryReactivateExpressionControl]). Důvod `dialog`
    // se zde zapisuje dřív, než route přesune fokus do dialogu, aby jej
    // listener nemohl přepsat traversálovým. Čítač kryje i vnořené dialogy.
    _expressionControlActive = false;
    _expressionControlOffReason = _ExpressionControlOffReason.dialog;
    _dialogDepth++;
    final routeName = label;
    // Windows/NVDA někdy při vstupu do AlertDialog přečte pouze jeho roli
    // („Upozornění“) a ignoruje namesRoute/semanticLabel. Ve výchozím stavu
    // proto název trasy posíláme ještě explicitním kanálem jako fallback;
    // dialogy se spolehlivým semanticLabel jej mohou vypnout.
    if (announceRouteNameOnWindows &&
        routeName != null &&
        routeName.isNotEmpty &&
        defaultTargetPlatform == TargetPlatform.windows) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isScreenReaderActive == true) {
          unawaited(
            announceEvent(routeName, category: SpeechCategory.actionConfirm),
          );
        }
      });
    }
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      requestFocus: true,
      // useSafeArea ponecháno na defaultu (true): o odsazení od klávesnice
      // se stará výhradně frameworkový Dialog/AlertDialog
      // (viewInsets + insetPadding). Aplikační kód viewInsets nikdy
      // znovu neodečítá, aby nedošlo k dvojímu zmenšení dialogu
      // a jeho „vystřelení" k hornímu okraji.
      routeSettings: effectiveRouteSettings,
      builder: (dialogContext) {
        final dialog = _wrapWithDialogFontScale(
          dialogContext,
          builder(dialogContext),
        );
        // Centrální oznamovací oblast: přidá se do KAŽDÉ dialogové trasy,
        // bez zásahu do jednotlivých AlertDialogů. Obraz leží uvnitř trasy
        // (nad její vlastní modální bariérou), takže oznámení je pro
        // odečítač viditelné okamžitě – nikoli až po zavření dialogu.
        // `passthrough` propustí kontrakt na AlertDialog beze změny,
        // `Positioned` drží uzel 1×1 i při těsných kontrakcích trasy
        // (bez něj by se při tight kontrakcích rozlezl na celou plochu).
        final Widget content = Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned(
              top: 0,
              left: 0,
              child: _DialogAnnouncementRegion(
                parent: this,
                announceWhenOpened: announceWhenOpened,
              ),
            ),
            dialog,
          ],
        );
        if (routeName == null || routeName.isEmpty) return content;
        // AlertDialog má vlastní sémantickou roli, kterou některé čtečky
        // (zejména Windows/NVDA) přečtou pouze jako „Upozornění“. Název
        // celé dialogové trasy musí být proto uveden samostatně přes
        // namesRoute, jinak se title nemusí při otevření oznámit.
        return Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: routeName,
          child: content,
        );
      },
    ).whenComplete(() {
      // Dialog (i vnořený) je pryč: reaktivace je opět dovolena, jakmile se
      // primární fokus skutečně vrátí do kalkulačky. Samotné zavření režim
      // nezapíná. Prostý čítač bez setState — žádný rebuild, žádný cyklus.
      if (_dialogDepth > 0) _dialogDepth--;
      if (_dialogDepth == 0 && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _mainFocusNode.requestFocus();
        });
      }
    });
  }

  Future<void> _toggleTts() async {
    final newVal = !ttsEnabled;
    if (!newVal) {
      await announceEvent(
        _l10n.voiceOff,
        category: SpeechCategory.settings,
        interruptCurrentSpeech: true,
      );
    }
    if (await _updateGlobalSettingsWith(
      (s) => s.copyWith(ttsEnabled: newVal),
    )) {
      if (newVal) {
        await announceEvent(
          _l10n.voiceOn,
          category: SpeechCategory.settings,
          interruptCurrentSpeech: true,
        );
      }
    }
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('history') ?? [];
    final parsed = parseHistoryStrings(raw);
    if (mounted) {
      setState(() => _history = parsed);
    } else {
      _history = parsed;
    }
  }

  /// Společné načtení paměťových proměnných z prefs (synchronní, prefs
  /// přednačtené volajícím). Musí běžet uvnitř setState volajícího.
  /// Sdílí [_loadStatsData] (startup) i testovací hook pro reload —
  /// testuje se tedy stejný produkční kód, nikoli duplicitní logika.
  void _applyMemoryPrefs(SharedPreferences prefs) {
    _memory.updateAll((key, value) => 0);
    _memoryOccupied.clear();
    _rationalMemory.clear();
    final memJson = prefs.getString('memoryVariables');
    if (memJson != null) {
      try {
        final decoded = jsonDecode(memJson) as Map<String, dynamic>;
        decoded.forEach(
          (key, value) => _memory[key] = (value as num).toDouble(),
        );
      } catch (_) {}
    }
    // Evidence obsazenosti (nový klíč 'memoryOccupied', zpětně kompatibilní).
    // Pravidla: berou se pouze známé názvy proměnných; každá známá proměnná
    // s nenulovou číselnou hodnotou se považuje za obsazenou vždy (pojistka
    // proti nekonzistenci dvou klíčů); u nulových hodnot respektujeme uložený
    // údaj. Chybí-li klíč úplně (stará data), obsazené = nenulové hodnoty;
    // historicky uložená nula je pak nerozlišitelná od prázdné (neopravitelné,
    // viz release notes) — číselné hodnoty zůstávají zachovány.
    try {
      final occList = prefs.getStringList('memoryOccupied');
      if (occList != null) {
        for (final k in occList) {
          if (_memoryOrder.contains(k)) _memoryOccupied.add(k);
        }
      } else {
        // Migrace starých dat bez údaje o obsazenosti.
        for (final k in _memoryOrder) {
          if ((_memory[k] ?? 0) != 0) _memoryOccupied.add(k);
        }
      }
      // Pojistka: nenulová hodnota = obsazená, i kdyby údaj chyběl/neseděl.
      for (final k in _memoryOrder) {
        if ((_memory[k] ?? 0) != 0) _memoryOccupied.add(k);
      }
    } catch (_) {}
    // Verzované přesné hodnoty jsou volitelné. Starší instalace tento klíč
    // nemají a zůstanou bezpečně pouze numerické; z double nic neodhadujeme.
    try {
      final raw = prefs.getString('memoryRationalsV1');
      if (raw != null) {
        final root = jsonDecode(raw) as Map<String, dynamic>;
        if (root['version'] == 1 && root['values'] is Map) {
          final values = root['values'] as Map;
          for (final entry in values.entries) {
            final name = entry.key;
            final item = entry.value;
            if (!_memoryOrder.contains(name) ||
                !_memoryOccupied.contains(name) ||
                item is! Map) {
              continue;
            }
            final rational = Rational.tryParseStorage(
              item['n'] as String?,
              item['d'] as String?,
            );
            if (rational != null) _rationalMemory[name] = rational;
          }
        }
      }
    } catch (_) {
      _rationalMemory.clear();
    }
  }

  Future<void> _loadStatsData() async {
    final res = await StatsStorage.load();
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _statsSets.clear();
      _statsSets.addAll(res.sets);
      _statsFolders.clear();
      _statsFolders.addAll(res.folders);
      _currentStatsSetIndex = res.currentIndex;
      // Bezpečné ošetření indexu
      if (_statsSets.isNotEmpty && _currentStatsSetIndex >= _statsSets.length) {
        _currentStatsSetIndex = 0;
      }
      _applyMemoryPrefs(prefs);
    });
  }

  /// Samostatný zápis paměťových proměnných (klíč 'memoryVariables').
  /// Formát dat se nemění. Oddělení od ukládání statistických sad znamená,
  /// že pomalé či visící file I/O statistiky nikdy neblokuje persistenci
  /// paměti – _saveStatsData() ji volá vždy jako první.
  /// Společně se zapisuje i evidence obsazenosti (klíč 'memoryOccupied',
  /// StringList známých jmen). Chyba jednoho zápisu neruší druhý.
  Future<void> _saveMemoryVariables() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('memoryVariables', jsonEncode(_memory));
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      final occ =
          _memoryOccupied.where((k) => _memoryOrder.contains(k)).toList()
            ..sort();
      await prefs.setStringList('memoryOccupied', occ);
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      final values = <String, Map<String, String>>{};
      for (final entry in _rationalMemory.entries) {
        if (!_memoryOccupied.contains(entry.key) ||
            !_memory.containsKey(entry.key)) {
          continue;
        }
        values[entry.key] = {
          'n': entry.value.numerator.toString(),
          'd': entry.value.denominator.toString(),
        };
      }
      await prefs.setString(
        'memoryRationalsV1',
        jsonEncode({'version': 1, 'values': values}),
      );
    } catch (_) {}
  }

  void _saveStatsData() async {
    await _saveMemoryVariables();
    // Udržet updatedAt/lastUsedAt aktuální
    await StatsStorage.save(
      sets: _statsSets,
      folders: _statsFolders,
      currentIndex: _currentStatsSetIndex,
    );
  }

  void _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'history',
        _history.map((e) => e.toStorageString()).toList(),
      );
    } catch (_) {
      // Non-finite výsledek (Infinity/NaN, např. 5/0) nelze serializovat
      // do JSON – paměťová historie zůstává beze změny, přeskočí se pouze
      // persist. Matematika, formát ani obsah historie se nemění.
      debugPrint('_saveHistory skipped: non-encodable entry');
    }
  }

  void _addToHistory(
    String exp,
    String res, {
    SurdValue? exact,
    Rational? rational,
    double? numericValue,
    String? mode,
    String? originalInput,
    String? electricianOperation,
    String? electricianVariant,
    String? conversionCategory,
    String? conversionFrom,
    String? conversionTo,
    double? conversionInputValue,
    String? financialMethod,
    bool success = true,
    String? errorMessage,
  }) {
    setState(() {
      _history.insert(
        0,
        CalculationHistoryEntry.fromSurd(
          exp,
          res,
          surd: exact,
          rational: rational,
          numericValue: numericValue,
          mode: mode,
          originalInput: originalInput,
          electricianOperation: electricianOperation,
          electricianVariant: electricianVariant,
          conversionCategory: conversionCategory,
          conversionFrom: conversionFrom,
          conversionTo: conversionTo,
          conversionInputValue: conversionInputValue,
          financialMethod: financialMethod,
          success: success,
          errorMessage: errorMessage,
        ),
      );
      if (_history.length > 20) _history.removeLast();
    });
    _saveHistory();
  }

  /// Vizuální výsledek záznamu podle globálního ResultDisplayMode
  /// (jediná autorita pro aktivní vykreslování historie).
  /// Nové záznamy používají autoritativní e.exact / e.rational;
  /// trySurdFromExpression() pouze jako fallback pro starou historii
  /// (isLegacyExactUnknown). Racionální tvar se nikdy neodvozuje z double.
  /// _historyExactFormat je legacy persistovaný údaj a aktivní renderer
  /// ho nečte.
  String _historyDisplayResult(CalculationHistoryEntry e) {
    switch (_globalResultDisplayMode) {
      case ResultDisplayMode.segment:
        return e.numericResult;
      case ResultDisplayMode.text:
      case ResultDisplayMode.auto:
        final ex = e.exact;
        if (ex != null) return formatSurd(ex);
        final ra = e.rational;
        // Jmenovatel 1 se zobrazuje jako celé číslo, nikdy jako n/1
        // (Rational.toDisplayString to garantuje). Zlomkový tvar se
        // zobrazuje pouze při zlomkové notaci; v desetinné notaci se
        // zobrazuje numerická hodnota.
        if (ra != null &&
            _globalResultNotationPreference ==
                ResultNotationPreference.fraction) {
          return ra.toDisplayString();
        }
        if (e.isLegacyExactUnknown) {
          final fb = trySurdFromExpression(e.expression);
          if (fb != null) return formatSurd(fb);
        }
        return e.numericResult;
    }
  }

  Future<void> _exportBackup() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, Object?> data = {};
      for (final key in prefs.getKeys()) {
        data[key] = prefs.get(key);
      }

      // Statistiky jsou v samostatném souboru, ne v SharedPreferences.
      String? statsJson;
      try {
        final statsFile = await StatsStorage.file();
        if (await statsFile.exists()) {
          statsJson = await statsFile.readAsString();
        }
      } catch (e) {
        debugPrint('Statistiky se do zálohy nedostaly: $e');
      }
      if (statsJson != null && statsJson.length > maxBackupUncompressedBytes) {
        // Archiv by šel vytvořit, ale šlo by ho odmítnout při importu
        // (ochrana proti ZIP bombě). Radši ho vynecháme, než vytvořit
        // zálohu, kterou nejde obnovit.
        debugPrint(
          'Statistiky jsou příliš velké na zálohu '
          '(${statsJson.length} B > $maxBackupUncompressedBytes B), '
          'vynechávám je.',
        );
        statsJson = null;
      }

      final bytes = createBackupArchive(
        prefs: data,
        statsJson: statsJson,
        createdAt: DateTime.now().toUtc().toIso8601String(),
        appVersion: _currentAppVersion,
      );

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/kalkulacka_zaloha.zip');
      await file.writeAsBytes(bytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: _l10n.backupData),
      );

      // R4: jednotný kanál (dříve force-bypass přes SR).
      unawaited(
        announceEvent(
          _l10n.backupSuccess,
          category: SpeechCategory.actionConfirm,
          interruptCurrentSpeech: true,
        ),
      );
    } catch (e) {
      debugPrint('Chyba při vytváření zálohy: $e');
      unawaited(
        announceEvent(
          _l10n.backupError,
          category: SpeechCategory.error,
          interruptCurrentSpeech: true,
        ),
      );
    }
  }

  /// Potvrzení před obnovou dat.
  ///
  /// Obnova přepíše nastavení, profily i statistiky, proto se nejdřív
  /// zeptá. Ano → [_importBackup], Ne → zavře se bez zásahu.
  Future<void> _confirmAndImportBackup() async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      dialogLabel: _l10n.confirmationTitle,
      builder: (ctx) => AlertDialog(
        semanticLabel: _l10n.confirmationTitle,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(header: true, child: Text(_l10n.confirmationTitle)),
        content: Text(_l10n.restoreConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_l10n.yesShort),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_l10n.noShort),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _importBackup();
  }

  Future<void> _importBackup() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip', 'json'],
      );

      if (files.isEmpty) return;

      final file = files.first;
      List<int> bytes;
      if (file.path != null) {
        final ioFile = File(file.path!);
        if (await ioFile.length() > maxBackupArchiveBytes) {
          throw const FormatException('Backup file exceeds maximum size limit');
        }
        bytes = await ioFile.readAsBytes();
      } else {
        bytes = await file.readAsBytes();
        if (bytes.length > maxBackupArchiveBytes) {
          throw const FormatException('Backup file exceeds maximum size limit');
        }
      }

      // ZIP je současný formát, JSON je starý export (před touto verzí).
      // Obojí prochází stejným allowlistem a stejnou kontrolou typů.
      final backup = isZipArchive(bytes)
          ? parseBackupArchive(bytes)
          : parseLegacyJsonBackup(bytes);

      final prefs = await SharedPreferences.getInstance();
      final result = await restoreBackup(
        backup,
        prefs: prefs,
        statsFile: await StatsStorage.file(),
      );
      debugPrint(
        'Obnova zálohy: ${result.restoredKeys} klíčů, '
        '${result.ignoredKeys.length} odmítnuto allowlistem, '
        'statistiky: ${result.statsRestored ? 'ano' : 'ne'}',
      );

      await _loadGlobalSettings();
      await _loadProfilesV2();
      await _loadHistory();
      await _loadStatsData();
      setState(() {});
      // R4: jednotný kanál (dříve force-bypass přes SR).
      unawaited(
        announceEvent(
          _l10n.restoreSuccess,
          category: SpeechCategory.actionConfirm,
          interruptCurrentSpeech: true,
        ),
      );
    } catch (e) {
      debugPrint('Chyba při obnově dat: $e');
      unawaited(
        announceEvent(
          _l10n.restoreError,
          category: SpeechCategory.error,
          interruptCurrentSpeech: true,
        ),
      );
    }
  }

  Future<Map<String, dynamic>> _handleDirectImport(
    Map<String, dynamic> raw,
  ) async {
    String requestId = '';
    try {
      final request = DirectImportRequest.fromJson(raw);
      requestId = request.requestId;
      final validation = validateContract(request.configuration);
      if (!validation.ok) {
        throw DirectImportException(
          DirectImportStatus.unsupportedConfiguration,
          validation.errors
              .map((error) => '${error.path}: ${error.message}')
              .join('\n'),
        );
      }
      validateDirectStatisticsShape(request.statistics);
      final parsed = parseContract(request.configuration);
      final merged = mergeImportedStatistics(
        existingSets: _statsSets,
        existingFolders: _statsFolders,
        existingCurrentIndex: _currentStatsSetIndex,
        incoming: request.statistics,
      );
      final accepted = await showAppDialog<bool>(
        context: context,
        dialogLabel: _s(
          'Přijetí konfigurace z počítače',
          'Accept configuration from computer',
        ),
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          semanticLabel: _s(
            'Přijetí konfigurace z počítače',
            'Accept configuration from computer',
          ),
          title: Semantics(
            header: true,
            child: Text(
              _s(
                'Přijetí konfigurace z počítače',
                'Accept configuration from computer',
              ),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _s(
                    'Konfigurace přišla z připojeného počítače.',
                    'Configuration arrived from a connected computer.',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _s(
                    'Počet profilů: ${parsed.profiles.length}',
                    'Profile count: ${parsed.profiles.length}',
                  ),
                ),
                Text(
                  _s(
                    'Globální nastavení budou importována.',
                    'Global settings will be imported.',
                  ),
                ),
                Text(
                  _s(
                    'Nových statistických sad: ${merged.addedSets}',
                    'New statistics sets: ${merged.addedSets}',
                  ),
                ),
                Text(
                  _s(
                    'Nových složek: ${merged.addedFolders}',
                    'New folders: ${merged.addedFolders}',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(_s('Odmítnout', 'Decline')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(_s('Importovat', 'Import')),
            ),
          ],
        ),
      );
      if (accepted != true) {
        return directImportResponse(
          requestId: request.requestId,
          status: DirectImportStatus.cancelled,
          message: _s('Import byl odmítnut.', 'Import was cancelled.'),
        );
      }
      if (_directImportInProgress) {
        throw const DirectImportException(
          DirectImportStatus.internalError,
          'Jiný přímý import již probíhá.',
        );
      }
      _directImportInProgress = true;
      final prefs = await SharedPreferences.getInstance();
      final prefsSnapshot = _snapshotPreferences(prefs);
      final statsFile = await StatsStorage.file();
      final oldStatsBytes = await statsFile.exists()
          ? await statsFile.readAsBytes()
          : null;
      try {
        await StatsStorage.save(
          sets: merged.sets,
          folders: merged.folders,
          currentIndex: merged.currentIndex,
        );
        await _applyContract(parsed, request.configuration);
        if (!mounted) {
          throw StateError('Calculator screen stopped during import.');
        }
        setState(() {
          _statsSets
            ..clear()
            ..addAll(merged.sets);
          _statsFolders
            ..clear()
            ..addAll(merged.folders);
          _currentStatsSetIndex = merged.currentIndex;
        });
        return directImportResponse(
          requestId: request.requestId,
          status: DirectImportStatus.success,
          message: _s(
            'Konfigurace a statistiky byly importovány.',
            'Configuration and statistics were imported.',
          ),
          details: {
            'profilesImported': parsed.profiles.length,
            'statsSetsAdded': merged.addedSets,
            'statsFoldersAdded': merged.addedFolders,
          },
        );
      } catch (error) {
        await _restorePreferences(prefs, prefsSnapshot);
        await _restoreStatsFile(statsFile, oldStatsBytes);
        await _loadGlobalSettings();
        await _loadProfilesV2();
        await _loadStatsData();
        if (mounted) setState(() {});
        rethrow;
      } finally {
        _directImportInProgress = false;
      }
    } on DirectImportException catch (error) {
      return directImportResponse(
        requestId: requestId,
        status: error.status,
        message: error.message,
      );
    } catch (error) {
      return directImportResponse(
        requestId: requestId,
        status: DirectImportStatus.internalError,
        message: _s(
          'Import selhal: ${error.toString()}',
          'Import failed: ${error.toString()}',
        ),
      );
    }
  }

  Map<String, Object?> _snapshotPreferences(SharedPreferences prefs) =>
      {for (final key in prefs.getKeys()) key: prefs.get(key)};

  Future<void> _restorePreferences(
    SharedPreferences prefs,
    Map<String, Object?> snapshot,
  ) async {
    for (final key in prefs.getKeys()) {
      if (!snapshot.containsKey(key)) await prefs.remove(key);
    }
    for (final entry in snapshot.entries) {
      final key = entry.key;
      final value = entry.value;
      bool restored;
      if (value == null) {
        restored = await prefs.remove(key);
      } else if (value is String) {
        restored = await prefs.setString(key, value);
      } else if (value is bool) {
        restored = await prefs.setBool(key, value);
      } else if (value is int) {
        restored = await prefs.setInt(key, value);
      } else if (value is double) {
        restored = await prefs.setDouble(key, value);
      } else if (value is List<String>) {
        restored = await prefs.setStringList(key, value);
      } else {
        continue;
      }
      if (!restored) debugPrint('Preference rollback failed for $key.');
    }
  }

  Future<void> _restoreStatsFile(File file, List<int>? bytes) async {
    try {
      if (bytes == null) {
        if (await file.exists()) await file.delete();
      } else {
        await file.writeAsBytes(bytes, flush: true);
      }
    } catch (error) {
      debugPrint('Statistics rollback failed: $error');
    }
  }

  // --- Kontrakt v1/v2: import/export (konfigurator) ---
  Future<void> _exportContract() async {
    try {
      final contract = buildContractJson(
        profiles: _profiles.isNotEmpty ? _profiles : _effectiveProfiles,
        activeProfileId: _activeProfileId,
        themeMode: widget.themeMode,
        isDegreeMode: _isDegreeMode,
        resultDisplayMode: _globalResultDisplayMode,
        resultNotationPreference: _globalResultNotationPreference,
        historyExactFormat: _historyExactFormat,
        announceFractionAvailability: _globalAnnounceFractionAvailability,
        defaultMode: _defaultMode,
        statsSummaryOrder: _statsSummaryOrder,
        statsComputedOrder: _statsComputedOrder,
        statsDisplayConfig: _statsDisplayConfig,
        currencyFrom: _currencyFrom,
        currencyTo: _currencyTo,
        devEnabled: _devModeEnabled,
        devAutoDiagnostic: _devAutoDiagnosticEnabled,
        devDiagnosticDurationMs: _devDiagnosticDurationMs,
        devPinCode: _devPinCode,
      );
      await _exportContractFile(contract);
      final msg = _s('Konfigurace exportována', 'Configuration exported');
      // R9: oznamuje pouze SnackBar (dříve speak(force) + announce + snackbar).
      if (mounted) {
        _showAccessibleSnackBar(msg);
      }
    } catch (e) {
      debugPrint('Export kontraktu chyba: $e');
      final msg = _s(
        'Chyba při exportu konfigurace',
        'Error exporting configuration',
      );
      // R9: oznamuje pouze SnackBar (dříve speak(force) + snackbar).
      if (mounted) _showAccessibleSnackBar(msg);
    }
  }

  Future<void> _importContract() async {
    try {
      final raw = await _pickAndReadContractFile();
      if (raw == null) return;
      final vr = validateContract(raw);
      if (!vr.ok) {
        final msgs = vr.errors
            .map((e) => '${e.path.isEmpty ? "root" : e.path}: ${e.message}')
            .join('\n');
        if (mounted) {
          await showAppDialog<void>(
            context: context,
            dialogLabel: _s('Neplatná konfigurace', 'Invalid configuration'),
            builder: (ctx) => AlertDialog(
              semanticLabel: _s(
                'Neplatná konfigurace',
                'Invalid configuration',
              ),
              insetPadding: _dialogInsetPadding(),
              title: Semantics(
                header: true,
                child: Text(
                  _s('Neplatná konfigurace', 'Invalid configuration'),
                ),
              ),
              content: SingleChildScrollView(child: Text(msgs)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(_l10n.close),
                ),
              ],
            ),
          );
        }
        // R4: jednotný kanál (dříve force-bypass přes SR).
        unawaited(
          announceEvent(
            _s(
              'Import selhal – neplatná konfigurace',
              'Import failed – invalid configuration',
            ),
            category: SpeechCategory.error,
            interruptCurrentSpeech: true,
          ),
        );
        return;
      }
      if (vr.warnings.isNotEmpty && mounted) {
        final warns = vr.warnings
            .map((w) => '${w.path}: ${w.message}')
            .join('\n');
        final proceed = await showAppDialog<bool>(
          context: context,
          dialogLabel: _s('Varování při importu', 'Import warning'),
          builder: (ctx) => AlertDialog(
            semanticLabel: _s('Varování při importu', 'Import warning'),
            insetPadding: _dialogInsetPadding(),
            title: Semantics(
              header: true,
              child: Text(_s('Varování při importu', 'Import warning')),
            ),
            content: SingleChildScrollView(
              child: Text(
                _s(
                  'Konfigurace obsahuje neznámá pole (budoucí verze), budou ignorována:\n\n$warns\n\nPokračovat?',
                  'Configuration contains unknown keys (future version), they will be ignored:\n\n$warns\n\nContinue?',
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(_l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(_s('Importovat', 'Import')),
              ),
            ],
          ),
        );
        if (proceed != true) return;
      }
      final parsed = parseContract(raw);
      await _applyContract(parsed, raw);
      final resolved =
          parsed.profiles
              .where((p) => p.id == parsed.activeProfileId)
              .isNotEmpty
          ? parsed.profiles.firstWhere((p) => p.id == parsed.activeProfileId)
          : parsed.profiles.first;
      final name = resolved.name;
      final msg = _s(
        'Konfigurace importována, aktivní profil $name',
        'Configuration imported, active profile $name',
      );
      // R9: oznamuje pouze SnackBar (dříve speak(force) + 2× announce).
      if (mounted) {
        _showAccessibleSnackBar(msg, announceMessage: msg);
      }
    } catch (e) {
      debugPrint('Import kontraktu chyba: $e');
      final msg = _s(
        'Chyba při importu konfigurace',
        'Error importing configuration',
      );
      // R9: oznamuje pouze SnackBar (dříve speak(force) + snackbar).
      if (mounted) _showAccessibleSnackBar(msg);
    }
  }

  /// Aplikace importovaného kontraktu přes testovatelnou ConfigStore vrstvu.
  /// Neznámý hlas nikdy nezpůsobí failure celého importu (fallback).
  /// Při chybě persistu se runtime NESMÍ změnit (volající zobrazí chybu).
  /// Volitelný [onBeforeRuntimeApply] se zavolá po úspěšné persistenci a před
  /// aplikací globálních nastavení do runtime (pro TTS ordering).
  Future<void> _applyContract(
    ParsedContract parsed,
    Map<String, dynamic> raw, {
    Future<void> Function()? onBeforeRuntimeApply,
  }) async {
    if (!_globalSettingsReady) {
      throw StateError('Global settings migration is not complete.');
    }
    var importedGlobalSettings = parsed.globalSettings;
    try {
      final available = await _loadAvailableVoices();
      final requested = importedGlobalSettings.ttsVoice;
      if (requested != null) {
        final resolved = resolveVoice(requested, available);
        importedGlobalSettings = importedGlobalSettings.copyWith(
          ttsVoice: resolved,
          ttsVoiceName: resolved?['name'],
          clearTtsVoice: resolved == null,
          clearTtsVoiceName: resolved == null,
        );
      }
    } catch (_) {}
    // Canonical snapshot z (případně hlasově upraveného) kontraktu.
    final contract = buildContractJson(
      profiles: parsed.profiles,
      activeProfileId: parsed.activeProfileId,
      themeMode: parsed.themeMode,
      isDegreeMode: parsed.isDegreeMode,
      defaultMode: parsed.defaultMode,
      statsSummaryOrder: parsed.statsSummaryOrder,
      statsComputedOrder: parsed.statsComputedOrder,
      statsDisplayConfig: parsed.statsDisplayConfig,
      currencyFrom: parsed.currencyFrom,
      currencyTo: parsed.currencyTo,
      devEnabled: _devModeEnabled,
      devAutoDiagnostic: _devAutoDiagnosticEnabled,
      devDiagnosticDurationMs: _devDiagnosticDurationMs,
      devPinCode: _devPinCode,
      resultDisplayMode: parsed.resultDisplayMode,
      resultNotationPreference: parsed.resultNotationPreference,
      historyExactFormat: parsed.historyExactFormat,
      announceFractionAvailability: parsed.announceFractionAvailability,
      globalSettings: importedGlobalSettings,
      includeLocalDevSecrets: true,
    );
    // Persist PŘED jakoukoli změnou runtime (safe commit workflow).
    final prefs = await SharedPreferences.getInstance();
    await persistCanonicalContract(prefs, contract);
    // Volitelné oznámení před aplikací globálních nastavení (TTS může být vypnuto).
    if (onBeforeRuntimeApply != null) {
      await onBeforeRuntimeApply();
    }
    // Teprve po úspěšné persistenci: runtime apply.
    final applied = parseContract(contract);
    setState(() {
      _profiles = applied.profiles;
      _activeProfileId = applied.activeProfileId;
      _globalResultNotationPreference = applied.resultNotationPreference;
      _historyExactFormat = applied.historyExactFormat;
      _globalSettings = applied.globalSettings;
      _globalSettingsReady = true;
      _statsSummaryOrder = List<StatsSummarySection>.from(
        applied.statsSummaryOrder,
      );
      _statsComputedOrder = List<StatsComputedItem>.from(
        applied.statsComputedOrder,
      );
      _statsDisplayConfig =
          applied.statsDisplayConfig ??
          StatsDisplayConfig(
            preset: StatsDisplayPreset.custom,
            customShowN: true,
            customVisibleItems: StatsCatalog.definitions
                .where(
                  (definition) =>
                      definition.id.index <= StatsComputedItem.wcv.index,
                )
                .map((definition) => definition.id)
                .toSet(),
            percentiles: const [],
            order: [
              for (final item in applied.statsComputedOrder)
                StatsOrderEntry.fixed(item),
            ],
          );
      _isDegreeMode = applied.isDegreeMode;
      _defaultMode = applied.defaultMode;
      _currencyFrom = applied.currencyFrom;
      _currencyTo = applied.currencyTo;
      _devModeEnabled = applied.devEnabled;
      _devAutoDiagnosticEnabled = applied.devAutoDiagnostic;
      _devDiagnosticDurationMs = applied.devDiagnosticDurationMs;
      _devPinCode = applied.devPinCode;
    });
    await widget.onThemeModeChanged(applied.themeMode);
    _applyProfileSettingsToRuntime(_getActiveAccessibilityProfile().settings);
    _applyGlobalSettingsToRuntime(applied.globalSettings);
    _dialogFontScaleNotifier.value =
        activeAccessibilitySettings.dialogFontScale;
    if (mounted) setState(() {});
  }

  void _enterCustomStatsConfig() {
    if (_statsDisplayConfig.preset == StatsDisplayPreset.custom) return;
    final visibleItems = _statsDisplayConfig.visibleItems;
    final showPercentiles =
        _statsDisplayConfig.preset == StatsDisplayPreset.complete;
    _statsDisplayConfig = StatsDisplayConfig(
      preset: StatsDisplayPreset.custom,
      customShowN: true,
      customVisibleItems: visibleItems,
      percentiles: _statsDisplayConfig.percentiles
          .map((item) => item.copyWith(visible: showPercentiles))
          .toList(),
      order: _statsDisplayConfig.order,
    );
    _statsComputedOrder = normalizeStatsComputedOrder(
      _statsDisplayConfig.order
          .where((entry) => entry.fixedItem != null)
          .map((entry) => entry.fixedItem!),
    );
  }

  void _setStatsDisplayPreset(StatsDisplayPreset preset) {
    setState(() {
      _statsDisplayConfig = StatsDisplayConfig(
        preset: preset,
        customShowN: _statsDisplayConfig.customShowN,
        customVisibleItems: _statsDisplayConfig.customVisibleItems,
        percentiles: _statsDisplayConfig.percentiles,
        order: _statsDisplayConfig.order,
      );
    });
    _saveSettings();
    final name = switch (preset) {
      StatsDisplayPreset.basic => _s('Základní', 'Basic'),
      StatsDisplayPreset.extended => _s('Rozšířená', 'Extended'),
      StatsDisplayPreset.complete => _s('Kompletní', 'Complete'),
      StatsDisplayPreset.custom => _s('Vlastní', 'Custom'),
    };
    unawaited(
      announceEvent(
        _s('Vybráno přednastavení $name', 'Selected $name preset'),
        category: SpeechCategory.settings,
      ),
    );
  }

  void _setStatsItemVisibility(StatsComputedItem item, bool visible) {
    setState(() {
      _enterCustomStatsConfig();
      final selection = Set<StatsComputedItem>.from(
        _statsDisplayConfig.customVisibleItems,
      );
      if (visible) {
        selection.add(item);
      } else {
        selection.remove(item);
      }
      _statsDisplayConfig = StatsDisplayConfig(
        preset: StatsDisplayPreset.custom,
        customShowN: _statsDisplayConfig.customShowN,
        customVisibleItems: selection,
        percentiles: _statsDisplayConfig.percentiles,
        order: _statsDisplayConfig.order,
      );
    });
    _saveSettings();
    unawaited(
      announceEvent(
        _s(
          '${_getStatsComputedItemLabel(item)} ${visible ? 'zapnuto' : 'vypnuto'}',
          '${_getStatsComputedItemLabel(item)} ${visible ? 'enabled' : 'disabled'}',
        ),
        category: SpeechCategory.settings,
      ),
    );
  }

  void _setStatsCountVisibility(bool visible) {
    setState(() {
      _enterCustomStatsConfig();
      _statsDisplayConfig = StatsDisplayConfig(
        preset: StatsDisplayPreset.custom,
        customShowN: visible,
        customVisibleItems: _statsDisplayConfig.customVisibleItems,
        percentiles: _statsDisplayConfig.percentiles,
        order: _statsDisplayConfig.order,
      );
    });
    _saveSettings();
    unawaited(
      announceEvent(
        _s(
          'Počet hodnot ${visible ? 'zapnut' : 'vypnut'}',
          'Count ${visible ? 'enabled' : 'disabled'}',
        ),
        category: SpeechCategory.settings,
      ),
    );
  }

  bool _addCustomPercentile(String input) {
    final p = double.tryParse(input.trim().replaceAll(',', '.'));
    final error = _validateCustomPercentile(p);
    if (error != null) {
      unawaited(announceEvent(error, category: SpeechCategory.actionConfirm));
      return false;
    }
    final percentile = CustomPercentile.create(
      p!,
      existingIds: _statsDisplayConfig.percentiles
          .map((item) => item.id)
          .toSet(),
    );
    setState(() {
      _enterCustomStatsConfig();
      _statsDisplayConfig = StatsDisplayConfig(
        preset: StatsDisplayPreset.custom,
        customShowN: _statsDisplayConfig.customShowN,
        customVisibleItems: _statsDisplayConfig.customVisibleItems,
        percentiles: [..._statsDisplayConfig.percentiles, percentile],
        order: [
          ..._statsDisplayConfig.order,
          StatsOrderEntry.percentile(percentile.id),
        ],
      );
    });
    _saveSettings();
    unawaited(
      announceEvent(
        _s(
          'Percentil P${_formatNumberSmart(p)} přidán.',
          'Percentile P${_formatNumberSmart(p)} added.',
        ),
        category: SpeechCategory.actionConfirm,
      ),
    );
    return true;
  }

  String? _validateCustomPercentile(double? p, {String? excludingId}) {
    if (p == null || !p.isFinite || p < 0 || p > 100) {
      return _s(
        'Zadejte percentil od 0 do 100.',
        'Enter a percentile from 0 to 100.',
      );
    }
    if (p == 0 || p == 100 || p == 25 || p == 50 || p == 75) {
      return _s(
        'Tento percentil je zakázán, protože se překrývá s minimem, maximem nebo kvartilem.',
        'This percentile is not allowed because it overlaps the minimum, maximum, or a quartile.',
      );
    }
    if (_statsDisplayConfig.percentiles.any(
      (item) => item.id != excludingId && item.p == p,
    )) {
      return _s(
        'Tento percentil již existuje.',
        'This percentile already exists.',
      );
    }
    return null;
  }

  bool _updateCustomPercentile(String id, String input) {
    final p = double.tryParse(input.trim().replaceAll(',', '.'));
    final error = _validateCustomPercentile(p, excludingId: id);
    if (error != null) {
      unawaited(announceEvent(error, category: SpeechCategory.actionConfirm));
      return false;
    }
    final existing = _statsDisplayConfig.percentiles.where(
      (item) => item.id == id,
    );
    if (existing.isEmpty) return false;
    setState(() {
      _enterCustomStatsConfig();
      _statsDisplayConfig = StatsDisplayConfig(
        preset: StatsDisplayPreset.custom,
        customShowN: _statsDisplayConfig.customShowN,
        customVisibleItems: _statsDisplayConfig.customVisibleItems,
        percentiles: _statsDisplayConfig.percentiles
            .map((item) => item.id == id ? item.copyWith(p: p!) : item)
            .toList(),
        order: _statsDisplayConfig.order,
      );
    });
    _saveSettings();
    unawaited(
      announceEvent(
        _s(
          'Vlastní percentil upraven na P${_formatNumberSmart(p!)}.',
          'Custom percentile updated to P${_formatNumberSmart(p)}.',
        ),
        category: SpeechCategory.actionConfirm,
      ),
    );
    return true;
  }

  void _removeCustomPercentile(String id) {
    CustomPercentile? removed;
    for (final item in _statsDisplayConfig.percentiles) {
      if (item.id == id) {
        removed = item;
        break;
      }
    }
    if (removed == null) return;
    setState(() {
      _enterCustomStatsConfig();
      _statsDisplayConfig = StatsDisplayConfig(
        preset: StatsDisplayPreset.custom,
        customShowN: _statsDisplayConfig.customShowN,
        customVisibleItems: _statsDisplayConfig.customVisibleItems,
        percentiles: _statsDisplayConfig.percentiles
            .where((item) => item.id != id)
            .toList(),
        order: _statsDisplayConfig.order
            .where((entry) => entry.percentileId != id)
            .toList(),
      );
    });
    _saveSettings();
    unawaited(
      announceEvent(
        _s(
          'Percentil P${_formatNumberSmart(removed.p)} odebrán.',
          'Percentile P${_formatNumberSmart(removed.p)} removed.',
        ),
        category: SpeechCategory.actionConfirm,
      ),
    );
  }

  void _setCustomPercentileVisibility(String id, bool visible) {
    setState(() {
      _enterCustomStatsConfig();
      _statsDisplayConfig = StatsDisplayConfig(
        preset: StatsDisplayPreset.custom,
        customShowN: _statsDisplayConfig.customShowN,
        customVisibleItems: _statsDisplayConfig.customVisibleItems,
        percentiles: _statsDisplayConfig.percentiles
            .map(
              (item) => item.id == id ? item.copyWith(visible: visible) : item,
            )
            .toList(),
        order: _statsDisplayConfig.order,
      );
    });
    _saveSettings();
    unawaited(
      announceEvent(
        _s(
          'Vlastní percentil ${visible ? 'zobrazen' : 'skryt'}',
          'Custom percentile ${visible ? 'shown' : 'hidden'}',
        ),
        category: SpeechCategory.settings,
      ),
    );
  }

  void _showStatsVisibilityDialog() {
    showAppDialog(
      context: context,
      dialogLabel: _s('Nastavení statistik', 'Statistics settings'),
      builder: (context) => _StatsVisibilityDialog(parent: this),
    );
  }

  void _showAccessibilityDialog() {
    showAppDialog(
      context: context,
      dialogLabel: _l10n.accessibilitySettings,
      announceRouteNameOnWindows: false,
      builder: (context) => _AccessibilityDialog(parent: this),
    );
  }

  void _showStatsSummaryReadingOrderDialog() {
    showAppDialog(
      context: context,
      dialogLabel: _s(
        'Pořadí čtení statistického souhrnu',
        'Statistics summary reading order',
      ),
      builder: (context) => _StatsSummaryReadingOrderDialog(parent: this),
    );
  }

  // ===== Vývojářský režim =====
  void _handleDevTap() {
    if (_devPinLockUntil != null &&
        DateTime.now().isBefore(_devPinLockUntil!)) {
      // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
      if (mounted) {
        _showAccessibleSnackBar(
          _s(
            'Příliš mnoho pokusů, zkuste za chvíli.',
            'Too many attempts, try later.',
          ),
        );
      }
      return;
    }
    _devTapCount++;
    _devTapTimer?.cancel();
    _devTapTimer = Timer(const Duration(seconds: 2), () => _devTapCount = 0);
    if (_devTapCount >= 7) {
      _devTapCount = 0;
      _devTapTimer?.cancel();
      _onDevActivationRequested();
    }
  }

  void _onDevActivationRequested() {
    if (_devModeEnabled) {
      _showDevModeDialog();
      return;
    }
    if (_devPinCode == null) {
      _showDevPinCreateDialog();
    } else {
      _showDevPinVerifyDialog(
        onSuccess: () {
          setState(() => _devModeEnabled = true);
          _saveSettings();
          // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
          if (mounted) {
            _showAccessibleSnackBar(
              _s('Vývojářský režim aktivován', 'Developer mode activated'),
            );
          }
          _showDevModeDialog();
        },
      );
    }
  }

  void _showDevPinCreateDialog() {
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Nastavit PIN', 'Set PIN'),
      barrierDismissible: false,
      builder: (ctx) => _DevPinDialog(
        parent: this,
        mode: _DevPinMode.create,
        onVerified: () {
          // již nastaveno v dialogu
        },
      ),
    );
  }

  void _showDevPinVerifyDialog({VoidCallback? onSuccess}) {
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Zadejte PIN', 'Enter PIN'),
      barrierDismissible: false,
      builder: (ctx) => _DevPinDialog(
        parent: this,
        mode: _DevPinMode.verify,
        onVerified: onSuccess,
      ),
    );
  }

  void _showDevPinChangeDialog() {
    if (_devPinCode == null) {
      _showDevPinCreateDialog();
      return;
    }
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Změnit PIN', 'Change PIN'),
      barrierDismissible: false,
      builder: (ctx) => _DevPinDialog(parent: this, mode: _DevPinMode.change),
    );
  }

  void _confirmDeactivateDevMode() {
    showAppDialog<void>(
      context: context,
      dialogLabel: _s(
        'Deaktivovat vývojářský režim',
        'Deactivate developer mode',
      ),
      builder: (ctx) => AlertDialog(
        semanticLabel: _s(
          'Deaktivovat vývojářský režim',
          'Deactivate developer mode',
        ),
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(
            _s('Deaktivovat vývojářský režim', 'Deactivate developer mode'),
          ),
        ),
        content: Text(
          _s(
            'Opravdu chcete deaktivovat vývojářský režim? Bude vyžadován PIN pro opětovnou aktivaci.',
            'Really deactivate developer mode? PIN will be required to reactivate.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              // vyžadovat PIN pokud existuje
              if (_devPinCode != null) {
                _showDevPinVerifyDialog(
                  onSuccess: () {
                    setState(() => _devModeEnabled = false);
                    _saveSettings();
                    // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
                    if (mounted) {
                      _showAccessibleSnackBar(
                        _s(
                          'Vývojářský režim deaktivován',
                          'Developer mode deactivated',
                        ),
                      );
                    }
                  },
                );
              } else {
                setState(() => _devModeEnabled = false);
                _saveSettings();
                speak(
                  _s(
                    'Vývojářský režim deaktivován',
                    'Developer mode deactivated',
                  ),
                );
              }
            },
            child: Text(_s('Deaktivovat', 'Deactivate')),
          ),
        ],
      ),
    );
  }

  void _showDevModeDialog() {
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Vývojářský režim', 'Developer mode'),
      builder: (ctx) => _DevModeDialog(parent: this),
    );
  }

  void _runDisplayDiagnostics() {
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Autodiagnostika displejů', 'Display diagnostics'),
      barrierDismissible: false,
      builder: (ctx) => _DisplayDiagnosticsDialog(parent: this),
    );
  }

  void _showVoiceTestDialog() {
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Test hlasu', 'Voice test'),
      builder: (ctx) => _VoiceTestDialog(parent: this),
    );
  }

  void _showPrefsDumpDialog() {
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Uložená data', 'Stored data'),
      builder: (ctx) => _PrefsDumpDialog(parent: this),
    );
  }

  void _handleDevShortcut() {
    _onDevActivationRequested();
  }

  void _openTtsSystemSettings() async {
    try {
      if (Platform.isAndroid) {
        const channel = MethodChannel(
          'com.example.mluvici_kalkulacka/tts_settings',
        );
        await channel.invokeMethod('openTtsSettings');
      } else if (Platform.isWindows) {
        await launchUrl(Uri.parse('ms-settings:speech'));
      }
    } catch (e) {
      debugPrint('openTtsSettings Error: $e');
      if (!mounted) return;
      showAppDialog(
        context: context,
        dialogLabel: _s('Chyba', 'Error'),
        builder: (context) => AlertDialog(
          semanticLabel: _s('Chyba', 'Error'),
          insetPadding: _dialogInsetPadding(),
          title: Semantics(header: true, child: Text(_s('Chyba', 'Error'))),
          content: Text(
            _s(
              'Nelze otevřít systémové nastavení TTS.',
              'Could not open system TTS settings.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  void _showTtsEngineDialog() async {
    if (Platform.isWindows) {
      if (!mounted) return;
      showAppDialog(
        context: context,
        dialogLabel: _s('Info', 'Info'),
        builder: (context) => AlertDialog(
          semanticLabel: _s('Info', 'Info'),
          insetPadding: _dialogInsetPadding(),
          title: Semantics(header: true, child: Text(_s('Info', 'Info'))),
          content: Text(
            _s(
              'Výběr TTS enginu není na Windows podporován.',
              'TTS engine selection is not supported on Windows.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_s('Zavřít', 'Close')),
            ),
          ],
        ),
      );
      return;
    }
    try {
      final engines = await tts.getEngines;
      if (!mounted) return;

      showAppDialog(
        context: context,
        dialogLabel: _s('Vybrat TTS engine', 'Select TTS engine'),
        builder: (context) => AlertDialog(
          semanticLabel: _s('Vybrat TTS engine', 'Select TTS engine'),
          insetPadding: _dialogInsetPadding(),
          title: Semantics(
            header: true,
            child: Text(_s('Vybrat TTS engine', 'Select TTS engine')),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: engines.length,
              itemBuilder: (context, index) {
                final engine = engines[index].toString();
                final isSelected = _ttsEngine == engine;
                return Semantics(
                  label:
                      '${_s("Engine", "Engine")}: $engine${isSelected ? _s(", vybráno", ", selected") : ""}',
                  selected: isSelected,
                  child: ListTile(
                    title: Text(engine),
                    selected: isSelected,
                    onTap: () {
                      unawaited(
                        _updateGlobalSettingsWith(
                          (s) => s.copyWith(ttsEngine: engine),
                        ),
                      );
                      unawaited(
                        announceEvent(
                          _s(
                            'Engine $engine vybrán',
                            'Engine $engine selected',
                          ),
                          category: SpeechCategory.settings,
                          interruptCurrentSpeech: true,
                        ),
                      );
                      Navigator.pop(context);
                    },
                  ),
                );
              },
            ),
          ),
        ),
      );
    } catch (e) {
      debugPrint('TTS Engine Error: $e');
      if (!mounted) return;
      showAppDialog(
        context: context,
        dialogLabel: _s('Chyba', 'Error'),
        builder: (context) => AlertDialog(
          semanticLabel: _s('Chyba', 'Error'),
          insetPadding: _dialogInsetPadding(),
          title: Semantics(header: true, child: Text(_s('Chyba', 'Error'))),
          content: Text(
            _s(
              'Výběr TTS enginu není na tomto zařízení nebo verzi aplikace podporován.',
              'TTS engine selection is not supported on this device or app version.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_s('Zavřít', 'Close')),
            ),
          ],
        ),
      );
    }
  }

  void _showTtsVoiceDialog() async {
    try {
      final voices = await tts.getVoices;
      if (!mounted) return;

      if (voices == null || voices is! List || voices.isEmpty) {
        if (!mounted) return;
        showAppDialog(
          context: context,
          dialogLabel: _s('Info', 'Info'),
          builder: (context) => AlertDialog(
            semanticLabel: _s('Info', 'Info'),
            insetPadding: _dialogInsetPadding(),
            title: Semantics(header: true, child: Text(_s('Info', 'Info'))),
            content: Text(
              _s(
                'Nejsou k dispozici žádné hlasy pro aktuální jazyk.',
                'No voices are available for the current language.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(_s('OK', 'OK')),
              ),
            ],
          ),
        );
        return;
      }

      final currentLang = _isEnglish() ? 'en-US' : 'cs-CZ';
      final filteredVoices = voices
          .cast<Map<dynamic, dynamic>>()
          .where((v) => v['locale'] == currentLang)
          .toList();

      if (filteredVoices.isEmpty) {
        if (!mounted) return;
        showAppDialog(
          context: context,
          dialogLabel: _s('Info', 'Info'),
          builder: (context) => AlertDialog(
            semanticLabel: _s('Info', 'Info'),
            insetPadding: _dialogInsetPadding(),
            title: Semantics(header: true, child: Text(_s('Info', 'Info'))),
            content: Text(
              _s(
                'Nejsou k dispozici žádné hlasy pro aktuální jazyk.',
                'No voices are available for the current language.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(_s('OK', 'OK')),
              ),
            ],
          ),
        );
        return;
      }

      showAppDialog(
        context: context,
        dialogLabel: _s('Vybrat hlas', 'Select voice'),
        builder: (context) => AlertDialog(
          semanticLabel: _s('Vybrat hlas', 'Select voice'),
          insetPadding: _dialogInsetPadding(),
          title: Semantics(
            header: true,
            child: Text(_s('Vybrat hlas', 'Select voice')),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: filteredVoices.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  final isSelected = _ttsVoice == null;
                  return Semantics(
                    label:
                        '${_s("Výchozí hlas", "Default voice")}${isSelected ? _s(", vybráno", ", selected") : ""}',
                    selected: isSelected,
                    child: ListTile(
                      title: Text(_s('Výchozí', 'Default')),
                      selected: isSelected,
                      onTap: () {
                        unawaited(
                          _updateGlobalSettingsWith(
                            (s) => s.copyWith(
                              clearTtsVoice: true,
                              clearTtsVoiceName: true,
                            ),
                          ),
                        );
                        unawaited(
                          announceEvent(
                            _s(
                              'Hlas nastaven na výchozí',
                              'Voice set to default',
                            ),
                            category: SpeechCategory.settings,
                            interruptCurrentSpeech: true,
                          ),
                        );
                        Navigator.pop(context);
                      },
                    ),
                  );
                }
                final voice = filteredVoices[index - 1];
                final name = voice['name']?.toString() ?? '';
                String label = name;
                final quality = voice['quality']?.toString();
                final gender = voice['gender']?.toString();
                if (quality != null && quality.isNotEmpty) {
                  label += ' ($quality';
                  if (gender != null && gender.isNotEmpty) {
                    label += ', $gender';
                  }
                  label += ')';
                } else if (gender != null && gender.isNotEmpty) {
                  label += ' ($gender)';
                }
                final isSelected =
                    _ttsVoice?['name'] == name &&
                    _ttsVoice?['locale'] == voice['locale'];
                return Semantics(
                  label:
                      '${_s("Hlas", "Voice")}: $label${isSelected ? _s(", vybráno", ", selected") : ""}',
                  selected: isSelected,
                  child: ListTile(
                    title: Text(label),
                    selected: isSelected,
                    onTap: () {
                      final voiceMap = <String, String>{
                        'name': name,
                        'locale': voice['locale']?.toString() ?? '',
                      };
                      unawaited(
                        _updateGlobalSettingsWith(
                          (s) => s.copyWith(
                            ttsVoice: voiceMap,
                            ttsVoiceName: name,
                          ),
                        ),
                      );
                      unawaited(
                        announceEvent(
                          _s('Hlas $name vybrán', 'Voice $name selected'),
                          category: SpeechCategory.settings,
                          interruptCurrentSpeech: true,
                        ),
                      );
                      Navigator.pop(context);
                    },
                  ),
                );
              },
            ),
          ),
        ),
      );
    } catch (e) {
      debugPrint('TTS Voice Error: $e');
      if (!mounted) return;
      showAppDialog(
        context: context,
        dialogLabel: _s('Chyba', 'Error'),
        builder: (context) => AlertDialog(
          semanticLabel: _s('Chyba', 'Error'),
          insetPadding: _dialogInsetPadding(),
          title: Semantics(header: true, child: Text(_s('Chyba', 'Error'))),
          content: Text(
            _s(
              'Výběr hlasu není na tomto zařízení nebo verzi aplikace podporován.',
              'Voice selection is not supported on this device or app version.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_s('OK', 'OK')),
            ),
          ],
        ),
      );
    }
  }

  void _showTutorialDialog() {
    final l10n = AppLocalizations.of(context)!;
    final tabs = [
      (label: l10n.tutorialTabIntro, text: l10n.tutorialIntro),
      (label: l10n.tutorialTabScreenReader, text: l10n.tutorialScreenReader),
      (
        label: l10n.tutorialTabAccessibilityProfiles,
        text: l10n.tutorialAccessibilityProfiles,
      ),
      (label: l10n.tutorialTabBasic, text: l10n.tutorialBasic),
      (label: l10n.tutorialTabScientific, text: l10n.tutorialScientific),
      (label: l10n.tutorialTabStatistics, text: l10n.tutorialStatistics),
      (
        label: l10n.tutorialTabStatsManagement,
        text: l10n.tutorialStatsManagement,
      ),
      (label: l10n.tutorialTabElectrician, text: l10n.tutorialElectrician),
      (label: l10n.tutorialTabUnit, text: l10n.tutorialUnit),
      (label: l10n.tutorialTabTime, text: l10n.tutorialTime),
      (label: l10n.tutorialTabCurrency, text: l10n.tutorialCurrency),
      (label: l10n.tutorialTabFinancial, text: l10n.tutorialFinancial),
    ];
    showAppDialog(
      context: context,
      dialogLabel: l10n.helpTitle,
      builder: (context) =>
          _TutorialDialog(tabs: tabs, parent: this, l10n: l10n),
    );
  }

  void _showStatisticsHelpDialog() {
    final l10n = _l10n;

    Widget _section(String title, List<String> items) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          ...items.map(
            (t) => Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Text(t),
            ),
          ),
        ],
      );
    }

    final ttsText = l10n.statsHelpText;

    showAppDialog(
      context: context,
      dialogLabel: l10n.statsHelpTitle,
      builder: (context) => AlertDialog(
        semanticLabel: l10n.statsHelpTitle,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(header: true, child: Text(l10n.statsHelpTitle)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _section(l10n.statsHelpKeyboardSection, [
                l10n.statsHelpKeyboardSets,
                l10n.statsHelpKeyboardMPlus,
                l10n.statsHelpKeyboardMc,
                l10n.statsHelpKeyboardMr,
                l10n.statsHelpKeyboardStats,
                l10n.statsHelpKeyboardSemicolon,
              ]),
              const Divider(),
              _section(l10n.statsHelpAdvancedSection, [
                l10n.statsHelpAdvancedMean,
                l10n.statsHelpAdvancedSd,
                l10n.statsHelpAdvancedVar,
                l10n.statsHelpAdvancedSum,
                l10n.statsHelpAdvancedMed,
                l10n.statsHelpAdvancedMode,
                l10n.statsHelpAdvancedMin,
                l10n.statsHelpAdvancedMax,
                l10n.statsHelpAdvancedCv,
                l10n.statsHelpAdvancedWmean,
                l10n.statsHelpAdvancedWvar,
                l10n.statsHelpAdvancedWsd,
                l10n.statsHelpAdvancedWcv,
              ]),
              const Divider(),
              _section(l10n.statsHelpFieldsSection, [l10n.statsHelpFieldsDesc]),
              const Divider(),
              _section(l10n.statsHelpWeightedMeanSection, [
                l10n.statsHelpWeightedMeanDesc,
              ]),
              const Divider(),
              _section(l10n.statsHelpTipsSection, [
                '• ${l10n.statsHelpTip1}',
                '• ${l10n.statsHelpTip2}',
                '• ${l10n.statsHelpTip3}',
                '• ${l10n.statsHelpTip4}',
              ]),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  ({String input, FinancialMethod method, FinancialWizardPrefillSource source})?
      _prefillFinancialWizard() {
    final current = display.trim();
    if (current.isNotEmpty && _isFinancialInput(current)) {
      return (
        input: current,
        method: _selectedFinancialMethod,
        source: FinancialWizardPrefillSource.current,
      );
    }
    for (final entry in _history) {
      final input = entry.originalInput;
      if (!entry.success ||
          entry.financialMethod == null ||
          input == null ||
          !_isFinancialInput(input)) {
        continue;
      }
      return (
        input: input,
        method: _financialMethodFromHistory(entry.financialMethod!),
        source: FinancialWizardPrefillSource.history,
      );
    }
    return null;
  }

  FinancialMethod _financialMethodFromHistory(String value) {
    return value == 'simple' ? FinancialMethod.simple : FinancialMethod.compound;
  }

  bool _isFinancialInput(String value) {
    try {
      parseFinancialInput(value);
      return true;
    } on FinancialInputException {
      return false;
    }
  }

  void _showFinancialWizardDialog() {
    final l10n = _l10n;
    final prefill = _prefillFinancialWizard();
    showAppDialog<void>(
      context: context,
      dialogLabel: l10n.financialWizardTitle,
      barrierDismissible: false,
      builder: (dialogContext) => FinancialWizardDialog(
        l10n: l10n,
        initialMethod: prefill?.method ?? _selectedFinancialMethod,
        initialInput: prefill?.input ?? '',
        prefillSource: prefill?.source ?? FinancialWizardPrefillSource.none,
        onCancel: () {
          unawaited(
            announceEvent(
              l10n.financialWizardCancelled,
              category: SpeechCategory.actionConfirm,
              interruptCurrentSpeech: true,
            ),
          );
        },
        onSubmit: (method, rawInput) {
          setState(() {
            _selectedFinancialMethod = method;
            display = rawInput;
          });
          calculateResult();
        },
        announce: (message, {required FinancialWizardAnnouncementKind kind,
            bool interruptCurrentSpeech = false}) async {
          await announceEvent(
            message,
            category: kind == FinancialWizardAnnouncementKind.error
                ? SpeechCategory.error
                : SpeechCategory.navigation,
            interruptCurrentSpeech: interruptCurrentSpeech,
          );
        },
      ),
    );
  }

  void _showFinancialHelpDialog() {
    final l10n = _l10n;
    showAppDialog(
      context: context,
      dialogLabel: l10n.financialHelpTitle,
      builder: (context) => AlertDialog(
        semanticLabel: l10n.financialHelpTitle,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(header: true, child: Text(l10n.financialHelpTitle)),
        content: SingleChildScrollView(
          child: Text(l10n.tutorialFinancial),
        ),
        actions: [
          TextButton(
            onPressed: () {
              unawaited(
                announceEvent(
                  l10n.tutorialFinancial,
                  category: SpeechCategory.actionConfirm,
                  interruptCurrentSpeech: true,
                ),
              );
            },
            child: Text(_s('Přečíst', 'Read')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  void _showPrecisionDialog(DisplayFormat format) {
    showAppDialog(
      context: context,
      dialogLabel: _l10n.precisionTitle,
      builder: (context) => AlertDialog(
        semanticLabel: _l10n.precisionTitle,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(header: true, child: Text(_l10n.precisionTitle)),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            15,
            (i) => ElevatedButton(
              autofocus: i == _precision,
              onPressed: () {
                setState(() {
                  _displayFormat = format;
                  _precision = i;
                  if (_lastNumericValue != null) {
                    _lastResult = _formatNumber(_lastNumericValue!);
                    // Čistě formátový přepis stejné matematické hodnoty:
                    // generace se nemění, platná metadata se pouze překlíčují.
                    _lastExactKey = _lastResult;
                  }
                });
                 announceEvent(
                   _formatDisplayPrecisionAnnouncement(format, i),
                   category: SpeechCategory.actionConfirm,
                 );
                 Navigator.pop(context);
              },
              child: Text('$i'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: Text(_l10n.cancel.toUpperCase()),
          ),
        ],
      ),
    );
  }

  Widget _buildDotMatrixDisplay({double fitScale = 1.0}) {
    final rendered = _renderMemoryOperands(
      display,
      _cursorPosition.clamp(0, display.length),
    );
    String txt = display.isEmpty
        ? (_hasResult ? "" : "_")
        : "${rendered.text.substring(0, rendered.cursor)}_${rendered.text.substring(rendered.cursor)}";
    final scale = _responsiveScale(context);
    // Vzdušnější rozestupy číslic: základní mezera 0.8 → 1.15 LED jednotky
    // a navíc škálování se systémovým písmem, aby slabozrací uživatelé měli
    // čitelnější rozestupy i bez ručního zoomu. Velikost samotných číslic
    // (ledSize) se nemění – delší výrazy jen více využijí horizontální scroll,
    // který už vstupní řádek má (_scrollControllerH + autoscroll ke kurzoru).
    // Výška plátna roste s mezerou (plátno = ledSize*8 + ledSpacing*7),
    // proto musí auto-fit výpočet níže používat stejné konstanty.
    final inputSysFactor = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.5);
    final gap = _thousandGroupGapBase() * _dotMatrixZoom * scale * fitScale;
    return CustomDotMatrixDisplay(
      text: _toBarNotation(txt),
      ledSize: 3.0 * _dotMatrixZoom * scale * fitScale,
      ledSpacing: 1.15 * _dotMatrixZoom * scale * fitScale * inputSysFactor,
      overlineThickness: _overlineThickness,
      overlineHeight: _overlineHeight,
      thousandGroupGap: gap,
      enableThousandGrouping: true,
    );
  }

  /// Převede interní identifikátor tlačítka [label] na znak vkládaný do výrazu.
  String _getExpressionInputToken(String label) {
    switch (label) {
      case 'x²':
        return '²';
      case 'x³':
        return '³';
      default:
        return label;
    }
  }

  String _memoryOperandDisplay(String name) {
    final rational = _rationalMemory[name];
    final useFraction =
        _globalResultNotationPreference == ResultNotationPreference.fraction &&
        rational != null;
    return useFraction
        ? rational.toDisplayString()
        : _formatNumber(_memory[name] ?? 0);
  }

  @visibleForTesting
  String renderMemoryExpressionForTest(String expression, int cursor) =>
      _renderMemoryOperands(expression, cursor).text;

  ({String text, int cursor}) _renderMemoryOperands(
    String expression,
    int cursor,
  ) {
    final matches = RegExp(r'\b[A-Z]\b').allMatches(expression).where((match) {
      final name = match.group(0)!;
      final isExponent =
          name == 'E' &&
          match.start > 0 &&
          match.end + 1 < expression.length &&
          RegExp(r'\d').hasMatch(expression[match.start - 1]) &&
          RegExp(r'[+-]\d').hasMatch(expression.substring(match.end));
      return _memory.containsKey(name) && !isExponent;
    }).toList();
    if (matches.isEmpty) return (text: expression, cursor: cursor);
    final output = StringBuffer();
    var sourceOffset = 0;
    var renderedCursor = 0;
    var cursorMapped = false;
    for (final match in matches) {
      output.write(expression.substring(sourceOffset, match.start));
      if (!cursorMapped && cursor <= match.start) {
        renderedCursor += cursor - sourceOffset;
        cursorMapped = true;
      } else if (!cursorMapped) {
        renderedCursor += match.start - sourceOffset;
      }
      final replacement = _memoryOperandDisplay(match.group(0)!);
      output.write(replacement);
      if (cursor >= match.end) {
        renderedCursor += replacement.length;
      } else if (cursor > match.start) {
        renderedCursor += (cursor - match.start).clamp(0, replacement.length);
        cursorMapped = true;
      }
      if (cursor >= match.end) cursorMapped = true;
      sourceOffset = match.end;
    }
    output.write(expression.substring(sourceOffset));
    if (!cursorMapped) renderedCursor += cursor - sourceOffset;
    return (text: output.toString(), cursor: renderedCursor);
  }

  Widget buildButton(
    String label, {
    Color? color,
    String? semanticLabel,
    FutureOr<void> Function()? onPressed,
    FutureOr<void> Function()? onLongPressed,
    bool expanded = true,
    double fitScale = 1.0,
    IconData? icon,
    bool isKeypadKey = false,
  }) {
    String descriptiveName = semanticLabel ?? _getButtonName(label);
    if (label == 'M+' && _currentMode == CalculatorMode.statistics) {
      descriptiveName += _isEnglish()
          ? ', tap to review and save, long press to set repetition'
          : ', krátký stisk pro kontrolu a uložení, dlouhý stisk pro zadání opakování';
      if (Platform.isWindows) {
        descriptiveName += _isEnglish()
            ? '. Press M to add, Ctrl+M for repetition'
            : '. Stiskněte M pro přidání, Ctrl+M pro opakování';
      }
    }
    if (label == 'PCT') {
      descriptiveName += _isEnglish()
          ? '. Enter value and whole separated by a semicolon, e.g. 30;200.'
          : '. Zadejte hodnotu a celek oddělené středníkem, např. 30;200.';
    }
    if (label == '…') {
      descriptiveName += _isEnglish()
          ? ', tap to toggle period, long press to edit period manually'
          : ', krátký stisk pro přepnutí periody, dlouhý stisk pro ruční úpravu periody';
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scale = _responsiveScale(context);
    final double fit = fitScale.clamp(0.2, 1.0);
    final double gs = scale * fit;
    final sysFactor = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.6);

    final bool isWindowsLandscape =
        Platform.isWindows &&
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final double baseFontForScale = (isKeypadKey && isWindowsLandscape)
        ? (20.0 * 1.4 * _keyboardFontScale * sysFactor * scale).clamp(
            14.0,
            72.0,
          )
        : (20.0 * _keyboardFontScale * sysFactor * gs).clamp(14.0, 72.0);

    final EdgeInsetsGeometry keypadMargin = (isKeypadKey && isWindowsLandscape)
        ? EdgeInsets.symmetric(horizontal: 1 * gs, vertical: 1 * gs)
        : EdgeInsets.all(3 * gs);
    final EdgeInsetsGeometry keypadPadding = (isKeypadKey && isWindowsLandscape)
        ? EdgeInsets.symmetric(horizontal: 2 * gs, vertical: 2 * gs)
        : EdgeInsets.symmetric(horizontal: 4 * gs, vertical: 6 * gs);

    Widget buttonBody = Container(
      margin: keypadMargin,
      constraints: fit < 1.0
          ? const BoxConstraints()
          : BoxConstraints(minHeight: 48.0 * scale, minWidth: 48.0 * scale),
      decoration: BoxDecoration(
        color: color ?? (isDark ? Colors.grey[800] : Colors.grey[300]),
        borderRadius: BorderRadius.zero,
        border: Border.all(color: Colors.black54, width: 0.5),
      ),
      alignment: Alignment.center,
      padding: keypadPadding,
      child: LayoutBuilder(
        builder: (innerContext, innerConstraints) {
          final double keyboardFontSize = baseFontForScale;
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: ExcludeSemantics(
              child: MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.noScaling),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null)
                      Icon(
                        icon,
                        color: color != null
                            ? Colors.white
                            : (isDark ? Colors.white : Colors.black),
                        size: keyboardFontSize,
                      ),
                    if (icon != null && label.isNotEmpty)
                      SizedBox(width: 4 * gs),
                    if (label.isNotEmpty)
                      Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: keyboardFontSize,
                          fontWeight: FontWeight.bold,
                          color: color != null
                              ? Colors.white
                              : (isDark ? Colors.white : Colors.black),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    Future<void> defaultTap() async {
      // R1: žádné předběžné speak(descriptiveName) – hlasové potvrzení
      // generuje samotná akce (_handleButtonPressed/append/clear/...).
      // Předběžné speak by zdvojovalo oznámení stejné informace.
      await _handleButtonPressed(label);
    }

    Widget buttonWidget = Semantics(
      label: descriptiveName,
      button: true,
      enabled: true,
      onLongPress: onLongPressed == null
          ? null
          : () async {
              await onLongPressed();
            },
      onTap: () async {
        if (onPressed != null) {
          await onPressed();
        } else {
          await defaultTap();
        }
      },
      child: InkWell(
        excludeFromSemantics:
            true, // Zamezí TalkBacku vidět InkWell jako samostatný prvek
        onFocusChange: (hasFocus) {
          // Mluvíme pouze pokud není aktivní TalkBack, aby nedocházelo k dvojitému čtení
          if (hasFocus && _isScreenReaderActive != true) speak(descriptiveName);
        },
        onTap: () async {
          if (onPressed != null) {
            await onPressed();
          } else {
            await defaultTap();
          }
        },
        onLongPress: onLongPressed == null
            ? null
            : () async {
                await onLongPressed();
              },
        child: buttonBody,
      ),
    );

    if (expanded) {
      return Expanded(child: buttonWidget);
    } else {
      return buttonWidget;
    }
  }

  List<StatisticsRecord> _parseDisplayToRecords(String text) {
    final parts = text
        .split(';')
        .where((s) => s.trim().isNotEmpty)
        .map((s) => double.parse(s.trim().replaceAll(',', '.')))
        .toList();
    final fieldCount = _currentFieldCount;
    if (fieldCount == 1) {
      return parts.map((v) => StatisticsRecord(values: [v])).toList();
    }
    final records = <StatisticsRecord>[];
    for (int i = 0; i + fieldCount <= parts.length; i += fieldCount) {
      records.add(StatisticsRecord(values: parts.sublist(i, i + fieldCount)));
    }
    if (records.isEmpty || records.length * fieldCount != parts.length) {
      throw FormatException(
        _s(
          'Počet hodnot musí být násobkem počtu polí ($fieldCount).',
          'Number of values must be a multiple of field count ($fieldCount).',
        ),
      );
    }
    return records;
  }

  Future<void> _addSingleValueToStats() async {
    if (!_hasStatsSet) {
      // R9: oznamuje pouze SnackBar (dříve speak + snackbar = duplicita).
      if (mounted) {
        _showAccessibleSnackBar(
          _s(
            'Není vytvořena žádná statistická sada. Nejprve zadejte název pro novou sadu.',
            'No statistics set created. Enter a name for a new set first.',
          ),
        );
        List<StatisticsRecord>? recordsToSave;
        if (display.isNotEmpty) {
          try {
            recordsToSave = _parseDisplayToRecords(display);
          } catch (_) {
            // Hodnoty ze displeje nepůjí zopakovat – po uložení bude
            // ohlášen pouze vznik sady.
          }
        }
        _showCreateStatsSetDialog(context, recordsToSave: recordsToSave);
      }
      return;
    }
    if (display.isEmpty) {
      // R9: oznamuje pouze SnackBar (dříve speak + snackbar = duplicita).
      if (mounted) {
        _showAccessibleSnackBar(
          _s(
            'Displej je prázdný. Zadejte číslo k uložení.',
            'Display is empty. Enter a number to store.',
          ),
        );
      }
      return;
    }
    try {
      final recordsToAdd = _parseDisplayToRecords(display);

      if (recordsToAdd.isEmpty) {
        // R9: oznamuje pouze SnackBar (dříve speak + snackbar = duplicita).
        if (mounted) {
          _showAccessibleSnackBar(
            _s('Žádná platná čísla k uložení.', 'No valid numbers to store.'),
          );
        }
        return;
      }

      // Krátký stisk: vždy kontrolní dialog bez pole pro počet opakování.
      // Jediné oznámení obstará samotný dialog (souhrn) – žádné předběžné
      // hlášení o připravených hodnotách (R9: žádná duplicita).
      _showStatsSaveReviewDialog(recordsToAdd);
    } catch (e) {
      final msg = e is FormatException
          ? e.message
          : _s(
              'Chyba při ukládání do statistické paměti. Zkontrolujte formát dat.',
              'Error storing to statistics memory. Check the data format.',
            );
      // R9: oznamuje pouze SnackBar (dříve speak + snackbar = duplicita).
      if (mounted) {
        _showAccessibleSnackBar(msg);
      }
    }
  }

  Future<void> _handleButtonPressed(String label, {bool silent = false}) async {
    HapticFeedback.selectionClick();
    bool alreadyHandled = false;
    if (label == '…') {
      _togglePeriod();
      return;
    }
    if (label == '1/x') {
      if (_hasResult && _lastResult != 'Error') {
        setState(() {
          display = '1/(ANS)';
          _cursorPosition = display.length;
          _hasResult = false;
          _pendingNegOpens.clear();
          _fractionOverride = null;
        });
        calculateResult();
      } else if (display.trim().isEmpty) {
        unawaited(
          announceEvent(
            _s('Displej je prázdný.', 'Display is empty.'),
            category: SpeechCategory.error,
            interruptCurrentSpeech: true,
          ),
        );
      } else {
        _autoClosePendingNegIfNeeded();
        setState(() {
          display = '1/($display)';
          _cursorPosition = display.length;
          _fractionOverride = null;
        });
        calculateResult();
      }
      return;
    }
    // Chybový stav (_lastResult == 'Error') není platný výsledek: guard se
    // záměrně přeskočí, aby rozpracovaný výraz i kurzor zůstaly a uživatel
    // mohl pokračovat v opravě (identický idiom viz uložení do paměti).
    if (_hasResult && _lastResult != 'Error') {
      setState(() {
        if (['+', '-', '*', '/', '^', '%', 'EXP', 'x²', 'x³'].contains(label)) {
          display = 'ANS';
          _cursorPosition = 3;
          _hasResult = false;
        } else if ([
          'SIN',
          'COS',
          'TAN',
          'ASIN',
          'ACOS',
          'ATAN',
          '√',
          '∛',
          'ABS',
          'LOG',
          'LN',
        ].contains(label)) {
          display = '$label(ANS)';
          _cursorPosition = display.length;
          _hasResult = false;
          if (!silent) {
            final name = _getButtonName(label);
            unawaited(
              announceEvent(
                ['ASIN', 'ACOS', 'ATAN'].contains(label)
                    ? _l10n.inverseResult(name)
                    : _l10n.resultOf(name),
                category: SpeechCategory.actionConfirm,
              ),
            );
          }
          alreadyHandled = true;
        } else if (label == 'ⁿ√') {
          display = 'ANSⁿ√';
          _cursorPosition = 5;
          _hasResult = false;
          alreadyHandled = true;
        } else if (label == '(') {
          display = 'ANS';
          _cursorPosition = 3;
          _hasResult = false;
        } else if (RegExp(r'[0-9.]').hasMatch(label)) {
          display = '';
          _cursorPosition = 0;
          _hasResult = false;
        } else if (label == '°→\'' || label == '\'→°') {
          display = 'ANS';
          _cursorPosition = 3;
          _hasResult = false;
        } else if (label != 'C' && label != 'DEL' && label != '=') {
          display = '';
          _cursorPosition = 0;
          _hasResult = false;
        }
        _pendingNegOpens.clear();
        // Pokračování v práci s výsledkem (ANS) používá numerickou hodnotu;
        // zlomkový pohled se konzistentně vypíná.
        _fractionOverride = null;
        _recomputePendingResult();
      });
      if (alreadyHandled) {
        // R1: tichý přepis ⁿ√ by byl bez SR němý – jediné potvrzení.
        // (SIN-větev výše už vlastní hlášku má, tu nedvojovat.)
        // Při aktivní čtečce oznamuje změna displeje (liveRegion).
        if (label == 'ⁿ√' && !silent) {
          unawaited(
            announceEvent(
              _getButtonName(label),
              category: SpeechCategory.valueChange,
            ),
          );
        }
        return;
      }
    }

    if (label == 'C') {
      clear();
    } else if (label == 'DEL') {
      backspace();
    } else if (label == '=') {
      calculateResult();
    } else if (label == 'M+') {
      if (_currentMode == CalculatorMode.statistics) {
        // Logika pro krátký a dlouhý stisk je obsloužena v `buildButton`
        // Pokud je vyvoláno zde (např. klávesnice), defaultně provedeme krátký stisk
        _addSingleValueToStats();
      } else {
        unawaited(
          announceEvent(
            _s(
              'Tlačítko M plus je dostupné pouze ve statistickém režimu.',
              'The M+ button is available only in statistics mode.',
            ),
            category: SpeechCategory.error,
          ),
        );
      }
    } else if (label == 'MC') {
      if (_currentMode == CalculatorMode.statistics) {
        if (!_hasStatsSet) {
          // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
          if (mounted) {
            _showAccessibleSnackBar(
              _s('Není vytvořena žádná sada.', 'No set created.'),
            );
          }
          return;
        }
        setState(() {
          _statsMemory.clear();
        });
        _saveStatsData();
        final setName = _statsSets[_currentStatsSetIndex].name;
        // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
        if (mounted) {
          _showAccessibleSnackBar(
            _s(
              'Paměť sady $setName byla smazána.',
              'Memory of set $setName was cleared.',
            ),
          );
        }
      } else {
        unawaited(
          announceEvent(
            _s(
              'Tlačítko M C je dostupné pouze ve statistickém režimu.',
              'The MC button is available only in statistics mode.',
            ),
            category: SpeechCategory.error,
          ),
        );
      }
    } else if (label == 'MR') {
      if (_currentMode == CalculatorMode.statistics) {
        if (!_hasStatsSet) {
          // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
          if (mounted) {
            _showAccessibleSnackBar(
              _s('Není vytvořena žádná sada.', 'No set created.'),
            );
          }
          return;
        }
        if (_statsMemory.isEmpty) {
          // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
          if (mounted) {
            _showAccessibleSnackBar(_statsEmptyMessage());
          }
        } else {
          _showStatisticsMemoryDialog();
        }
      } else {
        unawaited(
          announceEvent(
            _s(
              'Tlačítko M R je dostupné pouze ve statistickém režimu.',
              'The MR button is available only in statistics mode.',
            ),
            category: SpeechCategory.error,
          ),
        );
      }
    } else if (label == 'STATS') {
      if (_currentMode == CalculatorMode.statistics) {
        if (!_hasStatsSet) {
          // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
          if (mounted) {
            _showAccessibleSnackBar(
              _s('Není vytvořena žádná sada.', 'No set created.'),
            );
          }
          return;
        }
        if (_statsMemory.isEmpty) {
          // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
          if (mounted) {
            _showAccessibleSnackBar(_statsEmptyMessage());
          }
        } else {
          _showStatisticsSummaryDialog();
        }
      } else {
        unawaited(
          announceEvent(
            _s(
              'Statistický souhrn je dostupný pouze ve statistickém režimu.',
              'Statistics summary is available only in statistics mode.',
            ),
            category: SpeechCategory.error,
          ),
        );
      }
    } else if (label == 'SETS') {
      if (_currentMode == CalculatorMode.statistics) {
        _showStatsSetsDialog();
      } else {
        unawaited(
          announceEvent(
            _s(
              'Správa sad je dostupná pouze ve statistickém režimu.',
              'Manage sets is available only in statistics mode.',
            ),
            category: SpeechCategory.error,
          ),
        );
      }
    } else if (_electricianCalculationFromButton(label) != null) {
      if (_currentMode == CalculatorMode.electrician) {
        _selectElectricianCalculation(
          _electricianCalculationFromButton(label)!,
        );
      } else {
        append(_getExpressionInputToken(label), silent: silent);
      }
    } else if ([
      'MEAN',
      'SD',
      'VAR',
      'MED',
      'MODE',
      'CV',
      'SUM',
      'WMEAN',
      'WVAR',
      'WSD',
      'WCV',
      'MIN',
      'MAX',
    ].contains(label)) {
      if (_currentMode == CalculatorMode.statistics) {
        try {
          if (_statsMemory.isEmpty) {
            unawaited(
              announceEvent(
                _statsEmptyMessage(),
                category: SpeechCategory.error,
              ),
            );
            return;
          }

          final fieldNames = _statsSets[_currentStatsSetIndex].fieldNames;
          final isWeightedLabel =
              label == 'WMEAN' ||
              label == 'WVAR' ||
              label == 'WSD' ||
              label == 'WCV';

          String resStr = '0';
          String spoken = '';
          double? numericResult;
          bool isMeanExact = false;
          Rational? meanExactRat;
          bool meanEligible = false;
          bool weightedEligible = false;

          // Vážené charakteristiky: jediný výpočet i jediná validace
          // pro WMEAN, WVAR, WSD a WCV (pole 0 = hodnoty, pole 1 = váhy).
          // Při chybě se oznamuje důvod a výpočet se přeruší; jinak se
          // výsledky uloží do proměnných a projdou společným setState níže.
          if (isWeightedLabel) {
            final weighted = _computeWeightedStats();
            if (weighted == null) {
              unawaited(
                announceEvent(
                  label == 'WMEAN'
                      ? _s(
                          'Vážený průměr vyžaduje alespoň 2 pole (hodnoty a váhy).',
                          'Weighted mean requires at least 2 fields (values and weights).',
                        )
                      : _l10n.statsWeightedNeedsTwoFields,
                  category: SpeechCategory.error,
                ),
              );
              return;
            }
            if (!weighted.isOk) {
              unawaited(
                announceEvent(
                  _weightedStatsFailureMessage(weighted.failure!, label),
                  category: SpeechCategory.error,
                ),
              );
              return;
            }
            double? value;
            if (label == 'WMEAN') {
              value = weighted.wmean;
            } else if (label == 'WVAR') {
              value = weighted.wvar;
            } else if (label == 'WSD') {
              value = weighted.wsd;
            } else {
              value = weighted.wcv;
            }
            final context = _s(
              '(pole ${fieldNames[0]} váženo polem ${fieldNames[1]})',
              '(field ${fieldNames[0]} weighted by field ${fieldNames[1]})',
            );
            if (value == null) {
              // WCV: vážený průměr je nulový – stejně jako CV ukážeme Err.
              resStr = 'Err';
              spoken = _l10n.statsWeightedCvZeroMean;
            } else {
              resStr = _formatNumberSmart(value);
              numericResult = value;
              // Nabídka zlomku zůstává jen u WMEAN (stejně jako dřív).
              weightedEligible =
                  label == 'WMEAN' &&
                  decimalToNonTrivialFraction(value) != null;
              final valSpoken = _formatSpokenNumber(value);
              if (label == 'WMEAN') {
                spoken = _s(
                  'Vážený průměr z paměti je $valSpoken $context',
                  'Weighted mean from memory is $valSpoken $context',
                );
              } else if (label == 'WVAR') {
                spoken = _s(
                  'Vážený rozptyl z paměti je $valSpoken $context',
                  'Weighted variance from memory is $valSpoken $context',
                );
              } else if (label == 'WSD') {
                spoken = _s(
                  'Vážená směrodatná odchylka z paměti je $valSpoken $context',
                  'Weighted standard deviation from memory is $valSpoken $context',
                );
              } else {
                spoken = _s(
                  'Vážený variační koeficient je $valSpoken procent $context',
                  'Weighted coefficient of variation is $valSpoken percent $context',
                );
              }
            }
          }

          // Pro vážené výpočty se snapshot dál nepoužije (větev if/else
          // níže se pro WMEAN/WVAR/WSD/WCV neaktivuje). Pole 0 je ale
          // už ověřené výše, proto se pro něj bere bezpečný index, aby
          // se případný chybějící záznam neprojevil jako RangeError.
          final snapshot = _computeStatisticsSnapshot(
            isWeightedLabel ? 0 : -1,
          )!;

          final fieldUnit =
              _statsSets.isNotEmpty &&
                  _selectedFieldIndex <
                      _statsSets[_currentStatsSetIndex].fieldUnits.length
              ? _statsSets[_currentStatsSetIndex]
                    .fieldUnits[_selectedFieldIndex]
              : null;
          final fieldUnitSpoken = fieldUnit != null
              ? _s(
                  ' v ${_getUnitSpeech(fieldUnit, context: 'z')}',
                  ' in ${_getUnitSpeech(fieldUnit)}',
                )
              : '';
          // Index musí být v rozsahu – vážené výpočty sem nově také
          // procházejí a nesmějí spadnout na RangeError.
          final labelFieldIndex = _selectedFieldIndex < fieldNames.length
              ? _selectedFieldIndex
              : 0;
          final fieldLabelSpoken = _currentFieldCount > 1
              ? _s(
                  ' pro pole ${fieldNames[labelFieldIndex]}$fieldUnitSpoken',
                  ' for field ${fieldNames[labelFieldIndex]}$fieldUnitSpoken',
                )
              : fieldUnitSpoken;

          if (label == 'MEAN') {
            resStr = _formatNumberSmart(snapshot.mean);
            numericResult = snapshot.mean;
            final valList = _getFieldValues(_selectedFieldIndex);
            if (valList.isNotEmpty) {
              final bool allIntegers = valList.every(
                (x) =>
                    x.isFinite &&
                    x == x.roundToDouble() &&
                    x.abs() <= 9007199254740992.0,
              );
              if (allIntegers) {
                try {
                  BigInt sumBig = BigInt.zero;
                  for (final x in valList) {
                    sumBig += BigInt.from(x.round());
                  }
                  final countBig = BigInt.from(valList.length);
                  final rat = Rational(sumBig, countBig);
                  if (rat.denominator != BigInt.one) {
                    meanExactRat = rat;
                    isMeanExact = true;
                  }
                } catch (_) {}
              }
            }
            final fracMean = decimalToNonTrivialFraction(snapshot.mean);
            meanEligible = isMeanExact || fracMean != null;

            final bool showFractionDirectly =
                _globalResultNotationPreference ==
                    ResultNotationPreference.fraction &&
                isMeanExact &&
                meanExactRat != null;
            final spokenVal = showFractionDirectly
                ? meanExactRat!.toDisplayString().replaceAll(
                    '/',
                    _s(' lomeno ', ' over '),
                  )
                : _formatSpokenNumber(snapshot.mean);
            spoken = _s(
              'Průměr${fieldLabelSpoken} z paměti je $spokenVal',
              'Mean${fieldLabelSpoken} from memory is $spokenVal',
            );
          } else if (label == 'SUM') {
            final value = snapshot.sum;
            if (value == null) {
              resStr = 'Err';
              spoken = _s(
                'Součet hodnot${fieldLabelSpoken} nelze reprezentovat.',
                'Sum of values${fieldLabelSpoken} cannot be represented.',
              );
            } else {
              resStr = _formatNumberSmart(value);
              numericResult = value;
              spoken = _s(
                'Součet hodnot${fieldLabelSpoken} je ${_formatSpokenNumber(value)}',
                'Sum of values${fieldLabelSpoken} is ${_formatSpokenNumber(value)}',
              );
            }
          } else if (label == 'VAR') {
            final value = snapshot.variance;
            if (value == null) {
              resStr = 'Err';
              spoken = _s(
                'Rozptyl nelze reprezentovat.',
                'Variance cannot be represented.',
              );
            } else {
              resStr = _formatNumberSmart(value);
              numericResult = value;
              spoken = _s(
                'Rozptyl${fieldLabelSpoken} z paměti je ${_formatSpokenNumber(value)}',
                'Variance${fieldLabelSpoken} from memory is ${_formatSpokenNumber(value)}',
              );
            }
          } else if (label == 'SD') {
            final value = snapshot.sd;
            if (value == null) {
              resStr = 'Err';
              spoken = _s(
                'Směrodatnou odchylku nelze reprezentovat.',
                'Standard deviation cannot be represented.',
              );
            } else {
              resStr = _formatNumberSmart(value);
              numericResult = value;
              spoken = _s(
                'Směrodatná odchylka${fieldLabelSpoken} z paměti je ${_formatSpokenNumber(value)}',
                'Standard deviation${fieldLabelSpoken} from memory is ${_formatSpokenNumber(value)}',
              );
            }
          } else if (label == 'MED') {
            resStr = _formatNumberSmart(snapshot.median);
            numericResult = snapshot.median;
            spoken = _s(
              'Medián${fieldLabelSpoken} z paměti je ${_formatSpokenNumber(snapshot.median)}',
              'Median${fieldLabelSpoken} from memory is ${_formatSpokenNumber(snapshot.median)}',
            );
          } else if (label == 'MODE') {
            if (!snapshot.modeExists) {
              final firstValue = _getFieldValues(_selectedFieldIndex).first;
              resStr = _formatNumberSmart(firstValue);
              numericResult = firstValue;
              spoken = _s(
                'Modus${fieldLabelSpoken} neexistuje, všechny hodnoty se vyskytují pouze jednou.',
                'No mode${fieldLabelSpoken} exists, all values occur only once.',
              );
            } else {
              resStr = snapshot.modes
                  .map((m) => _formatNumberSmart(m))
                  .join(';');
              numericResult = snapshot.modes.first;
              final modesSpoken = snapshot.modes
                  .map((m) => _formatSpokenNumber(m))
                  .join(_s(' a ', ' and '));
              if (snapshot.modes.length == 1) {
                spoken = _s(
                  'Modus${fieldLabelSpoken} z paměti je $modesSpoken, vyskytuje se ${snapshot.modeOccurrenceCount} krát',
                  'Mode${fieldLabelSpoken} from memory is $modesSpoken, occurs ${snapshot.modeOccurrenceCount} times',
                );
              } else {
                spoken = _s(
                  'Modusy${fieldLabelSpoken} z paměti jsou $modesSpoken, vyskytují se ${snapshot.modeOccurrenceCount} krát',
                  'Modes${fieldLabelSpoken} from memory are $modesSpoken, occur ${snapshot.modeOccurrenceCount} times',
                );
              }
            }
          } else if (label == 'CV') {
            if (snapshot.cv == null) {
              spoken = _s(
                'Nelze vypočítat variační koeficient${fieldLabelSpoken}, průměr je nula.',
                'Cannot calculate coefficient of variation${fieldLabelSpoken}, mean is zero.',
              );
              resStr = 'Err';
            } else {
              resStr = _formatNumberSmart(snapshot.cv!);
              numericResult = snapshot.cv!;
              spoken = _s(
                'Variační koeficient${fieldLabelSpoken} je ${_formatSpokenNumber(snapshot.cv!)} procent',
                'Coefficient of variation${fieldLabelSpoken} is ${_formatSpokenNumber(snapshot.cv!)} percent',
              );
            }
          } else if (label == 'MIN') {
            resStr = _formatNumberSmart(snapshot.min);
            numericResult = snapshot.min;
            spoken = _s(
              'Minimální hodnota${fieldLabelSpoken} je ${_formatSpokenNumber(snapshot.min)}',
              'Minimum${fieldLabelSpoken} is ${_formatSpokenNumber(snapshot.min)}',
            );
          } else if (label == 'MAX') {
            resStr = _formatNumberSmart(snapshot.max);
            numericResult = snapshot.max;
            spoken = _s(
              'Maximální hodnota${fieldLabelSpoken} je ${_formatSpokenNumber(snapshot.max)}',
              'Maximum${fieldLabelSpoken} is ${_formatSpokenNumber(snapshot.max)}',
            );
          }

          setState(() {
            _lastResult = resStr;
            _hasResult = true;
            display = resStr;
            _cursorPosition = display.length;
            _lastNumericValue = numericResult;
            if (label == 'MEAN' && isMeanExact && meanExactRat != null) {
              _lastExact = RationalValue(meanExactRat);
              _lastExactKey = resStr;
              _lastResultIsPlainNumeric = true;
              _lastResultIsApproxFractionStat = false;
              _lastResultIsApproxStatFraction = false;
            } else if (label == 'MEAN' && meanEligible) {
              _lastResultIsPlainNumeric = false;
              _lastResultIsApproxFractionStat = true;
              _lastResultIsApproxStatFraction = true;
              _lastExact = null;
              _lastExactKey = '';
            } else if (weightedEligible) {
              // Vážený průměr: stejná nabídka přibližného zlomku jako dřív.
              _lastResultIsPlainNumeric = false;
              _lastResultIsApproxFractionStat = true;
              _lastResultIsApproxStatFraction = true;
              _lastExact = null;
              _lastExactKey = '';
            } else {
              _lastResultIsPlainNumeric = false;
              _lastResultIsApproxFractionStat = false;
              _lastResultIsApproxStatFraction = false;
              _lastExact = null;
              _lastExactKey = '';
            }
            _fractionOverride = null;
            _resultGeneration++;
            _lastExactGeneration = _resultGeneration;
          });
          // R4: jedna hláška jednotným kanálem (dříve force-bypass přes SR).
          unawaited(
            announceEvent(
              spoken,
              category: SpeechCategory.actionConfirm,
              isNumeric: true,
              interruptCurrentSpeech: true,
            ),
          );
          _addToHistory('STATS($label)', resStr, numericValue: numericResult);
        } catch (e) {
          unawaited(
            announceEvent(
              _s(
                'Chyba statistického výpočtu.',
                'Statistics calculation error.',
              ),
              category: SpeechCategory.error,
              interruptCurrentSpeech: true,
            ),
          );
        }
      } else {
        append(_getExpressionInputToken(label), silent: silent);
      }
    } else if (label == 'STO') {
      _isStoreMode = true;
      // R9: oznamuje pouze SnackBar (dříve speak + announce = duplicita).
      if (mounted) {
        _showAccessibleSnackBar(_l10n.selectMemory);
      }
    } else if (label == 'RCL') {
      _isRecallMode = true;
      // R9: oznamuje pouze SnackBar (dříve speak + announce = duplicita).
      if (mounted) {
        _showAccessibleSnackBar(_l10n.selectMemoryRecall);
      }
    } else if (label == 'CLR') {
      final cleared = _occupiedMemoryVariableNames();
      setState(() {
        _memory.updateAll((key, value) => 0);
        // Racionální vazby se mažou společně s číselnou pamětí (jinak by
        // zastaralý záznam v _rationalMemory obnovil smazanou hodnotu přes RCL).
        _rationalMemory.clear();
        _memoryOccupied.clear();
      });
      _saveStatsData();
      final clearedMsg = _memoryClearedMessage(cleared);
      // R9: oznamuje pouze SnackBar (dříve speak + announce = duplicita).
      if (mounted) {
        _showAccessibleSnackBar(clearedMsg);
      }
    } else if (_memory.containsKey(label)) {
      _handleMemoryVariable(label);
    } else if (label == 'EXP') {
      // R1: jediné oznámení správným jménem (append by řekl jen písmeno "E").
      append('E', silent: true);
      if (!silent) {
        unawaited(
          announceEvent(
            _getButtonName('EXP'),
            category: SpeechCategory.actionConfirm,
          ),
        );
      }
    } else if ([
      'SIN',
      'COS',
      'TAN',
      'ASIN',
      'ACOS',
      'ATAN',
      '√',
      '∛',
      'ABS',
      'LOG',
      'LN',
    ].contains(label)) {
      _insertAtCursor('$label(', cursorOffset: 0);
      if (!silent) {
        unawaited(
          announceEvent(
            _getButtonName(label),
            category: SpeechCategory.actionConfirm,
          ),
        );
      }
    } else if (label == 'DMS') {
      // 1. Získat text PŘED kurzorem
      String textBefore = display.substring(0, _cursorPosition);

      // 2. Hledáme poslední číselný blok a případný existující DMS symbol
      // Regex hledá: (číslo)(volitelný symbol)(volitelné další číslice na konci)
      RegExp dmsSearch = RegExp(r'''(\d+(?:\.\d+)?)([°'\"])?(\d+)?$''');
      Match? match = dmsSearch.firstMatch(textBefore);

      if (match != null) {
        String? symbol = match.group(2);
        String? trailingDigits = match.group(3);

        if (trailingDigits == null && symbol != null) {
          // Jsme těsně za symbolem (např. "36°"), budeme ho cyklovat
          String nextSymbol = '°';
          String spoken = _l10n.degreesUnit;
          if (symbol == '°') {
            nextSymbol = "'";
            spoken = _l10n.minutesUnit;
          } else if (symbol == "'") {
            nextSymbol = '"';
            spoken = _l10n.secondsUnit;
          }

          setState(() {
            display =
                display.substring(0, _cursorPosition - 1) +
                nextSymbol +
                display.substring(_cursorPosition);
          });
          unawaited(
            announceEvent(spoken, category: SpeechCategory.actionConfirm),
          );
        } else {
          // Jsme za číslem (např. "36°25" nebo jen "36"), určíme co vložit
          String toInsert = '°';
          String spoken = _l10n.degreesUnit;

          if (symbol == '°') {
            toInsert = "'";
            spoken = _l10n.minutesUnit;
          } else if (symbol == "'") {
            toInsert = '"';
            spoken = _l10n.secondsUnit;
          }

          append(toInsert, silent: true);
          unawaited(
            announceEvent(spoken, category: SpeechCategory.actionConfirm),
          );
        }
      } else {
        // Nenalezeno žádné číslo před kurzorem, vložíme výchozí stupně
        append('°', silent: true);
        unawaited(
          announceEvent(
            _l10n.degreesUnit,
            category: SpeechCategory.actionConfirm,
          ),
        );
      }
    } else if (['°→\'', '\'→°', '°→RAD', 'RAD→°'].contains(label)) {
      try {
        double val = display.isNotEmpty
            ? _evaluateExpression(display)
            : (_lastNumericValue ?? 0.0);
        if (label == '°→\'') {
          // Převod na DMS
          String dmsStr = _formatAsDMS(val);
          setState(() {
            _lastResult = dmsStr;
            _hasResult = true;
            display = '';
            _cursorPosition = 0;
            _lastNumericValue = val;
            // R10: DMS kontext – zlomek nevhodný (stale flag fix).
            _lastResultIsPlainNumeric = false;
            _invalidateApproxStatFractionFlags();
            _fractionOverride = null;
            // Nový výsledek ruší přesná metadata (klíč + generace).
            _lastExact = null;
            _lastExactKey = '';
            _resultGeneration++;
            _lastExactGeneration = _resultGeneration;
          });
          // Formátování pro TTS: "12°34'5\"" -> "12 stupňů, 34 minut a 5 sekund"
          String spokenDms = _formatDmsSpeech(dmsStr);
          // R4: jedna hláška jednotným kanálem (dříve force-bypass přes SR).
          unawaited(
            announceEvent(
              _l10n.resultIs(spokenDms),
              category: SpeechCategory.actionConfirm,
              isNumeric: true,
              interruptCurrentSpeech: true,
            ),
          );
        } else if (label == '\'→°') {
          // Převod na desetinné stupně
          String decimalStr = val
              .toStringAsFixed(4)
              .replaceAll(RegExp(r'\.0+$'), '')
              .replaceAll(RegExp(r'0+$'), '');
          setState(() {
            _lastResult = decimalStr;
            _hasResult = true;
            display = '';
            _cursorPosition = 0;
            _lastNumericValue = val;
            // R10: DMS kontext – zlomek nevhodný (stale flag fix).
            _lastResultIsPlainNumeric = false;
            _invalidateApproxStatFractionFlags();
            _fractionOverride = null;
            // Nový výsledek ruší přesná metadata (klíč + generace).
            _lastExact = null;
            _lastExactKey = '';
            _resultGeneration++;
            _lastExactGeneration = _resultGeneration;
          });
          // R4/R6: jedna hláška jednotným kanálem, oddělovač podle jazyka.
          unawaited(
            announceEvent(
              _l10n.resultIs(
                '${_localizeDecimalSeparator(decimalStr)} ${_l10n.degreesUnit}',
              ),
              category: SpeechCategory.actionConfirm,
              isNumeric: true,
              interruptCurrentSpeech: true,
            ),
          );
        } else {
          final converted = label == '°→RAD'
              ? val * math.pi / 180.0
              : val * 180.0 / math.pi;
          final result = _formatNumberSmart(converted);
          final fromUnit = label == '°→RAD'
              ? _s('stupňů', 'degrees')
              : _s('radiánů', 'radians');
          final toUnit = label == '°→RAD'
              ? _s('radiánů', 'radians')
              : _s('stupňů', 'degrees');
          setState(() {
            _lastResult = result;
            _hasResult = true;
            display = '';
            _cursorPosition = 0;
            _lastNumericValue = converted;
            // R10: kontext převodu – zlomek nevhodný (stale flag fix).
            _lastResultIsPlainNumeric = false;
            _invalidateApproxStatFractionFlags();
            _fractionOverride = null;
            // Nový výsledek ruší přesná metadata (klíč + generace).
            _lastExact = null;
            _lastExactKey = '';
            _resultGeneration++;
            _lastExactGeneration = _resultGeneration;
          });
          // R4: jedna hláška jednotným kanálem (dříve force-bypass přes SR).
          unawaited(
            announceEvent(
              _l10n.resultIs(
                '${_formatSpokenNumber(val)} $fromUnit = ${_formatSpokenNumber(converted)} $toUnit',
              ),
              category: SpeechCategory.actionConfirm,
              isNumeric: true,
              interruptCurrentSpeech: true,
            ),
          );
        }
      } catch (e) {
        unawaited(
          announceEvent(
            _l10n.conversionError,
            category: SpeechCategory.error,
            interruptCurrentSpeech: true,
          ),
        );
      }
    } else if (label == '\u03C0') {
      append(_getExpressionInputToken(label), silent: silent);
    } else if (label == 'PCT') {
      _calculatePercentOf();
    } else if (label == 'NOW' || label == 'TEĎ') {
      if (_currentMode == CalculatorMode.time) {
        _insertCurrentTime();
      } else {
        append(_getExpressionInputToken(label), silent: silent);
      }
    } else if (label == 'DIFF' || label == 'ROZDÍL') {
      if (_currentMode == CalculatorMode.time) {
        // R1: jediné oznámení (dříve append mluvil ";" a hned další speak).
        append(';', silent: true);
        if (!silent) {
          unawaited(
            announceEvent(
              _s('středník, rozdíl', 'semicolon, difference'),
              category: SpeechCategory.actionConfirm,
            ),
          );
        }
      } else {
        append(_getExpressionInputToken(label), silent: silent);
      }
    } else if (label == 'TO_SEC' || label == 'NA SEKUNDY') {
      if (_currentMode == CalculatorMode.time) {
        try {
          if (display.trim().isEmpty && _hasResult) {
            display = _lastResult;
          }
          final sec = _parseHmsToSeconds(display.trim());
          final secStr = sec.toString();
          // R10: zdroj před vymazáním (dříve historie s prázdným výrazem).
          final src = display.trim().isEmpty && _hasResult
              ? _lastResult
              : display.trim();
          setState(() {
            _lastResult = secStr;
            display = '';
            _hasResult = true;
            _lastNumericValue = sec.toDouble();
            // Nový výsledek ruší přesná metadata (klíč + generace).
            _lastExact = null;
            _lastExactKey = '';
            _resultGeneration++;
            _lastExactGeneration = _resultGeneration;
          });
          // První část hlášky: hodnota + skloňovaná jednotka podle vstupu
          // a přepínače desetinných minut (viz [_timeSourcePhrase]).
          final from = _timeSourcePhrase(src, sec);
          // R4/R6: jedna hláška jednotným kanálem, oddělovač podle jazyka.
          unawaited(
            announceEvent(
              _l10n.timeToSecResult(
                _localizeDecimalSeparator(from.value),
                from.unit,
                secStr,
                _getUnitSpeech('s', value: sec.toDouble()),
              ),
              category: SpeechCategory.actionConfirm,
              isNumeric: true,
              interruptCurrentSpeech: true,
            ),
          );
          _addToHistory(
            src.isEmpty ? secStr : src,
            secStr,
            numericValue: sec.toDouble(),
          );
        } catch (e) {
          unawaited(
            announceEvent(
              _l10n.timeInvalidFormat,
              category: SpeechCategory.error,
              interruptCurrentSpeech: true,
            ),
          );
        }
      } else {
        append(_getExpressionInputToken(label), silent: silent);
      }
    } else if (label == 'TO_HMS' || label == 'NA ČAS') {
      if (_currentMode == CalculatorMode.time) {
        try {
          String src = display.trim();
          if (src.isEmpty && _hasResult) src = _lastResult;
          final totalSec = _parseHmsToSeconds(src);
          final hms = _formatSecondsToHms(totalSec);
          final v = totalSec.toDouble();
          // První část hlášky: hodnota + skloňovaná jednotka podle vstupu
          // a přepínače desetinných minut (viz [_timeSourcePhrase]).
          final from = _timeSourcePhrase(src, totalSec);
          setState(() {
            _lastResult = hms;
            display = '';
            _hasResult = true;
            _lastNumericValue = v;
            // Nový výsledek ruší přesná metadata (klíč + generace).
            _lastExact = null;
            _lastExactKey = '';
            _resultGeneration++;
            _lastExactGeneration = _resultGeneration;
          });
          // R4: jedna hláška jednotným kanálem (dříve force-bypass přes SR).
          unawaited(
            announceEvent(
              _l10n.timeToHmsResult(
                _localizeDecimalSeparator(from.value),
                from.unit,
                hms,
              ),
              category: SpeechCategory.actionConfirm,
              isNumeric: true,
              interruptCurrentSpeech: true,
            ),
          );
          _addToHistory(src.isEmpty ? _lastResult : src, hms, numericValue: v);
        } catch (e) {
          unawaited(
            announceEvent(
              _l10n.timeInvalidFormat,
              category: SpeechCategory.error,
              interruptCurrentSpeech: true,
            ),
          );
        }
      } else {
        append(_getExpressionInputToken(label), silent: silent);
      }
    } else if (label == ':') {
      _autoClosePendingNegIfNeeded();
      append(':', silent: silent);
    } else if (label == '±') {
      _handleNegativeButton();
    } else if (label == ')') {
      // Blokovat prázdné "(-)" – musí obsahovat číslo
      if (_pendingNegOpens.isNotEmpty) {
        final p = _pendingNegOpens.last;
        if (_cursorPosition > p + 2) {
          if (!_canAutoClosePendingNeg(p)) {
            // uvnitř je prázdné nebo neplatné – nedovolit další ')'
            // Pokud je to prázdné "(-", zablokuj
            final inner = display.substring(p + 2, _cursorPosition);
            if (!RegExp(r'\d').hasMatch(inner)) {
              unawaited(
                announceEvent(
                  _s('Nejprve zadejte číslo', 'Enter number first'),
                  category: SpeechCategory.error,
                ),
              );
              return;
            }
          }
        } else {
          // Kurzour těsně za "(-" bez čísla
          unawaited(
            announceEvent(
              _s('Nejprve zadejte číslo', 'Enter number first'),
              category: SpeechCategory.error,
            ),
          );
          return;
        }
      }
      // Pokud je pending NEG a lze bezpečně uzavřít, konzumuj ho místo duplicity
      if (_pendingNegOpens.isNotEmpty &&
          _canAutoClosePendingNeg(_pendingNegOpens.last)) {
        _autoClosePendingNegIfNeeded(force: true);
        if (!silent) {
          unawaited(
            announceEvent(
              _getButtonName(')'),
              category: SpeechCategory.actionConfirm,
            ),
          );
        }
      } else {
        // Zabránit duplicitnímu "))" těsně za kurzorem
        if (_cursorPosition < display.length &&
            display[_cursorPosition] == ')') {
          setState(() => _cursorPosition++);
          if (!silent) {
            unawaited(
              announceEvent(
                _getButtonName(')'),
                category: SpeechCategory.actionConfirm,
              ),
            );
          }
        } else {
          append(')', silent: silent);
        }
      }
    } else {
      // Guard: pokud je otevřen NEG bez čísla, povolit jen číslice, '.' a případně další NEG již blokován
      if (_pendingNegOpens.isNotEmpty) {
        final p = _pendingNegOpens.last;
        final insideEmpty =
            _cursorPosition <= p + 2 ||
            !RegExp(r'\d').hasMatch(display.substring(p + 2, _cursorPosition));
        if (insideEmpty) {
          // povolit jen číslice a '.' uvnitř prázdného NEG
          if (!RegExp(r'^[0-9.]$').hasMatch(label)) {
            unawaited(
              announceEvent(
                _s('Nejprve zadejte číslo', 'Enter number first'),
                category: SpeechCategory.error,
              ),
            );
            return;
          }
        }
      }
      // Před operátory a funkcemi auto-uzavři NEG pokud je číslo dokončeno
      const operators = [
        '+',
        '-',
        '*',
        '/',
        '^',
        '%',
        '(',
        ';',
        '!',
        'x²',
        'x³',
        'EXP',
      ];
      if (operators.contains(label)) {
        _autoClosePendingNegIfNeeded();
      }
      // Také před vkládáním funkcí/proměnných auto-uzavři
      if (RegExp(r'^[A-Z]$').hasMatch(label) ||
          [
            'SIN',
            'COS',
            'TAN',
            'ASIN',
            'ACOS',
            'ATAN',
            '√',
            '∛',
            'ABS',
            'LOG',
            'LN',
            'ⁿ√',
            'π',
            'e',
            'ANS',
          ].contains(label)) {
        _autoClosePendingNegIfNeeded();
      }
      append(_getExpressionInputToken(label), silent: silent);
    }
  }

  void _calculatePercentOf() {
    if (display.isEmpty) {
      // R4: jedna chybová hláška jednotným kanálem (dříve force-bypass).
      unawaited(
        announceEvent(
          _s(
            'Displej je prázdný. Zadejte hodnotu a celek oddělené středníkem, např. 30;200.',
            'Display is empty. Enter value and whole separated by a semicolon, e.g. 30;200.',
          ),
          category: SpeechCategory.error,
          interruptCurrentSpeech: true,
        ),
      );
      return;
    }
    final originalDisplay = display;
    final parts = display
        .split(';')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length != 2) {
      unawaited(
        announceEvent(
          _s(
            'Zadejte dvě hodnoty oddělené středníkem: hodnota;celek.',
            'Enter two values separated by a semicolon: value;whole.',
          ),
          category: SpeechCategory.error,
          interruptCurrentSpeech: true,
        ),
      );
      return;
    }
    try {
      final value = _evaluateExpression(parts[0]);
      final whole = _evaluateExpression(parts[1]);
      if (whole == 0) {
        unawaited(
          announceEvent(
            _s('Celek nesmí být nula.', 'The whole must not be zero.'),
            category: SpeechCategory.error,
            interruptCurrentSpeech: true,
          ),
        );
        return;
      }
      final percent = value / whole * 100;
      final resStr = _formatNumberSmart(percent);
      final spoken = _s(
        '${_formatSpokenNumber(value)} je ${_formatSpokenNumber(percent)} procent z ${_formatSpokenNumber(whole)}',
        '${_formatSpokenNumber(value)} is ${_formatSpokenNumber(percent)} percent of ${_formatSpokenNumber(whole)}',
      );
      setState(() {
        _lastResult = resStr;
        _hasResult = true;
        display = resStr;
        _cursorPosition = display.length;
        _lastNumericValue = percent;
        // R10: kontext procent – zlomek nevhodný (stale flag fix).
        _lastResultIsPlainNumeric = false;
        _invalidateApproxStatFractionFlags();
        _fractionOverride = null;
        // Nový výsledek ruší přesná metadata (klíč + generace).
        _lastExact = null;
        _lastExactKey = '';
        _resultGeneration++;
        _lastExactGeneration = _resultGeneration;
      });
      // R4: jedna hláška jednotným kanálem (dříve force-bypass přes SR).
      unawaited(
        announceEvent(
          spoken,
          category: SpeechCategory.actionConfirm,
          isNumeric: true,
          interruptCurrentSpeech: true,
        ),
      );
      _addToHistory('PCT($originalDisplay)', resStr, numericValue: percent);
    } catch (e) {
      unawaited(
        announceEvent(
          _s(
            'Chyba výpočtu procent. Zkontrolujte zadané hodnoty.',
            'Percentage calculation error. Check the entered values.',
          ),
          category: SpeechCategory.error,
          interruptCurrentSpeech: true,
        ),
      );
    }
  }

  Widget _buildMainKeyboard() {
    List<String?> btns = [];
    switch (_currentMode) {
      case CalculatorMode.basic:
        btns = [
          'C',
          '(',
          ')',
          '/',
          '7',
          '8',
          '9',
          '*',
          '4',
          '5',
          '6',
          '-',
          '1',
          '2',
          '3',
          '+',
          'DEL',
          '0',
          '.',
          '±',
          '…',
          '%',
          '=',
        ];
        break;
      case CalculatorMode.scientific:
        if (_scientificFunctionsPage) {
          btns = [
            'SIN',
            'COS',
            'TAN',
            'ASIN',
            'ACOS',
            'ATAN',
            '√',
            '∛',
            'ⁿ√',
            '!',
            'LOG',
            'LN',
            'x²',
            'x³',
            '^',
            '\u03C0',
            'e',
            '1/x',
            '°→\'',
            '\'→°',
            '°→RAD',
            'RAD→°',
            'ABS',
            '±',
            'ANS',
            'C',
            'DEL',
            '=',
          ];
        } else {
          btns = [
            'C',
            '(',
            ')',
            '/',
            '7',
            '8',
            '9',
            '*',
            '4',
            '5',
            '6',
            '-',
            '1',
            '2',
            '3',
            '+',
            '0',
            '.',
            '±',
            '…',
            'EXP',
            '%',
            'DEL',
            '=',
            'DMS',
            ';',
            'e',
          ];
        }
        break;
      case CalculatorMode.statistics:
        btns = [
          'SETS',
          'MC',
          'MR',
          'M+',
          'STATS',
          'C',
          'DEL',
          '/',
          '7',
          '8',
          '9',
          '*',
          '4',
          '5',
          '6',
          '-',
          '1',
          '2',
          '3',
          '+',
          '0',
          '.',
          '±',
          ';',
          '=',
        ];
        break;
      case CalculatorMode.electrician:
        btns = [
          'OHM_V',
          'OHM_I',
          'OHM_R',
          'PWR_P',
          'REACT_XC',
          'REACT_XL',
          'C',
          ';',
          '7',
          '8',
          '9',
          '/',
          '4',
          '5',
          '6',
          '*',
          '1',
          '2',
          '3',
          '-',
          '0',
          '.',
          '±',
          'DEL',
          '+',
          'ANS',
          '=',
          'AC_PWR',
        ];
        break;
      case CalculatorMode.unitConversion:
        btns = [
          'C',
          '1',
          '2',
          '3',
          '4',
          '5',
          '6',
          '7',
          '8',
          '9',
          '0',
          '.',
          '±',
          'DEL',
          '=',
        ];
        break;
      case CalculatorMode.time:
        btns = [
          'C',
          ':',
          'DEL',
          '/',
          '7',
          '8',
          '9',
          '*',
          '4',
          '5',
          '6',
          '-',
          '1',
          '2',
          '3',
          '+',
          '±',
          '0',
          ';',
          'NOW',
          '.',
          '=',
        ];
        break;
      case CalculatorMode.currency:
        btns = [
          'C',
          '1',
          '2',
          '3',
          '4',
          '5',
          '6',
          '7',
          '8',
          '9',
          '0',
          '.',
          '±',
          'DEL',
          '=',
        ];
        break;
      case CalculatorMode.financial:
        btns = [
          'C', 'DEL', ';', '=',
          '7', '8', '9', null,
          '4', '5', '6', null,
          '1', '2', '3', null,
          null, '0', '.', null,
          null, null, null, null,
          null, null, null, null,
        ];
        break;
    }

    // Konzistentní velikost tlačítek napříč režimy:
    // - 4 sloupce, 7 referenčních řádků, jednotná výška řádku pro všechny režimy
    // - řádky rovnoměrně využijí skutečně dostupnou výšku: pokud se standardní
    //   výška nevejde, všechny řádky se proporcionálně zmenší stejně (fitScale)
    // - NIKDY vertikální SingleChildScrollView v hlavní klávesnici
    // - zachovává _keyboardFontScale, TextScaler, _responsiveScale, Semantics a focus order
    Widget buttonFor(String b, double fitScale) {
      Color? color;
      if (['/', '*', '-', '+'].contains(b)) {
        color = Colors.blue;
      } else if (b == 'C') {
        color = Colors.orange;
      } else if (b == 'DEL') {
        color = Colors.redAccent;
      } else if (b == '=') {
        color = Colors.green;
      } else if (['M+', 'MC', 'MR', 'STATS', 'SETS'].contains(b)) {
        color = Colors.deepPurple;
      } else if (_electricianCalculationFromButton(b) != null) {
        color = _isSelectedElectricianButton(b) ? Colors.green : Colors.teal;
      } else if (b == ';') {
        color = Colors.deepPurple;
      }
      return buildButton(
        b,
        color: color,
        semanticLabel:
            _getTimeButtonSemanticLabel(b) ??
            _getElectricianButtonSemanticLabel(b),
        expanded: false,
        fitScale: fitScale,
        isKeypadKey: true,
        onPressed: () async {
          if (b == 'M+' && _currentMode == CalculatorMode.statistics) {
            await _addSingleValueToStats();
          } else {
            await _handleButtonPressed(b);
          }
        },
        onLongPressed: (b == 'M+' && _currentMode == CalculatorMode.statistics)
            ? () async => await _handleMultipleStatisticsAddition()
            : (b == '…')
            ? () async => await _showPeriodEditDialog()
            : null,
      );
    }

    // Stabilní 7×4 rastr – 4 sloupce, 7 referenčních řádků, max 28 buněk.
    // Mapování: index = row*4 + col. rowH je jednotná pro všechny režimy
    // (závisí pouze na _responsiveScale a společném fitScale, ne na
    // btns.length). Žádný Wrap, žádný vertikální scroll.
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final scale = _responsiveScale(ctx);
        final bool isWindowsLandscape =
            Platform.isWindows &&
            MediaQuery.orientationOf(ctx) == Orientation.landscape;
        final double standardRowH = isWindowsLandscape
            ? (64.0 * scale).clamp(56.0 * scale, 90.0 * scale).toDouble()
            : (54.0 * scale).clamp(48.0 * scale, 80.0 * scale).toDouble();
        const double spacing = 2.0;
        const double pad = 4.0;
        // Fit: pokud je místa dost, standardní výška (strop, tlačítka nejsou
        // nekonečně vysoká); pokud je místa málo, všechny řádky se zmenší
        // stejně: rowH = (dostupné - mezery - padding) / 7. Podlaha 0.3
        // chrání před degenerací do neviditelna.
        double fitScale = 1.0;
        double rowH = standardRowH;
        if (constraints.maxHeight.isFinite && constraints.maxHeight > 0) {
          final double fitted =
              (constraints.maxHeight -
                  pad -
                  (_kKeypadReferenceRows - 1) * spacing) /
              _kKeypadReferenceRows;
          if (fitted < standardRowH) {
            rowH = fitted.clamp(standardRowH * 0.3, standardRowH);
            fitScale = (rowH / standardRowH).clamp(0.3, 1.0);
          }
        }

        final List<Widget> cells = List<Widget>.generate(
          _kKeypadCellCount,
          (i) {
            if (i >= btns.length || btns[i] == null) {
              return SizedBox(
                height: rowH,
                child: const ExcludeFocus(
                  child: ExcludeSemantics(child: SizedBox.shrink()),
                ),
              );
            }
            return SizedBox(height: rowH, child: buttonFor(btns[i]!, fitScale));
          },
        );

        final List<Widget> rows = <Widget>[];
        for (int r = 0; r < _kKeypadReferenceRows; r++) {
          rows.add(
            Row(
              key: ValueKey('keypad_row_$r'),
              children: [
                for (int c = 0; c < _kKeypadColumns; c++) ...[
                  if (c > 0) const SizedBox(width: spacing),
                  Expanded(child: cells[r * _kKeypadColumns + c]),
                ],
              ],
            ),
          );
          if (r < _kKeypadReferenceRows - 1) {
            rows.add(const SizedBox(height: spacing));
          }
        }

        Widget grid = Column(
          key: const ValueKey('keypad_grid'),
          mainAxisSize: MainAxisSize.min,
          children: rows,
        );
        // Nikdy vertikální scroll: řádky se proporcionálně zmenší (fitScale).
        return Padding(padding: const EdgeInsets.all(2), child: grid);
      },
    );
  }

  Widget _buildScientificPageToggle() {
    final isFunctions = _scientificFunctionsPage;
    final label = isFunctions ? 'ČÍSLA' : 'FUNKCE';
    final semanticLabel = isFunctions
        ? _s('Přepnout na číselnou klávesnici', 'Switch to numeric keyboard')
        : _s('Přepnout na klávesnici funkcí', 'Switch to functions keyboard');
    final scale = _responsiveScale(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 2 * scale),
      child: SizedBox(
        height: 54 * scale,
        child: Row(
          children: [
            Expanded(
              child: buildButton(
                label,
                semanticLabel: semanticLabel,
                color: Colors.deepPurple,
                onPressed: _toggleScientificFunctionsPage,
                expanded: false,
              ),
            ),
            SizedBox(width: 4 * scale),
            SizedBox(
              width: 112 * scale,
              child: buildButton(
                _s('RYCHLÉ', 'QUICK'),
                icon: Icons.star_outline,
                semanticLabel: _s(
                  'Otevřít rychlý přístup k oblíbeným funkcím',
                  'Open quick access to favourite functions',
                ),
                color: Colors.deepPurple,
                onPressed: _showQuickAccessDialog,
                expanded: false,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickAccessDialog() {
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Rychlý přístup', 'Quick access'),
      builder: (dialogContext) => AlertDialog(
        semanticLabel: _s('Rychlý přístup', 'Quick access'),
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(_s('Rychlý přístup', 'Quick access')),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: _quickAccessFunctions.isEmpty
              ? Text(
                  _s(
                    'Rychlý přístup je prázdný. Přidejte oblíbené funkce v nastavení.',
                    'Quick access is empty. Add favourite functions in settings.',
                  ),
                )
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final label in _quickAccessFunctions)
                        SizedBox(
                          width: double.infinity,
                          height: 60,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: buildButton(
                              label,
                              semanticLabel: _s(
                                'Rychlý přístup: ${_getButtonName(label)}',
                                'Quick access: ${_getButtonName(label)}',
                              ),
                              expanded: false,
                              onPressed: () async {
                                Navigator.of(dialogContext).pop();
                                await _handleButtonPressed(label);
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(_l10n.close),
          ),
        ],
      ),
    );
  }

  Future<void> _saveQuickAccessFunctions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('quickAccessFunctions', _quickAccessFunctions);
  }

  void _toggleScientificFunctionsPage() {
    // R7: stejný text pro TTS i liveRegion (dříve "Funkce" vs "Stránka funkcí").
    // Při aktivní čtečce oznamuje skrytý liveRegion, jinak vlastní TTS.
    final msg = !_scientificFunctionsPage
        ? _s('Stránka funkcí', 'Functions page')
        : _s('Číselná stránka', 'Numbers page');
    setState(() {
      _scientificFunctionsPage = !_scientificFunctionsPage;
    });
    _scientificAnnouncementController.publish(msg);
    speak(msg);
  }

  Widget _buildModeSelector() {
    final scale = _responsiveScale(context);
    final sysFactor = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.6);
    // Chip label – geometrie 48*scale vs text: původně bez explicitního
    // škálování (font fixní 14, škálován jen systémově). Nově explicitně
    // škálujeme s geometrií, ale izolujeme systémový scaler aby nebyl
    // započten dvakrát (noScaling + ruční sysFactor).
    final chipFontSize = (14.0 * scale * sysFactor).clamp(12.0, 22.0);
    return Semantics(
      label: _s('Přepínač režimů', 'Mode selector'),
      container: true,
      explicitChildNodes: true,
      child: Container(
        height: 48 * scale,
        margin: EdgeInsets.symmetric(vertical: 4 * scale),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 8 * scale),
          child: Row(
            children: CalculatorMode.values.map((mode) {
              String label = _getModeName(mode);
              final isSelected = _currentMode == mode;
              final focusNode = _modeChipFocusNodes[mode]!;
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: 4 * scale),
                child: Semantics(
                  container: true,
                  excludeSemantics: true,
                  button: true,
                  selected: isSelected,
                  label: label,
                  focusable: true,
                  focused: focusNode.hasFocus,
                  onTap: isSelected
                      ? () {
                          // Vybraný chip: ohlásí aktuální stav bez přepnutí.
                          final speech = _s(
                            '$label, aktuálně vybraný režim',
                            '$label, currently selected mode',
                          );
                          unawaited(
                            announceEvent(
                              speech,
                              category: SpeechCategory.navigation,
                            ),
                          );
                        }
                      : () => _changeMode(mode),
                  child: ChoiceChip(
                    focusNode: focusNode,
                    label: MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.noScaling),
                      child: Text(
                        label,
                        style: TextStyle(fontSize: chipFontSize),
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (s) {
                      if (s) {
                        _changeMode(mode);
                      }
                    },
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void _showAdvancedFunctionsDialog() {
    showAppDialog(
      context: context,
      dialogLabel: _s('Pokročilé funkce', 'Advanced functions'),
      builder: (context) => _AdvancedFunctionsDialog(parent: this),
    );
  }

  void _showQuickMemoryDialog() {
    showAppDialog(
      context: context,
      // Z2: lokalizovaný název routy (dříve natvrdo česky).
      dialogLabel: _s('Rychlá paměť', 'Quick memory'),
      builder: (context) => _QuickMemoryDialog(parent: this),
    ).then((_) => _returnFocusToKeyboard());
  }

  void _insertFromHistory(String value) {
    _insertAtCursor(value.replaceAll(',', '.'));
    final identifierMatch = _matchElectricianHistoryIdentifier(value);
    final spokenValue = identifierMatch != null
        ? _electricianHistoryExpressionToSpeech(value)
        : _expressionToSpeech(value);
    say(_s('Vloženo $spokenValue', 'Inserted $spokenValue'));
    Navigator.pop(context);
  }

  void _removeStatsRecord(
    List<int> indices,
    StateSetter setStateDialog,
    BuildContext dialogContext,
  ) {
    setState(() {
      final sorted = List<int>.from(indices)..sort((a, b) => b.compareTo(a));
      for (final idx in sorted) {
        _statsSets[_currentStatsSetIndex].records.removeAt(idx);
      }
      if (_selectedFieldIndex >= _currentFieldCount) {
        _selectedFieldIndex = 0;
      }
    });
    _saveStatsData();
    setStateDialog(() {});
    final removedMsg = indices.length > 1
        ? _s(
            'Odebráno ${indices.length} ${_getStatsCountForm(indices.length)}',
            'Removed ${indices.length} ${_getStatsCountForm(indices.length)}',
          )
        : _s(
            'Odebrán záznam ${indices.first + 1}',
            'Removed record ${indices.first + 1}',
          );
    // R9: oznamuje pouze SnackBar (dříve speak + snackbar = duplicita).
    if (mounted) {
      _showAccessibleSnackBar(removedMsg, scaffoldContext: dialogContext);
    }
    if (_statsMemory.isEmpty) {
      // R9: oznamuje pouze SnackBar (dříve speak + snackbar = duplicita).
      if (mounted) {
        _showAccessibleSnackBar(
          _statsEmptyMessage(),
          scaffoldContext: dialogContext,
        );
      }
      Navigator.pop(dialogContext);
    }
  }

  /// Úprava jedné skupiny záznamů (shodných hodnot) v statistické paměti.
  ///
  /// Kromě hodnot polí lze změnit i počet výskytů skupiny. Tím jde snížit
  /// nebo zvýšit počet jen u upravované hodnoty, zbytek paměti zůstane
  /// nedotčený (uživatel nemusí mazat celou paměť a znovu zadávat data).
  void _showEditStatsRecordDialog(
    List<int> recordIndices,
    BuildContext dialogContext,
    StateSetter setStateDialog,
  ) {
    final l10n = _l10n;
    final recordIndex = recordIndices.first;
    final record = _statsMemory[recordIndex];
    final currentSet = _statsSets[_currentStatsSetIndex];
    final fieldNames = currentSet.fieldNames;
    final fieldUnits = currentSet.fieldUnits;
    final controllers = record.values
        .map(
          (v) => TextEditingController(
            text: _formatNumber(v).replaceAll(',', '.'),
          ),
        )
        .toList();
    final countController = TextEditingController(
      text: '${recordIndices.length}',
    );
    final countFocusNode = FocusNode(debugLabel: 'statsEditCount');
    String? countError;
    // Stejná horní hranice jako v dialogu opakování, ale nikdy menší než
    // současný počet výskytů – jinak by předvyplněná hodnota byla neplatná.
    final maxCount = math.max(kMaxStatsRepeatCount, recordIndices.length);

    final dialogFuture = showAppDialog<void>(
      context: dialogContext,
      dialogLabel: _s(
        'Upravit záznam ${recordIndex + 1}',
        'Edit record ${recordIndex + 1}',
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              scrollable: false,
              insetPadding: _dialogInsetPadding(),
              semanticLabel: _s(
                'Upravit záznam ${recordIndex + 1}',
                'Edit record ${recordIndex + 1}',
              ),
              title: Semantics(
                header: true,
                child: Text(
                  _s(
                    'Upravit záznam ${recordIndex + 1}',
                    'Edit record ${recordIndex + 1}',
                  ),
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ...List.generate(fieldNames.length, (i) {
                      final unitCode = i < fieldUnits.length
                          ? fieldUnits[i]
                          : null;
                      final label = unitCode != null
                          ? '${fieldNames[i]} (${_getUnitSpeech(unitCode)})'
                          : fieldNames[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(
                          label:
                              '$label (${_s("Pole ${i + 1}", "Field ${i + 1}")})',
                          child: TextField(
                            controller: controllers[i],
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: InputDecoration(
                              labelText: label,
                              isDense: true,
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 4),
                    // Počet výskytů skupiny: změna se projeví jen u této
                    // hodnoty, ostatní záznamy zůstávají.
                    TextField(
                      controller: countController,
                      focusNode: countFocusNode,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.statsOccurrenceCount,
                        errorText: countError,
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(_l10n.cancel),
                ),
                TextButton(
                  onPressed: () {
                    final newValues = <double>[];
                    bool valid = true;
                    for (int i = 0; i < controllers.length; i++) {
                      final text = controllers[i].text.trim().replaceAll(
                        ',',
                        '.',
                      );
                      final val = double.tryParse(text);
                      if (val != null) {
                        newValues.add(val);
                      } else {
                        valid = false;
                        break;
                      }
                    }
                    if (!valid) {
                      speak(_s('Neplatná hodnota', 'Invalid value'));
                      return;
                    }
                    final newCount = int.tryParse(countController.text.trim());
                    if (newCount == null ||
                        newCount < 1 ||
                        newCount > maxCount) {
                      // Neplatný počet: nic se neuloží a dialog zůstává
                      // otevřený. Viditelná chyba v poli + jedno oznámení
                      // (přesun fokusu na pole chybu přečte i s čtečkou).
                      final msg = l10n.statsEditCountInvalidRange(maxCount);
                      setDialogState(() {
                        countError = msg;
                      });
                      countFocusNode.requestFocus();
                      unawaited(speak(msg));
                      return;
                    }
                    setState(() {
                      final records = _statsSets[_currentStatsSetIndex].records;
                      final indices = List<int>.from(recordIndices)..sort();
                      for (final idx in indices) {
                        records[idx] = StatisticsRecord(
                          values: List<double>.of(newValues),
                        );
                      }
                      final diff = newCount - indices.length;
                      if (diff < 0) {
                        // Snížení počtu: odebereme poslední výskyty, první
                        // (zobrazený) záznam zůstane na svém místě.
                        final toRemove = indices.sublist(indices.length + diff)
                          ..sort((a, b) => b.compareTo(a));
                        for (final idx in toRemove) {
                          records.removeAt(idx);
                        }
                      } else if (diff > 0) {
                        // Zvýšení počtu: vložíme kopie za poslední výskyt.
                        for (int i = 0; i < diff; i++) {
                          records.insert(
                            indices.last + 1,
                            StatisticsRecord(
                              values: List<double>.of(newValues),
                            ),
                          );
                        }
                      }
                    });
                    _saveStatsData();
                    setStateDialog(() {});
                    Navigator.pop(ctx);
                    final countChanged = newCount != recordIndices.length;
                    final editedMsg = countChanged
                        ? _s(
                            'Záznam ${recordIndex + 1} upraven, počet výskytů: $newCount',
                            'Record ${recordIndex + 1} edited, occurrences: $newCount',
                          )
                        : recordIndices.length > 1
                        ? _s(
                            'Záznam ${recordIndex + 1} upraven. Změněno ${recordIndices.length} ${_getStatsCountForm(recordIndices.length)}.',
                            'Record ${recordIndex + 1} edited. Changed ${recordIndices.length} ${_getStatsCountForm(recordIndices.length)}.',
                          )
                        : _s(
                            'Záznam ${recordIndex + 1} upraven',
                            'Record ${recordIndex + 1} edited',
                          );
                    // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
                    if (mounted) {
                      _showAccessibleSnackBar(editedMsg);
                    }
                  },
                  child: Text(_l10n.confirmAction),
                ),
              ],
            );
          },
        );
      },
    );
    // Řídicí prvky se uvolní až po zavření dialogu. `dialogFuture` se
    // splní ve chvíli, kdy navigator route dokončí, ale její widgety mizí
    // ze stromu až v nejbližším buildu – proto uvolnění odložíme za další
    // frame, jinak by se ještě připravovaný rebuild volal po dispose.
    dialogFuture.then((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final controller in controllers) {
          controller.dispose();
        }
        countController.dispose();
        countFocusNode.dispose();
      });
    });
  }

  void _showStatisticsMemoryDialog() {
    final l10n = _l10n;

    showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.statsMemoryTitle,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final currentSet = _statsSets[_currentStatsSetIndex];
            final currentSetName = currentSet.name;
            final fieldNames = currentSet.fieldNames;
            final fieldUnits = currentSet.fieldUnits;
            final totalCount = _statsMemory.length;
            final totalCountForm = _getStatsCountForm(totalCount);
            final records = List<StatisticsRecord>.from(_statsMemory);
            final freqFieldIndex = _selectedFieldIndex < fieldNames.length
                ? _selectedFieldIndex
                : 0;
            final groups = _groupStatsRecords(records);
            if (groups.length > 1) {
              groups.sort(
                (a, b) => records[a.first].values[freqFieldIndex].compareTo(
                  records[b.first].values[freqFieldIndex],
                ),
              );
            }
            final freqSnapshot = records.isNotEmpty
                ? _computeStatisticsSnapshot(freqFieldIndex)
                : null;
            final showFrequencies =
                freqSnapshot != null &&
                (freqSnapshot.frequencies.length > 1 ||
                    freqSnapshot.frequencies.entries.first.value > 1);

            String spokenSummary;
            if (records.isEmpty) {
              spokenSummary = _s(
                'Statistická paměť sady $currentSetName je prázdná.',
                'Statistics memory for set $currentSetName is empty.',
              );
            } else {
              final fieldsSummary = fieldNames
                  .asMap()
                  .entries
                  .map((fe) {
                    final unitCode = fe.key < fieldUnits.length
                        ? fieldUnits[fe.key]
                        : null;
                    final vals = groups
                        .map((g) {
                          final r = records[g.first];
                          final v = _formatSpokenNumber(r.values[fe.key]);
                          final u = unitCode != null
                              ? ' ${_getUnitSpeech(unitCode, value: r.values[fe.key])}'
                              : '';
                          return '$v$u';
                        })
                        .join(_s('; ', '; '));
                    return '${fe.value}: $vals';
                  })
                  .join('. ');
              spokenSummary = _s(
                'Statistická paměť, sada $currentSetName. Obsahuje $totalCount $totalCountForm. '
                    'Pole: $fieldsSummary.',
                'Statistics memory, set $currentSetName. Contains $totalCount $totalCountForm. '
                    'Fields: $fieldsSummary.',
              );
              if (showFrequencies) {
                final freqUnit = freqFieldIndex < fieldUnits.length
                    ? fieldUnits[freqFieldIndex]
                    : null;
                final frequencySpoken = freqSnapshot.frequencies.entries
                    .map((e) {
                      final valStr = _formatSpokenNumber(e.key);
                      final unitStr = freqUnit != null
                          ? ' ${_getUnitSpeech(freqUnit, value: e.key)}'
                          : '';
                      return _s(
                        '$valStr$unitStr se vyskytuje ${e.value} krát',
                        '$valStr$unitStr occurs ${e.value} times',
                      );
                    })
                    .join(_s('; ', '; '));
                spokenSummary += _s(
                  ' Počet výskytů pole ${fieldNames[freqFieldIndex]}: $frequencySpoken.',
                  ' Occurrences for field ${fieldNames[freqFieldIndex]}: $frequencySpoken.',
                );
              }
            }

            return AlertDialog(
              insetPadding: _dialogInsetPadding(),
              // Přístupný název musí souhlasit s nadpisem a názvem trasy
              // (dříve sem byl omylem zkopírován popisek „Info o čísle“).
              semanticLabel: l10n.statsMemoryTitle,
              title: Semantics(
                header: true,
                child: Text(l10n.statsMemoryTitle),
              ),
              content: Semantics(
                container: true,
                label: spokenSummary,
                liveRegion: true,
                child: Focus(
                  autofocus: true,
                  onFocusChange: (hasFocus) {
                    if (hasFocus && _isScreenReaderActive != true)
                      speak(spokenSummary);
                  },
                  child: SizedBox(
                    width: double.maxFinite,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.65,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              label: l10n.statsCurrentSetLabel(currentSetName),
                              child: ExcludeSemantics(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: Text(
                                    l10n.statsCurrentSetLabel(currentSetName),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const Divider(height: 8),
                            ExcludeSemantics(
                              child: Text(
                                _s(
                                  'Záznamů: $totalCount, Polí: ${fieldNames.length}',
                                  'Records: $totalCount, Fields: ${fieldNames.length}',
                                ),
                              ),
                            ),
                            if (records.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Semantics(
                                header: true,
                                label: _s(
                                  'Sloupce: číslo, ${fieldNames.join(', ')}, počet',
                                  'Columns: number, ${fieldNames.join(', ')}, count',
                                ),
                                child: ExcludeSemantics(
                                  child: DefaultTextStyle.merge(
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                    child: _buildMemoryHeaderRow(
                                      fieldNames,
                                      fieldUnits,
                                    ),
                                  ),
                                ),
                              ),
                              const Divider(height: 16),
                              ...groups.asMap().entries.map((gEntry) {
                                final groupIndex = gEntry.key;
                                final group = gEntry.value;
                                final record = records[group.first];
                                final count = group.length;
                                final spokenValues = record.values
                                    .asMap()
                                    .entries
                                    .map((ve) {
                                      final unitCode =
                                          ve.key < fieldUnits.length
                                          ? fieldUnits[ve.key]
                                          : null;
                                      final unitStr = unitCode != null
                                          ? ' ${_getUnitSpeech(unitCode, value: ve.value)}'
                                          : '';
                                      return '${fieldNames[ve.key]}: ${_formatSpokenNumber(ve.value)}$unitStr';
                                    })
                                    .join(', ');

                                final rowLabel = _s(
                                  'Záznam ${groupIndex + 1}: $spokenValues. Počet výskytů: $count',
                                  'Record ${groupIndex + 1}: $spokenValues. Occurrences: $count',
                                );
                                return Semantics(
                                  container: true,
                                  label: rowLabel,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      children: [
                                        ExcludeSemantics(
                                          child: SizedBox(
                                            width: 28,
                                            child: Text(
                                              '${groupIndex + 1}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ),
                                        ...record.values.asMap().entries.map((
                                          ve,
                                        ) {
                                          final unitCode =
                                              ve.key < fieldUnits.length
                                              ? fieldUnits[ve.key]
                                              : null;
                                          final unitStr = unitCode != null
                                              ? ' ${_getUnitSpeech(unitCode, value: ve.value)}'
                                              : '';
                                          return Expanded(
                                            child: ExcludeSemantics(
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: _PeriodicText(
                                                  '${_formatNumberSmart(ve.value)}$unitStr',
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                  ),
                                                  overlineThickness:
                                                      _overlineThickness,
                                                  overlineHeight:
                                                      _overlineHeight,
                                                ),
                                              ),
                                            ),
                                          );
                                        }),
                                        Expanded(
                                          child: ExcludeSemantics(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                '$count×',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        Semantics(
                                          label: rowLabel,
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                                icon: const Icon(
                                                  Icons.edit,
                                                  size: 20,
                                                  color: Colors.blue,
                                                ),
                                                tooltip: _s(
                                                  'Upravit záznam ${groupIndex + 1}',
                                                  'Edit record ${groupIndex + 1}',
                                                ),
                                                onPressed: () =>
                                                    _showEditStatsRecordDialog(
                                                      group,
                                                      dialogContext,
                                                      setStateDialog,
                                                    ),
                                              ),
                                              const SizedBox(width: 4),
                                              IconButton(
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                                icon: const Icon(
                                                  Icons.delete,
                                                  size: 20,
                                                  color: Colors.red,
                                                ),
                                                tooltip: _s(
                                                  'Smazat záznam ${groupIndex + 1}',
                                                  'Delete record ${groupIndex + 1}',
                                                ),
                                                onPressed: () =>
                                                    _removeStatsRecord(
                                                      group,
                                                      setStateDialog,
                                                      dialogContext,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _showStatsSetsDialog();
                  },
                  child: Text(l10n.statsSetsManage),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.close),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMemoryHeaderRow(
    List<String> fieldNames, [
    List<String?>? fieldUnits,
  ]) {
    return Row(
      children: [
        const SizedBox(
          width: 28,
          child: Text('#', style: TextStyle(fontSize: 12)),
        ),
        ...fieldNames.asMap().entries.map((e) {
          final name = e.value;
          final unitCode = fieldUnits != null && e.key < fieldUnits.length
              ? fieldUnits[e.key]
              : null;
          final label = unitCode != null
              ? '$name (${_getUnitSpeech(unitCode)})'
              : name;
          return Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
          );
        }),
        Expanded(
          child: Text(
            _s('Počet', 'Count'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13),
          ),
        ),
        SizedBox(
          width: 72,
          child: Text(
            _s('Akce', 'Actions'),
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 13),
          ),
        ),
      ],
    );
  }

  Map<StatsSummarySection, String> _buildStatsSummaryPartsMap(int fieldIndex) {
    final snapshot = _computeStatisticsSnapshot(fieldIndex);
    if (snapshot == null) return {};
    final currentSetName = _statsSets[_currentStatsSetIndex].name;
    final fieldNames = _statsSets[_currentStatsSetIndex].fieldNames;
    final selectedFieldName = fieldNames[fieldIndex];
    final fieldUnit =
        fieldIndex < _statsSets[_currentStatsSetIndex].fieldUnits.length
        ? _statsSets[_currentStatsSetIndex].fieldUnits[fieldIndex]
        : null;
    final rawValues = _getFieldValues(fieldIndex);
    final sortedValues = List<double>.from(rawValues)..sort();
    final allValuesSpoken = sortedValues
        .map((v) {
          final numStr = _formatSpokenNumber(v);
          final unitStr = fieldUnit != null
              ? ' ${_getUnitSpeech(fieldUnit, value: v)}'
              : '';
          return '$numStr$unitStr';
        })
        .join(_isEnglish() ? ', ' : '; ');
    final dataCount = rawValues.length;
    final modeSpoken = snapshot.modeExists
        ? snapshot.modes
              .map((m) => _formatSpokenNumber(m))
              .join(_s(' a ', ' and '))
        : _l10n.statsModeNone;
    final cvSpoken = snapshot.cv == null
        ? _s('nelze vypočítat', 'cannot calculate')
        : '${_formatSpokenNumber(snapshot.cv!)} ${_s('procent', 'percent')}';
    final wmeanSpoken = snapshot.wmean == null
        ? null
        : _formatSpokenNumber(snapshot.wmean!);
    final wvarSpoken = snapshot.weightedVariance == null
        ? null
        : _formatSpokenNumber(snapshot.weightedVariance!);
    final wsdSpoken = snapshot.weightedSd == null
        ? null
        : _formatSpokenNumber(snapshot.weightedSd!);
    final wcvSpoken = snapshot.weightedCv == null
        ? null
        : '${_formatSpokenNumber(snapshot.weightedCv!)} ${_s('procent', 'percent')}';

    final countHeader = _statsDisplayConfig.showN
        ? _s(' Počet hodnot: $dataCount.', ' Count: $dataCount.')
        : '';
    final header =
        '${_s('Statistický souhrn pro sadu $currentSetName, pole $selectedFieldName.', 'Statistics summary for set $currentSetName, field $selectedFieldName.')}$countHeader ';

    final values = _readStatsMemoryValues
        ? _s(
            'Všechny hodnoty: $allValuesSpoken. ',
            'All values: $allValuesSpoken. ',
          )
        : '';

    // Computed – poskládáno dle _statsComputedOrder (synchronizováno s vizuálem)
    final fieldNamesForWmean = _statsSets[_currentStatsSetIndex].fieldNames;

    // Kontext vah (pole X váženo polem Y) se naráže jen jednou – u první
    // vážené statistiky v pořadí čtení, ne u každé z WMEAN/WVAR/WSD/WCV.
    bool weightedCtxAnnounced = false;
    String weightedContextSuffix() {
      if (weightedCtxAnnounced) return '';
      weightedCtxAnnounced = true;
      return _s(
        ' (pole ${fieldNamesForWmean[0]} váženo polem ${fieldNamesForWmean[1]})',
        ' (field ${fieldNamesForWmean[0]} weighted by field ${fieldNamesForWmean[1]})',
      );
    }

    String computedFor(StatsComputedItem it) {
      String spokenNumber(double? value) => value == null
          ? _s('nelze vypočítat', 'not available')
          : _formatSpokenNumber(value);
      switch (it) {
        case StatsComputedItem.mean:
          return _s(
            'Průměr: ${_formatSpokenNumber(snapshot.mean)}. ',
            'Mean: ${_formatSpokenNumber(snapshot.mean)}. ',
          );
        case StatsComputedItem.sum:
          return _s(
            'Součet: ${spokenNumber(snapshot.sum)}. ',
            'Sum: ${spokenNumber(snapshot.sum)}. ',
          );
        case StatsComputedItem.variance:
          return _s(
            'Rozptyl: ${spokenNumber(snapshot.variance)}. ',
            'Variance: ${spokenNumber(snapshot.variance)}. ',
          );
        case StatsComputedItem.sd:
          return _s(
            'Směrodatná odchylka: ${spokenNumber(snapshot.sd)}. ',
            'Standard deviation: ${spokenNumber(snapshot.sd)}. ',
          );
        case StatsComputedItem.median:
          return _s(
            'Medián: ${_formatSpokenNumber(snapshot.median)}. ',
            'Median: ${_formatSpokenNumber(snapshot.median)}. ',
          );
        case StatsComputedItem.min:
          return _s(
            'Minimum: ${_formatSpokenNumber(snapshot.min)}. ',
            'Minimum: ${_formatSpokenNumber(snapshot.min)}. ',
          );
        case StatsComputedItem.max:
          return _s(
            'Maximum: ${_formatSpokenNumber(snapshot.max)}. ',
            'Maximum: ${_formatSpokenNumber(snapshot.max)}. ',
          );
        case StatsComputedItem.mode:
          return _s('Modus: $modeSpoken. ', 'Mode: $modeSpoken. ');
        case StatsComputedItem.cv:
          return _s(
            'Variační koeficient: $cvSpoken. ',
            'Coefficient of variation: $cvSpoken. ',
          );
        case StatsComputedItem.wmean:
          if (snapshot.wmean == null) return '';
          final ctxSuffix = weightedContextSuffix();
          return _s(
            'Vážený průměr: $wmeanSpoken$ctxSuffix. ',
            'Weighted mean: $wmeanSpoken$ctxSuffix. ',
          );
        case StatsComputedItem.wvar:
          if (snapshot.weightedVariance == null) return '';
          final ctxSuffix = weightedContextSuffix();
          return _s(
            'Vážený rozptyl: $wvarSpoken$ctxSuffix. ',
            'Weighted variance: $wvarSpoken$ctxSuffix. ',
          );
        case StatsComputedItem.wsd:
          if (snapshot.weightedSd == null) return '';
          final ctxSuffix = weightedContextSuffix();
          return _s(
            'Vážená směrodatná odchylka: $wsdSpoken$ctxSuffix. ',
            'Weighted standard deviation: $wsdSpoken$ctxSuffix. ',
          );
        case StatsComputedItem.wcv:
          if (snapshot.weightedCv == null) return '';
          final ctxSuffix = weightedContextSuffix();
          return _s(
            'Vážený variační koeficient: $wcvSpoken$ctxSuffix. ',
            'Weighted coefficient of variation: $wcvSpoken$ctxSuffix. ',
          );
        case StatsComputedItem.sampleVariance:
          return _s(
            'Výběrový rozptyl: ${snapshot.sampleVariance == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.sampleVariance!)}. ',
            'Sample variance: ${snapshot.sampleVariance == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.sampleVariance!)}. ',
          );
        case StatsComputedItem.sampleSd:
          return _s(
            'Výběrová směrodatná odchylka: ${snapshot.sampleSd == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.sampleSd!)}. ',
            'Sample standard deviation: ${snapshot.sampleSd == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.sampleSd!)}. ',
          );
        case StatsComputedItem.range:
          return _s(
            'Rozpětí: ${snapshot.range == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.range!)}. ',
            'Range: ${snapshot.range == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.range!)}. ',
          );
        case StatsComputedItem.q1:
          return _s(
            'První kvartil Q1: ${_formatSpokenNumber(snapshot.q1!)}. ',
            'First quartile Q1: ${_formatSpokenNumber(snapshot.q1!)}. ',
          );
        case StatsComputedItem.q3:
          return _s(
            'Třetí kvartil Q3: ${_formatSpokenNumber(snapshot.q3!)}. ',
            'Third quartile Q3: ${_formatSpokenNumber(snapshot.q3!)}. ',
          );
        case StatsComputedItem.iqr:
          return _s(
            'Mezikvartilové rozpětí IQR: ${_formatSpokenNumber(snapshot.iqr!)}. ',
            'Interquartile range IQR: ${_formatSpokenNumber(snapshot.iqr!)}. ',
          );
        case StatsComputedItem.meanAbsoluteDeviation:
          return _s(
            'Průměrná absolutní odchylka: ${snapshot.meanAbsoluteDeviation == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.meanAbsoluteDeviation!)}. ',
            'Mean absolute deviation: ${snapshot.meanAbsoluteDeviation == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.meanAbsoluteDeviation!)}. ',
          );
        case StatsComputedItem.geometricMean:
          return _s(
            'Geometrický průměr: ${snapshot.geometricMean == null ? _s('mimo definiční obor', 'outside the domain') : _formatSpokenNumber(snapshot.geometricMean!)}. ',
            'Geometric mean: ${snapshot.geometricMean == null ? _s('mimo definiční obor', 'outside the domain') : _formatSpokenNumber(snapshot.geometricMean!)}. ',
          );
        case StatsComputedItem.harmonicMean:
          return _s(
            'Harmonický průměr: ${snapshot.harmonicMean == null ? _s('mimo definiční obor', 'outside the domain') : _formatSpokenNumber(snapshot.harmonicMean!)}. ',
            'Harmonic mean: ${snapshot.harmonicMean == null ? _s('outside the domain', 'outside the domain') : _formatSpokenNumber(snapshot.harmonicMean!)}. ',
          );
        case StatsComputedItem.populationSkewness:
          return _s(
            'Populační šikmost: ${snapshot.populationSkewness == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.populationSkewness!)}. ',
            'Population skewness: ${snapshot.populationSkewness == null ? _s('not available', 'not available') : _formatSpokenNumber(snapshot.populationSkewness!)}. ',
          );
        case StatsComputedItem.sampleSkewness:
          return _s(
            'Výběrová šikmost: ${snapshot.sampleSkewness == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.sampleSkewness!)}. ',
            'Adjusted sample skewness: ${snapshot.sampleSkewness == null ? _s('not available', 'not available') : _formatSpokenNumber(snapshot.sampleSkewness!)}. ',
          );
        case StatsComputedItem.populationExcessKurtosis:
          return _s(
            'Populační excess kurtosis: ${snapshot.populationExcessKurtosis == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.populationExcessKurtosis!)}. ',
            'Population excess kurtosis: ${snapshot.populationExcessKurtosis == null ? _s('not available', 'not available') : _formatSpokenNumber(snapshot.populationExcessKurtosis!)}. ',
          );
        case StatsComputedItem.sampleExcessKurtosis:
          return _s(
            'Výběrová excess kurtosis: ${snapshot.sampleExcessKurtosis == null ? _s('nelze vypočítat', 'not available') : _formatSpokenNumber(snapshot.sampleExcessKurtosis!)}. ',
            'Adjusted sample excess kurtosis: ${snapshot.sampleExcessKurtosis == null ? _s('not available', 'not available') : _formatSpokenNumber(snapshot.sampleExcessKurtosis!)}. ',
          );
      }
    }

    final computedBuf = StringBuffer();
    for (final entry in _visibleStatsOrderEntries) {
      if (entry.fixedItem case final item?) {
        computedBuf.write(computedFor(item));
      } else if (entry.percentileId case final id?) {
        final percentile = _statsDisplayConfig.visiblePercentiles
            .where((item) => item.id == id)
            .firstOrNull;
        if (percentile != null) {
          final value = snapshot.customPercentiles[id];
          if (value != null) {
            final label = _s(
              'Percentil P${_formatNumberSmart(percentile.p)}',
              'Percentile P${_formatNumberSmart(percentile.p)}',
            );
            computedBuf.write('$label: ${_formatSpokenNumber(value)}. ');
          }
        }
      }
    }
    final computed =
        computedBuf.toString().trim() + (computedBuf.isEmpty ? '' : '');

    return {
      StatsSummarySection.header: header,
      StatsSummarySection.dataValues: values,
      StatsSummarySection.computed: computed,
    };
  }

  List<String> _buildStatsSummarySpeechParts(int fieldIndex) {
    final map = _buildStatsSummaryPartsMap(fieldIndex);
    if (map.isEmpty) return [];
    final parts = <String>[];
    parts.add(map[StatsSummarySection.header]!);
    final values = map[StatsSummarySection.dataValues]!;
    if (values.isNotEmpty) parts.add(values);
    parts.add(map[StatsSummarySection.computed]!);
    return parts;
  }

  String _getOrderedSpokenSummary(int fieldIndex) {
    final map = _buildStatsSummaryPartsMap(fieldIndex);
    if (map.isEmpty) return '';
    final buffer = StringBuffer();
    for (final section in _statsSummaryOrder) {
      final part = map[section] ?? '';
      if (part.isEmpty) continue;
      buffer.write(part);
      if (!part.endsWith(' ')) buffer.write(' ');
    }
    return buffer.toString().trim();
  }

  String _getStatsSummarySectionLabel(StatsSummarySection s) {
    switch (s) {
      case StatsSummarySection.header:
        return _s('Hlavička souhrnu', 'Summary header');
      case StatsSummarySection.dataValues:
        return _s('Hodnoty v paměti', 'Memory values');
      case StatsSummarySection.computed:
        return _s('Vypočtené statistiky', 'Computed statistics');
    }
  }

  String _getStatsSummarySectionDescription(StatsSummarySection s) {
    switch (s) {
      case StatsSummarySection.header:
        return _s(
          'Název sady, pole a počet hodnot',
          'Set name, field and count',
        );
      case StatsSummarySection.dataValues:
        return _s('Seznam všech hodnot', 'List of all values');
      case StatsSummarySection.computed:
        return _s(
          'Vybrané statistické charakteristiky podle aktivního přednastavení a vlastního výběru',
          'Selected statistical characteristics from the active preset or custom selection',
        );
    }
  }

  void _moveStatsSummarySection(int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    setState(() {
      final item = _statsSummaryOrder.removeAt(oldIndex);
      int insertAt = newIndex;
      if (newIndex > oldIndex) insertAt = newIndex - 1;
      _statsSummaryOrder.insert(insertAt, item);
    });
    _saveSettings();
    final orderSpoken = _statsSummaryOrder
        .map((e) => _getStatsSummarySectionLabel(e))
        .join(', ');
    final msg = _s(
      'Pořadí změněno: $orderSpoken',
      'Order changed: $orderSpoken',
    );
    // R9: jedna hláška jednotným kanálem (dříve speak + announce).
    unawaited(announceEvent(msg, category: SpeechCategory.settings));
  }

  void _moveStatsSummarySectionByOffset(int index, int offset) {
    final newIndex = index + offset;
    if (newIndex < 0 || newIndex >= _statsSummaryOrder.length) return;
    setState(() {
      final item = _statsSummaryOrder.removeAt(index);
      _statsSummaryOrder.insert(newIndex, item);
    });
    _saveSettings();
    final label = _getStatsSummarySectionLabel(_statsSummaryOrder[newIndex]);
    final dir = offset < 0 ? _s('výše', 'up') : _s('níže', 'down');
    final len = _statsSummaryOrder.length;
    // R9: přesun i nová pozice v jedné hlášce (dříve 2 eventy).
    unawaited(
      announceEvent(
        _s(
          '$label přesunuto $dir, pozice ${newIndex + 1} z $len',
          '$label moved $dir, position ${newIndex + 1} of $len',
        ),
        category: SpeechCategory.settings,
      ),
    );
  }

  void _resetStatsSummaryOrder() {
    setState(() {
      _statsSummaryOrder = [
        StatsSummarySection.header,
        StatsSummarySection.dataValues,
        StatsSummarySection.computed,
      ];
    });
    _saveSettings();
    final msg = _s('Pořadí obnoveno na výchozí', 'Order reset to default');
    // R9: jedna hláška jednotným kanálem (dříve speak + announce).
    unawaited(announceEvent(msg, category: SpeechCategory.settings));
  }

  String _getStatsComputedItemLabel(StatsComputedItem it) {
    return StatsCatalog.definition(it).name(_isEnglish());
  }

  String _getStatsComputedItemDescription(StatsComputedItem it) {
    final definition = StatsCatalog.definition(it);
    final domain = _isEnglish() ? definition.domainEn : definition.domainCs;
    return domain == null
        ? definition.description(_isEnglish())
        : '${definition.description(_isEnglish())} ($domain)';
  }

  String _getStatsOrderEntryLabel(StatsOrderEntry entry) {
    if (entry.fixedItem != null) {
      return _getStatsComputedItemLabel(entry.fixedItem!);
    }
    for (final percentile in _statsDisplayConfig.percentiles) {
      if (percentile.id == entry.percentileId) {
        return 'P${_formatNumberSmart(percentile.p)}';
      }
    }
    return _s('Neznámý percentil', 'Unknown percentile');
  }

  String _getStatsOrderEntryDescription(StatsOrderEntry entry) {
    if (entry.fixedItem != null) {
      return _getStatsComputedItemDescription(entry.fixedItem!);
    }
    return _s('Vlastní percentil', 'Custom percentile');
  }

  void _moveStatsOrderEntryByOffset(int index, int offset) {
    final order = List<StatsOrderEntry>.from(_statsDisplayConfig.order);
    final newIndex = index + offset;
    if (newIndex < 0 || newIndex >= order.length) return;
    setState(() {
      final item = order.removeAt(index);
      order.insert(newIndex, item);
      _statsDisplayConfig = StatsDisplayConfig(
        preset: _statsDisplayConfig.preset,
        customShowN: _statsDisplayConfig.customShowN,
        customVisibleItems: _statsDisplayConfig.customVisibleItems,
        percentiles: _statsDisplayConfig.percentiles,
        order: order,
      );
      _statsComputedOrder = normalizeStatsComputedOrder(
        order
            .where((entry) => entry.fixedItem != null)
            .map((entry) => entry.fixedItem!),
      );
    });
    _saveSettings();
    final label = _getStatsOrderEntryLabel(_statsDisplayConfig.order[newIndex]);
    final dir = offset < 0 ? _s('výše', 'up') : _s('níže', 'down');
    final len = _statsDisplayConfig.order.length;
    unawaited(
      announceEvent(
        _s(
          '$label přesunuto $dir, pozice ${newIndex + 1} z $len',
          '$label moved $dir, position ${newIndex + 1} of $len',
        ),
        category: SpeechCategory.settings,
      ),
    );
  }

  void _applyFixedStatsOrder(List<StatsComputedItem> fixedOrder) {
    final normalized = normalizeStatsComputedOrder(fixedOrder);
    var index = 0;
    final mixedOrder = _statsDisplayConfig.order.map((entry) {
      if (entry.fixedItem == null) return entry;
      final replacement = StatsOrderEntry.fixed(normalized[index]);
      index++;
      return replacement;
    }).toList();
    _statsDisplayConfig = StatsDisplayConfig(
      preset: _statsDisplayConfig.preset,
      customShowN: _statsDisplayConfig.customShowN,
      customVisibleItems: _statsDisplayConfig.customVisibleItems,
      percentiles: _statsDisplayConfig.percentiles,
      order: mixedOrder,
    );
    _statsComputedOrder = normalized;
  }

  void _moveStatsComputedItemByOffset(int index, int offset) {
    final newIndex = index + offset;
    if (newIndex < 0 || newIndex >= _statsComputedOrder.length) return;
    setState(() {
      final reordered = List<StatsComputedItem>.from(_statsComputedOrder);
      final item = reordered.removeAt(index);
      reordered.insert(newIndex, item);
      _applyFixedStatsOrder(reordered);
    });
    _saveSettings();
    final label = _getStatsComputedItemLabel(_statsComputedOrder[newIndex]);
    final dir = offset < 0 ? _s('výše', 'up') : _s('níže', 'down');
    final len = _statsComputedOrder.length;
    // R9: přesun i nová pozice v jedné hlášce (dříve 2 eventy).
    unawaited(
      announceEvent(
        _s(
          '$label přesunuto $dir, pozice ${newIndex + 1} z $len',
          '$label moved $dir, position ${newIndex + 1} of $len',
        ),
        category: SpeechCategory.settings,
      ),
    );
  }

  void _resetStatsComputedOrder() {
    setState(() {
      _applyFixedStatsOrder(const []);
    });
    _saveSettings();
    final msg = _s(
      'Pořadí položek obnoveno na výchozí',
      'Items order reset to default',
    );
    // R9: jedna hláška jednotným kanálem (dříve speak + announce).
    unawaited(announceEvent(msg, category: SpeechCategory.settings));
  }

  String _presetLabel(StatsOrderPreset p) {
    switch (p) {
      case StatsOrderPreset.def:
        return _s('Výchozí', 'Default');
      case StatsOrderPreset.valuesFirst:
        return _s('Hodnoty první', 'Values first');
      case StatsOrderPreset.statsFirst:
        return _s('Statistiky první', 'Stats first');
      case StatsOrderPreset.headerLast:
        return _s('Hlavička poslední', 'Header last');
      case StatsOrderPreset.custom:
        return _s('Vlastní', 'Custom');
    }
  }

  bool _isPresetMatch(StatsOrderPreset p) {
    switch (p) {
      case StatsOrderPreset.def:
        return _statsSummaryOrder.length == 3 &&
            _statsSummaryOrder[0] == StatsSummarySection.header &&
            _statsSummaryOrder[1] == StatsSummarySection.dataValues &&
            _statsSummaryOrder[2] == StatsSummarySection.computed;
      case StatsOrderPreset.valuesFirst:
        return _statsSummaryOrder.length == 3 &&
            _statsSummaryOrder[0] == StatsSummarySection.dataValues &&
            _statsSummaryOrder[1] == StatsSummarySection.header &&
            _statsSummaryOrder[2] == StatsSummarySection.computed;
      case StatsOrderPreset.statsFirst:
        return _statsSummaryOrder.length == 3 &&
            _statsSummaryOrder[0] == StatsSummarySection.computed &&
            _statsSummaryOrder[1] == StatsSummarySection.header &&
            _statsSummaryOrder[2] == StatsSummarySection.dataValues;
      case StatsOrderPreset.headerLast:
        return _statsSummaryOrder.length == 3 &&
            _statsSummaryOrder[0] == StatsSummarySection.dataValues &&
            _statsSummaryOrder[1] == StatsSummarySection.computed &&
            _statsSummaryOrder[2] == StatsSummarySection.header;
      case StatsOrderPreset.custom:
        return !_isPresetMatch(StatsOrderPreset.def) &&
            !_isPresetMatch(StatsOrderPreset.valuesFirst) &&
            !_isPresetMatch(StatsOrderPreset.statsFirst) &&
            !_isPresetMatch(StatsOrderPreset.headerLast);
    }
  }

  StatsOrderPreset get _currentPreset {
    for (final p in [
      StatsOrderPreset.def,
      StatsOrderPreset.valuesFirst,
      StatsOrderPreset.statsFirst,
      StatsOrderPreset.headerLast,
    ]) {
      if (_isPresetMatch(p)) return p;
    }
    return StatsOrderPreset.custom;
  }

  void applyStatsOrderPreset(StatsOrderPreset p, {bool announce = true}) {
    if (p == StatsOrderPreset.custom) {
      // R9: jedna hláška (dříve speak + announce různým textem).
      if (announce) {
        unawaited(
          announceEvent(
            _s('Vlastní pořadí aktivováno', 'Custom order activated'),
            category: SpeechCategory.settings,
          ),
        );
      }
      return;
    }
    setState(() {
      switch (p) {
        case StatsOrderPreset.def:
          _statsSummaryOrder = [
            StatsSummarySection.header,
            StatsSummarySection.dataValues,
            StatsSummarySection.computed,
          ];
          break;
        case StatsOrderPreset.valuesFirst:
          _statsSummaryOrder = [
            StatsSummarySection.dataValues,
            StatsSummarySection.header,
            StatsSummarySection.computed,
          ];
          break;
        case StatsOrderPreset.statsFirst:
          _statsSummaryOrder = [
            StatsSummarySection.computed,
            StatsSummarySection.header,
            StatsSummarySection.dataValues,
          ];
          break;
        case StatsOrderPreset.headerLast:
          _statsSummaryOrder = [
            StatsSummarySection.dataValues,
            StatsSummarySection.computed,
            StatsSummarySection.header,
          ];
          break;
        case StatsOrderPreset.custom:
          break;
      }
    });
    _saveSettings();
    final name = _presetLabel(p);
    // R9: jedna hláška jednotným kanálem (dříve speak + announce).
    if (announce) {
      unawaited(
        announceEvent(
          _s('Preset $name aktivován', 'Preset $name activated'),
          category: SpeechCategory.settings,
        ),
      );
    }
  }

  void _showStatisticsSummaryDialog() {
    _statsSummaryInitialized = false;
    if (_statsSets.isEmpty || _statsMemory.isEmpty) {
      // R9: oznamuje pouze SnackBar (jednotný kanál), dříve 3 eventy.
      final msg = _statsEmptyMessage();
      _showAccessibleSnackBar(msg);
      return;
    }
    showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.statsSummaryTitle,
      builder: (dialogContext) => _StatsSummaryDialog(parent: this),
    );
  }

  void _showStatsSetsDialog() {
    showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.statsSetsTitle,
      builder: (dialogContext) => _StatsSetsDialog(parent: this),
    );
  }

  void _showRenameStatsSetDialog(
    BuildContext context,
    int index,
    VoidCallback onUpdated,
  ) {
    final l10n = _l10n;
    final controller = TextEditingController(text: _statsSets[index].name);

    showAppDialog<void>(
      context: context,
      dialogLabel: l10n.statsSetsRename,
      builder: (ctx) {
        return AlertDialog(
          semanticLabel: l10n.statsSetsRename,
          insetPadding: _dialogInsetPadding(),
          title: Semantics(header: true, child: Text(l10n.statsSetsRename)),
          // Odsazení od klávesnice řeší DialogRoute/AlertDialog.
          // Vnitřní padding s viewInsets.bottom by se přičetl podruhé
          // a vytlačil dialog nad horní hranu obrazovky.
          content: SingleChildScrollView(
            child: Semantics(
              label: l10n.statsSetNameLabel,
              child: TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.statsSetNameLabel),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () {
                final newName = controller.text.trim();
                if (newName.isNotEmpty) {
                  setState(() {
                    _statsSets[index].name = newName;
                  });
                  _saveStatsData();
                  onUpdated();
                  Navigator.pop(ctx);
                  speak(l10n.statsSetRenamedAnnouncement(newName));
                }
              },
              child: Text(l10n.confirmAction),
            ),
          ],
        );
      },
    );
  }

  void _showEditStatsSetDialog(
    BuildContext context,
    int index,
    VoidCallback onUpdated,
  ) {
    final l10n = _l10n;
    final set = _statsSets[index];

    // Draft kopie – mutuje se pouze lokálně, originál až po Potvrdit (kombinace A+B)
    final draftFieldNames = List<String>.from(set.fieldNames);
    final draftFieldUnits = List<String>.from(
      set.fieldUnits.map((e) => e ?? '--'),
    );
    final draftRecords = set.records
        .map((r) => StatisticsRecord(values: List<double>.from(r.values)))
        .toList();
    final fieldNameControllers = <TextEditingController>[
      for (var i = 0; i < draftFieldNames.length; i++)
        TextEditingController(text: draftFieldNames[i]),
    ];
    final fieldUnitValues = List<String>.from(draftFieldUnits);
    bool dirty = false;

    String fieldsSummary(List<String> names, List<String> units) {
      return names
          .asMap()
          .entries
          .map((e) {
            final u = e.value;
            final unitCode = e.key < units.length ? units[e.key] : '--';
            return unitCode != '--' ? '$u ($unitCode)' : u;
          })
          .join(', ');
    }

    void disposeControllers() {
      for (final c in fieldNameControllers) {
        c.dispose();
      }
    }

    void handleCancel(BuildContext dialogContext) {
      disposeControllers();
      Navigator.pop(dialogContext);
      final msg = _s(
        'Úpravy sady "${set.name}" zahozeny. Sada nebyla změněna.',
        'Edits of set "${set.name}" discarded. Set was not changed.',
      );
      // R9: oznamuje pouze SnackBar (dříve speak(force) + snackbar).
      if (mounted) {
        _showAccessibleSnackBar(msg);
      }
    }

    void handleSave(BuildContext dialogContext, StateSetter setDialogState) {
      // Validace: zapracuj texty z controllerů
      for (var i = 0; i < fieldNameControllers.length; i++) {
        final trimmed = fieldNameControllers[i].text.trim();
        if (trimmed.isNotEmpty) {
          draftFieldNames[i] = trimmed;
        }
      }
      // Prázdný název pole není povolen
      if (draftFieldNames.any((n) => n.trim().isEmpty)) {
        final err = _s(
          'Název pole nesmí být prázdný.',
          'Field name must not be empty.',
        );
        // R9: oznamuje pouze SnackBar (dříve speak(force) + snackbar).
        if (mounted) {
          _showAccessibleSnackBar(err);
        }
        return;
      }
      // Pokud nic nezměněno, jen zavřít s hláškou
      final namesChanged =
          draftFieldNames.length != set.fieldNames.length ||
          !List.generate(
            draftFieldNames.length,
            (i) => draftFieldNames[i] == set.fieldNames[i],
          ).every((e) => e) ||
          !List.generate(fieldUnitValues.length, (i) {
            final orig = i < set.fieldUnits.length
                ? (set.fieldUnits[i] ?? '--')
                : '--';
            return fieldUnitValues[i] == orig;
          }).every((e) => e) ||
          draftRecords.length != set.records.length;
      // Detect i hodnoty jednotek/názvů + délka
      if (!dirty && !namesChanged) {
        disposeControllers();
        Navigator.pop(dialogContext);
        final msg = _s('Žádné změny k uložení.', 'No changes to save.');
        // R4: jednotný kanál (dříve force-bypass přes SR).
        unawaited(announceEvent(msg, category: SpeechCategory.actionConfirm));
        return;
      }

      setState(() {
        set.fieldNames
          ..clear()
          ..addAll(draftFieldNames);
        set.fieldUnits
          ..clear()
          ..addAll(fieldUnitValues.map((v) => v == '--' ? null : v));
        set.records
          ..clear()
          ..addAll(
            draftRecords.map(
              (r) => StatisticsRecord(values: List<double>.from(r.values)),
            ),
          );
        if (_selectedFieldIndex >= set.fieldNames.length) {
          _selectedFieldIndex = 0;
        }
      });
      _saveStatsData();
      _statsSummaryInitialized = false;
      onUpdated();
      setDialogState(() {});
      disposeControllers();
      Navigator.pop(dialogContext);
      final summary = fieldsSummary(draftFieldNames, fieldUnitValues);
      final msg = _s(
        'Sada "${set.name}" upravena. Pole: $summary. Změny uloženy.',
        'Set "${set.name}" edited. Fields: $summary. Changes saved.',
      );
      // R9: oznamuje pouze SnackBar (dříve speak(force) + snackbar).
      if (mounted) {
        _showAccessibleSnackBar(msg);
      }
    }

    showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      dialogLabel: _s('Upravit pole', 'Edit fields'),
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) {
                if (didPop) return;
                handleCancel(dialogContext);
              },
              child: AlertDialog(
                semanticLabel: _s('Upravit pole', 'Edit fields'),
                scrollable: false,
                insetPadding: _dialogInsetPadding(),
                title: Semantics(
                  header: true,
                  child: Text(
                    _s('Pole sady', 'Fields of set') + ' "${set.name}"',
                  ),
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...List.generate(fieldNameControllers.length, (i) {
                        final isLast = fieldNameControllers.length == 1;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _buildResponsiveFieldRow(
                            fieldWidget: Semantics(
                              label:
                                  _s('Název pole', 'Field name') + ' ${i + 1}',
                              child: TextField(
                                controller: fieldNameControllers[i],
                                decoration: InputDecoration(
                                  labelText: _s('Pole', 'Field') + ' ${i + 1}',
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 8,
                                  ),
                                ),
                                onChanged: (_) {
                                  dirty = true;
                                  setDialogState(() {});
                                },
                              ),
                            ),
                            unitWidget: Semantics(
                              label:
                                  _s('Jednotka pole', 'Unit for field') +
                                  ' ${i + 1}',
                              child: DropdownButtonFormField<String>(
                                value: fieldUnitValues[i],
                                isDense: true,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 8,
                                  ),
                                ),
                                items: _statsFieldUnitOptions.map((u) {
                                  return DropdownMenuItem(
                                    value: u,
                                    child: Text(
                                      _getUnitOptionLabel(u),
                                      style: const TextStyle(fontSize: 12),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    fieldUnitValues[i] = val;
                                    dirty = true;
                                    setDialogState(() {});
                                    final unitMsg = val == '--'
                                        ? _s(
                                            'Jednotka odstraněna.',
                                            'Unit removed.',
                                          )
                                        : _s(
                                            'Jednotka nastavena na $val. Změna se projeví po uložení.',
                                            'Unit set to $val. Change will apply after saving.',
                                          );
                                    speak(unitMsg);
                                  }
                                },
                              ),
                            ),
                            deleteButton: IconButton(
                              icon: const Icon(
                                Icons.remove_circle,
                                color: Colors.red,
                                size: 20,
                              ),
                              tooltip:
                                  _s('Smazat pole', 'Delete field') +
                                  ' ${i + 1}',
                              onPressed: isLast
                                  ? null
                                  : () {
                                      setDialogState(() {
                                        fieldNameControllers
                                            .removeAt(i)
                                            .dispose();
                                        fieldUnitValues.removeAt(i);
                                        draftFieldNames.removeAt(i);
                                        for (final r in draftRecords) {
                                          if (i < r.values.length)
                                            r.values.removeAt(i);
                                        }
                                        dirty = true;
                                      });
                                      speak(
                                        _s(
                                          'Pole ${i + 1} označeno ke smazání. Změna se projeví po uložení.',
                                          'Field ${i + 1} marked for deletion. Change will apply after saving.',
                                        ),
                                      );
                                    },
                            ),
                          ),
                        );
                      }),
                      TextButton.icon(
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(_s('Přidat pole', 'Add field')),
                        onPressed: () {
                          final newIndex = draftFieldNames.length;
                          setDialogState(() {
                            final newName = _s(
                              'Pole ${newIndex + 1}',
                              'Field ${newIndex + 1}',
                            );
                            draftFieldNames.add(newName);
                            fieldUnitValues.add('--');
                            fieldNameControllers.add(
                              TextEditingController(text: newName),
                            );
                            for (final r in draftRecords) {
                              r.values.add(0.0);
                            }
                            dirty = true;
                          });
                          speak(
                            _s(
                              'Pole přidáno do návrhu. Stávajícím záznamům bude doplněna hodnota 0 po uložení.',
                              'Field added to draft. Existing records will be filled with 0 after saving.',
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => handleCancel(dialogContext),
                    child: Text(l10n.cancel),
                  ),
                  FilledButton(
                    onPressed: () => handleSave(dialogContext, setDialogState),
                    child: Text(l10n.confirmAction),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildResponsiveFieldRow({
    required Widget fieldWidget,
    required Widget unitWidget,
    Widget? deleteButton,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: fieldWidget),
        const SizedBox(width: 4),
        Expanded(flex: 2, child: unitWidget),
        if (deleteButton != null) deleteButton,
      ],
    );
  }

  List<String> get _statsFieldUnitOptions {
    final units = <String>['--'];
    for (final category in _unitCategories.keys) {
      units.addAll(_unitCategories[category]!.keys);
    }
    return units;
  }

  String _getUnitOptionLabel(String unitCode) {
    if (unitCode == '--') return _s('-- bez jednotky --', '-- no unit --');
    return '$unitCode (${_getUnitSpeech(unitCode)})';
  }

  void _showCreateStatsSetDialog(
    BuildContext context, {
    List<StatisticsRecord>? recordsToRepeat,
    List<StatisticsRecord>? recordsToSave,
  }) {
    final l10n = _l10n;
    final defaultName = l10n.statsSetDefaultName(_statsSets.length + 1);
    final controller = TextEditingController(text: defaultName);
    final fieldControllers = <TextEditingController>[
      TextEditingController(text: 'Hodnota'),
    ];
    final fieldUnitValues = <String>['--'];

    showAppDialog<void>(
      context: context,
      dialogLabel: l10n.statsSetsCreate,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              semanticLabel: l10n.statsSetsCreate,
              scrollable: false,
              insetPadding: _dialogInsetPadding(),
              title: Semantics(header: true, child: Text(l10n.statsSetsCreate)),
              content: FocusTraversalGroup(
                policy: ReadingOrderTraversalPolicy(),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        label: l10n.statsSetNameLabel,
                        child: TextField(
                          controller: controller,
                          autofocus: true,
                          decoration: InputDecoration(
                            labelText: l10n.statsSetNameLabel,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _s('Názvy a jednotky polí:', 'Field names and units:'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ...List.generate(fieldControllers.length, (i) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _buildResponsiveFieldRow(
                            fieldWidget: Semantics(
                              label: '${_s("Pole", "Field")} ${i + 1}',
                              child: TextField(
                                controller: fieldControllers[i],
                                decoration: InputDecoration(
                                  labelText: '${_s("Pole", "Field")} ${i + 1}',
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            ),
                            unitWidget: Semantics(
                              label: _s(
                                'Jednotka pole ${i + 1}',
                                'Unit for field ${i + 1}',
                              ),
                              child: DropdownButtonFormField<String>(
                                value: fieldUnitValues[i],
                                isDense: true,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 8,
                                  ),
                                ),
                                items: _statsFieldUnitOptions.map((u) {
                                  return DropdownMenuItem(
                                    value: u,
                                    child: Text(
                                      _getUnitOptionLabel(u),
                                      style: const TextStyle(fontSize: 12),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setDialogState(() {
                                      fieldUnitValues[i] = val;
                                    });
                                  }
                                },
                              ),
                            ),
                            deleteButton: fieldControllers.length > 1
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle,
                                      color: Colors.red,
                                      size: 20,
                                    ),
                                    tooltip: _s(
                                      'Odebrat pole ${i + 1}',
                                      'Remove field ${i + 1}',
                                    ),
                                    onPressed: () {
                                      setDialogState(() {
                                        fieldControllers[i].dispose();
                                        fieldUnitValues.removeAt(i);
                                        fieldControllers.removeAt(i);
                                      });
                                    },
                                  )
                                : null,
                          ),
                        );
                      }),
                      TextButton.icon(
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(_s('Přidat pole', 'Add field')),
                        onPressed: () {
                          setDialogState(() {
                            fieldControllers.add(
                              TextEditingController(
                                text: _s(
                                  'Pole ${fieldControllers.length + 1}',
                                  'Field ${fieldControllers.length + 1}',
                                ),
                              ),
                            );
                            fieldUnitValues.add('--');
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _returnFocusToKeyboard();
                  },
                  child: Text(l10n.cancel),
                ),
                TextButton(
                  onPressed: () {
                    final newName = controller.text.trim();
                    if (newName.isNotEmpty) {
                      final fieldNames = fieldControllers
                          .map((c) => c.text.trim())
                          .where((n) => n.isNotEmpty)
                          .toList();
                      if (fieldNames.isEmpty) fieldNames.add('Hodnota');
                      final fieldUnits = List<String?>.generate(
                        fieldNames.length,
                        (i) {
                          final unit = i < fieldUnitValues.length
                              ? fieldUnitValues[i]
                              : '--';
                          return unit == '--' ? null : unit;
                        },
                      );
                      setState(() {
                        _statsSets.add(
                          StatisticsSet(
                            name: newName,
                            fieldNames: fieldNames,
                            fieldUnits: fieldUnits,
                            records: [],
                          ),
                        );
                        _currentStatsSetIndex = _statsSets.length - 1;
                        _selectedFieldIndex = 0;
                      });
                      _saveStatsData();
                      Navigator.pop(ctx);

                      final repeatRecords = recordsToRepeat;
                      if (repeatRecords != null && repeatRecords.isNotEmpty) {
                        Future.delayed(const Duration(milliseconds: 200), () {
                          if (!mounted) return;
                          speak(
                            _s(
                              'Sada $newName byla vytvořena.',
                              'Set $newName has been created.',
                            ),
                          );
                          if (repeatRecords.length >= 2) {
                            _showStatsSaveReviewDialog(
                              repeatRecords,
                              onConfirm: () => _showRepeatDialog(repeatRecords),
                            );
                          } else {
                            _showRepeatDialog(repeatRecords);
                          }
                        });
                      } else {
                        final saveRecords = recordsToSave;
                        if (saveRecords != null && saveRecords.isNotEmpty) {
                          Future.delayed(const Duration(milliseconds: 200), () {
                            if (!mounted) return;
                            // Krátký stisk: kontrola proběhne vždy, i pro
                            // jediný záznam (dříve se 1 záznam uložil bez
                            // kontroly). Uložení až po Uložit (×1).
                            _showStatsSaveReviewDialog(saveRecords);
                          });
                        } else {
                          speak(l10n.statsSetCreatedAnnouncement(newName));
                          _returnFocusToKeyboard();
                        }
                      }
                    } else {
                      if (mounted) Navigator.pop(ctx);
                      _returnFocusToKeyboard();
                    }
                  },
                  child: Text(l10n.confirmAction),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _deleteStatsSet(int index) {
    final l10n = _l10n;

    final deletedName = _statsSets[index].name;
    _statsSets.removeAt(index);
    _saveStatsData();

    if (_statsSets.isEmpty) {
      _currentStatsSetIndex = 0;
      speak(
        _s(
          'Sada $deletedName byla smazána. Nejsou vytvořeny žádné sady.',
          'Set $deletedName was deleted. No sets created.',
        ),
      );
      return;
    }

    if (_currentStatsSetIndex >= _statsSets.length) {
      _currentStatsSetIndex = _statsSets.length - 1;
    } else if (_currentStatsSetIndex == index) {
      if (_currentStatsSetIndex >= _statsSets.length) {
        _currentStatsSetIndex = _statsSets.length - 1;
      }
    } else if (_currentStatsSetIndex > index) {
      _currentStatsSetIndex--;
    }

    final activeSetName = _statsSets[_currentStatsSetIndex].name;
    speak(l10n.statsSetDeletedAnnouncement(deletedName, activeSetName));
  }

  void _duplicateStatsSet(int index, VoidCallback onUpdated) {
    final orig = _statsSets[index];
    final copyName = _s('${orig.name} – kopie', '${orig.name} – copy');
    final newSet = StatisticsSet(
      name: copyName,
      fieldNames: List<String>.from(orig.fieldNames),
      fieldUnits: List<String?>.from(orig.fieldUnits),
      records: orig.records
          .map((r) => StatisticsRecord(values: List<double>.from(r.values)))
          .toList(),
      folderId: orig.folderId,
      colorIndex: orig.colorIndex,
      iconName: orig.iconName,
    );
    setState(() => _statsSets.add(newSet));
    _saveStatsData();
    onUpdated();
    // R9: oznamuje pouze SnackBar (dříve speak + snackbar stejné informace).
    if (mounted)
      _showAccessibleSnackBar(
        _s('Sada $copyName zkopírována', 'Set $copyName copied'),
      );
  }

  void _toggleStatsSetPinned(int index, VoidCallback onUpdated) {
    setState(() => _statsSets[index].pinned = !_statsSets[index].pinned);
    _saveStatsData();
    onUpdated();
    final pinned = _statsSets[index].pinned;
    // R4: jednotný kanál (dříve force-bypass přes SR).
    unawaited(
      announceEvent(
        pinned
            ? _s('Sada připnuta', 'Set pinned')
            : _s('Sada odepnuta', 'Set unpinned'),
        category: SpeechCategory.settings,
        interruptCurrentSpeech: true,
      ),
    );
  }

  void _toggleStatsSetArchived(int index, VoidCallback onUpdated) {
    setState(() => _statsSets[index].archived = !_statsSets[index].archived);
    _saveStatsData();
    onUpdated();
    final archived = _statsSets[index].archived;
    // R4: jednotný kanál (dříve force-bypass přes SR).
    unawaited(
      announceEvent(
        archived
            ? _s('Sada archivována', 'Set archived')
            : _s('Sada obnovena', 'Set restored'),
        category: SpeechCategory.settings,
        interruptCurrentSpeech: true,
      ),
    );
  }

  void _showMoveStatsSetDialog(
    BuildContext context,
    int index,
    VoidCallback onUpdated,
  ) {
    final set = _statsSets[index];
    String? selectedFolderId = set.folderId;
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Přesunout sadu', 'Move set'),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlg) {
            return AlertDialog(
              semanticLabel: _s('Přesunout sadu', 'Move set'),
              insetPadding: _dialogInsetPadding(),
              title: Semantics(
                header: true,
                child: Text(
                  _s('Přesunout sadu', 'Move set') + ' "${set.name}"',
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile<String?>(
                      title: Text(_s('Bez složky', 'No folder')),
                      value: null,
                      groupValue: selectedFolderId,
                      onChanged: (v) => setDlg(() => selectedFolderId = v),
                    ),
                    ..._statsFolders.map(
                      (f) => RadioListTile<String?>(
                        title: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: _statsColorFor(f.colorIndex),
                              radius: 10,
                              child: Icon(
                                _statsIconFor(f.iconName),
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(f.name)),
                          ],
                        ),
                        value: f.id,
                        groupValue: selectedFolderId,
                        onChanged: (v) => setDlg(() => selectedFolderId = v),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(_l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final oldFolder = _statsFolderName(set.folderId);
                    final newFolder = _statsFolderName(selectedFolderId);
                    setState(() => set.folderId = selectedFolderId);
                    _saveStatsData();
                    onUpdated();
                    setDlg(() {});
                    Navigator.pop(ctx);
                    // R4: jednotný kanál (dříve force-bypass přes SR).
                    unawaited(
                      announceEvent(
                        _s(
                          'Sada ${set.name} přesunuta z $oldFolder do $newFolder',
                          'Set ${set.name} moved from $oldFolder to $newFolder',
                        ),
                        category: SpeechCategory.settings,
                        interruptCurrentSpeech: true,
                      ),
                    );
                  },
                  child: Text(_s('Přesunout', 'Move')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showCopyStatsSetToFolderDialog(
    BuildContext context,
    int index,
    VoidCallback onUpdated,
  ) {
    final set = _statsSets[index];
    String? selectedFolderId = set.folderId;
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Kopírovat sadu', 'Copy set'),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlg) {
            return AlertDialog(
              semanticLabel: _s('Kopírovat sadu', 'Copy set'),
              insetPadding: _dialogInsetPadding(),
              title: Semantics(
                header: true,
                child: Text(
                  _s('Kopírovat sadu', 'Copy set') + ' "${set.name}"',
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _s(
                        'Vyberte cílovou složku pro kopii:',
                        'Select target folder for copy:',
                      ),
                    ),
                    RadioListTile<String?>(
                      title: Text(_s('Bez složky', 'No folder')),
                      value: null,
                      groupValue: selectedFolderId,
                      onChanged: (v) => setDlg(() => selectedFolderId = v),
                    ),
                    ..._statsFolders.map(
                      (f) => RadioListTile<String?>(
                        title: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: _statsColorFor(f.colorIndex),
                              radius: 10,
                              child: Icon(
                                _statsIconFor(f.iconName),
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(f.name)),
                          ],
                        ),
                        value: f.id,
                        groupValue: selectedFolderId,
                        onChanged: (v) => setDlg(() => selectedFolderId = v),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(_l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final copyName = _s(
                      '${set.name} – kopie',
                      '${set.name} – copy',
                    );
                    final newSet = StatisticsSet(
                      name: copyName,
                      fieldNames: List<String>.from(set.fieldNames),
                      fieldUnits: List<String?>.from(set.fieldUnits),
                      records: set.records
                          .map(
                            (r) => StatisticsRecord(
                              values: List<double>.from(r.values),
                            ),
                          )
                          .toList(),
                      folderId: selectedFolderId,
                      colorIndex: set.colorIndex,
                      iconName: set.iconName,
                    );
                    setState(() => _statsSets.add(newSet));
                    _saveStatsData();
                    onUpdated();
                    Navigator.pop(ctx);
                    // R4: jednotný kanál (dříve force-bypass přes SR).
                    unawaited(
                      announceEvent(
                        _s(
                          'Kopie $copyName vytvořena ve složce ${_statsFolderName(selectedFolderId)}',
                          'Copy $copyName created in folder ${_statsFolderName(selectedFolderId)}',
                        ),
                        category: SpeechCategory.settings,
                        interruptCurrentSpeech: true,
                      ),
                    );
                  },
                  child: Text(_s('Kopírovat', 'Copy')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showStatsColorIconPicker(
    BuildContext context,
    int index,
    VoidCallback onUpdated,
  ) {
    final set = _statsSets[index];
    int draftColor = set.colorIndex;
    String draftIcon = set.iconName;
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Barva a ikona', 'Color and icon'),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlg) {
            return AlertDialog(
              semanticLabel: _s('Barva a ikona', 'Color and icon'),
              insetPadding: _dialogInsetPadding(),
              title: Semantics(
                header: true,
                child: Text(
                  _s('Barva a ikona', 'Color and icon') + ' "${set.name}"',
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _s('Barva:', 'Color:'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(_statsPalette.length, (i) {
                        final selected = draftColor == i;
                        return Semantics(
                          label: _s(
                            'Barva ${i + 1}${selected ? ', vybrána' : ''}',
                            'Color ${i + 1}${selected ? ', selected' : ''}',
                          ),
                          button: true,
                          child: InkWell(
                            onTap: () => setDlg(() => draftColor = i),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: _statsPalette[i],
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected
                                      ? Colors.black
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                              child: selected
                                  ? const Icon(Icons.check, color: Colors.white)
                                  : null,
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _s('Ikona:', 'Icon:'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _statsIconNames.map((name) {
                        final selected = draftIcon == name;
                        return Semantics(
                          label: _s(
                            'Ikona $name${selected ? ', vybrána' : ''}',
                            'Icon $name${selected ? ', selected' : ''}',
                          ),
                          button: true,
                          child: InkWell(
                            onTap: () => setDlg(() => draftIcon = name),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: selected
                                    ? _statsColorFor(draftColor)
                                    : Colors.grey.shade200,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected ? Colors.black : Colors.grey,
                                  width: selected ? 3 : 1,
                                ),
                              ),
                              child: Icon(
                                _statsIconFor(name),
                                color: selected ? Colors.white : Colors.black54,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: CircleAvatar(
                        backgroundColor: _statsColorFor(draftColor),
                        radius: 24,
                        child: Icon(
                          _statsIconFor(draftIcon),
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(_l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      set.colorIndex = draftColor;
                      set.iconName = draftIcon;
                    });
                    _saveStatsData();
                    onUpdated();
                    Navigator.pop(ctx);
                    // R4: jednotný kanál (dříve force-bypass přes SR).
                    unawaited(
                      announceEvent(
                        _s(
                          'Barva a ikona sady ${set.name} změněny',
                          'Color and icon of set ${set.name} changed',
                        ),
                        category: SpeechCategory.settings,
                        interruptCurrentSpeech: true,
                      ),
                    );
                  },
                  child: Text(_l10n.confirmAction),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showCreateStatsFolderDialog(
    BuildContext context,
    VoidCallback onUpdated,
  ) {
    final controller = TextEditingController();
    int draftColor = 0;
    String draftIcon = 'folder';
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Nová složka', 'New folder'),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlg) {
            return AlertDialog(
              semanticLabel: _s('Nová složka', 'New folder'),
              scrollable: false,
              insetPadding: _dialogInsetPadding(),
              title: Semantics(
                header: true,
                child: Text(_s('Nová složka', 'New folder')),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: controller,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: _s('Název složky', 'Folder name'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      children: List.generate(
                        _statsPalette.length,
                        (i) => ChoiceChip(
                          label: Text('${i + 1}'),
                          selected: draftColor == i,
                          onSelected: (_) => setDlg(() => draftColor = i),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: _statsIconNames
                          .map(
                            (n) => ChoiceChip(
                              label: Icon(_statsIconFor(n), size: 16),
                              selected: draftIcon == n,
                              onSelected: (_) => setDlg(() => draftIcon = n),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(_l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final name = controller.text.trim();
                    if (name.isEmpty) {
                      // R4: jednotný kanál (dříve force-bypass přes SR).
                      unawaited(
                        announceEvent(
                          _s(
                            'Název nesmí být prázdný',
                            'Name must not be empty',
                          ),
                          category: SpeechCategory.error,
                          interruptCurrentSpeech: true,
                        ),
                      );
                      return;
                    }
                    if (_statsFolders.any(
                      (f) => f.name.toLowerCase() == name.toLowerCase(),
                    )) {
                      unawaited(
                        announceEvent(
                          _s(
                            'Složka s tímto názvem již existuje',
                            'Folder with this name already exists',
                          ),
                          category: SpeechCategory.error,
                          interruptCurrentSpeech: true,
                        ),
                      );
                      return;
                    }
                    final folder = StatisticsFolder(
                      id: _generateStatsId(),
                      name: name,
                      colorIndex: draftColor,
                      iconName: draftIcon,
                      sortOrder: _statsFolders.length,
                    );
                    setState(() => _statsFolders.add(folder));
                    _saveStatsData();
                    onUpdated();
                    Navigator.pop(ctx);
                    // R4: jednotný kanál (dříve force-bypass přes SR).
                    unawaited(
                      announceEvent(
                        _s('Složka $name vytvořena', 'Folder $name created'),
                        category: SpeechCategory.settings,
                        interruptCurrentSpeech: true,
                      ),
                    );
                  },
                  child: Text(_l10n.confirmAction),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showRenameStatsFolderDialog(
    BuildContext context,
    StatisticsFolder folder,
    VoidCallback onUpdated,
  ) {
    final controller = TextEditingController(text: folder.name);
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Přejmenovat složku', 'Rename folder'),
      builder: (ctx) {
        return AlertDialog(
          semanticLabel: _s('Přejmenovat složku', 'Rename folder'),
          scrollable: false,
          insetPadding: _dialogInsetPadding(),
          title: Semantics(
            header: true,
            child: Text(_s('Přejmenovat složku', 'Rename folder')),
          ),
          content: SingleChildScrollView(
            child: TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: _s('Název složky', 'Folder name'),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                final newName = controller.text.trim();
                if (newName.isEmpty) return;
                setState(() => folder.name = newName);
                _saveStatsData();
                onUpdated();
                Navigator.pop(ctx);
                // R4: jednotný kanál (dříve force-bypass přes SR).
                unawaited(
                  announceEvent(
                    _s(
                      'Složka přejmenována na $newName',
                      'Folder renamed to $newName',
                    ),
                    category: SpeechCategory.settings,
                    interruptCurrentSpeech: true,
                  ),
                );
              },
              child: Text(_l10n.confirmAction),
            ),
          ],
        );
      },
    );
  }

  void _showManageFoldersDialog(BuildContext context, VoidCallback onUpdated) {
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Správa složek', 'Manage folders'),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlg) {
            return AlertDialog(
              semanticLabel: _s('Správa složek', 'Manage folders'),
              insetPadding: _dialogInsetPadding(),
              title: Semantics(
                header: true,
                child: Text(_s('Správa složek', 'Manage folders')),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_statsFolders.isEmpty)
                        Text(
                          _s('Žádné složky', 'No folders'),
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
                      ..._statsFolders.map(
                        (f) => ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _statsColorFor(f.colorIndex),
                            child: Icon(
                              _statsIconFor(f.iconName),
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                          title: Text(f.name),
                          subtitle: Text(
                            _s(
                              '${_statsSets.where((s) => s.folderId == f.id).length} sad',
                              '${_statsSets.where((s) => s.folderId == f.id).length} sets',
                            ),
                          ),
                          trailing: PopupMenuButton<String>(
                            // Popisný název pro čtečku (TalkBack/NVDA) –
                            // bez tooltipu by tlačítko nemělo žádný label.
                            tooltip: _s('Možnosti složky', 'Folder options'),
                            onSelected: (v) {
                              if (v == 'rename')
                                _showRenameStatsFolderDialog(ctx, f, () {
                                  onUpdated();
                                  setDlg(() {});
                                });
                              if (v == 'color') {
                                int dc = f.colorIndex;
                                String di = f.iconName;
                                showAppDialog<void>(
                                  context: ctx,
                                  dialogLabel: _s(
                                    'Barva a ikona',
                                    'Color and icon',
                                  ),
                                  builder: (c2) => StatefulBuilder(
                                    builder: (c2, s2) => AlertDialog(
                                      semanticLabel: _s(
                                        'Barva a ikona',
                                        'Color and icon',
                                      ),
                                      title: Semantics(
                                        header: true,
                                        child: Text(
                                          _s('Barva a ikona', 'Color and icon'),
                                        ),
                                      ),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            children: List.generate(
                                              _statsPalette.length,
                                              (i) => ChoiceChip(
                                                label: Text('${i + 1}'),
                                                selected: dc == i,
                                                onSelected: (_) =>
                                                    s2(() => dc = i),
                                              ),
                                            ),
                                          ),
                                          Wrap(
                                            spacing: 6,
                                            children: _statsIconNames
                                                .map(
                                                  (n) => ChoiceChip(
                                                    label: Icon(
                                                      _statsIconFor(n),
                                                      size: 16,
                                                    ),
                                                    selected: di == n,
                                                    onSelected: (_) =>
                                                        s2(() => di = n),
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(c2),
                                          child: Text(_l10n.cancel),
                                        ),
                                        FilledButton(
                                          onPressed: () {
                                            setState(
                                              () => {
                                                f.colorIndex = dc,
                                                f.iconName = di,
                                              },
                                            );
                                            _saveStatsData();
                                            onUpdated();
                                            setDlg(() {});
                                            Navigator.pop(c2);
                                          },
                                          child: Text(_l10n.confirmAction),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              if (v == 'delete') {
                                showAppDialog<void>(
                                  context: ctx,
                                  dialogLabel: _s(
                                    'Smazat složku?',
                                    'Delete folder?',
                                  ),
                                  builder: (c2) => AlertDialog(
                                    semanticLabel: _s(
                                      'Smazat složku?',
                                      'Delete folder?',
                                    ),
                                    title: Semantics(
                                      header: true,
                                      child: Text(
                                        _s('Smazat složku?', 'Delete folder?'),
                                      ),
                                    ),
                                    content: Text(
                                      _s(
                                        'Složka ${f.name} bude smazána, sady zůstanou v Bez složky.',
                                        'Folder ${f.name} will be deleted, sets will remain in No folder.',
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(c2),
                                        child: Text(_l10n.cancel),
                                      ),
                                      FilledButton(
                                        onPressed: () {
                                          setState(() {
                                            _statsFolders.remove(f);
                                            for (final s in _statsSets) {
                                              if (s.folderId == f.id)
                                                s.folderId = null;
                                            }
                                          });
                                          _saveStatsData();
                                          onUpdated();
                                          setDlg(() {});
                                          Navigator.pop(c2);
                                          // R4: jednotný kanál (dříve force-bypass přes SR).
                                          unawaited(
                                            announceEvent(
                                              _s(
                                                'Složka ${f.name} smazána',
                                                'Folder ${f.name} deleted',
                                              ),
                                              category: SpeechCategory.settings,
                                              interruptCurrentSpeech: true,
                                            ),
                                          );
                                        },
                                        child: Text(_s('Smazat', 'Delete')),
                                      ),
                                    ],
                                  ),
                                );
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'rename',
                                child: Text(_s('Přejmenovat', 'Rename')),
                              ),
                              PopupMenuItem(
                                value: 'color',
                                child: Text(_s('Barva/ikona', 'Color/icon')),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(_s('Smazat', 'Delete')),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(),
                      FilledButton.icon(
                        onPressed: () => _showCreateStatsFolderDialog(ctx, () {
                          onUpdated();
                          setDlg(() {});
                        }),
                        icon: const Icon(Icons.create_new_folder),
                        label: Text(_s('Nová složka', 'New folder')),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(_l10n.close),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @visibleForTesting
  void showEditStatsSetDialogForTest(BuildContext context, int index) {
    _showEditStatsSetDialog(context, index, () {});
  }

  @visibleForTesting
  void addStatsSetForTest(StatisticsSet set) {
    setState(() {
      _statsSets.add(set);
      _currentStatsSetIndex = _statsSets.length - 1;
    });
  }

  @visibleForTesting
  void showStatsSummaryDialogForTest() {
    _showStatisticsSummaryDialog();
  }

  @visibleForTesting
  String orderedSpokenSummaryForTest(int fieldIndex) =>
      _getOrderedSpokenSummary(fieldIndex);

  @visibleForTesting
  void showRenameStatsSetDialogForTest(int index) {
    _showRenameStatsSetDialog(context, index, () {});
  }

  @visibleForTesting
  void showStatsSetsDialogForTest() {
    _showStatsSetsDialog();
  }

  @visibleForTesting
  void showAccessibilityDialogForTest() {
    _showAccessibilityDialog();
  }

  @visibleForTesting
  void showAdvancedDialogForTest() {
    _showAdvancedFunctionsDialog();
  }

  @visibleForTesting
  void showTutorialDialogForTest() {
    _showTutorialDialog();
  }

  @visibleForTesting
  void showInitialAccessibilityDialogForTest() {
    // Starý uvítací dialog nahrazen jednotným Quick Setup.
    _openQuickSetupManually();
  }

  @visibleForTesting
  Future<void> showQuickSetupDialogForTest({bool isFirstRun = false}) async {
    final draft = QuickSetupDraft.fromRuntime(
      settings: _getActiveAccessibilityProfile().settings,
      globalSettings: _globalSettings,
      isDegreeMode: _isDegreeMode,
      defaultMode: _defaultMode,
      resultNotationPreference: _globalResultNotationPreference,
    );
    return showAppDialog<void>(
      context: context,
      dialogLabel: _s('Rychlé nastavení kalkulačky', 'Quick calculator setup'),
      builder: (dialogContext) => QuickSetupDialog(
        initialDraft: draft,
        availableVoices: Future.value(const <Map<String, String>>[]),
        tr: _s,
        isFirstRun: isFirstRun,
        announce: (msg) => say(msg, dialogContext),
        onCancel: () => Navigator.of(dialogContext).pop(),
        onApply: (next) => _applyQuickSetup(next, dialogContext),
      ),
    );
  }

  @visibleForTesting
  AccessibilityType get displayAccessibilityTypeForTest =>
      _accessibilityType == AccessibilityType.none
      ? AccessibilityType.visuallyImpaired
      : _accessibilityType;

  @visibleForTesting
  double get keyboardFontScaleForTest => _keyboardFontScale;

  @visibleForTesting
  double get dialogFontScaleForTest => _dialogFontScale;

  @visibleForTesting
  double get dotMatrixZoomForTest => _dotMatrixZoom;

  @visibleForTesting
  double get resultZoomForTest => _resultZoom;

  @visibleForTesting
  double get overlineThicknessForTest => _overlineThickness;

  @visibleForTesting
  double get overlineHeightForTest => _overlineHeight;

  @visibleForTesting
  List<AccessibilityProfile> get profilesForTest => _profiles;

  @visibleForTesting
  bool get profilesLoadedForTest => _profilesLoaded;

  @visibleForTesting
  void setKeyboardFontScaleForTest(double value) {
    updateActiveAccessibilitySettings(
      (s) => s.copyWith(fontSizeMultiplier: value),
    );
  }

  @visibleForTesting
  void switchProfileForTest(String id) {
    final p = _profiles.firstWhere(
      (e) => e.id == id,
      orElse: () => _getActiveAccessibilityProfile(),
    );
    applyAccessibilityProfile(p);
  }

  @visibleForTesting
  void updateActiveSettingsForTest(dynamic Function(dynamic) upd) {
    updateActiveAccessibilitySettings((s) => upd(s) as AccessibilitySettings);
  }

  @visibleForTesting
  GlobalSettings get globalSettingsForTest => _globalSettings;

  @visibleForTesting
  Future<bool> updateGlobalSettingsForTest(
    GlobalSettings Function(GlobalSettings) update,
  ) => _updateGlobalSettingsWith(update);

  @visibleForTesting
  void createProfileForTest(String name, String baseId) {
    final base = _profiles.firstWhere(
      (p) => p.id == baseId,
      orElse: () => _getActiveAccessibilityProfile(),
    );
    final newProfile = AccessibilityProfile(
      id: 'custom_${DateTime.now().microsecondsSinceEpoch}_${name.hashCode.abs()}',
      name: name,
      isBuiltIn: false,
      settings: base.settings.copyWith(),
    );
    setState(() {
      _profiles.add(newProfile);
      _activeProfileId = newProfile.id;
    });
    _applyActiveProfileToState();
    _saveProfilesV2();
  }

  @visibleForTesting
  void resetActiveProfileForTest() => _resetActiveProfile();

  @visibleForTesting
  void deleteProfileForTest(String id) => _deleteProfile(id);

  @visibleForTesting
  String get activeProfileIdForTest => _activeProfileId;

  @visibleForTesting
  AccessibilitySettings get activeSettingsForTest =>
      activeAccessibilitySettings;

  @visibleForTesting
  AccessibilityProfile? get editingDraftForTest => _editingDraft;

  @visibleForTesting
  String? get editingProfileIdForTest => _editingProfileId;

  @visibleForTesting
  ValueNotifier<double> get dialogFontScaleNotifierForTest =>
      _dialogFontScaleNotifier;

  @visibleForTesting
  ThemeMode get themeModeForTest => widget.themeMode;

  @visibleForTesting
  bool startEditingForTest(String id) => startEditingProfile(id);

  @visibleForTesting
  void updateEditingForTest(
    AccessibilitySettings Function(AccessibilitySettings) upd,
  ) => updateEditingSettings(upd);

  @visibleForTesting
  Future<bool> saveEditingForTest() => saveEditingProfile();

  @visibleForTesting
  void discardEditingForTest() => discardEditingProfile();

  @visibleForTesting
  Future<void> resetProfileForTest(String id) => resetProfile(id);

  @visibleForTesting
  ThousandGroupGap get thousandGroupGapForTest => _thousandGroupGap;

  @visibleForTesting
  bool get announceExpressionForTest => _announceExpression;

  @visibleForTesting
  double get speechRateForTest => _speechRate;

  @visibleForTesting
  void showDeleteStatsSetConfirmationForTest(int index) {
    _showDeleteStatsSetConfirmation(context, index, () {});
  }

  @visibleForTesting
  void showClearHistoryConfirmationForTest() {
    _showClearHistoryConfirmation();
  }

  @visibleForTesting
  String get displayForTest => display;

  @visibleForTesting
  set displayForTest(String v) {
    setState(() {
      display = v;
      _cursorPosition = v.length;
      _recomputePendingResult();
    });
  }

  @visibleForTesting
  void setDisplayForTest(String v, int cursorPos) {
    setState(() {
      display = v;
      _cursorPosition = cursorPos.clamp(0, v.length);
      _recomputePendingResult();
    });
  }

  @visibleForTesting
  int get cursorForTest => _cursorPosition;

  @visibleForTesting
  void setCursorForTest(int pos) {
    setState(() {
      _cursorPosition = pos.clamp(0, display.length);
    });
  }

  /// Aktuální derivovaná hodnota a11y proxy (text + collapsed selection).
  @visibleForTesting
  TextEditingValue get a11yProxyValueForTest => _displayA11yController.value;

  @visibleForTesting
  FocusNode get a11yProxyFocusNodeForTest => _displayA11yFocusNode;

  /// Z1: stav režimu ovládání výrazu.
  @visibleForTesting
  bool get expressionControlActiveForTest => _expressionControlActive;

  /// Z1: přímé nastavení režimu (pro test deaktivovaného stavu).
  @visibleForTesting
  void setExpressionControlActiveForTest(bool value) {
    _expressionControlActive = value;
  }

  /// Z1-dokončení: důvod vypnutí režimu pro testy (`none/traversal/dialog`).
  @visibleForTesting
  String get expressionControlOffReasonForTest =>
      _expressionControlOffReason.name;

  /// Z1-reaktivace-po-dialogu: hloubka otevřených dialogů pro testy.
  @visibleForTesting
  int get dialogDepthForTest => _dialogDepth;

  /// Z1: přímé volání klávesového handleru včetně návratové hodnoty
  /// (`handled`/`ignored`) pro testy konzumace.
  @visibleForTesting
  KeyEventResult handleKeyEventForTest(KeyEvent event) =>
      _handleKeyboardInput(_mainFocusNode, event);

  /// Z1: kořenový fokusový uzel klávesnice.
  @visibleForTesting
  FocusNode get mainFocusNodeForTest => _mainFocusNode;

  @visibleForTesting
  void setAndroidPlatformForLayoutForTest(bool enabled) {
    setState(() => _androidPlatformOverrideForTest = enabled);
  }

  /// Z5: fokusový uzel výsledkového řádku (Tab/Shift+Tab).
  @visibleForTesting
  FocusNode get resultFocusNodeForTest => _resultFocusNode;

  /// Z5: zda má výsledkový řádek právě klávesnicový fokus.
  @visibleForTesting
  bool get resultHasFocusForTest => _resultHasFocus;

  /// Lidská věta o pozici kurzoru (viz [_cursorPositionSpeech]).
  @visibleForTesting
  String cursorSpeechForTest() => _cursorPositionSpeech();

  /// Vstup AT selection do stavového stroje (viz [_handleA11ySelectionChanged]).
  @visibleForTesting
  void handleA11ySelectionForTest(TextSelection selection) =>
      _handleA11ySelectionChanged(selection, null);

  @visibleForTesting
  void backspaceForTest() => backspace();

  @visibleForTesting
  void calculateForTest() => calculateResult();

  @visibleForTesting
  String get lastResultForTest => _lastResult;

  @visibleForTesting
  void setLastResultForTest(String v) {
    _lastResult = v;
  }

  @visibleForTesting
  void setHasResultForTest(bool v) {
    _hasResult = v;
  }

  @visibleForTesting
  String get displayedResultForTest => _displayedResultString;

  @visibleForTesting
  String activeResultForTest() => _activeResultString();

  @visibleForTesting
  CalcValue? get lastExactForTest =>
      (_lastExact is SurdValue && _lastExactKey == _lastResult)
      ? _lastExact
      : null;

  @visibleForTesting
  void toggleFractionForTest() => toggleFractionResultView();

  @visibleForTesting
  bool get fractionViewForTest => _isShowingFraction();

  @visibleForTesting
  bool get fractionEligibleForTest => _isFractionEligible;

  @visibleForTesting
  String? get fractionStringForTest => _fractionString;

  @visibleForTesting
  String get fractionViewKeyForTest => _fractionViewKey;

  @visibleForTesting
  Rational? get lastRationalForTest => _validRational;

  @visibleForTesting
  String? fractionTargetKindForTest() =>
      _fractionTargetKindAfterNextPress()?.name;

  @visibleForTesting
  bool get showingFractionForTest => _isShowingFraction();

  @visibleForTesting
  String currentResultSpeechForTest() => _currentResultSpeech();

  @visibleForTesting
  double? get lastNumericForTest => _lastNumericValue;

  @visibleForTesting
  void clearForTest() => clear();

  @visibleForTesting
  void setResultDisplayModeForTest(ResultDisplayMode m) {
    setGlobalResultDisplayMode(m);
  }

  @visibleForTesting
  ResultDisplayMode get resultDisplayModeForTest => _globalResultDisplayMode;

  @visibleForTesting
  HistoryExactFormat get historyExactFormatForTest => _historyExactFormat;

  @visibleForTesting
  void setHistoryExactFormatForTest(HistoryExactFormat f) {
    setState(() => _historyExactFormat = f);
  }

  @visibleForTesting
  List<CalculationHistoryEntry> get historyForTest =>
      List.unmodifiable(_history);

  @visibleForTesting
  ElectricianCalculation get selectedElectricianCalculationForTest =>
      _selectedElectricianCalculation;

  @visibleForTesting
  String electricianModeSelectionAnnouncementForTest() =>
      _electricianModeSelectionAnnouncement();

  @visibleForTesting
  String? get electricianResistanceVariantForTest =>
      _electricianResistanceType?.name;

  @visibleForTesting
  FinancialMethod get selectedFinancialMethodForTest =>
      _selectedFinancialMethod;

  @visibleForTesting
  void setFinancialMethodForTest(FinancialMethod method) {
    setState(() => _selectedFinancialMethod = method);
  }

  @visibleForTesting
  String? get electricianPowerVariantForTest =>
      _electricianPowerCombination?.name;

  @visibleForTesting
  String? get electricianAcPowerVariantForTest => _electricianAcPowerType?.name;

  @visibleForTesting
  void addHistoryEntryForTest(CalculationHistoryEntry e) {
    setState(() => _history.insert(0, e));
  }

  @visibleForTesting
  void showHistoryDialogForTest() => _showHistoryDialog();

  @visibleForTesting
  Future<void> openEditorDialogForTest() {
    return showAppDialog<void>(
      context: context,
      dialogLabel: 'editor-test',
      builder: (ctx) => _AccessibilityProfileEditorDialog(parent: this),
    );
  }

  @visibleForTesting
  Future<void> handleButtonPressedForTest(String label) =>
      _handleButtonPressed(label);

  /// Pořadí vypočtených položek pro testy migrace a uložení.
  @visibleForTesting
  List<StatsComputedItem> get statsComputedOrderForTest =>
      List<StatsComputedItem>.unmodifiable(_statsComputedOrder);

  @visibleForTesting
  StatsDisplayConfig get statsDisplayConfigForTest => _statsDisplayConfig;

  @visibleForTesting
  List<StatsSummarySection> get statsSummaryOrderForTest => _statsSummaryOrder;

  @visibleForTesting
  void setStatsDisplayPresetForTest(StatsDisplayPreset preset) =>
      _setStatsDisplayPreset(preset);

  /// Nastaví pořadí položek (testy migrace 10/13 položek).
  @visibleForTesting
  void setStatsComputedOrderForTest(List<StatsComputedItem> order) {
    setState(() => _applyFixedStatsOrder(order));
  }

  /// Znovu načte globální nastavení z prefs stejným kódem jako startup.
  @visibleForTesting
  Future<void> reloadGlobalSettingsForTest() => _loadGlobalSettings();

  /// Sdílený výpočet vážených charakteristik pro testy.
  @visibleForTesting
  WeightedStatsResult? computeWeightedStatsForTest() => _computeWeightedStats();

  /// Hlasová mapa souhrnu pro testy oznamování (auto-read / manuální čtení).
  @visibleForTesting
  Map<StatsSummarySection, String> statsSummaryPartsForTest(int fieldIndex) =>
      _buildStatsSummaryPartsMap(fieldIndex);

  @visibleForTesting
  double evaluateExpressionForTest(String expr) => _evaluateExpression(expr);

  /// Klasifikace zbytkového non-finite výsledku pro testy.
  @visibleForTesting
  CalcError classifyResidualForTest(double value) =>
      _classifyResidualNonFinite(value, 'test');

  /// Read-only hodnota pro Info o čísle (display -> _lastNumericValue).
  /// Vrací null, není-li dostupná žádná hodnota nebo je výraz chybný.
  @visibleForTesting
  double? resolveNumberInfoForTest() => _resolveNumberInfoValue().value;

  @visibleForTesting
  String formatNumberForTest(double v) => _formatNumber(v);

  @visibleForTesting
  String formatNumberSmartForTest(double v) => _formatNumberSmart(v);

  @visibleForTesting
  String? tryAutoExponentialForTest(double v) => _tryAutoExponential(v);

  @visibleForTesting
  String spokenForDisplayForTest(String t) => _spokenForDisplay(t);

  @visibleForTesting
  String formatForSpeechForTest(String t) => _formatForSpeech(t);

  @visibleForTesting
  String numberToSpeechForTest(String t) => _numberToSpeech(t);

  @visibleForTesting
  String sentenceToSpeechForTest(String t) => _sentenceToSpeech(t);

  @visibleForTesting
  Future<void> announceEventForTest(
    String message, {
    required SpeechCategory category,
    bool isNumeric = false,
    bool interruptCurrentSpeech = false,
  }) => announceEvent(
    message,
    category: category,
    isNumeric: isNumeric,
    interruptCurrentSpeech: interruptCurrentSpeech,
  );

  /// Poslední publikované oznámení Semantics kanálem (bez ohledu na kanál).
  @visibleForTesting
  String get lastAnnouncementForTest => _lastPublishedAnnouncement;

  /// Počet publikování Semantics kanálem (Z3-krok 0, pouze pro testy).
  @visibleForTesting
  int get publishedAnnouncementCountForTest => _publishedAnnouncementCount;

  @visibleForTesting
  bool? get isScreenReaderActiveForTest => _isScreenReaderActive;

  @visibleForTesting
  Future<void> refreshAccessibilityStateForTest() =>
      _refreshAccessibilityState();

  @visibleForTesting
  String formatSpokenNumberForTest(double v) => _formatSpokenNumber(v);

  @visibleForTesting
  void setMemoryForTest(String key, double value) {
    // Odpovídá reálnému uložení (STO): zápis hodnoty + příznak obsazenosti
    // (i pro explicitní 0). Pro přípravu prázdné paměti použít
    // clearMemoryStateForTest(), ne nuly přes tento helper.
    setState(() {
      _memory[key] = value;
      _memoryOccupied.add(key);
    });
  }

  /// Explicitní reset paměti pro testy: vynuluje hodnoty a vyčistí obsazenost
  /// i racionální vazby. Jediná správná cesta, jak připravit prázdnou paměť.
  @visibleForTesting
  void clearMemoryStateForTest() {
    setState(() {
      _memory.updateAll((key, value) => 0);
      _memoryOccupied.clear();
      _rationalMemory.clear();
    });
  }

  /// Znovu načte paměť z prefs stejným produkčním kódem jako startup
  /// ([_applyMemoryPrefs]). Slouží testům persistence bez spoléhání na
  /// načasování úvodního preloadu.
  @visibleForTesting
  Future<void> reloadMemoryForTest() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _applyMemoryPrefs(prefs));
  }

  @visibleForTesting
  Future<void> saveMemoryForTest() => _saveMemoryVariables();

  @visibleForTesting
  Map<String, double> get memoryForTest => Map.unmodifiable(_memory);

  /// Obsazené proměnné pro testy (včetně explicitně uložené 0).
  @visibleForTesting
  Set<String> get occupiedMemoryForTest => Set.unmodifiable(_memoryOccupied);

  /// Racionální vazby pro testy (runtime-only, klíčováno jménem proměnné).
  @visibleForTesting
  Map<String, Rational> get rationalMemoryForTest =>
      Map.unmodifiable(_rationalMemory);

  @visibleForTesting
  bool get isStoreModeForTest => _isStoreMode;

  @visibleForTesting
  bool get isRecallModeForTest => _isRecallMode;

  @visibleForTesting
  void showQuickMemoryDialogForTest() => _showQuickMemoryDialog();

  @visibleForTesting
  void showClearMemoryConfirmationForTest({BuildContext? dialogContext}) =>
      _showClearMemoryConfirmation(dialogContext: dialogContext);

  @visibleForTesting
  bool clearSingleMemoryVariableForTest(String name) =>
      _clearSingleMemoryVariable(name);

  @visibleForTesting
  void showDeleteSingleMemoryConfirmationForTest(String name) =>
      _showDeleteSingleMemoryConfirmation(name);

  @visibleForTesting
  void setDisplayFormatForTest(DisplayFormat f) {
    setState(() => _displayFormat = f);
  }

  @visibleForTesting
  void setPrecisionForTest(int p) {
    setState(() => _precision = p);
  }

  @visibleForTesting
  Future<void> addSingleValueToStatsForTest() => _addSingleValueToStats();

  @visibleForTesting
  Future<void> handleMultipleStatisticsAdditionForTest() =>
      _handleMultipleStatisticsAddition();

  @visibleForTesting
  String getStatsCountFormForTest(int count) => _getStatsCountForm(count);

  @visibleForTesting
  List<StatisticsRecord> get statsMemoryForTest =>
      List.unmodifiable(_statsMemory);

  @visibleForTesting
  double? memoryValueForTest(String name) => _memory[name];

  @visibleForTesting
  int get statsSetsCountForTest => _statsSets.length;

  @visibleForTesting
  String get currentStatsSetNameForTest =>
      _statsSets.isEmpty ? '' : _statsSets[_currentStatsSetIndex].name;

  @visibleForTesting
  BuildContext get contextForTest => context;

  @visibleForTesting
  void switchModeForTest(CalculatorMode mode) => _changeMode(mode);

  /// Zahájí hlasové vytváření sady bez dialogu SETS/create-choice
  /// (pro testy; produkční cesta přes tlačítko M + volá tutéž metodu).
  @visibleForTesting
  void startVoiceSetCreationForTest() => _startVoiceSetCreation();

  @visibleForTesting
  bool get voiceCreationFinishedForTest =>
      _voiceCreationSession?.finished ?? false;

  @visibleForTesting
  bool get voiceCreationListeningForTest =>
      _voiceCreationSession?.listening ?? false;

  @visibleForTesting
  void toggleScientificPageForTest() => _toggleScientificFunctionsPage();

  @visibleForTesting
  bool get scientificFunctionsPageForTest => _scientificFunctionsPage;

  @visibleForTesting
  CalculatorMode get currentModeForTest => _currentMode;

  @visibleForTesting
  bool get timeDecimalMinutesEnabledForTest => _timeDecimalMinutesEnabled;

  @visibleForTesting
  set timeDecimalMinutesEnabledForTest(bool value) =>
      _timeDecimalMinutesEnabled = value;

  /// Výpočet výsledku časového režimu (pro testy; stejný kód jako '=').
  @visibleForTesting
  String calculateTimeResultForTest(String input) =>
      _calculateTimeResult(input);

  /// Hodnota a jednotka první části hlášky TO_SEC / TO_HMS (pro testy).
  @visibleForTesting
  ({String value, String unit}) timeSourcePhraseForTest(
    String src,
    int totalSeconds,
  ) => _timeSourcePhrase(src, totalSeconds);

  /// Skloňovaná jednotka (pro testy; stejně řečeno jako v hláškách).
  @visibleForTesting
  String unitSpeechForTest(
    String unitCode, {
    double? value,
    String context = 'base',
  }) => _getUnitSpeech(unitCode, value: value, context: context);

  void _showDeleteStatsSetConfirmation(
    BuildContext context,
    int index,
    VoidCallback onUpdated,
  ) {
    final name = _statsSets[index].name;
    showAppDialog<void>(
      context: context,
      dialogLabel: _s('Smazat sadu?', 'Delete set?'),
      builder: (ctx) => AlertDialog(
        semanticLabel: _s('Smazat sadu?', 'Delete set?'),
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(_s('Smazat sadu?', 'Delete set?')),
        ),
        content: Text(
          _s(
            'Opravdu smazat sadu "$name"? Tato akce je nevratná.',
            'Really delete set "$name"? This cannot be undone.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              _deleteStatsSet(index);
              onUpdated();
            },
            child: Text(_s('Smazat', 'Delete')),
          ),
        ],
      ),
    );
  }

  // --- Helpers pro diakritiku: vstup bez háčků, čtení s háčky ---
  static const Map<String, String> _diacriticsRestoreMap = {
    'hodnota': 'Hodnota',
    'vaha': 'Váha',
    'vyska': 'Výška',
    'sirka': 'Šířka',
    'delka': 'Délka',
    'hmotnost': 'Hmotnost',
    'cas': 'Čas',
    'teplota': 'Teplota',
    'tlak': 'Tlak',
    'objem': 'Objem',
    'obsah': 'Obsah',
    'cena': 'Cena',
    'mnozstvi': 'Množství',
    'pocet': 'Počet',
    'prumer': 'Průměr',
    'soucet': 'Součet',
    'rychlost': 'Rychlost',
    'sila': 'Síla',
    'vykon': 'Výkon',
    'odpor': 'Odpor',
    'proud': 'Proud',
    'napeti': 'Napětí',
    'skola': 'Škola',
    'mereni': 'Měření',
    'skolni': 'Školní',
    'test': 'Test',
  };

  String _stripDiacritics(String input) {
    const map = {
      'á': 'a',
      'č': 'c',
      'ď': 'd',
      'é': 'e',
      'ě': 'e',
      'í': 'i',
      'ň': 'n',
      'ó': 'o',
      'ř': 'r',
      'š': 's',
      'ť': 't',
      'ú': 'u',
      'ů': 'u',
      'ý': 'y',
      'ž': 'z',
      'Á': 'A',
      'Č': 'C',
      'Ď': 'D',
      'É': 'E',
      'Ě': 'E',
      'Í': 'I',
      'Ň': 'N',
      'Ó': 'O',
      'Ř': 'R',
      'Š': 'S',
      'Ť': 'T',
      'Ú': 'U',
      'Ů': 'U',
      'Ý': 'Y',
      'Ž': 'Z',
    };
    var out = input;
    map.forEach((k, v) => out = out.replaceAll(k, v));
    return out;
  }

  String _normalizeAnswer(String input) {
    return _stripDiacritics(
      input.toLowerCase().replaceAll(RegExp(r'[.,!?;:\"]'), ''),
    ).trim();
  }

  String _restoreDiacritics(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return trimmed;
    final key = _stripDiacritics(trimmed.toLowerCase());
    final restored = _diacriticsRestoreMap[key];
    if (restored != null) {
      // Zachovej kapitalizaci prvního písmene podle originálu.
      if (trimmed[0] == trimmed[0].toUpperCase()) return restored;
      return restored[0].toLowerCase() + restored.substring(1);
    }
    return trimmed;
  }

  int? _parseNumberAnswer(String input) {
    final norm = _normalizeAnswer(input);
    if (norm.isEmpty) return null;
    const words = {
      'jedna': 1,
      'jedno': 1,
      'dva': 2,
      'tri': 3,
      'ctyri': 4,
      'pet': 5,
      'sest': 6,
      'sedm': 7,
      'osm': 8,
      'devet': 9,
      'deset': 10,
    };
    if (words.containsKey(norm)) return words[norm]!;
    return int.tryParse(norm);
  }

  /// Šířkové chování dialogů podle uživatelské volby DialogSize.
  /// Záměrně BEZ jakéhokoliv odečtu `viewInsets.bottom`: jediným vlastníkem
  /// keyboard insetu je frameworkový Dialog. Výškový limit je odvozen
  /// z plné výšky obrazovky a slouží pouze jako bounded height pro vnitřní
  /// scroll (ListView/SingleChildScrollView), nikoliv jako simulace klávesnice.
  Widget _applyDialogSize(Widget child) {
    final mq = MediaQuery.of(context);
    final h = mq.size.height;
    switch (_dialogSize) {
      case DialogSize.compact:
        return SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: h * 0.65),
            child: child,
          ),
        );
      case DialogSize.wide:
        return SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: h * 0.85),
            child: child,
          ),
        );
      case DialogSize.fullscreen:
        return SizedBox.expand(child: child);
    }
  }

  /// Stabilní vizuální odsazení dialogu. Klávesnici řeší výhradně
  /// frameworkový Dialog (viewInsets + insetPadding), proto zde není
  /// žádná keyboard-specific větev.
  EdgeInsets _dialogInsetPadding() {
    const vertical = 24.0;
    switch (_dialogSize) {
      case DialogSize.compact:
        return EdgeInsets.symmetric(horizontal: 40, vertical: vertical);
      case DialogSize.wide:
        return EdgeInsets.symmetric(
          horizontal: MediaQuery.of(context).size.width * 0.04,
          vertical: vertical,
        );
      case DialogSize.fullscreen:
        return EdgeInsets.zero;
    }
  }

  /// Read-only rozlišení hodnoty pro dialog Info o čísle.
  /// Priorita: 1. neprázdný display -> stejná cesta _evaluateExpression
  /// jako hlavní kalkulace (žádná duplicitní logika); 2. prázdný display ->
  /// _lastNumericValue; 3. nic dostupného -> value null (volající ukáže
  /// infoNoResult). Při chybě výrazu vrací příslušný CalcError pro přesnou
  /// hlášku. Nikdy nevolá setState ani nemění kalkulační stav.
  ({double? value, CalcError? error}) _resolveNumberInfoValue() {
    if (display.trim().isNotEmpty) {
      try {
        final evaluated = _evaluateExpression(display);
        if (!evaluated.isFinite) {
          return (
            value: null,
            error: _classifyResidualNonFinite(evaluated, display),
          );
        }
        return (value: evaluated, error: null);
      } on CalcError catch (e) {
        return (value: null, error: e);
      } catch (e) {
        debugPrint('Unexpected number-info error: $e');
        return (
          value: null,
          error: const CalcError(
            CalcErrorKind.invalidOperation,
            CalcErrorReason.unknown,
          ),
        );
      }
    }
    final last = _lastNumericValue;
    if (last != null && last.isFinite) {
      return (value: last, error: null);
    }
    return (value: null, error: null);
  }

  void _showNumberInfoDialog() {
    final l10n = _l10n;
    final resolved = _resolveNumberInfoValue();
    final value = resolved.value;
    if (value == null) {
      final err = resolved.error;
      final msg = err == null ? l10n.infoNoResult : _messageForCalcError(err);
      // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
      if (mounted) {
        _showAccessibleSnackBar(msg);
      }
      return;
    }

    bool isInteger = value == value.roundToDouble() && value.isFinite;
    bool isPosInt = isInteger && value > 0;
    int intVal = value.round();

    String fraction = _decimalToFraction(value);
    String fractionSpoken = fraction
        .replaceAll('/', _s(' lomeno ', ' over '))
        .replaceAll('.', ',');

    String dmsStr = _formatAsDMS(value);
    String dmsSpoken = dmsStr
        .replaceAll('°', _s(' stupňů ', ' degrees '))
        .replaceAll('\'', _s(' minut ', ' minutes '))
        .replaceAll('"', _s(' sekund', ' seconds'))
        .replaceAll('.', ',');

    String percent = '${_formatNumber(value * 100)} %';
    String percentSpoken =
        '${_formatSpokenNumber(value * 100)} '
        '${_s('procent', 'percent')}';

    String factorsStr = '';
    String factorsSpoken = '';
    if (isPosInt && intVal >= 2) {
      List<int> factors = _primeFactors(intVal);
      factorsStr = factors.join(' × ');
      factorsSpoken = factors.join(_s(' krát ', ' times '));
    }

    String divisorsStr = '';
    String divisorsSpoken = '';
    if (isPosInt) {
      List<int> divs = _getDivisors(intVal);
      divisorsStr = divs.join(', ');
      divisorsSpoken = divs.join(', ');
    }

    String formattedValue = _formatNumber(value);
    String spokenValue = _formatSpokenNumber(value);

    final spokenText = _s(
      'Info o čísle. Hodnota: $spokenValue. '
          'Zlomek: $fractionSpoken. '
          'DMS: $dmsSpoken. '
          'Procenta: $percentSpoken. '
          '${factorsSpoken.isNotEmpty ? 'Rozklad na prvočísla: $factorsSpoken. ' : ''}'
          '${divisorsSpoken.isNotEmpty ? 'Dělitele: $divisorsSpoken.' : ''}',
      'Number info. Value: $spokenValue. '
          'Fraction: $fractionSpoken. '
          'DMS: $dmsSpoken. '
          'Percentage: $percentSpoken. '
          '${factorsSpoken.isNotEmpty ? 'Prime factors: $factorsSpoken. ' : ''}'
          '${divisorsSpoken.isNotEmpty ? 'Divisors: $divisorsSpoken.' : ''}',
    );

    String notIntMsg = l10n.infoNotInteger;
    String naMsg = l10n.infoNotApplicable;

    showAppDialog<void>(
      context: context,
      dialogLabel: l10n.numberInfo,
      builder: (dialogContext) {
        DialogSize currentSize = _dialogSize;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            bool isInfoFullscreen = currentSize == DialogSize.fullscreen;
            return AlertDialog(
              insetPadding: _dialogInsetPadding(),
              semanticLabel: l10n.numberInfo,
              title: Semantics(
                header: true,
                child: Row(
                  children: [
                    Expanded(child: Text(l10n.numberInfo)),
                    Semantics(
                      label: isInfoFullscreen
                          ? _s('Zmenšit dialog', 'Minimize dialog')
                          : _s('Zvětšit dialog', 'Maximize dialog'),
                      button: true,
                      child: IconButton(
                        icon: Icon(
                          isInfoFullscreen
                              ? Icons.fullscreen_exit
                              : Icons.fullscreen,
                        ),
                        tooltip: isInfoFullscreen
                            ? _s('Zmenšit', 'Minimize')
                            : _s('Zvětšit', 'Maximize'),
                        onPressed: () {
                          setDialogState(() {
                            currentSize = isInfoFullscreen
                                ? DialogSize.wide
                                : DialogSize.fullscreen;
                          });
                          speak(
                            isInfoFullscreen
                                ? _s('Dialog zmenšen', 'Dialog minimized')
                                : _s('Dialog zvětšen', 'Dialog maximized'),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              content: _applyDialogSize(
                SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildInfoCard(
                        label: l10n.infoValue,
                        value: formattedValue,
                        spoken: '${l10n.infoValue}: $spokenValue',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoCard(
                        label: l10n.infoFraction,
                        value: fraction,
                        spoken: '${l10n.infoFraction}: $fractionSpoken',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoCard(
                        label: l10n.infoDms,
                        value: dmsStr,
                        spoken: '${l10n.infoDms}: $dmsSpoken',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoCard(
                        label: l10n.infoPercentage,
                        value: percent,
                        spoken: '${l10n.infoPercentage}: $percentSpoken',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoCard(
                        label: l10n.infoPrimeFactors,
                        value: factorsStr.isNotEmpty ? factorsStr : naMsg,
                        spoken: factorsSpoken.isNotEmpty
                            ? '${l10n.infoPrimeFactors}: $factorsSpoken'
                            : '${l10n.infoPrimeFactors}: $notIntMsg',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoCard(
                        label: l10n.infoDivisors,
                        value: divisorsStr.isNotEmpty ? divisorsStr : naMsg,
                        spoken: divisorsSpoken.isNotEmpty
                            ? '${l10n.infoDivisors}: $divisorsSpoken'
                            : '${l10n.infoDivisors}: $notIntMsg',
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                Semantics(
                  label: _s(
                    'Přečíst všechny informace',
                    'Read all information',
                  ),
                  hint: _s(
                    'Při zapnuté čtečce se informace odešlou čtečce obrazovky. Jinak je přečte hlas kalkulačky.',
                    'With a screen reader enabled, the information is sent to the screen reader. Otherwise the calculator voice reads it.',
                  ),
                  button: true,
                  child: TextButton(
                    onPressed: () => say(spokenText),
                    child: Text(l10n.infoRead),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.close),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildInfoCard({
    required String label,
    required String value,
    required String spoken,
  }) {
    return Semantics(
      container: true,
      label: spoken,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                flex: 3,
                child: ExcludeSemantics(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static final RegExp _legacyConversionExpRegExp = RegExp(
    r'^\s*([+-]?\d+(?:[.,]\d+)?(?:[eE][+-]?\d+)?)\s+(\S+)\s*→\s*(\S+)\s*$',
  );

  /// Rozpozná strukturovaná metadata konverzního záznamu nebo bezpečný fallback
  /// pro starší záznamy historie bez metadat (např. "100.0 CZK → EUR").
  ({String mode, String? category, String from, String to, double inputValue})?
  _resolveConversionMetadata(CalculationHistoryEntry entry) {
    final mode = entry.mode;
    final from = entry.conversionFrom;
    final to = entry.conversionTo;
    final inputVal = entry.conversionInputValue;
    if ((mode == 'currency' || mode == 'unitConversion') &&
        from != null &&
        to != null &&
        inputVal != null &&
        inputVal.isFinite) {
      return (
        mode: mode!,
        category: entry.conversionCategory,
        from: from,
        to: to,
        inputValue: inputVal,
      );
    }

    // Zpětně kompatibilní fallback pouze pro staré záznamy bez metadat.
    if (mode != null || from != null || to != null || inputVal != null) {
      return null;
    }
    final match = _legacyConversionExpRegExp.firstMatch(entry.expression);
    if (match == null) return null;
    final parsedInput = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    if (parsedInput == null || !parsedInput.isFinite) return null;
    final legacyFrom = match.group(2)!;
    final legacyTo = match.group(3)!;

    final isCurrency =
        (_currencyRates.containsKey(legacyFrom) ||
            _currencySpeechData.containsKey(legacyFrom)) &&
        (_currencyRates.containsKey(legacyTo) ||
            _currencySpeechData.containsKey(legacyTo));
    if (isCurrency) {
      return (
        mode: 'currency',
        category: null,
        from: legacyFrom,
        to: legacyTo,
        inputValue: parsedInput,
      );
    }

    for (final cat in _unitCategories.entries) {
      if (cat.value.containsKey(legacyFrom) &&
          cat.value.containsKey(legacyTo)) {
        return (
          mode: 'unitConversion',
          category: cat.key,
          from: legacyFrom,
          to: legacyTo,
          inputValue: parsedInput,
        );
      }
    }
    return null;
  }

  /// Jediný společný hlasový formátovač pro konverzní záznamy historie
  /// (používá se pro Semantics.label položky i oznámení při jejím smazání).
  String? _conversionHistoryToSpeech(
    CalculationHistoryEntry entry, {
    bool trailingPeriod = true,
  }) {
    if (!entry.success) return null;
    final meta = _resolveConversionMetadata(entry);
    if (meta == null) return null;
    final resultVal =
        entry.resultDouble ??
        double.tryParse(entry.numericResult.replaceAll(',', '.'));
    if (resultVal == null || !resultVal.isFinite) return null;

    final spokenIn = _formatSpokenNumber(meta.inputValue);
    final spokenOut = _formatSpokenNumber(resultVal);
    final grammarIn =
        double.tryParse(_formatNumber(meta.inputValue)) ?? meta.inputValue;
    final grammarOut =
        double.tryParse(_formatNumber(resultVal)) ?? resultVal;

    final String sentence;
    if (meta.mode == 'currency') {
      final fromUnit = _getCurrencySpeech(meta.from, grammarIn);
      final toUnit = _getCurrencySpeech(meta.to, grammarOut);
      sentence = _s(
        'Převod měny: $spokenIn $fromUnit na $spokenOut $toUnit',
        'Currency conversion: $spokenIn $fromUnit to $spokenOut $toUnit',
      );
    } else {
      final fromUnit = _getUnitSpeech(meta.from, value: grammarIn);
      final toUnit = _getUnitSpeech(meta.to, value: grammarOut);
      sentence = _s(
        'Převod jednotek: $spokenIn $fromUnit na $spokenOut $toUnit',
        'Unit conversion: $spokenIn $fromUnit to $spokenOut $toUnit',
      );
    }
    return trailingPeriod ? '$sentence.' : sentence;
  }

  /// Jediný společný hlasový formátovač pro záznamy historie
  /// (používá se pro Semantics.label položky, tooltip i hlášení smazání).
  String _historyEntryToSpeech(
    CalculationHistoryEntry entry, {
    String? displayResult,
    bool forDelete = false,
  }) {
    final conversionSpeech = _conversionHistoryToSpeech(
      entry,
      trailingPeriod: !forDelete,
    );
    if (conversionSpeech != null) {
      return conversionSpeech;
    }

    if (entry.mode == 'financial') {
      final method = entry.financialMethod == FinancialMethod.simple.name
          ? FinancialMethod.simple
          : FinancialMethod.compound;
      final exprSpeech = _financialHistoryExpressionToSpeech(
        entry.originalInput ?? entry.expression,
        method: method,
      );
      if (forDelete) {
        return exprSpeech.toLowerCase();
      }
      if (!entry.success) {
        return _s(
          'Neúspěšný pokus: ${entry.errorMessage ?? ''}',
          'Failed attempt: ${entry.errorMessage ?? ''}',
        );
      }
      final resolvedDisplay = displayResult ?? _historyDisplayResult(entry);
      final spokenResult = _spokenForDisplay(resolvedDisplay);
      return _s(
        '$exprSpeech, konečná částka: $spokenResult.',
        '$exprSpeech, final amount: $spokenResult.',
      );
    }

    if (forDelete) {
      final identifierMatch = _matchElectricianHistoryIdentifier(
        entry.expression,
      );
      final operation =
          (entry.electricianOperation != null &&
              entry.electricianOperation!.isNotEmpty)
          ? entry.electricianOperation
          : identifierMatch?.group(1);
      if (operation != null) {
        return _electricianHistoryIdentifierToSpeechName(
          operation,
          variant: entry.electricianVariant,
        );
      }
      return _expressionToSpeech(entry.expression).toLowerCase();
    }

    if (!entry.success) {
      return _s(
        'Neúspěšný pokus: ${entry.errorMessage ?? ''}',
        'Failed attempt: ${entry.errorMessage ?? ''}',
      );
    }

    final resolvedDisplay = displayResult ?? _historyDisplayResult(entry);
    final String spokenResult;
    if (resolvedDisplay.contains('/')) {
      // Zobrazený zlomkový tvar (např. "1/9") se čte slovně ("1 lomeno 9"),
      // aby hlas odpovídal modře zobrazenému výsledku, nikoli metadata.
      final slashIndex = resolvedDisplay.indexOf('/');
      final numerator = resolvedDisplay.substring(0, slashIndex);
      final denominator = resolvedDisplay.substring(slashIndex + 1);
      spokenResult = _s(
        '$numerator lomeno $denominator',
        '$numerator over $denominator',
      );
    } else {
      spokenResult =
          _electricianHistoryResultToSpeech(entry, resolvedDisplay) ??
          _spokenForDisplay(resolvedDisplay);
    }
    final spokenExpression = _electricianHistoryExpressionToSpeech(
      entry.expression,
      operation: entry.electricianOperation,
      variant: entry.electricianVariant,
    );
    return _s(
      'Výpočet: $spokenExpression, výsledek: $spokenResult.',
      'Calculation: $spokenExpression, result: $spokenResult.',
    );
  }

  void _showHistoryDialog() {
    _globalAnnouncementController.clear();
    _historyDialogCompletion = showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.historyTitle,
      announceRouteNameOnWindows: false,
      announceWhenOpened: _history.isEmpty ? _l10n.emptyHistory : null,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          final bool historyEmpty = _history.isEmpty;
          return AlertDialog(
            insetPadding: _dialogInsetPadding(),
            semanticLabel: _l10n.historyTitle,
            title: Semantics(header: true, child: Text(_l10n.historyTitle)),
            content: _applyDialogSize(
              historyEmpty
                  ? Semantics(
                      container: true,
                      label: _l10n.emptyHistory,
                      excludeSemantics: true,
                      child: Text(_l10n.emptyHistory),
                    )
                  : SizedBox(
                      width: double.maxFinite,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _history.length,
                        itemBuilder: (context, index) {
                          final entry = _history[index];
                          final expression = entry.expression;
                          // Vizuální výsledek podle globální volby; vkládání
                          // používá strukturovanou pravdu: racionální metadata
                          // jako (n/d) v závorkách (priorita), jinak numeriku
                          // (nikdy "6√2" ani aproximaci).
                          final displayResult = entry.success
                              ? _historyDisplayResult(entry)
                              : _l10n.historyFailedAttempt;
                          final entryRational = entry.rational;
                          final insertResult = !entry.success
                              ? ''
                              : (entryRational != null &&
                                    entryRational.denominator !=
                                        BigInt.one &&
                                    entry.numericResult.isNotEmpty)
                              ? displayResult
                              : (entry.numericResult.isNotEmpty
                                    ? entry.numericResult
                                    : expression);

                          final semanticDescription = _historyEntryToSpeech(
                            entry,
                            displayResult: displayResult,
                          );
                          final deleteLabel = _historyEntryToSpeech(
                            entry,
                            displayResult: displayResult,
                            forDelete: true,
                          );

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0,
                                      vertical: 12.0,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Semantics(
                                          label: semanticDescription,
                                          container: true,
                                          child: InkWell(
                                            onTap: entry.success
                                                ? () => _insertFromHistory(
                                                    insertResult,
                                                  )
                                                : null,
                                            child: SizedBox(
                                              width: double.infinity,
                                              child: ExcludeSemantics(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    _PeriodicText(
                                                      expression,
                                                      style: const TextStyle(
                                                        fontSize: 14,
                                                      ),
                                                      overlineThickness:
                                                          _overlineThickness,
                                                      overlineHeight:
                                                          _overlineHeight,
                                                    ),
                                                    if (displayResult
                                                        .isNotEmpty) ...[
                                                      const SizedBox(height: 2),
                                                      _PeriodicText(
                                                        displayResult,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 18,
                                                          color: Colors.blue,
                                                        ),
                                                        overlineThickness:
                                                            _overlineThickness,
                                                        overlineHeight:
                                                            _overlineHeight,
                                                      ),
                                                    ],
                                                    if (!entry.success &&
                                                        entry.errorMessage !=
                                                            null)
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets.only(
                                                              top: 4,
                                                            ),
                                                        child: Text(
                                                          entry.errorMessage!,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        Wrap(
                                          spacing: 8,
                                          children: [
                                            TextButton(
                                              onPressed: () => unawaited(
                                                _restoreCalculationFromHistory(
                                                  entry,
                                                ),
                                              ),
                                              child: Text(
                                                entry.success
                                                    ? _l10n
                                                          .historyRestoreCalculation
                                                    : _l10n.historyCorrectInput,
                                              ),
                                            ),
                                            if (entry.success)
                                              TextButton(
                                                onPressed: () =>
                                                    _insertFromHistory(
                                                      insertResult,
                                                    ),
                                                child: Text(
                                                  _l10n.historyInsertResult,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  tooltip: _s(
                                    'Smazat záznam $deleteLabel',
                                    'Delete record $deleteLabel',
                                  ),
                                  onPressed: () {
                                    final spokenExpression = deleteLabel;
                                    setState(() {
                                      _history.removeAt(index);
                                      _saveHistory();
                                    });
                                    setStateDialog(() {});
                                    final message = _history.isEmpty
                                        ? _s(
                                            'Záznam $spokenExpression byl smazán. Historie je nyní prázdná.',
                                            'Record $spokenExpression was deleted. The history is now empty.',
                                          )
                                        : _s(
                                            'Záznam $spokenExpression byl smazán.',
                                            'Record $spokenExpression was deleted.',
                                          );
                                    unawaited(
                                      announceEvent(
                                        message,
                                        category: SpeechCategory.actionConfirm,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
            actions: [
              TextButton(
                onPressed: historyEmpty
                    ? null
                    : () {
                        Navigator.pop(context);
                        _showClearHistoryConfirmation();
                      },
                child: Text(_l10n.clearHistory),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: Text(_l10n.close),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showClearHistoryConfirmation() {
    String question = _l10n.deleteConfirmation;
    showAppDialog(
      context: context,
      dialogLabel: _l10n.confirmationTitle,
      announceWhenOpened: question,
      builder: (context) => AlertDialog(
        semanticLabel: _l10n.confirmationTitle,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(header: true, child: Text(_l10n.confirmationTitle)),
        content: Text(question),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _history.clear();
                _saveHistory();
              });
              // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
              if (mounted) {
                _showAccessibleSnackBar(_l10n.historyCleared);
              }
              Navigator.pop(context);
            },
            child: Semantics(
              label: _l10n.yesConfirmHistory,
              child: Text(_l10n.yesDelete),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Semantics(
              label: _l10n.noCancelHistory,
              child: Text(_l10n.noStay),
            ),
          ),
        ],
      ),
    );
  }

  /// Názvy obsazených paměťových proměnných v kanonickém pořadí
  /// A,B,C,D,E,F,X,Y,M (včetně explicitně uložené nuly).
  /// Zjišťuje se PŘED vynulováním. Jediný zdroj pro obě cesty mazání;
  /// čistě numerický výběr (value != 0) už žádný volající nepotřebuje.
  List<String> _occupiedMemoryVariableNames() {
    return [
      for (final k in _memoryOrder)
        if (_memoryOccupied.contains(k)) k,
    ];
  }

  /// Lokalizovaný seznam „A, C a M" / „A, C and M".
  String _formatVariableNameList(List<String> names) {
    if (names.length == 1) return names.first;
    final joinWord = _s(' a ', ' and ');
    if (names.length == 2) return '${names[0]}$joinWord${names[1]}';
    return '${names.sublist(0, names.length - 1).join(', ')}$joinWord${names.last}';
  }

  /// Potvrzení po smazání: které proměnné byly smazány.
  /// - prázdný seznam → paměť už byla prázdná (netvrdí smazání),
  /// - všech 9 obsazených → krátký souhrn bez vyjmenování,
  /// - 1 proměnná → singulár, jinak plurál s lokalizovaným seznamem.
  String _memoryClearedMessage(List<String> clearedNames) {
    if (clearedNames.isEmpty) return _l10n.memoryAlreadyEmpty;
    if (clearedNames.length >= _memoryOrder.length) {
      return _l10n.memoryClearedAll;
    }
    if (clearedNames.length == 1) {
      return _l10n.memoryClearedSingle(clearedNames.first);
    }
    return _l10n.memoryClearedPartial(_formatVariableNameList(clearedNames));
  }

  void _showClearMemoryConfirmation({BuildContext? dialogContext}) {
    final occupied = _occupiedMemoryVariableNames();
    if (occupied.isEmpty) {
      final msg = _l10n.memoryAlreadyEmpty;
      // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
      if (mounted) {
        _showAccessibleSnackBar(msg);
      }
      return;
    }
    final preview = _memoryOrder
        .where((k) => _memoryOccupied.contains(k))
        .map(
          (k) =>
              '$k=${_formatNumberSmart(_memory[k] ?? 0).replaceAll('.', ',')}',
        )
        .join(', ');
    final question = _s(
      'Opravdu chcete smazat všechny proměnné paměti? Aktuálně: $preview.',
      'Really clear all memory variables? Currently: $preview.',
    );
    showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.confirmationTitle,
      builder: (ctx) => AlertDialog(
        semanticLabel: _l10n.confirmationTitle,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(header: true, child: Text(_l10n.confirmationTitle)),
        content: Text(question),
        actions: [
          TextButton(
            onPressed: () {
              // Seznam smazaných proměnných zjistit PŘED vynulováním.
              final cleared = _occupiedMemoryVariableNames();
              setState(() {
                _memory.updateAll((key, value) => 0);
                // Racionální vazby se mažou společně s pamětí.
                _rationalMemory.clear();
                _memoryOccupied.clear();
              });
              _saveStatsData();
              final clearedMsg = _memoryClearedMessage(cleared);
              // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
              if (mounted) {
                _showAccessibleSnackBar(clearedMsg);
              }
              Navigator.pop(ctx);
              // Zavřít i rodičovský dialog Pokročilé funkce pokud byl předán
              if (dialogContext != null) {
                // ponechat otevřený – uživatel uvidí prázdnou paměť
              }
            },
            child: Semantics(
              label: _s('Ano, smazat paměť', 'Yes, clear memory'),
              child: Text(_l10n.yesDelete),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Semantics(
              label: _s('Ne, ponechat paměť', 'No, keep memory'),
              child: Text(_l10n.noStay),
            ),
          ),
        ],
      ),
    );
    speak(question);
  }

  /// Zobrazí potvrzovací dialog pro smazání jedné konkrétní paměťové proměnné.
  /// Po potvrzení se smaže pouze tato proměnná (hodnota na nulu, odstranění
  /// z _memoryOccupied a _rationalMemory, ostatní proměnné zůstanou zachovány).
  void _showDeleteSingleMemoryConfirmation(String name) {
    if (!_memory.containsKey(name) || !_memoryOccupied.contains(name)) {
      return;
    }
    final valStrVis =
        _formatNumberSmart(_memory[name]!).replaceAll('.', ',');
    final question = _l10n.memoryDeleteSingleConfirmation(name, valStrVis);
    showAppDialog<void>(
      context: context,
      dialogLabel: _l10n.memoryDeleteSingleTitle(name),
      builder: (ctx) => AlertDialog(
        semanticLabel: _l10n.memoryDeleteSingleTitle(name),
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(_l10n.memoryDeleteSingleTitle(name)),
        ),
        content: Text(question),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _memory[name] = 0;
                _memoryOccupied.remove(name);
                _rationalMemory.remove(name);
              });
              _saveStatsData();
              unawaited(
                announceEvent(
                  _l10n.memoryClearedSingle(name),
                  category: SpeechCategory.actionConfirm,
                ),
              );
              if (mounted) {
                _showAccessibleSnackBar(
                  _l10n.memoryClearedSingle(name),
                  announce: false,
                );
              }
              Navigator.pop(ctx);
            },
            child: Semantics(
              label: _s('Ano, smazat proměnnou', 'Yes, delete variable'),
              child: Text(_l10n.yesDelete),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Semantics(
              label: _s('Ne, ponechat proměnnou', 'No, keep variable'),
              child: Text(_l10n.noStay),
            ),
          ),
        ],
      ),
    );
  }

  /// Smaže jednu konkrétní paměťovou proměnnou bez potvrzovacího dialogu
  /// (používá se programově, např. z testů nebo z jiných cest).
  /// Vrací true pokud byla proměnná nalezena a smazána, false jinak.
  bool _clearSingleMemoryVariable(String name) {
    if (!_memory.containsKey(name) || !_memoryOccupied.contains(name)) {
      return false;
    }
    setState(() {
      _memory[name] = 0;
      _memoryOccupied.remove(name);
      _rationalMemory.remove(name);
    });
    _saveStatsData();
    unawaited(
      announceEvent(
        _l10n.memoryClearedSingle(name),
        category: SpeechCategory.actionConfirm,
      ),
    );
    if (mounted) {
      _showAccessibleSnackBar(
        _l10n.memoryClearedSingle(name),
        announce: false,
      );
    }
    return true;
  }

  void _addValuesToStats(List<StatisticsRecord> records, int count) {
    setState(() {
      for (int i = 0; i < count; i++) {
        _statsMemory.addAll(records.map((r) => r.copyWith()));
      }
      _lastAddedBatch = records
          .map((r) => StatisticsRecord(values: List.from(r.values)))
          .toList();
      display = '';
      _cursorPosition = 0;
    });
    _saveStatsData();

    final setName = _statsSets[_currentStatsSetIndex].name;
    final int totalAdded = records.length * count;
    final int fieldCount = _currentFieldCount;
    String spoken;

    if (totalAdded > 3 || fieldCount > 1) {
      spoken = _s(
        'Přidáno $totalAdded záznamů do sady $setName. V paměti je celkem ${_statsMemory.length} ${_getStatsCountForm(_statsMemory.length)}.',
        'Added $totalAdded records to set $setName. Memory now contains ${_statsMemory.length} ${_getStatsCountForm(_statsMemory.length)}.',
      );
    } else {
      String valuesStr = records
          .map(
            (r) => r.values
                .map((v) => _formatNumber(v).replaceAll('.', ','))
                .join(';'),
          )
          .join(' ');
      String countForm = _getStatsCountForm(_statsMemory.length);

      String countPartCs = count == 1 ? '' : ', $count krát';
      String countPartEn = count == 1 ? '' : ', $count times';

      spoken = _s(
        'Přidáno $valuesStr$countPartCs do sady $setName. V paměti je celkem ${_statsMemory.length} $countForm.',
        'Added $valuesStr$countPartEn to set $setName. Memory now contains ${_statsMemory.length} $countForm.',
      );
    }
    // Z3: jediné oznámení jednotným kanálem (SnackBar s announce).
    if (mounted) {
      _showAccessibleSnackBar(spoken);
    }
  }

  void _showStatsSaveReviewDialog(
    List<StatisticsRecord> records, {
    VoidCallback? onConfirm,
  }) {
    final l10n = _l10n;
    final setName = _statsSets[_currentStatsSetIndex].name;
    final editableRecords = records
        .map((r) => StatisticsRecord(values: List.from(r.values)))
        .toList();
    final summary = l10n.statsReviewSummary(editableRecords.length, setName);
    bool suppressInitialRowFocusSpeech = true;

    void closeDialog(BuildContext dialogContext, {VoidCallback? after}) {
      Navigator.pop(dialogContext);
      if (after != null) {
        // Následný dialog převezme fokus. Odložení zajišťuje, že se
        // otevře až po tom, co _FocusRestoreObserver vrátil fokus zpět
        // (po 150 ms), jinak by ho následnému dialogu vytrhl.
        final callback = after;
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) callback();
        });
      } else {
        _returnFocusToKeyboard();
      }
    }

    showAppDialog(
      context: context,
      dialogLabel: l10n.statsReviewTitle,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          semanticLabel: l10n.statsReviewTitle,
          insetPadding: _dialogInsetPadding(),
          title: Semantics(header: true, child: Text(l10n.statsReviewTitle)),
          content: Semantics(
            container: true,
            liveRegion: true,
            child: FocusTraversalGroup(
              policy: ReadingOrderTraversalPolicy(),
              child: SizedBox(
                width: double.maxFinite,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.70,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          summary,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...editableRecords.asMap().entries.map((entry) {
                          final idx = entry.key + 1;
                          final rowTextVis = entry.value.values
                              .map((v) => _formatNumberSmart(v))
                              .join('; ');
                          final rowText = entry.value.values
                              .map((v) => _formatNumber(v))
                              .join('; ');
                          final rowLabel = _s(
                            'Hodnota $idx: $rowText',
                            'Value $idx: $rowText',
                          );
                          return Focus(
                            autofocus: idx == 1,
                            onFocusChange: (hasFocus) {
                              if (!hasFocus) return;
                              if (suppressInitialRowFocusSpeech && idx == 1) {
                                suppressInitialRowFocusSpeech = false;
                                return;
                              }
                              if (_isScreenReaderActive != true) {
                                speak(rowLabel);
                              }
                            },
                            child: Semantics(
                              container: true,
                              label: rowLabel,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: ExcludeSemantics(
                                        child: _PeriodicText(
                                          '$idx. $rowTextVis',
                                          overlineThickness: _overlineThickness,
                                          overlineHeight: _overlineHeight,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(
                                        Icons.edit,
                                        size: 20,
                                        color: Colors.blue,
                                      ),
                                      tooltip: _s(
                                        'Upravit hodnotu $idx',
                                        'Edit value $idx',
                                      ),
                                      onPressed: () =>
                                          _showEditReviewRecordDialog(
                                            entry.key,
                                            editableRecords,
                                            dialogContext,
                                            setStateDialog,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => closeDialog(dialogContext),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => closeDialog(
                dialogContext,
                after: () => onConfirm == null
                    ? _addValuesToStats(editableRecords, 1)
                    : onConfirm(),
              ),
              child: Text(l10n.statsSaveAction),
            ),
          ],
        ),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isScreenReaderActive != true) speak(summary);
    });
  }

  void _showEditReviewRecordDialog(
    int index,
    List<StatisticsRecord> editableRecords,
    BuildContext dialogContext,
    StateSetter setStateDialog,
  ) {
    final record = editableRecords[index];
    final currentSet = _statsSets[_currentStatsSetIndex];
    final fieldNames = currentSet.fieldNames;
    final fieldUnits = currentSet.fieldUnits;
    final controllers = record.values
        .map(
          (v) => TextEditingController(
            text: _formatNumber(v).replaceAll(',', '.'),
          ),
        )
        .toList();

    showAppDialog<void>(
      context: dialogContext,
      dialogLabel: _s(
        'Upravit hodnotu ${index + 1}',
        'Edit value ${index + 1}',
      ),
      builder: (ctx) => AlertDialog(
        semanticLabel: _s(
          'Upravit hodnotu ${index + 1}',
          'Edit value ${index + 1}',
        ),
        scrollable: false,
        insetPadding: _dialogInsetPadding(),
        title: Semantics(
          header: true,
          child: Text(
            _s('Upravit hodnotu ${index + 1}', 'Edit value ${index + 1}'),
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(fieldNames.length, (i) {
              final unitCode = i < fieldUnits.length ? fieldUnits[i] : null;
              final label = unitCode != null
                  ? '${fieldNames[i]} (${_getUnitSpeech(unitCode)})'
                  : fieldNames[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(
                  label: '$label (${_s("Pole ${i + 1}", "Field ${i + 1}")})',
                  child: TextField(
                    controller: controllers[i],
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: label,
                      isDense: true,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_l10n.cancel),
          ),
          TextButton(
            onPressed: () {
              final newValues = <double>[];
              bool valid = true;
              for (int i = 0; i < controllers.length; i++) {
                final text = controllers[i].text.trim().replaceAll(',', '.');
                final val = double.tryParse(text);
                if (val != null) {
                  newValues.add(val);
                } else {
                  valid = false;
                  break;
                }
              }
              if (valid) {
                setStateDialog(() {
                  editableRecords[index] = StatisticsRecord(values: newValues);
                });
                Navigator.pop(ctx);
                speak(
                  _s(
                    'Hodnota ${index + 1} upravena',
                    'Value ${index + 1} edited',
                  ),
                );
              } else {
                speak(_s('Neplatná hodnota', 'Invalid value'));
              }
            },
            child: Text(_l10n.confirmAction),
          ),
        ],
      ),
    );
  }

  void _showRepeatDialog(
    List<StatisticsRecord> records, {
    bool suppressInitialAnnounce = false,
  }) {
    final l10n = _l10n;
    final setName = _statsSets[_currentStatsSetIndex].name;
    final editableRecords = records
        .map((r) => StatisticsRecord(values: List.from(r.values)))
        .toList();
    final summary = l10n.statsReviewSummary(editableRecords.length, setName);
    final TextEditingController controller = TextEditingController(text: '1');
    final FocusNode countFocusNode = FocusNode(debugLabel: 'statsRepeatCount');
    String? countError;

    final dialogFuture = showAppDialog(
      context: context,
      dialogLabel: l10n.statsRepeatTitle,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            semanticLabel: l10n.statsRepeatTitle,
            scrollable: false,
            insetPadding: _dialogInsetPadding(),
            title: Semantics(header: true, child: Text(l10n.statsRepeatTitle)),
            content: SizedBox(
              width: double.maxFinite,
              child: FocusTraversalGroup(
                policy: ReadingOrderTraversalPolicy(),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        summary,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...editableRecords.asMap().entries.map((entry) {
                        final idx = entry.key + 1;
                        final rowTextVis = entry.value.values
                            .map((v) => _formatNumberSmart(v))
                            .join('; ');
                        final rowText = entry.value.values
                            .map((v) => _formatNumber(v))
                            .join('; ');
                        final rowLabel = _s(
                          'Hodnota $idx: $rowText',
                          'Value $idx: $rowText',
                        );
                        return Semantics(
                          container: true,
                          label: rowLabel,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: ExcludeSemantics(
                                    child: _PeriodicText(
                                      '$idx. $rowTextVis',
                                      overlineThickness: _overlineThickness,
                                      overlineHeight: _overlineHeight,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(
                                    Icons.edit,
                                    size: 20,
                                    color: Colors.blue,
                                  ),
                                  tooltip: _s(
                                    'Upravit hodnotu $idx',
                                    'Edit value $idx',
                                  ),
                                  onPressed: () => _showEditReviewRecordDialog(
                                    entry.key,
                                    editableRecords,
                                    dialogContext,
                                    setStateDialog,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      TextField(
                        controller: controller,
                        focusNode: countFocusNode,
                        keyboardType: TextInputType.number,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: l10n.statsRepeatLabel,
                          errorText: countError,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  _returnFocusToKeyboard();
                },
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () {
                  final int? count = int.tryParse(controller.text.trim());
                  if (count == null ||
                      count < 1 ||
                      count > kMaxStatsRepeatCount) {
                    // Neplatný počet: nic se neuloží, displej se nevymaže
                    // a dialog zůstává otevřený pro opravu. Viditelná chyba
                    // v poli + jedno oznámení (speak je při aktivní čtečce
                    // tichý; přesun fokusu na pole chybu přečte i se čtečkou).
                    final msg = l10n.statsRepeatInvalidRange(
                      kMaxStatsRepeatCount,
                    );
                    setStateDialog(() {
                      countError = msg;
                    });
                    countFocusNode.requestFocus();
                    unawaited(speak(msg));
                    return;
                  }
                  _addValuesToStats(editableRecords, count);
                  Navigator.pop(dialogContext);
                  _returnFocusToKeyboard();
                },
                child: Text(l10n.confirmAction),
              ),
            ],
          );
        },
      ),
    );
    dialogFuture.then((_) => countFocusNode.dispose());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _isScreenReaderActive != true &&
          !suppressInitialAnnounce) {
        speak('$summary ${l10n.statsRepeatHint}');
      }
    });
  }

  Future<void> _handleMultipleStatisticsAddition() async {
    if (!_hasStatsSet) {
      // R9: jednotný kanál jako krátký stisk (dříve přímé speak).
      if (mounted) {
        _showAccessibleSnackBar(
          _s(
            'Není vytvořena žádná statistická sada. Nejprve zadejte název pro novou sadu.',
            'No statistics set created. Enter a name for a new set first.',
          ),
        );
      }

      List<StatisticsRecord>? recordsToRepeat;
      if (display.isNotEmpty) {
        try {
          recordsToRepeat = _parseDisplayToRecords(display);
        } catch (_) {}
      }

      _showCreateStatsSetDialog(context, recordsToRepeat: recordsToRepeat);
      return;
    }
    if (display.isEmpty) {
      // R9: jednotný kanál jako krátký stisk (dříve přímé speak).
      if (mounted) {
        _showAccessibleSnackBar(
          _s(
            'Displej je prázdný. Zadejte číslo k uložení.',
            'Display is empty. Enter a number to store.',
          ),
        );
      }
      return;
    }
    try {
      final recordsToAdd = _parseDisplayToRecords(display);

      if (recordsToAdd.isEmpty) {
        // R9: jednotný kanál jako krátký stisk (dříve přímé speak).
        if (mounted) {
          _showAccessibleSnackBar(
            _s('Žádná platná čísla k uložení.', 'No valid numbers to store.'),
          );
        }
        return;
      }

      _showRepeatDialog(recordsToAdd);
    } catch (e) {
      final msg = e is FormatException
          ? e.message
          : _s(
              'Chyba při ukládání do statistické paměti. Zkontrolujte formát dat.',
              'Error storing to statistics memory. Check the data format.',
            );
      // R9: jednotný kanál jako krátký stisk (dříve přímé speak).
      if (mounted) {
        _showAccessibleSnackBar(msg);
      }
    }
  }

  void _showMoreOptionsDialog() {
    final l10n = _l10n;
    showAppDialog<void>(
      context: context,
      dialogLabel: l10n.moreOptions,
      builder: (dialogContext) => AlertDialog(
        insetPadding: _dialogInsetPadding(),
        semanticLabel: l10n.moreOptions,
        title: Semantics(header: true, child: Text(l10n.moreOptions)),
        content: _applyDialogSize(
          SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildMoreOptionTile(
                  icon: Icons.help_outline,
                  label: l10n.helpTooltip,
                  autofocus: true,
                  onTap: () {
                    Navigator.pop(dialogContext);
                    _showTutorialDialog();
                  },
                ),
                _buildMoreOptionTile(
                  icon: Icons.info_outline,
                  label: l10n.numberInfo,
                  onTap: () {
                    Navigator.pop(dialogContext);
                    Future.delayed(const Duration(milliseconds: 200), () {
                      if (mounted) _showNumberInfoDialog();
                    });
                  },
                ),
                _buildMoreOptionTile(
                  icon: Icons.account_tree_outlined,
                  label: _s('Mezivýpočty', 'Intermediate steps'),
                  onTap: () {
                    Navigator.pop(dialogContext);
                    Future.delayed(const Duration(milliseconds: 200), () {
                      if (mounted) _showIntermediateSteps();
                    });
                  },
                ),
                _buildMoreOptionTile(
                  icon: Icons.campaign,
                  label: l10n.news,
                  onTap: () {
                    Navigator.pop(dialogContext);
                    _showNewsDialog();
                  },
                ),
                _buildMoreOptionTile(
                  icon: Icons.update,
                  // Play varianta nekontroluje sama – otevře stránku
                  // v Google Play, a to musí popisek říct na rovinu.
                  label: _updaterProvider is PlayStoreUpdaterProvider
                      ? _s(
                          'Aktualizace v Google Play',
                          'Updates on Google Play',
                        )
                      : l10n.checkForUpdates,
                  onTap: () {
                    Navigator.pop(dialogContext);
                    _checkForUpdatesManually();
                  },
                ),
                _buildMoreOptionTile(
                  icon: Icons.reorder,
                  label: _s(
                    'Pořadí čtení statistického souhrnu',
                    'Statistics summary reading order',
                  ),
                  onTap: () {
                    Navigator.pop(dialogContext);
                    Future.delayed(const Duration(milliseconds: 300), () {
                      if (mounted) _showStatsSummaryReadingOrderDialog();
                    });
                  },
                ),
                _buildMoreOptionTile(
                  icon: Icons.tune,
                  label: _s(
                    'Rychlé nastavení kalkulačky',
                    'Quick calculator setup',
                  ),
                  onTap: () {
                    Navigator.pop(dialogContext);
                    Future.delayed(const Duration(milliseconds: 200), () {
                      if (mounted) _openQuickSetupManually();
                    });
                  },
                ),
                _buildMoreOptionTile(
                  icon: Icons.file_download,
                  label: _s(
                    'Importovat konfiguraci (kontrakt)',
                    'Import configuration (contract)',
                  ),
                  onTap: () {
                    Navigator.pop(dialogContext);
                    Future.delayed(const Duration(milliseconds: 200), () {
                      if (mounted) _importContract();
                    });
                  },
                ),
                _buildMoreOptionTile(
                  icon: Icons.folder_open,
                  label: _s(
                    'Nastavit automatický import ze složky',
                    'Set automatic folder import',
                  ),
                  onTap: () {
                    Navigator.pop(dialogContext);
                    Future.delayed(const Duration(milliseconds: 200), () {
                      if (mounted) _chooseAutoImportFolder();
                    });
                  },
                ),
                _buildMoreOptionTile(
                  icon: Icons.file_upload,
                  label: _s(
                    'Exportovat konfiguraci (kontrakt)',
                    'Export configuration (contract)',
                  ),
                  onTap: () {
                    Navigator.pop(dialogContext);
                    Future.delayed(const Duration(milliseconds: 200), () {
                      if (mounted) _exportContract();
                    });
                  },
                ),
                if (_devModeEnabled)
                  _buildMoreOptionTile(
                    icon: Icons.bug_report,
                    label: _s('Vývojářský režim', 'Developer mode'),
                    onTap: () {
                      Navigator.pop(dialogContext);
                      _showDevModeDialog();
                    },
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_s('Zavřít', 'Close')),
          ),
        ],
      ),
    );
  }

  Future<void> _showIntermediateSteps({
    bool skipIfEmpty = false,
    bool announce = true,
  }) async {
    // Po výpočtu může některá cesta ponechat ve `display` text výsledku
    // (např. "-10"). Pro mezivýpočty je ale rozhodující původní výraz,
    // který byl uložen před vymazáním displeje. Nově zadávaný výraz má
    // `_hasResult == false`, proto se v tomto případě použije `display`.
    final expression = _hasResult && _lastCalculatedExpression.trim().isNotEmpty
        ? _lastCalculatedExpression.trim()
        : display.trim().isNotEmpty
        ? display.trim()
        : _lastCalculatedExpression.trim();
    final result = IntermediateEvaluator.computeIntermediateSteps(
      expression: expression,
      evaluator: _evaluateExpression,
      formatter: _formatNumber,
      spokenFormatter: _formatSpokenNumber,
      sentenceSpoken: (text) {
        final separator = text.indexOf(' = ');
        if (separator < 0) return _expressionToSpeech(text);
        final left = text.substring(0, separator);
        final right = text.substring(separator + 3);
        return '${_expressionToSpeech(left)} ${_s('rovná se', 'equals')} $right';
      },
    );
    if (!mounted) return;
    if (skipIfEmpty && result.steps.isEmpty) return;
    final dialogFuture = showAppDialog<void>(
      context: context,
      dialogLabel: _s('Mezivýpočty', 'Intermediate steps'),
      builder: (_) => IntermediateStepsDialog(
        result: result,
        title: _s('Mezivýpočty', 'Intermediate steps'),
        closeButtonLabel: _s('ZAVŘÍT', 'CLOSE'),
        noStepsMessage: _s(
          'Výraz neobsahuje mezivýpočty.',
          'The expression has no intermediate steps.',
        ),
      ),
    );
    if (announce) {
      final announcement = result.steps.isEmpty
          ? _s(
              'Výraz neobsahuje mezivýpočty.',
              'The expression has no intermediate steps.',
            )
          : _s('Mezivýpočty: ', 'Intermediate steps: ') +
                result.steps.map((step) => step.spokenText).join('. ');
      // Jediný kanál podle nastavení čtečky: TTS, nebo sémantické oznámení.
      // Oznámení vzniká pouze po explicitním stisku tlačítka, případně pokud
      // si ho vyžádá volající.
      unawaited(
        announceEvent(
          announcement,
          category: SpeechCategory.actionConfirm,
          interruptCurrentSpeech: true,
        ),
      );
    }
    await dialogFuture;
  }

  Future<void> _showAutoImportDiagnosticsDialog(String directory) async {
    final diag = await diagnoseAutoImportDirectory(directory);
    if (!mounted) return;
    final statusLabel = switch (diag.status) {
      'ok' => _s('Konfigurace nalezena', 'Configuration found'),
      'empty_directory' => _s('Složka je prázdná', 'Directory is empty'),
      'file_not_found' => _s(
        'Konfigurační JSON nenalezen (očekáváno: mluvici_kalkulacka_config_v3.json, v2 nebo v1)',
        'Configuration JSON not found (expected: mluvici_kalkulacka_config_v3.json, v2, or v1)',
      ),
      'directory_not_found' => _s(
        'Složka neexistuje',
        'Directory does not exist',
      ),
      'permission_denied' => _s(
        'Složka není přístupná (chybí oprávnění)',
        'Directory is not accessible (permission denied)',
      ),
      'query_failed' => _s(
        'Poskytovatel dokumentů nevrátil obsah složky',
        'Document provider did not return directory contents',
      ),
      _ => _s('Chyba poskytovatele dokumentů', 'Document provider error'),
    };

    await showAppDialog<void>(
      context: context,
      dialogLabel: _s(
        'Diagnostika automatického importu',
        'Automatic import diagnostics',
      ),
      builder: (context) => AlertDialog(
        semanticLabel: _s(
          'Diagnostika automatického importu',
          'Automatic import diagnostics',
        ),
        title: Semantics(
          header: true,
          child: Text(
            _s(
              'Diagnostika automatického importu',
              'Automatic import diagnostics',
            ),
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${_s('Stav', 'Status')}: $statusLabel'),
              const SizedBox(height: 8),
              Text('${_s('Vybrané URI', 'Selected URI')}: ${diag.treeUri}'),
              if (diag.authority != null) Text('Authority: ${diag.authority}'),
              if (diag.treeDocumentId != null)
                Text('Document ID: ${diag.treeDocumentId}'),
              if (diag.hasPersistedPermission != null)
                Text(
                  '${_s('Persistované oprávnění', 'Persisted permission')}: ${diag.hasPersistedPermission == true ? _s('Ano', 'Yes') : _s('Ne', 'No')}',
                ),
              Text('${_s('Počet položek', 'Item count')}: ${diag.itemCount}'),
              if (diag.matchedFile != null)
                Text(
                  '${_s('Nalezená konfigurace', 'Matched config')}: ${diag.matchedFile}',
                ),
              if (diag.error != null)
                Text('${_s('Chyba', 'Error')}: ${diag.error}'),
              if (diag.items.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  _s('Položky ve složce:', 'Items in directory:'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final item in diag.items)
                  Text(
                    '- ${item.displayName ?? '<null>'} (ID: ${item.documentId ?? '<null>'})',
                  ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(_s('Zavřít', 'Close')),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseAutoImportFolder() async {
    try {
      final pickedUri = await FilePicker.pickDirectory();
      if (pickedUri == null) return;
      final directory = pickedUri.isScheme('file')
          ? pickedUri.toFilePath()
          : pickedUri.toString();
      if (directory.isEmpty) return;
      if (directory.startsWith('content://')) {
        await const MethodChannel(
          'com.example.mluvici_kalkulacka/auto_import',
        ).invokeMethod<bool>('takePersistablePermission', {
          'treeUri': directory,
        });
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('autoImportUri', directory);
      await prefs.setBool('autoImportEnabled', true);
      await _checkAutoImportAtStartup(force: true);
    } catch (e) {
      debugPrint('Auto-import folder error: $e');
      if (mounted) {
        _showAccessibleSnackBar(
          _s(
            'Složku automatického importu se nepodařilo nastavit.',
            'Could not set automatic import folder.',
          ),
        );
      }
    }
  }

  Future<void> _checkAutoImportAtStartup({bool force = false}) async {
    if (!mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!force && prefs.getBool('autoImportEnabled') != true) return;
      final directory = prefs.getString('autoImportUri');
      if (directory == null || directory.isEmpty) return;
      final outcome = await readAutoImportFile(directory);

      switch (outcome.status) {
        case AutoImportStatus.unchanged:
          return;
        case AutoImportStatus.fileNotFound:
        case AutoImportStatus.permissionDenied:
        case AutoImportStatus.invalidJson:
        case AutoImportStatus.invalidConfiguration:
          if (mounted) {
            final details = outcome.details ?? 'Unknown error';
            await announceEvent(
              _s(
                'Automatický import selhal: $details',
                'Automatic import failed: $details',
              ),
              category: SpeechCategory.error,
              interruptCurrentSpeech: true,
            );
            _showAccessibleSnackBar(
              _s(
                'Automatický import selhal: $details',
                'Automatic import failed: $details',
              ),
              announce: false,
            );
            if (force &&
                (outcome.status == AutoImportStatus.fileNotFound ||
                    outcome.status == AutoImportStatus.permissionDenied)) {
              await _showAutoImportDiagnosticsDialog(directory);
            }
          }
          return;
        case AutoImportStatus.cancelled:
          if (mounted) {
            await announceEvent(
              _s('Automatický import zrušen.', 'Automatic import cancelled.'),
              category: SpeechCategory.actionConfirm,
              interruptCurrentSpeech: true,
            );
            _showAccessibleSnackBar(
              _s('Automatický import zrušen.', 'Automatic import cancelled.'),
              announce: false,
            );
          }
          return;
        case AutoImportStatus.failure:
          if (mounted) {
            final details = outcome.details ?? 'Unknown error';
            await announceEvent(
              _s(
                'Automatický import se nepodařil: $details',
                'Automatic import failed: $details',
              ),
              category: SpeechCategory.error,
              interruptCurrentSpeech: true,
            );
            _showAccessibleSnackBar(
              _s(
                'Automatický import se nepodařil: $details',
                'Automatic import failed: $details',
              ),
              announce: false,
            );
            if (force) {
              await _showAutoImportDiagnosticsDialog(directory);
            }
          }
          return;
        case AutoImportStatus.success:
          break;
      }

      final candidate = outcome.file!;
      if (!force && candidate.hash == prefs.getString('autoImportLastHash')) {
        return;
      }
      final validation = validateAutoImportFile(candidate);
      if (!validation.ok) {
        final details = validation.errors.map((e) => e.message).join('; ');
        if (mounted) {
          await announceEvent(
            _s(
              'Automatický import selhal: neplatná konfigurace ($details).',
              'Automatic import failed: invalid configuration ($details).',
            ),
            category: SpeechCategory.error,
            interruptCurrentSpeech: true,
          );
          _showAccessibleSnackBar(
            _s(
              'Automatický import selhal: neplatná konfigurace.',
              'Automatic import failed: invalid configuration.',
            ),
            announce: false,
          );
        }
        return;
      }
      final hasExisting = prefs.getString('config_contract_v3') != null;
      if (hasExisting && mounted) {
        final proceed = await showAppDialog<bool>(
          context: context,
          dialogLabel: _s('Nová konfigurace', 'New configuration'),
          builder: (ctx) => AlertDialog(
            semanticLabel: _s('Nová konfigurace', 'New configuration'),
            title: Text(_s('Nová konfigurace', 'New configuration')),
            content: Text(
              _s(
                'Je dostupná nová konfigurace. Importovat ji?',
                'A new configuration is available. Import it?',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(_l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(_s('Importovat', 'Import')),
              ),
            ],
          ),
        );
        if (proceed != true) {
          if (mounted) {
            await announceEvent(
              _s('Automatický import zrušen.', 'Automatic import cancelled.'),
              category: SpeechCategory.actionConfirm,
              interruptCurrentSpeech: true,
            );
            _showAccessibleSnackBar(
              _s('Automatický import zrušen.', 'Automatic import cancelled.'),
              announce: false,
            );
          }
          return;
        }
      }
      final parsed = parseContract(candidate.contract);
      await _applyContract(
        parsed,
        candidate.contract,
        onBeforeRuntimeApply: () async {
          if (mounted) {
            await announceEvent(
              _s(
                'Konfigurace byla automaticky importována.',
                'Configuration was imported automatically.',
              ),
              category: SpeechCategory.actionConfirm,
              interruptCurrentSpeech: true,
            );
          }
        },
      );
      await prefs.setString('autoImportLastHash', candidate.hash);
      if (mounted) {
        _showAccessibleSnackBar(
          _s(
            'Konfigurace byla automaticky importována.',
            'Configuration was imported automatically.',
          ),
          announce: false,
        );
      }
    } catch (e) {
      debugPrint('Auto-import error: $e');
      if (mounted) {
        await announceEvent(
          _s('Automatický import se nepodařil.', 'Automatic import failed.'),
          category: SpeechCategory.error,
          interruptCurrentSpeech: true,
        );
        _showAccessibleSnackBar(
          _s('Automatický import se nepodařil.', 'Automatic import failed.'),
          announce: false,
        );
      }
    }
  }

  Widget _buildMoreOptionTile({
    required IconData icon,
    required String label,
    bool autofocus = false,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ElevatedButton.icon(
        autofocus: autofocus,
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label, textAlign: TextAlign.center),
      ),
    );
  }

  /// Jednotná AppBar akce. Na velmi úzkých displejích (< 360 px) by se
  /// 7 akcí v plné 48px šířce nevešlo (7 × 48 = 336 > 320) a AppBar by
  /// přetekl. Kompaktní constraints (40 px) udrží všechny akce viditelné;
  /// na běžných šířkách se nemění nic. Tooltip (zdroj Semantics labelu
  /// pro TalkBack/NVDA) zůstává vždy zachován.
  Widget _appBarAction({
    required Widget icon,
    required String? tooltip,
    required VoidCallback? onPressed,
  }) {
    final narrow = MediaQuery.of(context).size.width < 360;
    return IconButton(
      icon: icon,
      tooltip: tooltip,
      onPressed: onPressed,
      padding: narrow ? const EdgeInsets.all(4) : null,
      constraints: narrow
          ? const BoxConstraints(minWidth: 40, minHeight: 40)
          : null,
      // Bez shrinkWrap by výchozí MaterialTapTargetSize.padded vnutil 48px
      // touch target i při menších constraints (tato beta nemá přímý
      // parametr tapTargetSize, proto přes style).
      style: narrow
          ? IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    _updateTtsLanguage();
    final l10n = _l10n;
    // Post-frame derivace a11y proxy (guardovaná, viz [_scheduleA11yProxySync]).
    _scheduleA11yProxySync();

    // Z1: `Focus` místo `KeyboardListener` — stejný uzel i pozice ve stromě,
    // navíc konzumace kláves (`handled`/`ignored`) pro odečítač a traversál.
    // `includeSemantics: false`: výchozí `true` by obalilo celý Scaffold
    // bezjmenným `Semantics(focusable/focused)` uzlem (viz `_FocusState.build`
    // ve flutter/widgets), který Windows mapa na UIA prvek klávesnicového
    // fokusu a NVDA jej ohlašoval jako „seskupení". Klávesový handler ani
    // focus tree tímto nejsou dotčeny — mizí pouze sémantický uzel obálky
    // (stejný vzor jako `_buildResultA11yNode`); potomci si svoji
    // sémantiku (tlačítka, displej, výsledek) nesou dál.
    return Focus(
      focusNode: _mainFocusNode,
      onKeyEvent: _handleKeyboardInput,
      includeSemantics: false,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          title: Text(l10n.appTitle),
          actions: [
            _appBarAction(
              icon: Icon(
                _voiceCreationSession?.listening == true
                    ? Icons.mic
                    : Icons.mic_none,
                color: _voiceCreationSession?.listening == true
                    ? Colors.redAccent
                    : null,
              ),
              tooltip: _s(
                'Hlasové vytvoření statistické sady',
                'Voice statistics set creation',
              ),
              onPressed: _startVoiceSetCreation,
            ),
            _appBarAction(
              icon: const Icon(Icons.history),
              tooltip: l10n.history,
              onPressed: _showHistoryDialog,
            ),
            _appBarAction(
              icon: const Icon(Icons.list),
              tooltip: l10n.advancedFunctions,
              onPressed: _showAdvancedFunctionsDialog,
            ),
            _appBarAction(
              icon: Icon(ttsEnabled ? Icons.volume_up : Icons.volume_off),
              tooltip: ttsEnabled ? l10n.muteVoice : l10n.unmuteVoice,
              onPressed: _toggleTts,
            ),
            _appBarAction(
              icon: const Icon(Icons.settings),
              tooltip: l10n.accessibility,
              onPressed: _showAccessibilityDialog,
            ),
            if (_devModeEnabled)
              _appBarAction(
                icon: const Icon(Icons.bug_report, color: Colors.orange),
                tooltip: _s('Vývojářský režim', 'Developer mode'),
                onPressed: _showDevModeDialog,
              ),
            _appBarAction(
              icon: const Icon(Icons.more_vert),
              tooltip: l10n.moreOptions,
              onPressed: _showMoreOptionsDialog,
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Výpočet dostupného prostoru
                final double totalHeight = constraints.maxHeight;
                final Size viewportSize = MediaQuery.sizeOf(context);
                final bool useLandscapeTabletLayout =
                    (_androidPlatformOverrideForTest ?? Platform.isAndroid) &&
                    constraints.maxWidth > constraints.maxHeight &&
                    constraints.maxWidth >= _kLandscapeTabletBreakpoint &&
                    viewportSize.shortestSide >= _kLandscapeTabletShortestSide;

                // Rozdělení zbývajícího prostoru mezi displej a klávesnici
                // Na malých displejích dáme klávesnici víc prostoru.
                // Display 1.2 (místo 1.5): kompenzace samostatného řádku
                // DEC<->a/b pod displejem, aby klávesnice ve všech režimech
                // zůstala na stropu standardRowH a řádky byly stejně vysoké.
                // Displej má auto-fit (zmenší obsah), klávesnice strop ne.
                final double displayFlex = (totalHeight < 600) ? 1.0 : 1.2;
                double keyboardFlex = 3.0;
                if (_currentMode == CalculatorMode.unitConversion ||
                    _currentMode == CalculatorMode.currency ||
                    _currentMode == CalculatorMode.financial) {
                  // Panely převodů (~200 px) jsou součástí sloupce pouze
                  // v těchto dvou režimech: klávesnice ustoupí, aby displej
                  // (primární výstup) měl dost místa a sloupec nepřetekl
                  // ani na malých displejích. Rastr 7×4, mechanismus
                  // fitScale ani ostatní režimy se nemění.
                  keyboardFlex = 2.0;
                }
                final double s = _responsiveScale(context);
                if (_alignInputLeft) _scheduleInputAutoscroll();

                final Widget display = Expanded(
                  flex: useLandscapeTabletLayout
                      ? 2
                      : (displayFlex * 100).toInt(),
                  child: GestureDetector(
                    onScaleUpdate: (ScaleUpdateDetails details) {
                      if (details.scale != 1.0) {
                        final newDot = (_dotMatrixZoom * details.scale).clamp(
                          0.5,
                          5.0,
                        );
                        final newRes = (_resultZoom * details.scale).clamp(
                          0.5,
                          5.0,
                        );
                        updateActiveAccessibilitySettings(
                          (s) => s.copyWith(
                            dotMatrixZoom: newDot,
                            resultZoom: newRes,
                          ),
                        );
                      }
                    },
                    onDoubleTap: () {
                      updateActiveAccessibilitySettings(
                        (s) => s.copyWith(dotMatrixZoom: 1.0, resultZoom: 1.0),
                      );
                    },
                    onTap: () {
                      // Z1: dotyk na displej je explicitní aktivace
                      // režimu ovládání výrazu (viz proxy onTap).
                      _expressionControlActive = true;
                      _expressionControlOffReason =
                          _ExpressionControlOffReason.none;
                      _mainFocusNode.requestFocus();
                    },
                    child: Container(
                      // E3: svisly margin i svisly padding 4*s (dříve
                      // 8*s). Na nízkém okně (800x600, totalHeight 544)
                      // kůžový prostor rámu sežel 83 % slotu displeje
                      // (68,2 z 81,9 log) -> availableH 13,7 i při
                      // podlaze fitScale 0,35 nestacilo na obsah 29,3
                      // a vědecký displej byl svisle oříznutý (nouzový
                      // scroll). Úspora 2*4*s + 2*4*s = 18,4 log jde
                      // 1:1 do availableH; slot displeje ani prostor
                      // klávesnice se NEMĚNÍ (kůžový prostor je uvnitř
                      // Expanded slotu). Vodorovně beze změny.
                      margin: EdgeInsets.only(
                        left: 8 * s,
                        right: 8 * s,
                        top: 4 * s,
                        bottom: 4 * s,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 8 * s,
                        vertical: 4 * s,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF121212),
                        border: Border.all(
                          color: Colors.black,
                          width: 3 * s.clamp(1.0, 1.3),
                        ),
                      ),
                      // Stabilní kořen displeje: vizuální sloupec se DVĚMA
                      // samostatnými přístupnými oblastmi — horní proxy
                      // výrazu + dolní uzel výsledku (viz níže). Vnější
                      // `Stack` zde layout nemění (displej má velikost
                      // z Expanded); vnitřní `Stack` kolem horního
                      // řádku se dimenzuje POUZE vizuálním vstupem
                      // (`Positioned.fill` do velikosti nepřispívá),
                      // takže rect proxy = rect horního řádku.
                      child: Semantics(
                        liveRegion: true,
                        // Vnější obálka je trvale pass-through: NENÍ
                        // popisek ani akce — jinak by TalkBack hlásil
                        // displej dvakrát (nejdřív obálku, pak pole).
                        // Zoom-hint (displayHint) zde záměrně NENÍ ani
                        // v jednom stavu: zoom zůstává gestem, dvojitým
                        // klepem a posuvníky v nastavení přístupnosti.
                        label: null,
                        // Hodnotu ani aktivaci vnější obálka nenese:
                        // horní výraz patří proxy [_buildDisplayA11yProxy]
                        // (RenderEditable: value + textSelection +
                        // pohybové akce), výsledek patří dolnímu uzlu
                        // [_buildResultA11yNode]. Vnější value zde NESMÍ
                        // konkurovat (jinak duplicitní čtení).
                        value: null,
                        onTap: null,
                        // Když je čtečka aktivní, vnitřní CustomPaint je pro ni neviditelný
                        // a vše se přečte z tohoto Semantics widgetu. Textový matematický
                        // renderer je navíc v ExcludeSemantics, takže displej zůstává
                        // jeden logický prvek bez duplicitního čtení.
                        // Displej je samostatny prvek hlavniho layoutu.
                        // Ovladani zlomku (DEC <-> a/b) je presunuto do
                        // _buildFractionViewToggleRow() pod displejem:
                        // bez Stack/Positioned overlaye, s normalnim
                        // focus order pro TalkBack/NVDA/klavesnici.
                        // Popisek zustava jednoradkovy jako driv.
                        child: Column(
                          children: [
                            Align(
                              alignment: Alignment.topLeft,
                              // Dekorativní duplikát pro čtečky: režim je
                              // v sémantickém stromě zastoupen přepínačem
                              // režimů ( unfolded chips s `selected`).
                              // Bez vyloučení by se text slil do labelu
                              // displeje ("Displej\nVĚDECKÁ") a tvořil
                              // zastávku navíc před kurzorovým polem.
                              child: ExcludeSemantics(
                                child: Text(
                                  _getModeName(_currentMode).toUpperCase(),
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.redAccent,
                                    fontSize: 12 * s,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: 4 * s),
                            Expanded(
                              child: LayoutBuilder(
                                builder: (context, displayConstraints) {
                                  // Auto-fit: oba řádky (vstup + výsledek) viditelné bez svislého švihnutí
                                  // Konstanty musí odpovídat _buildDotMatrixDisplay
                                  // (rozestup 1.15 × systémový faktor) a rezervě
                                  // pro periodickou čáru v CustomSegmentDisplay.
                                  final fitSysFactor = MediaQuery.textScalerOf(
                                    context,
                                  ).scale(1.0).clamp(1.0, 1.5);
                                  final dotLedSize = 3.0 * _dotMatrixZoom * s;
                                  final dotSpacing =
                                      1.15 * _dotMatrixZoom * s * fitSysFactor;
                                  final dotH = dotLedSize * 8 + dotSpacing * 7;
                                  final segSize = 16 * _resultZoom * s;
                                  var segH = segSize * 1.8;
                                  if (_toBarNotation(
                                    _lastResult.isEmpty ? '0.' : _lastResult,
                                  ).contains('\u0305')) {
                                    segH += computeSegmentOverlineReserve(
                                      segSize,
                                      _overlineThickness,
                                      _overlineHeight,
                                    );
                                  }
                                  final gapH = 12 * s;
                                  final neededH = dotH + segH + gapH;
                                  final availableH =
                                      displayConstraints.maxHeight;
                                  double fitScale = 1.0;
                                  if (availableH > 0 && neededH > availableH) {
                                    fitScale = (availableH / neededH).clamp(
                                      0.35,
                                      1.0,
                                    );
                                  }
                                  final needsFallbackScroll = fitScale <= 0.36;

                                  Widget content = Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: _alignInputLeft
                                        ? CrossAxisAlignment.start
                                        : CrossAxisAlignment.center,
                                    children: [
                                      // Horní výpočetní řádek: vizuál
                                      // + překryvná a11y proxy PŘESNĚ
                                      // přes jeho plochu. `Stack` se
                                      // dimenzuje vizuálním vstupem
                                      // (`Positioned.fill` velikost
                                      // neurčuje), takže rect proxy =
                                      // rect horního řádku. Proxy je
                                      // záměrně MIMO horizontální
                                      // scroll view: nulový viewport
                                      // (prázdný výraz po výpočtu)
                                      // ani odscrollování ji nemohou
                                      // ořezat ze Semantics stromu.
                                      // [_A11yHitTestTransparent]
                                      // propouští dotyky na vnější
                                      // `GestureDetector` (pinch-zoom,
                                      // double-tap, tap) — proxy nikdy
                                      // nekonzumuje gesta vidících
                                      // uživatelů, TalkBack akce (tap,
                                      // pohyb kurzoru) jdou přes
                                      // Semantics a zůstávají funkční.
                                      Stack(
                                        children: [
                                          SizedBox(
                                            width: double.infinity,
                                            height: dotH * fitScale,
                                            child: Align(
                                              alignment: _alignInputLeft
                                                  ? Alignment.centerLeft
                                                  : Alignment.center,
                                              child: ExcludeSemantics(
                                                excluding:
                                                    defaultTargetPlatform ==
                                                    TargetPlatform.android,
                                                // Android otherwise exposes
                                                // the scroll viewport itself
                                                // as an unlabeled stop. Keep
                                                // the Windows and other
                                                // platform tree unchanged.
                                                child: SingleChildScrollView(
                                                  controller: _scrollControllerH,
                                                  scrollDirection:
                                                      Axis.horizontal,
                                                  // Čistě vizuální renderer
                                                  // vstupu; přístupnou
                                                  // reprezentací je překryvná
                                                  // proxy.
                                                  child: ExcludeSemantics(
                                                    child:
                                                        _buildDotMatrixDisplay(
                                                          fitScale: fitScale,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          Positioned.fill(
                                            child: _A11yHitTestTransparent(
                                              child: _buildDisplayA11yProxy(),
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 12 * s * fitScale),
                                      // Dolní výsledkový řádek: vlastní
                                      // samostatná přístupná oblast
                                      // přes skutečnou plochu výsledku
                                      // (viz [_buildResultA11yNode]).
                                      // Renderery uvnitř jsou
                                      // ExcludeSemantics/CustomPaint,
                                      // takže nevzniká duplicitní
                                      // čtení výsledku. Vnitřní
                                      // horizontální scroller je čistě
                                      // vizuální: ExcludeSemantics z něj
                                      // odstraní i scroll-uzel s akcemi,
                                      // který by jinak tvořil němou
                                      // zastávku mezi výsledkem a dalším
                                      // prvkem (Z4). Vizuální posouvání,
                                      // controller ani onTap tím nejsou
                                      // dotčeny; plnou hodnotu nese
                                      // value vnějšího uzlu.
                                      _buildResultA11yNode(
                                        child: SizedBox(
                                          width: double.infinity,
                                          height: segH * fitScale,
                                          child: Align(
                                            alignment: Alignment.center,
                                            child: ExcludeSemantics(
                                              child: SingleChildScrollView(
                                                controller:
                                                    _scrollControllerResultH,
                                                scrollDirection:
                                                    Axis.horizontal,
                                                child: _buildMainResultDisplay(
                                                  fitScale: fitScale,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );

                                  if (needsFallbackScroll) {
                                    // Extrémní zoom - ponechat nouzový vertikální scroll se scrollbar
                                    return Scrollbar(
                                      controller: _scrollControllerV,
                                      thumbVisibility: true,
                                      child: SingleChildScrollView(
                                        controller: _scrollControllerV,
                                        scrollDirection: Axis.vertical,
                                        child: content,
                                      ),
                                    );
                                  }
                                  // Běžný stav: zcela bez svislého posunu - obsah je zmenšen aby se vešel
                                  return Center(child: content);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
                final List<Widget> controls = [
                  // Ovládání kurzoru.
                  _buildCursorNavigationRow(),
                  // Ovládání zobrazení výsledku DEC <-> a/b: samostatný
                  // prvek hlavního layoutu mimo displej i mimo keypad.
                  _buildFractionViewToggleRow(),
                  // Globální textový vstup „Paměť" sdílí řádek s přepínačem
                  // režimů: fixní tlačítko před scrollovatelnými chipy.
                  // Mimo 4×7 rastr klávesnice (focus order klávesnice se
                  // nemění), bez nového vertikálního řádku.
                  _buildMemoryAndModeRow(),
                  // Panely převodů přímo na hlavní obrazovce (mimo 7×4
                  // rastr klávesnice, v běžné fokusové cestě před ní).
                  if (_currentMode == CalculatorMode.unitConversion)
                    _buildUnitConversionPanel(),
                  if (_currentMode == CalculatorMode.currency)
                    _buildCurrencyPanel(),
                  if (_currentMode == CalculatorMode.financial)
                    _buildFinancialPanel(),
                  if (_currentMode == CalculatorMode.scientific)
                    _buildScientificPageToggle(),
                ];
                final List<Widget> announcementRegions = [
                  if (_currentMode == CalculatorMode.scientific)
                    _buildTransientAnnouncementRegion(
                      _scientificAnnouncementController,
                      semanticsKey: const ValueKey<String>(
                        'scientific_announcement_live_region',
                      ),
                    ),
                  // R-architektura: dedikovaný oznamovací liveRegion.
                  // Primární kanál při aktivní čtečce na Androidu
                  // (doporučení Flutteru místo announcement eventů),
                  // fallback na Windows. Změna labelu = jedno oznámení.
                  _buildTransientAnnouncementRegion(
                    _globalAnnouncementController,
                    semanticsKey: const ValueKey<String>(
                      'global_announcement_live_region',
                    ),
                  ),
                ];
                final Widget keyboard = _buildMainKeyboard();

                if (useLandscapeTabletLayout) {
                  return FocusTraversalGroup(
                    policy: OrderedTraversalPolicy(),
                    child: Row(
                      key: const ValueKey('tablet_landscape_layout'),
                      children: [
                        FocusTraversalOrder(
                          order: const NumericFocusOrder(0),
                          child: Expanded(
                            child: Column(
                              key: const ValueKey(
                                'tablet_landscape_left_panel',
                              ),
                              children: [
                                display,
                                Expanded(
                                  flex: 3,
                                  child: SingleChildScrollView(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: controls,
                                    ),
                                  ),
                                ),
                                ...announcementRegions,
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: 16 * s),
                        FocusTraversalOrder(
                          order: const NumericFocusOrder(1),
                          child: Expanded(
                            child: SizedBox(
                              key: const ValueKey(
                                'tablet_landscape_keypad_panel',
                              ),
                              child: keyboard,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    display,
                    ...controls,
                    ...announcementRegions,
                    Expanded(
                      flex: (keyboardFlex * 100).toInt(),
                      child: keyboard,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Hit-test průhledný obal a11y proxy horního displeje (GATED BUILD SPIKE).
/// Pro dotyková gesta se chová, jako by v hit-testu vůbec nebyl (pinch-zoom,
/// double-tap i tap jdou na vnější `GestureDetector` displeje — stejné
/// chování jako dřívější proxy 1×1, která nikdy žádné gesto nekonzumovala),
/// ale sémantiku dítěte plně zachovává včetně `SemanticsAction.tap`
/// a kurzorových akcí pro TalkBack.
/// `IgnorePointer`/`AbsorbPointer` záměrně NEPOUŽITY: v aktuálním SDK
/// odstraňují pointer-related akce ze sémantického podstromu
/// (`isBlockingUserActions`), takže by TalkBack přišel o aktivaci proxy.
class _A11yHitTestTransparent extends SingleChildRenderObjectWidget {
  const _A11yHitTestTransparent({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderA11yHitTestTransparent();
}

class _RenderA11yHitTestTransparent extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => false;
}

enum _ManualBlockType { heading, paragraph, bullet }

class _ManualBlock {
  final _ManualBlockType type;
  final String text;
  const _ManualBlock(this.type, this.text);
}

List<_ManualBlock> _parseManualText(String raw) {
  final blocks = <_ManualBlock>[];
  String normalized = raw
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .trim();
  if (normalized.isEmpty) return blocks;
  final sections = normalized.split(RegExp(r'\n\s*\n'));
  for (final section in sections) {
    final sec = section.trim();
    if (sec.isEmpty) continue;
    final lines = sec.split('\n');
    final hasBullet = lines.any(
      (l) => l.trimLeft().startsWith('- ') || l.trimLeft().startsWith('• '),
    );
    if (hasBullet) {
      final firstBulletIdx = lines.indexWhere(
        (l) => l.trimLeft().startsWith('- ') || l.trimLeft().startsWith('• '),
      );
      final headingPart = lines.sublist(0, firstBulletIdx).join('\n').trim();
      if (headingPart.isNotEmpty) {
        if (headingPart.endsWith(':')) {
          blocks.add(_ManualBlock(_ManualBlockType.heading, headingPart));
        } else if (headingPart.length < 120 && headingPart.contains(':')) {
          if (headingPart.trim().endsWith(':')) {
            blocks.add(_ManualBlock(_ManualBlockType.heading, headingPart));
          } else {
            blocks.add(_ManualBlock(_ManualBlockType.paragraph, headingPart));
          }
        } else {
          blocks.add(_ManualBlock(_ManualBlockType.paragraph, headingPart));
        }
      }
      for (int i = firstBulletIdx; i < lines.length; i++) {
        String line = lines[i].trim();
        if (line.isEmpty) continue;
        if (line.startsWith('- ')) {
          line = line.substring(2).trimLeft();
        } else if (line.startsWith('• ')) {
          line = line.substring(2).trimLeft();
        } else if (line.startsWith('-')) {
          line = line.substring(1).trimLeft();
        } else if (line.startsWith('•')) {
          line = line.substring(1).trimLeft();
        }
        if (line.isEmpty) continue;
        // lines that do not start with bullet but appear after bullets are continuation of previous bullet or separate paragraph
        final isBulletLine =
            lines[i].trimLeft().startsWith('- ') ||
            lines[i].trimLeft().startsWith('• ');
        if (!isBulletLine) {
          blocks.add(_ManualBlock(_ManualBlockType.paragraph, line));
        } else {
          blocks.add(_ManualBlock(_ManualBlockType.bullet, line));
        }
      }
    } else {
      // No bullets in this section
      if (lines.length > 1 && lines.first.trim().endsWith(':')) {
        final heading = lines.first.trim();
        blocks.add(_ManualBlock(_ManualBlockType.heading, heading));
        final rest = lines.sublist(1).join('\n').trim();
        if (rest.isNotEmpty) {
          // rest may contain multiple paragraphs separated by single \n, keep as one block
          blocks.add(_ManualBlock(_ManualBlockType.paragraph, rest));
        }
      } else {
        // Check if single short heading
        if (sec.endsWith(':') && sec.length < 120 && !sec.contains('\n')) {
          blocks.add(_ManualBlock(_ManualBlockType.heading, sec));
        } else {
          blocks.add(_ManualBlock(_ManualBlockType.paragraph, sec));
        }
      }
    }
  }
  // Fallback: never return empty
  if (blocks.isEmpty) {
    blocks.add(_ManualBlock(_ManualBlockType.paragraph, normalized));
  }
  return blocks;
}

class _TutorialTabContent extends StatefulWidget {
  final String text;
  final bool isActive;
  final ScrollController? scrollController;
  const _TutorialTabContent({
    required this.text,
    required this.isActive,
    this.scrollController,
  });
  @override
  State<_TutorialTabContent> createState() => _TutorialTabContentState();
}

class _TutorialTabContentState extends State<_TutorialTabContent> {
  late List<_ManualBlock> _blocks;

  @override
  void initState() {
    super.initState();
    _blocks = _parseManualText(widget.text);
  }

  @override
  void didUpdateWidget(covariant _TutorialTabContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _blocks = _parseManualText(widget.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive) {
      return const ExcludeFocus(
        excluding: true,
        child: ExcludeSemantics(child: SizedBox.shrink()),
      );
    }
    if (_blocks.isEmpty) {
      return const SizedBox.shrink();
    }
    return SingleChildScrollView(
      controller: widget.scrollController,
      padding: const EdgeInsets.only(top: 8),
      child: ExcludeFocus(
        child: SelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final block in _blocks)
                Builder(
                  builder: (context) {
                    final isHeading = block.type == _ManualBlockType.heading;
                    final isBullet = block.type == _ManualBlockType.bullet;
                    Widget content;
                    if (isBullet) {
                      content = Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(right: 8, top: 1),
                              child: ExcludeSemantics(child: Text('•')),
                            ),
                            Expanded(child: Text(block.text)),
                          ],
                        ),
                      );
                    } else if (isHeading) {
                      content = Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 4),
                        child: Text(
                          block.text,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      );
                    } else {
                      content = Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(block.text),
                      );
                    }
                    if (isHeading) {
                      return Semantics(header: true, child: content);
                    }
                    return content;
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TutorialDialog extends StatefulWidget {
  final List<({String label, String text})> tabs;
  final _CalculatorScreenState parent;
  final AppLocalizations l10n;
  const _TutorialDialog({
    required this.tabs,
    required this.parent,
    required this.l10n,
  });
  @override
  State<_TutorialDialog> createState() => _TutorialDialogState();
}

class _TutorialDialogState extends State<_TutorialDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  int? _focusedTabIndex;
  int _tutorialAnnouncementGeneration = 0;
  late final FocusNode _prevButtonFocusNode;
  late final FocusNode _nextButtonFocusNode;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: widget.tabs.length, vsync: this);
    _tabController.addListener(_onTabChanged);
    _prevButtonFocusNode = FocusNode(skipTraversal: true);
    _nextButtonFocusNode = FocusNode(skipTraversal: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _announceTutorialTab(opening: true);
    });
    // Po otevření dialogu zajisti, že fokus bude na první záložce (jediný Tab stop na záložku → InkWell).
    // Bez vlastních FocusNode s autofocus TabBar nezíská fokus automaticky.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final primary = FocusManager.instance.primaryFocus;
      final insideDialog =
          primary != null &&
          primary.context != null &&
          primary.context!.findAncestorWidgetOfExactType<AlertDialog>() != null;
      if (!insideDialog) {
        // nextFocus přejde na první traversovatelný prvek v ReadingOrder – první záložka.
        FocusScope.of(context).nextFocus();
        // Fallback: pokud stále není uvnitř, zkus fokusovat TabBar přímo přes FocusScope
        Future.delayed(const Duration(milliseconds: 50), () {
          if (!mounted) return;
          final p2 = FocusManager.instance.primaryFocus;
          final inside2 =
              p2 != null &&
              p2.context != null &&
              p2.context!.findAncestorWidgetOfExactType<AlertDialog>() != null;
          if (!inside2) {
            FocusScope.of(context).nextFocus();
          }
        });
      }
    });
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) {
      setState(() {});
      _announceTutorialTab();
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    }
  }

  void _announceTutorialTab({bool opening = false}) {
    final generation = ++_tutorialAnnouncementGeneration;
    final index = _tabController.index;
    final label = widget.tabs[index].label;
    final text = widget.tabs[index].text;
    final message = opening
        ? widget.parent._s(
            'Návod otevřen. Karta 1 z ${widget.tabs.length}: $label. $text',
            'Guide opened. Tab 1 of ${widget.tabs.length}: $label. $text',
          )
        : widget.parent._s(
            'Karta ${index + 1} z ${widget.tabs.length}: $label. $text',
            'Tab ${index + 1} of ${widget.tabs.length}: $label. $text',
          );

    // Windows may deliver the dialog's initial focus/route events after the
    // first frame. Let those settle before sending the full card through the
    // Flutter accessibility bridge, or NVDA can replace/interrupt the alert.
    // Android keeps its existing immediate live-region announcement path.
    void publish() {
      if (!mounted || generation != _tutorialAnnouncementGeneration) return;
      unawaited(
        widget.parent.announceEvent(
          message,
          category: SpeechCategory.navigation,
          interruptCurrentSpeech: opening,
        ),
      );
    }

    if (defaultTargetPlatform == TargetPlatform.windows) {
      Future<void>.delayed(const Duration(milliseconds: 250), publish);
    } else {
      publish();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _scrollController.dispose();
    _prevButtonFocusNode.dispose();
    _nextButtonFocusNode.dispose();
    super.dispose();
  }

  bool _isTabBarFocused() {
    if (_focusedTabIndex != null) return true;
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null || primary.context == null) return false;
    try {
      return primary.context!.findAncestorWidgetOfExactType<TabBar>() != null;
    } catch (_) {
      return false;
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final isCtrl = HardwareKeyboard.instance.isControlPressed;
    if (isCtrl && event.logicalKey == LogicalKeyboardKey.tab) {
      final isShift = HardwareKeyboard.instance.isShiftPressed;
      final delta = isShift ? -1 : 1;
      final next = (_tabController.index + delta) % widget.tabs.length;
      final normalized = next < 0 ? widget.tabs.length - 1 : next;
      _tabController.animateTo(normalized);
      return KeyEventResult.handled;
    }
    final isTabFocused = _isTabBarFocused();
    if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
        event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (!isTabFocused) return KeyEventResult.ignored;
      final delta = event.logicalKey == LogicalKeyboardKey.arrowRight ? 1 : -1;
      final next = _tabController.index + delta;
      if (next < 0 || next >= widget.tabs.length) {
        return KeyEventResult.ignored;
      }
      _tabController.animateTo(next);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.home) {
      if (!isTabFocused) return KeyEventResult.ignored;
      _tabController.animateTo(0);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.end) {
      if (!isTabFocused) return KeyEventResult.ignored;
      _tabController.animateTo(widget.tabs.length - 1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.pageDown) {
      if (!isTabFocused) return KeyEventResult.ignored;
      if (_tabController.index < widget.tabs.length - 1) {
        _tabController.animateTo(_tabController.index + 1);
        return KeyEventResult.handled;
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.pageUp) {
      if (!isTabFocused) return KeyEventResult.ignored;
      if (_tabController.index > 0) {
        _tabController.animateTo(_tabController.index - 1);
        return KeyEventResult.handled;
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      policy: ReadingOrderTraversalPolicy(),
      child: AlertDialog(
        insetPadding: widget.parent._dialogInsetPadding(),
        semanticLabel: widget.l10n.helpTitle,
        title: Semantics(header: true, child: Text(widget.l10n.helpTitle)),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
            maxWidth: double.maxFinite,
          ),
          child: SizedBox(
            width: double.maxFinite,
            height: 460,
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              includeSemantics: false,
              onKeyEvent: _handleKey,
              child: Column(
                children: [
                  Semantics(
                    container: true,
                    label: widget.parent._s('Záložky návodu', 'Tutorial tabs'),
                    child: TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      onFocusChange: (focused, index) {
                        if (focused) {
                          _focusedTabIndex = index;
                        } else if (_focusedTabIndex == index) {
                          _focusedTabIndex = null;
                        }
                      },
                      tabs: [
                        for (int i = 0; i < widget.tabs.length; i++)
                          Builder(
                            builder: (context) {
                              final isSelected = _tabController.index == i;
                              return Semantics(
                                selected: isSelected,
                                inMutuallyExclusiveGroup: true,
                                label: widget.tabs[i].label,
                                excludeSemantics: true,
                                // excludeSemantics výše zahazuje tap akci
                                // z InkWell pod TabBar — bez této explicitní
                                // akce by NVDA na Windows nemohl kartu
                                // aktivovat Enterem (UIA Invoke pattern).
                                onTap: () => _tabController.animateTo(i),
                                child: Tab(text: widget.tabs[i].label),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Semantics(
                      container: true,
                      explicitChildNodes: true,
                      label: widget.parent._s(
                        'Obsah karty ${widget.tabs[_tabController.index].label}',
                        'Content of ${widget.tabs[_tabController.index].label} tab',
                      ),
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          for (int idx = 0; idx < widget.tabs.length; idx++)
                            _TutorialTabContent(
                              text: widget.tabs[idx].text,
                              isActive: idx == _tabController.index,
                              scrollController: idx == _tabController.index
                                  ? _scrollController
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      FocusableActionDetector(
                        actions: {
                          ActivateIntent: CallbackAction<ActivateIntent>(
                            onInvoke: (action) => _tabController.index > 0
                                ? _tabController.animateTo(
                                    _tabController.index - 1,
                                  )
                                : null,
                          ),
                        },
                        onFocusChange: (focused) {},
                        child: Semantics(
                          button: true,
                          label: widget.parent._s(
                            'Předchozí karta',
                            'Previous tab',
                          ),
                          enabled: _tabController.index > 0,
                          onTap: _tabController.index > 0
                              ? () => _tabController.animateTo(
                                  _tabController.index - 1,
                                )
                              : null,
                          child: ExcludeSemantics(
                            child: TextButton(
                              focusNode: _prevButtonFocusNode,
                              onPressed: _tabController.index > 0
                                  ? () => _tabController.animateTo(
                                      _tabController.index - 1,
                                    )
                                  : null,
                              child: Text(
                                widget.parent._s('Předchozí', 'Previous'),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      ExcludeSemantics(
                        child: Text(
                          '${_tabController.index + 1}/${widget.tabs.length}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      const Spacer(),
                      FocusableActionDetector(
                        actions: {
                          ActivateIntent: CallbackAction<ActivateIntent>(
                            onInvoke: (action) =>
                                _tabController.index < widget.tabs.length - 1
                                ? _tabController.animateTo(
                                    _tabController.index + 1,
                                  )
                                : null,
                          ),
                        },
                        onFocusChange: (focused) {},
                        child: Semantics(
                          button: true,
                          label: widget.parent._s('Další karta', 'Next tab'),
                          enabled:
                              _tabController.index < widget.tabs.length - 1,
                          onTap: _tabController.index < widget.tabs.length - 1
                              ? () => _tabController.animateTo(
                                  _tabController.index + 1,
                                )
                              : null,
                          child: ExcludeSemantics(
                            child: TextButton(
                              focusNode: _nextButtonFocusNode,
                              onPressed:
                                  _tabController.index < widget.tabs.length - 1
                                  ? () => _tabController.animateTo(
                                      _tabController.index + 1,
                                    )
                                  : null,
                              child: Text(widget.parent._s('Další', 'Next')),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.l10n.understand),
          ),
        ],
      ),
    );
  }
}

class _MixedFractionInputDialog extends StatefulWidget {
  const _MixedFractionInputDialog({
    required this.wholeCtrl,
    required this.numCtrl,
    required this.denCtrl,
    required this.screenState,
    required this.onConfirm,
  });

  final TextEditingController wholeCtrl;
  final TextEditingController numCtrl;
  final TextEditingController denCtrl;
  final _CalculatorScreenState screenState;
  final void Function(BigInt whole, BigInt numerator, BigInt denominator)
  onConfirm;

  @override
  State<_MixedFractionInputDialog> createState() =>
      _MixedFractionInputDialogState();
}

class _MixedFractionInputDialogState extends State<_MixedFractionInputDialog> {
  String? wholeError;
  String? numeratorError;
  String? denominatorError;
  final _wholeFocus = FocusNode();
  final _numeratorFocus = FocusNode();
  final _denominatorFocus = FocusNode();

  @override
  void dispose() {
    _wholeFocus.dispose();
    _numeratorFocus.dispose();
    _denominatorFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.screenState;
    return AlertDialog(
      scrollable: true,
      insetPadding: s._dialogInsetPadding(),
      semanticLabel: s._s('Vložit smíšený zlomek', 'Insert mixed fraction'),
      title: Semantics(
        header: true,
        child: Text(s._s('Vložit smíšený zlomek', 'Insert mixed fraction')),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: widget.wholeCtrl,
            focusNode: _wholeFocus,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[-\d]')),
              LengthLimitingTextInputFormatter(13),
            ],
            decoration: InputDecoration(
              labelText: s._s(
                'Celá část smíšeného zlomku',
                'Whole part of mixed fraction',
              ),
              helperText: s._s(
                'Celé číslo; znaménko minus může být na začátku.',
                'Whole number; a minus sign may be at the beginning.',
              ),
              errorText: wholeError,
            ),
          ),
          TextField(
            controller: widget.numCtrl,
            focusNode: _numeratorFocus,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(12),
            ],
            decoration: InputDecoration(
              labelText: s._s(
                'Čitatel smíšeného zlomku',
                'Numerator of mixed fraction',
              ),
              helperText: s._s(
                'Číslo od nuly do jmenovatele bez něj.',
                'A number from zero up to, but not including, the denominator.',
              ),
              errorText: numeratorError,
            ),
          ),
          TextField(
            controller: widget.denCtrl,
            focusNode: _denominatorFocus,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(12),
            ],
            decoration: InputDecoration(
              labelText: s._s(
                'Jmenovatel smíšeného zlomku',
                'Denominator of mixed fraction',
              ),
              helperText: s._s(
                'Kladné číslo větší než čitatel.',
                'A positive number greater than the numerator.',
              ),
              errorText: denominatorError,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s._l10n.cancel.toUpperCase()),
        ),
        TextButton(
          onPressed: () {
            final w = widget.wholeCtrl.text.trim();
            final n = widget.numCtrl.text.trim();
            final d = widget.denCtrl.text.trim();
            if (!RegExp(r'^-?\d{1,12}$').hasMatch(w) ||
                !RegExp(r'^\d{1,12}$').hasMatch(n) ||
                !RegExp(r'^\d{1,12}$').hasMatch(d)) {
              setState(() {
                wholeError = !RegExp(r'^-?\d{1,12}$').hasMatch(w)
                    ? s._s('Vyplňte celou část.', 'Enter the whole part.')
                    : null;
                numeratorError = !RegExp(r'^\d{1,12}$').hasMatch(n)
                    ? s._s('Vyplňte čitatele.', 'Enter the numerator.')
                    : null;
                denominatorError = !RegExp(r'^\d{1,12}$').hasMatch(d)
                    ? s._s(
                        'Vyplňte kladného jmenovatele.',
                        'Enter a positive denominator.',
                      )
                    : null;
              });
              final message = !RegExp(r'^-?\d{1,12}$').hasMatch(w)
                  ? s._s('Vyplňte celou část.', 'Enter the whole part.')
                  : !RegExp(r'^\d{1,12}$').hasMatch(n)
                  ? s._s('Vyplňte čitatele.', 'Enter the numerator.')
                  : s._s(
                      'Vyplňte kladného jmenovatele.',
                      'Enter a positive denominator.',
                    );
              s.say(message);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                if (!RegExp(r'^-?\d{1,12}$').hasMatch(w)) {
                  _wholeFocus.requestFocus();
                } else if (!RegExp(r'^\d{1,12}$').hasMatch(n)) {
                  _numeratorFocus.requestFocus();
                } else {
                  _denominatorFocus.requestFocus();
                }
              });
              return;
            }
            final whole = BigInt.parse(w);
            final numerator = BigInt.parse(n);
            final denominator = BigInt.parse(d);
            if (denominator == BigInt.zero || numerator >= denominator) {
              setState(() {
                denominatorError = denominator == BigInt.zero
                    ? s._s(
                        'Jmenovatel nesmí být nula.',
                        'The denominator must not be zero.',
                      )
                    : null;
                numeratorError = numerator >= denominator
                    ? s._s(
                        'Čitatel musí být menší než jmenovatel.',
                        'The numerator must be smaller than the denominator.',
                      )
                    : null;
              });
              s.say(
                denominator == BigInt.zero
                    ? s._s(
                        'Jmenovatel nesmí být nula.',
                        'The denominator must not be zero.',
                      )
                    : s._s(
                        'Čitatel musí být menší než jmenovatel.',
                        'The numerator must be smaller than the denominator.',
                      ),
              );
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _numeratorFocus.requestFocus();
              });
              return;
            }
            widget.onConfirm(whole, numerator, denominator);
            Navigator.pop(context);
          },
          child: Text(s._l10n.confirmAction.toUpperCase()),
        ),
      ],
    );
  }
}

class _FractionInputDialog extends StatefulWidget {
  final TextEditingController numCtrl;
  final TextEditingController denCtrl;
  final int insertPos;
  final bool startFresh;
  final _CalculatorScreenState screenState;
  final VoidCallback onDispose;

  const _FractionInputDialog({
    required this.numCtrl,
    required this.denCtrl,
    required this.insertPos,
    required this.startFresh,
    required this.screenState,
    required this.onDispose,
  });

  @override
  State<_FractionInputDialog> createState() => _FractionInputDialogState();
}

class _FractionInputDialogState extends State<_FractionInputDialog> {
  String? numError;
  String? denError;
  final _numeratorFocus = FocusNode();
  final _denominatorFocus = FocusNode();

  @override
  void dispose() {
    _numeratorFocus.dispose();
    _denominatorFocus.dispose();
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final numHint = widget.screenState._s(
      'Celé číslo se znaménkem minus pouze na začátku, nejvýše 12 číslic',
      'Integer with minus sign only at the beginning, up to 12 digits',
    );
    final denHint = widget.screenState._s(
      'Kladné celé číslo, nula a jednička nejsou povoleny, nejvýše 12 číslic',
      'Positive integer, zero and one are not allowed, up to 12 digits',
    );
    return AlertDialog(
      scrollable: false,
      insetPadding: widget.screenState._dialogInsetPadding(),
      semanticLabel: widget.screenState._s('Vložit zlomek', 'Insert fraction'),
      title: Semantics(
        header: true,
        child: Text(widget.screenState._s('Vložit zlomek', 'Insert fraction')),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              hint: numError != null ? null : numHint,
              child: TextField(
                controller: widget.numCtrl,
                focusNode: _numeratorFocus,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                ),
                autofocus: true,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[-\d]')),
                  LengthLimitingTextInputFormatter(13),
                ],
                decoration: InputDecoration(
                  labelText: widget.screenState._s(
                    'Čitatel zlomku',
                    'Numerator of fraction',
                  ),
                  errorText: numError,
                  helperText: numHint,
                  helperMaxLines: 3,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              hint: denError != null ? null : denHint,
              child: TextField(
                controller: widget.denCtrl,
                focusNode: _denominatorFocus,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
                decoration: InputDecoration(
                  labelText: widget.screenState._s(
                    'Jmenovatel zlomku',
                    'Denominator of fraction',
                  ),
                  errorText: denError,
                  helperText: denHint,
                  helperMaxLines: 3,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (widget.screenState.mounted) {
                widget.screenState._showMixedFractionInputDialog();
              }
            });
          },
          child: Text(
            widget.screenState._s('Smíšený zlomek', 'Mixed fraction'),
            semanticsLabel: widget.screenState._s(
              'Smíšený zlomek, otevře zadání celé části, čitatele a jmenovatele',
              'Mixed fraction, opens fields for the whole part, numerator, and denominator',
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.screenState._l10n.cancel.toUpperCase()),
        ),
        TextButton(
          onPressed: () {
            final nText = widget.numCtrl.text.trim();
            final dText = widget.denCtrl.text.trim();
            String? nErr;
            String? dErr;
            if (!RegExp(r'^-?\d{1,12}$').hasMatch(nText)) {
              nErr = widget.screenState._s(
                'Čitatel musí být celé číslo, nejvýše 12 číslic.',
                'Numerator must be an integer with up to 12 digits.',
              );
            }
            if (!RegExp(r'^\d{1,12}$').hasMatch(dText)) {
              dErr = widget.screenState._s(
                'Jmenovatel musí být kladné celé číslo, nejvýše 12 číslic.',
                'Denominator must be a positive integer with up to 12 digits.',
              );
            } else if (int.parse(dText) == 0) {
              dErr = widget.screenState._s(
                'Jmenovatel nesmí být nula.',
                'Denominator must not be zero.',
              );
            } else if (int.parse(dText) == 1) {
              dErr = widget.screenState._s(
                'Jmenovatel 1 netvoří zlomek, zadejte číslo přímo.',
                'Denominator 1 is not a fraction, enter the number directly.',
              );
            }
            if (nErr != null || dErr != null) {
              setState(() {
                numError = nErr;
                denError = dErr;
              });
              widget.screenState.say(nErr ?? dErr ?? '');
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                if (nErr != null) {
                  _numeratorFocus.requestFocus();
                } else {
                  _denominatorFocus.requestFocus();
                }
              });
              return;
            }
            final n = BigInt.parse(nText);
            final d = BigInt.parse(dText);
            widget.screenState.setState(() {
              if (widget.startFresh) {
                widget.screenState.display = '';
                widget.screenState._cursorPosition = 0;
                widget.screenState._hasResult = false;
                widget.screenState._pendingNegOpens.clear();
                widget.screenState._fractionOverride = null;
              } else {
                widget.screenState._cursorPosition = widget.insertPos.clamp(
                  0,
                  widget.screenState.display.length,
                );
              }
            });
            widget.screenState._insertAtCursor('($n/$d)');
            widget.screenState.speak(
              widget.screenState._s(
                'Vloženo $n lomeno $d',
                'Inserted $n over $d',
              ),
            );
            Navigator.pop(context);
          },
          child: Text(widget.screenState._l10n.confirmAction.toUpperCase()),
        ),
      ],
    );
  }
}
