part of 'main.dart';

enum _YesNo { yes, no, unclear }

/// Řízený hlasový rozhovor, který vytvoří novou statistickou sadu:
/// zeptá se na název sady, poté postupně na názvy polí a sadu uloží.
/// Během celého rozhovoru fungují příkazy „zrušit" a „zopakuj".
class _VoiceSetCreationSession {
  _VoiceSetCreationSession(this.parent) {
    _rounds.onGraceExpired = _expireRound;
  }

  final _CalculatorScreenState parent;

  SpeechToText? _stt;
  bool _recognizerAvailable = false;
  bool listening = false;
  bool finished = false;
  int? _listeningGeneration;

  String _name = '';
  final List<String> _fields = <String>[];
  int _attempts = 0;
  Completer<String?>? _resultCompleter;

  /// Životní cyklus poslechových kol (aktivní/neaktivní, finále, milost).
  /// Generace je značka našich kol a časovačů — nikdy identifikátor původu
  /// platformní události (ten API neposkytuje, viz VoiceRoundTracker).
  final VoiceRoundTracker _rounds = VoiceRoundTracker();

  static const int _maxFields = 10;
  static const int _maxAttempts = 3;

  Future<void> start() async {
    if (parent._currentMode != CalculatorMode.statistics) {
      parent._changeMode(CalculatorMode.statistics);
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
    _recognizerAvailable = await _ensureRecognizer();
    if (!mounted) return;
    if (!_recognizerAvailable) {
      _announceUnavailable();
      return;
    }
    await _askSetName();
  }

  bool get mounted => !finished && parent.mounted;

  Future<bool> _ensureRecognizer() async {
    final stt = _stt ??= SpeechToText();
    if (stt.isAvailable) return true;
    try {
      return await stt.initialize(
        // Globální callbacky jsou pouze NÁPOVĚDY, nikdy důkaz o stavu
        // aktivního kola: nikdy přímo nedokončují, pouze nabíjejí milost
        // (viz VoiceRoundTracker). Původ události API nerozliší.
        onError: (_) => _hintRound(),
        onStatus: (status) {
          // Některá zařízení ukončí poslech bez doručení výsledku.
          if (status == 'done' || status == 'notListening') {
            _hintRound();
          }
        },
        debugLogging: false,
      );
    } catch (_) {
      return false;
    }
  }

  void _completeResult(String? value) {
    final completer = _resultCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(value);
    }
  }

  /// Hint z globálního callbacku: předá se trackeru; ten ho buď ignoruje
  /// (neaktivní/ukončené kolo, přijaté finále, již nabitá milost), nebo
  /// nabije jednorázovou milost aktuálního kola.
  void _hintRound() {
    final completer = _resultCompleter;
    final gen = _listeningGeneration ?? _rounds.generation;
    _rounds.armHint(
      gen,
      pending: completer != null && !completer.isCompleted,
    );
  }

  /// Vypršení milosti: `null` pouze pro stále stejné, aktivní kolo bez
  /// finále. Opožděný hint předchozího kola sem nikdy neprojde (jiná
  /// generace nebo neaktivní kolo).
  void _expireRound(int generation) {
    if (generation != _rounds.generation || !_rounds.isActive) return;
    if (_rounds.gotFinal) return;
    _completeResult(null);
  }

  void _announceUnavailable() {
    finished = true;
    parent._onVoiceSessionEnded();
    unawaited(
      _announceViaChannel(
        parent._s(
          'Hlasové rozpoznávání není dostupné nebo nebylo povoleno oprávnění k '
              'mikrofonu. Zkontrolujte oprávnění aplikace v nastavení systému, nebo '
              'sadu vytvořte ručně tlačítkem SETS.',
          'Speech recognition is not available or the microphone permission was '
              'not granted. Check the app permissions in system settings, or create '
              'the set manually using the SETS button.',
        ),
      ),
    );
    if (parent.mounted) {
      parent._showAccessibleSnackBar(
        parent._s(
          'Hlasové rozpoznávání není dostupné.',
          'Speech recognition is not available.',
        ),
        scaffoldContext: parent.context,
        announce: false,
      );
    }
  }

  static const Duration _announcementBaseWait = Duration(milliseconds: 1000);
  static const int _announcementMsPerChar = 90;
  static const Duration _announcementMinWait = Duration(milliseconds: 1500);
  static const Duration _announcementMaxWait = Duration(seconds: 20);

  /// Přečte výzvu a počká, dokud není bezpečně dokončená, aby mikrofon
  /// nezachycoval vlastní otázku aplikace. Při aktivní čtečce neexistuje
  /// callback dokončení vyslovu, proto se použije konzervativní odhad;
  /// při vlastním TTS zůstává completion handler a časová pojistka.
  Future<void> _speakAndWait(String text) async {
    var sr = await parent.waitForScreenReaderDetection();
    if (sr == null) {
      _abortWithMessage(
        _detectionFailedMessage(),
        showSnackBar: true,
        forceFallback: true,
      );
      return;
    }

    await _announceAndWait(text, sr);

    final after = await parent.waitForScreenReaderDetection();
    if (after == null) {
      _abortWithMessage(
        _detectionFailedMessage(),
        showSnackBar: true,
        forceFallback: true,
      );
      return;
    }
    if (after != sr) {
      await _announceAndWait(text, after);
    }
  }

  Future<void> _announceAndWait(String text, bool screenReader) async {
    await parent.tts.stop();
    if (screenReader) {
      await parent.announceEvent(
        text,
        category: SpeechCategory.actionConfirm,
        interruptCurrentSpeech: true,
      );
      await _waitForAnnouncementSpeech(text);
      return;
    }
    if (!parent.ttsEnabled) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return;
    }

    final done = Completer<void>();
    var completed = false;
    void finish() {
      if (!completed) {
        completed = true;
        done.complete();
      }
    }

    parent.tts.setCompletionHandler(finish);
    parent.speak(text, force: true);
    final estimate = Duration(milliseconds: 800 + text.length * 75);
    await done.future.timeout(estimate, onTimeout: finish);
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }

  Future<void> _waitForAnnouncementSpeech(String text) async {
    final milliseconds =
        (_announcementBaseWait.inMilliseconds +
            text.length * _announcementMsPerChar)
            .clamp(
              _announcementMinWait.inMilliseconds,
              _announcementMaxWait.inMilliseconds,
            )
            .toInt();
    await Future<void>.delayed(Duration(milliseconds: milliseconds));
  }

  Future<void> _announceViaChannel(
    String message, {
    bool forceFallback = false,
  }) async {
    final bool? sr = forceFallback
        ? null
        : await parent.waitForScreenReaderDetection();
    if (sr == true) {
      await parent.tts.stop();
      await parent.announceEvent(
        message,
        category: SpeechCategory.actionConfirm,
        interruptCurrentSpeech: true,
      );
      return;
    }
    if (sr == false) {
      await parent.speak(message, force: true);
      return;
    }
    await parent.tts.stop();
    await parent.announceEvent(
      message,
      category: SpeechCategory.actionConfirm,
      interruptCurrentSpeech: true,
      semanticsWhenUnknown: true,
    );
  }

  String _detectionFailedMessage() {
    return parent._s(
      'Nepodařilo se zjistit, zda je zapnutá čtečka obrazovky. Hlasové '
          'vytváření ukončuji. Sadu můžete vytvořit ručně tlačítkem SETS.',
      'Could not determine whether a screen reader is active. Voice set '
          'creation is ending. You can create the set manually using the SETS '
          'button.',
    );
  }

  Future<String?> _listenOnce(String prompt, {bool shortAnswer = false}) async {
    // Nové kolo zneplatní časovače předchozího JEŠTĚ PŘED TTS mezerou,
    // aby opožděný hint padl do neaktivního kola a byl ignorován.
    final int generation = _rounds.beginRound();
    await _speakAndWait(prompt);
    if (!mounted || finished) return null;

    final completer = Completer<String?>();
    _resultCompleter = completer;
    _listeningGeneration = generation;
    _rounds.activate(generation);
    _setListening(true);
    try {
      await _stt!.listen(
        onResult: (result) {
          // Jediný důvěryhodný zdroj hodnoty: vlastní finální výsledek.
          if (!result.finalResult) return;
          if (!_rounds.acceptFinal(generation)) return;
          if (completer.isCompleted) return;
          completer.complete(result.recognizedWords.trim());
        },
        listenOptions: SpeechListenOptions(
          partialResults: false,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
          localeId: parent._isEnglish() ? 'en-US' : 'cs-CZ',
          listenFor:
              shortAnswer ? const Duration(seconds: 8) : const Duration(seconds: 12),
          pauseFor:
              shortAnswer ? const Duration(milliseconds: 1500) : const Duration(seconds: 4),
        ),
      );
    } catch (_) {
      if (generation == _rounds.generation &&
          _rounds.isActive &&
          !completer.isCompleted) {
        completer.complete(null);
      }
    }

    String? heard;
    try {
      heard = await completer.future.timeout(const Duration(seconds: 16));
    } on TimeoutException {
      heard = null;
    }
    // Uzavři kolo PŘED stop(): vlastní stop→done pak padne do neaktivního
    // kola a je ignorován místo otrávení následujícího kola.
    _rounds.closeRound(generation);
    await _stopListening();
    _listeningGeneration = null;
    _setListening(false);
    if (!mounted) return null;
    if (heard == null || heard.isEmpty) return null;
    return heard;
  }

  Future<void> _stopListening() async {
    try {
      await _stt?.stop();
    } catch (_) {}
  }

  void _setListening(bool value) {
    if (listening == value) return;
    listening = value;
    // ignore: invalid_use_of_protected_member
    if (parent.mounted) parent.setState(() {});
  }

  Future<void> _askSetName() async {
    final heard = await _listenOnce(
      parent._s(
        'Hlasové vytvoření statistické sady. Řekněte název nové sady.',
        'Voice creation of a statistics set. Say the name of the new set.',
      ),
    );
    if (!mounted) return;
    if (_handleCancel(heard)) return;
    if (heard == null) {
      await _retryOrAbort(_askSetName);
      return;
    }
    if (_isRepeat(heard)) {
      await _askSetName();
      return;
    }
    _attempts = 0;
    await _confirmSetName(heard);
  }

  Future<void> _confirmSetName(String proposedName) async {
    _name = proposedName;
    final heard = await _listenOnce(
      parent._s(
        'Název sady: $proposedName. Potvrďte slovem ano, nebo řekněte název znovu.',
        'Set name: $proposedName. Confirm by saying yes, or say the name again.',
      ),
    );
    if (!mounted) return;
    if (_handleCancel(heard)) return;
    if (heard == null) {
      await _retryOrAbort(() => _confirmSetName(proposedName));
      return;
    }
    if (_isYes(heard)) {
      _attempts = 0;
      await _askFieldName(0);
      return;
    }
    if (_isRepeat(heard) || _isNo(heard)) {
      _attempts = 0;
      await _askSetName();
      return;
    }
    // Jiná odpověď se chápe jako opravený název.
    _attempts = 0;
    await _confirmSetName(heard);
  }

  Future<void> _askFieldName(int index) async {
    final heard = await _listenOnce(
      parent._s(
        'Řekněte název ${_fieldOrdinal(index)} pole.',
        'Say the name of the ${_fieldOrdinalEn(index)} field.',
      ),
    );
    if (!mounted) return;
    if (_handleCancel(heard)) return;
    if (heard == null) {
      await _retryOrAbort(() => _askFieldName(index));
      return;
    }
    if (_isRepeat(heard)) {
      await _askFieldName(index);
      return;
    }
    _attempts = 0;
    await _confirmFieldName(index, heard);
  }

  Future<void> _confirmFieldName(int index, String proposedName) async {
    final heard = await _listenOnce(
      parent._s(
        'Pole: $proposedName. Potvrďte slovem ano, nebo řekněte název znovu.',
        'Field: $proposedName. Confirm by saying yes, or say the name again.',
      ),
    );
    if (!mounted) return;
    if (_handleCancel(heard)) return;
    if (heard == null) {
      await _retryOrAbort(() => _confirmFieldName(index, proposedName));
      return;
    }
    if (_isYes(heard)) {
      _attempts = 0;
      _fields.add(proposedName);
      await _askAnotherField();
      return;
    }
    if (_isNo(heard)) {
      _attempts = 0;
      await _askFieldName(index);
      return;
    }
    if (_isRepeat(heard)) {
      await _askFieldName(index);
      return;
    }
    // Jiná odpověď se chápe jako opravený název pole.
    _attempts = 0;
    await _confirmFieldName(index, heard);
  }

  Future<void> _askAnotherField() async {
    if (_fields.length >= _maxFields) {
      await _finishCreation();
      return;
    }
    final count = _fields.length;
    final heard = await _listenOnce(
      parent._s(
        '$count. pole uloženo. Chcete přidat další pole? Řekněte ano, nebo ne.',
        'Field number $count saved. Do you want to add another field? Say yes or no.',
      ),
      shortAnswer: true,
    );
    if (!mounted) return;
    if (_handleCancel(heard)) return;
    if (heard == null) {
      await _retryOrAbort(_askAnotherField);
      return;
    }
    final decision = _classifyYesNo(heard);
    if (decision == _YesNo.yes) {
      _attempts = 0;
      await _askFieldName(_fields.length);
      return;
    }
    if (decision == _YesNo.no) {
      _attempts = 0;
      await _finishCreation();
      return;
    }
    await _askAnotherFieldClarification();
  }

  Future<void> _askAnotherFieldClarification() async {
    final heard = await _listenOnce(
      parent._s(
        'Nerozuměl jsem odpovědi. Řekněte ano, nebo ne.',
        'I did not understand the answer. Say yes or no.',
      ),
      shortAnswer: true,
    );
    if (!mounted) return;
    if (_handleCancel(heard)) return;
    if (heard == null) {
      await _retryOrAbort(_askAnotherField);
      return;
    }
    final decision = _classifyYesNo(heard);
    if (decision == _YesNo.yes) {
      _attempts = 0;
      await _askFieldName(_fields.length);
      return;
    }
    if (decision == _YesNo.no) {
      _attempts = 0;
      await _finishCreation();
      return;
    }
    await _retryOrAbort(_askAnotherField);
  }

  Future<void> _finishCreation() async {
    final defaultName = parent._l10n.statsSetDefaultName(
      parent._statsSets.length + 1,
    );
    final name = _name.trim().isEmpty ? defaultName : _name.trim();
    final fieldNames = _fields.isEmpty
        ? <String>[parent._s('Hodnota', 'Value')]
        : _fields;

    // ignore: invalid_use_of_protected_member
    parent.setState(() {
      parent._statsSets.add(
        StatisticsSet(
          name: name,
          fieldNames: List<String>.of(fieldNames),
          records: <StatisticsRecord>[],
        ),
      );
      parent._currentStatsSetIndex = parent._statsSets.length - 1;
      parent._selectedFieldIndex = 0;
    });
    parent._saveStatsData();

    finished = true;
    parent._onVoiceSessionEnded();
    final fieldsSpoken = fieldNames.join(', ');
    await _announceViaChannel(
      parent._s(
        'Sada $name byla vytvořena. Pole: $fieldsSpoken. Hodnoty můžete '
            'přidávat tlačítkem M plus.',
        'Set $name was created. Fields: $fieldsSpoken. You can add values '
            'using the M+ button.',
      ),
    );
  }

  bool _handleCancel(String? heard) {
    if (heard != null && _isCancel(heard)) {
      cancelByUser();
      return true;
    }
    return false;
  }

  void cancelByUser() {
    _abortWithMessage(
      parent._s(
        'Hlasové vytvoření sady bylo zrušeno.',
        'Voice set creation was cancelled.',
      ),
    );
  }

  void _abortWithMessage(
    String message, {
    bool showSnackBar = false,
    bool forceFallback = false,
  }) {
    finished = true;
    _listeningGeneration = null;
    // Záměrné ukončení (nikoli nejednoznačná událost rozpoznávače):
    // kolo se deaktivuje a čekání se probudí přímo.
    _rounds.shutdown();
    _completeResult(null);
    unawaited(_stopListening());
    listening = false;
    parent._onVoiceSessionEnded();
    unawaited(_announceViaChannel(message, forceFallback: forceFallback));
    if (showSnackBar && parent.mounted) {
      parent._showAccessibleSnackBar(message, announce: false);
    }
  }

  Future<void> _retryOrAbort(Future<void> Function() retryAsk) async {
    if (finished) return;
    _attempts++;
    if (_attempts >= _maxAttempts) {
      _abortWithMessage(
        parent._s(
          'Nerozuměl jsem vám. Hlasové vytváření ukončuji. Sadu můžete '
              'vytvořit ručně tlačítkem SETS.',
          "I could not understand you. Ending voice creation. You can create "
              'the set manually using the SETS button.',
        ),
      );
      return;
    }
    await retryAsk();
  }

  void dispose() {
    finished = true;
    _listeningGeneration = null;
    _rounds.shutdown();
    _completeResult(null);
    unawaited(_stopListening());
  }

  String _fieldOrdinal(int index) {
    const ordinals = [
      'první',
      'druhé',
      'třetí',
      'čtvrté',
      'páté',
      'šesté',
      'sedmé',
      'osmé',
      'deváté',
      'desáté',
    ];
    if (index < ordinals.length) return ordinals[index];
    return '${index + 1}.';
  }

  String _fieldOrdinalEn(int index) {
    const ordinals = [
      'first',
      'second',
      'third',
      'fourth',
      'fifth',
      'sixth',
      'seventh',
      'eighth',
      'ninth',
      'tenth',
    ];
    if (index < ordinals.length) return ordinals[index];
    return '${index + 1}';
  }

  String _stripDiacriticsLocal(String s) {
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
    var out = s;
    map.forEach((k, v) => out = out.replaceAll(k, v));
    return out;
  }

  String _normalize(String text) {
    return _stripDiacriticsLocal(
      text.toLowerCase().replaceAll(RegExp(r'[.,!?;:"]'), '').trim(),
    );
  }

  bool _isYes(String text) {
    final t = _normalize(text);
    return t == 'ano' ||
        t == 'jo' ||
        t == 'áno' ||
        t == 'ano prosím' ||
        t == 'jasne' ||
        t == 'yes' ||
        t == 'yeah' ||
        t == 'yep' ||
        t == 'sure' ||
        t == 'ok';
  }

  bool _isNo(String text) {
    final t = _normalize(text);
    return t == 'ne' ||
        t == 'ne ne' ||
        t == 'no' ||
        t == 'nope' ||
        t == 'nah' ||
        t == 'ne diky' ||
        t == 'ne dekuju' ||
        t == 'uz ne' ||
        t == 'nechci' ||
        t == 'nic';
  }

  _YesNo _classifyYesNo(String text) {
    if (_isYes(text)) return _YesNo.yes;
    if (_isNo(text)) return _YesNo.no;
    return _YesNo.unclear;
  }

  bool _isCancel(String text) {
    final t = _normalize(text);
    return t.contains('zrus') ||
        t == 'stop' ||
        t == 'zastav' ||
        t == 'zastavit' ||
        t == 'konec' ||
        t.contains('cancel') ||
        t == 'abort';
  }

  bool _isRepeat(String text) {
    final t = _normalize(text);
    return t.contains('zopakuj') ||
        t.contains('znovu') ||
        t.contains('repeat') ||
        t.contains('again');
  }
}
