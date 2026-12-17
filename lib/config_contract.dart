part of 'main.dart';

String _accessibilityTypeToString(AccessibilityType v) => v.name;
AccessibilityType _accessibilityTypeFromString(String s) {
  for (final v in AccessibilityType.values) if (v.name == s) return v;
  return AccessibilityType.none;
}

String _gapToString(ThousandGroupGap v) => v.name;
ThousandGroupGap _gapFromString(String s) {
  for (final v in ThousandGroupGap.values) if (v.name == s) return v;
  return ThousandGroupGap.medium;
}

String _dialogSizeToString(DialogSize v) => v.name;
DialogSize _dialogSizeFromString(String s) {
  for (final v in DialogSize.values) if (v.name == s) return v;
  return DialogSize.compact;
}

// Neznámá/chybějící hodnota -> segment (bezpečný fallback na původní vzhled).
ResultDisplayMode _resultDisplayModeFromString(String? s) {
  for (final v in ResultDisplayMode.values) if (v.name == s) return v;
  return ResultDisplayMode.segment;
}

String _resultNotationPreferenceToString(ResultNotationPreference v) => v.name;
ResultNotationPreference _resultNotationPreferenceFromString(String? s) {
  for (final v in ResultNotationPreference.values) if (v.name == s) return v;
  return ResultNotationPreference.decimal;
}

String _historyExactFormatToString(HistoryExactFormat v) => v.name;
HistoryExactFormat _historyExactFormatFromString(String? s) {
  for (final v in HistoryExactFormat.values) if (v.name == s) return v;
  return HistoryExactFormat.numeric;
}

String _themeToString(ThemeMode m) => m == ThemeMode.light ? 'light' : 'dark';
ThemeMode _themeFromString(String s) =>
    s == 'light' ? ThemeMode.light : ThemeMode.dark;
String _calcModeToString(CalculatorMode m) => m.name;
CalculatorMode _calcModeFromString(String s) {
  for (final v in CalculatorMode.values) if (v.name == s) return v;
  return CalculatorMode.scientific;
}

String? _inverseToString(int? v) {
  if (v == null) return null;
  if (v == 0) return 'dms';
  return 'decimal';
}

int? _inverseFromString(String? s) {
  if (s == null) return null;
  if (s == 'dms') return 0;
  return 1;
}

String _statsSectionToString(StatsSummarySection s) => s.name;
StatsSummarySection _statsSectionFromString(String s) {
  for (final v in StatsSummarySection.values) if (v.name == s) return v;
  return StatsSummarySection.header;
}

String _statsComputedToString(StatsComputedItem s) => s.name;
StatsComputedItem _statsComputedFromString(String s) {
  for (final v in StatsComputedItem.values) if (v.name == s) return v;
  return StatsComputedItem.mean;
}

Map<String, dynamic> _settingsToContract(AccessibilitySettings s) => {
  'accessibilityType': _accessibilityTypeToString(s.accessibilityType),
  'fontSizeMultiplier': s.fontSizeMultiplier,
  'dialogFontScale': s.dialogFontScale,
  'dotMatrixZoom': s.dotMatrixZoom,
  'resultZoom': s.resultZoom,
  'thousandGroupGap': _gapToString(s.thousandGroupGap),
  'dialogSize': _dialogSizeToString(s.dialogSize),
  'useSixteenSegment': s.useSixteenSegment,
  'usePeriodicNotation': s.usePeriodicNotation,
  'announceExpression': s.announceExpression,
  'readStatsMemoryValues': s.readStatsMemoryValues,
  'autoReadStatsSummary': s.autoReadStatsSummary,
  'showStatsNavigationHint': s.showStatsNavigationHint,
  'alignInputLeft': s.alignInputLeft,
  'overlineThickness': s.overlineThickness,
  'overlineHeight': s.overlineHeight,
  'inverseFormatPreference': _inverseToString(s.inverseFormatPreference),
};

AccessibilitySettings _settingsFromContract(Map<String, dynamic> m) =>
    AccessibilitySettings(
      accessibilityType: _accessibilityTypeFromString(
        m['accessibilityType'] as String,
      ),
      fontSizeMultiplier: (m['fontSizeMultiplier'] as num).toDouble(),
      dialogFontScale: (m['dialogFontScale'] as num).toDouble(),
      dotMatrixZoom: (m['dotMatrixZoom'] as num).toDouble(),
      resultZoom: (m['resultZoom'] as num).toDouble(),
      thousandGroupGap: _gapFromString(m['thousandGroupGap'] as String),
      dialogSize: _dialogSizeFromString(m['dialogSize'] as String),
      useSixteenSegment: m['useSixteenSegment'] as bool,
      usePeriodicNotation: m['usePeriodicNotation'] as bool,
      announceExpression: m['announceExpression'] as bool,
      readStatsMemoryValues: m['readStatsMemoryValues'] as bool,
      autoReadStatsSummary: m['autoReadStatsSummary'] as bool,
      showStatsNavigationHint: m['showStatsNavigationHint'] as bool,
      alignInputLeft: m['alignInputLeft'] as bool,
      overlineThickness: (m['overlineThickness'] as num).toDouble(),
      overlineHeight: (m['overlineHeight'] as num).toDouble(),
      inverseFormatPreference: _inverseFromString(
        m['inverseFormatPreference'] as String?,
      ),
    );

Map<String, dynamic> buildContractJson({
  required List<AccessibilityProfile> profiles,
  required String activeProfileId,
  required ThemeMode themeMode,
  required bool isDegreeMode,
  required CalculatorMode defaultMode,
  required List<StatsSummarySection> statsSummaryOrder,
  required List<StatsComputedItem> statsComputedOrder,
  required String currencyFrom,
  required String currencyTo,
  required bool devEnabled,
  required bool devAutoDiagnostic,
  required int devDiagnosticDurationMs,
  required String? devPinCode,
  required ResultDisplayMode resultDisplayMode,
  required ResultNotationPreference resultNotationPreference,
  required HistoryExactFormat historyExactFormat,
  required bool announceFractionAvailability,
  GlobalSettings? globalSettings,
  StatsDisplayConfig? statsDisplayConfig,
  bool includeLocalDevSecrets = false,
}) {
  final now = DateTime.now().toUtc().toIso8601String().replaceAll(
    '+00:00',
    'Z',
  );
  final compatibleStatsOrder = statsDisplayConfig == null
      ? statsComputedOrder
            .where((item) => item.index <= StatsComputedItem.wcv.index)
            .toList()
      : statsComputedOrder;
  final globals =
      globalSettings ??
      GlobalSettings.defaults(themeMode: themeMode).copyWith(
        resultDisplayMode: resultDisplayMode,
        announceFractionAvailability: announceFractionAvailability,
      );
  return {
    'schemaVersion': 3,
    'createdAt': now,
    'generator': 'Mluvici_kalkulacka/20.8.0',
    'calculatorCompatibility': {'minVersion': '20.8.0', 'maxVersion': null},
    'activeProfileId': activeProfileId,
    'profiles': profiles
        .map(
          (p) => {
            'id': p.id,
            'name': p.name,
            'isBuiltIn': p.isBuiltIn,
            'settings': _settingsToContract(p.settings),
          },
        )
        .toList(),
    'globalSettings': {
      ...globals.toJson(),
      'themeMode': _themeToString(themeMode),
      'isDegreeMode': isDegreeMode,
      'defaultMode': _calcModeToString(defaultMode),
      'resultNotationPreference': _resultNotationPreferenceToString(
        resultNotationPreference,
      ),
      'historyExactFormat': _historyExactFormatToString(historyExactFormat),
      'statsSummaryOrder': statsSummaryOrder
          .map((e) => _statsSectionToString(e))
          .toList(),
      'statsComputedOrder': compatibleStatsOrder
          .map((e) => _statsComputedToString(e))
          .toList(),
      if (statsDisplayConfig != null)
        'statsDisplayConfig': statsDisplayConfig.toJson(),
      'currency': {'from': currencyFrom, 'to': currencyTo},
      'devMode': includeLocalDevSecrets
          ? {
              'enabled': devEnabled,
              'autoDiagnostic': devAutoDiagnostic,
              'diagnosticDurationMs': devDiagnosticDurationMs,
              if (devPinCode != null) 'pinCode': devPinCode,
            }
          : {
              'enabled': false,
              'autoDiagnostic': false,
              'diagnosticDurationMs': 700,
            },
    },
  };
}

class ParsedContract {
  final List<AccessibilityProfile> profiles;
  final String activeProfileId;
  final GlobalSettings globalSettings;
  ThemeMode get themeMode => globalSettings.themeMode;
  final bool isDegreeMode;
  ResultDisplayMode get resultDisplayMode => globalSettings.resultDisplayMode;
  final ResultNotationPreference resultNotationPreference;
  final HistoryExactFormat historyExactFormat;
  bool get announceFractionAvailability =>
      globalSettings.announceFractionAvailability;
  final CalculatorMode defaultMode;
  final List<StatsSummarySection> statsSummaryOrder;
  final List<StatsComputedItem> statsComputedOrder;
  final StatsDisplayConfig? statsDisplayConfig;
  final String currencyFrom;
  final String currencyTo;
  final bool devEnabled;
  final bool devAutoDiagnostic;
  final int devDiagnosticDurationMs;
  final String? devPinCode;
  ParsedContract({
    required this.profiles,
    required this.activeProfileId,
    required this.globalSettings,
    required this.isDegreeMode,
    required this.resultNotationPreference,
    required this.historyExactFormat,
    required this.defaultMode,
    required this.statsSummaryOrder,
    required this.statsComputedOrder,
    this.statsDisplayConfig,
    required this.currencyFrom,
    required this.currencyTo,
    required this.devEnabled,
    required this.devAutoDiagnostic,
    required this.devDiagnosticDurationMs,
    required this.devPinCode,
  });
}

ParsedContract parseContract(Map<String, dynamic> raw) {
  final schemaVersion = raw['schemaVersion'] as int;
  final profilesRaw = raw['profiles'] as List;
  final profiles = profilesRaw.map((e) {
    final m = Map<String, dynamic>.from(e as Map);
    return AccessibilityProfile(
      id: m['id'] as String,
      name: m['name'] as String,
      isBuiltIn: m['isBuiltIn'] as bool,
      settings: _settingsFromContract(
        Map<String, dynamic>.from(m['settings'] as Map),
      ),
    );
  }).toList();
  final gs = Map<String, dynamic>.from(raw['globalSettings'] as Map);
  final activeProfileId = raw['activeProfileId'] is String
      ? raw['activeProfileId'] as String
      : null;
  final selectedId = profiles.any((p) => p.id == activeProfileId)
      ? activeProfileId!
      : profiles.isNotEmpty
      ? profiles.first.id
      : 'standard';
  Map<String, dynamic>? selectedLegacySettings;
  if (schemaVersion < 3) {
    for (final rawProfile in profilesRaw) {
      final profile = Map<String, dynamic>.from(rawProfile as Map);
      if (profile['id'] == selectedId) {
        selectedLegacySettings = Map<String, dynamic>.from(
          profile['settings'] as Map,
        );
        break;
      }
    }
  }
  final defaults = GlobalSettings.defaults(
    themeMode: _themeFromString(gs['themeMode'] as String? ?? 'dark'),
  );
  final globalJson = <String, dynamic>{...defaults.toJson(), ...gs};
  if (schemaVersion < 3 && selectedLegacySettings != null) {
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
      if (!gs.containsKey(key) && selectedLegacySettings.containsKey(key)) {
        globalJson[key] = selectedLegacySettings[key];
      }
    }
  }
  if (globalJson['screenReaderMode'] is int) {
    final modeIndex = globalJson['screenReaderMode'] as int;
    globalJson['screenReaderMode'] =
        modeIndex >= 0 && modeIndex < ScreenReaderMode.values.length
        ? ScreenReaderMode.values[modeIndex].name
        : ScreenReaderMode.auto.name;
  }
  if (globalJson['resultDisplayMode'] is int) {
    final modeIndex = globalJson['resultDisplayMode'] as int;
    globalJson['resultDisplayMode'] =
        modeIndex >= 0 && modeIndex < ResultDisplayMode.values.length
        ? ResultDisplayMode.values[modeIndex].name
        : ResultDisplayMode.segment.name;
  }
  if (globalJson['ttsVoice'] is Map) {
    final voice = Map<String, dynamic>.from(globalJson['ttsVoice'] as Map);
    globalJson['ttsVoice'] = {
      'name': voice['name']?.toString(),
      'locale': voice['locale']?.toString(),
    };
  }
  final parsedGlobal = GlobalSettings.fromJson(globalJson);
  final cur = Map<String, dynamic>.from(gs['currency'] as Map);
  final dev = Map<String, dynamic>.from(gs['devMode'] as Map);
  // Globál je jediný zdroj pravdy. Starý export globál nemá ->
  // fallback z aktivního profilu (migrace bez ztráty nastavení).
  ResultNotationPreference resolvedRnp = _resultNotationPreferenceFromString(
    gs['resultNotationPreference'] as String?,
  );
  HistoryExactFormat resolvedHef = _historyExactFormatFromString(
    gs['historyExactFormat'] as String?,
  );
  final statsComputedOrder = normalizeStatsComputedOrder(
    (gs['statsComputedOrder'] as List)
        .map((e) => _statsComputedFromString(e as String))
        .toList(),
  );
  final statsDisplayRaw = gs['statsDisplayConfig'];
  return ParsedContract(
    profiles: profiles,
    activeProfileId: selectedId,
    globalSettings: parsedGlobal,
    isDegreeMode: gs['isDegreeMode'] as bool,
    resultNotationPreference: resolvedRnp,
    historyExactFormat: resolvedHef,
    defaultMode: _calcModeFromString(gs['defaultMode'] as String),
    statsSummaryOrder: (gs['statsSummaryOrder'] as List)
        .map((e) => _statsSectionFromString(e as String))
        .toList(),
    statsComputedOrder: statsComputedOrder,
    statsDisplayConfig: statsDisplayRaw is Map
        ? StatsDisplayConfig.fromJson(
            Map<String, dynamic>.from(statsDisplayRaw),
          )
        : StatsDisplayConfig.fromLegacyOrder(statsComputedOrder),
    currencyFrom: cur['from'] as String,
    currencyTo: cur['to'] as String,
    devEnabled: dev['enabled'] as bool,
    devAutoDiagnostic: dev['autoDiagnostic'] as bool,
    devDiagnosticDurationMs: (dev['diagnosticDurationMs'] as num).toInt(),
    devPinCode: dev['pinCode'] as String?,
  );
}

Future<void> _saveContractToPrefs(Map<String, dynamic> contract) async {
  final prefs = await SharedPreferences.getInstance();
  final version = contract['schemaVersion'] as int? ?? 1;
  final key = 'config_contract_v$version';
  await prefs.setString(key, jsonEncode(contract));
}

Future<Map<String, dynamic>?> _loadContractFromPrefs() async {
  final prefs = await SharedPreferences.getInstance();
  final s =
      prefs.getString('config_contract_v3') ??
      prefs.getString('config_contract_v2') ??
      prefs.getString('config_contract_v1');
  if (s == null) return null;
  try {
    return jsonDecode(s) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}

Future<void> _exportContractFile(
  Map<String, dynamic> contract, {
  String? fileName,
}) async {
  final exportName =
      fileName ??
      'mluvici_kalkulacka_config_v${contract['schemaVersion'] ?? 1}.json';
  final dir = await getTemporaryDirectory();
  final path = '${dir.path}/$exportName';
  final f = File(path);
  await f.writeAsString(
    const JsonEncoder.withIndent('  ').convert(contract),
    flush: true,
  );
  await SharePlus.instance.share(
    ShareParams(files: [XFile(path)], text: exportName),
  );
}

Future<Map<String, dynamic>?> _pickAndReadContractFile() async {
  final files = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['json'],
  );
  if (files.isEmpty) return null;
  final file = files.first;
  String? content;
  if (file.path != null) {
    final ioFile = File(file.path!);
    if (await ioFile.length() > maxConfigFileBytes) {
      return null;
    }
    content = await ioFile.readAsString();
  } else {
    try {
      final bytes = await file.readAsBytes();
      if (bytes.length > maxConfigFileBytes) {
        return null;
      }
      content = utf8.decode(bytes);
    } catch (_) {
      return null;
    }
  }
  if (content == null) return null;
  try {
    return jsonDecode(content) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}
