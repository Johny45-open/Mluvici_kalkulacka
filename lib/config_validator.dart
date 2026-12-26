// Validace kontraktu - lehka implementace bez externiho package, zrcadli Python validator.
class ValidationIssue {
  final String path;
  final String message;
  final String code;
  ValidationIssue({
    required this.path,
    required this.message,
    required this.code,
  });
}

class ValidationResult {
  final List<ValidationIssue> errors = [];
  final List<ValidationIssue> warnings = [];
  bool get ok => errors.isEmpty;
}

const Set<String> _knownRootKeys = {
  'schemaVersion',
  'createdAt',
  'generator',
  'calculatorCompatibility',
  'activeProfileId',
  'profiles',
  'globalSettings',
};
const Set<String> _knownCompatKeys = {'minVersion', 'maxVersion'};
const Set<String> _knownProfileKeys = {'id', 'name', 'isBuiltIn', 'settings'};
const Set<String> _knownSettingsKeys = {
  'accessibilityType',
  'screenReaderMode',
  'fontSizeMultiplier',
  'dialogFontScale',
  'dotMatrixZoom',
  'resultZoom',
  'thousandGroupGap',
  'dialogSize',
  'useSixteenSegment',
  'usePeriodicNotation',
  'announceExpression',
  'readStatsMemoryValues',
  'autoReadStatsSummary',
  'showStatsNavigationHint',
  'alignInputLeft',
  'overlineThickness',
  'overlineHeight',
  'speechRate',
  'speechVolume',
  'ttsEnabled',
  'resultDisplayMode',
  'ttsEngine',
  'ttsVoice',
  'ttsVoiceName',
  'inverseFormatPreference',
};
const Set<String> _knownGlobalKeys = {
  'themeMode',
  'screenReaderMode',
  'ttsEnabled',
  'speechRate',
  'speechVolume',
  'ttsEngine',
  'ttsVoice',
  'ttsVoiceName',
  'isDegreeMode',
  'defaultMode',
  'defaultElectricianCalculation',
  'resultDisplayMode',
  'historyExactFormat',
  'resultNotationPreference',
  'announceFractionAvailability',
  'showIntermediateStepsAutomatically',
  'statsSummaryOrder',
  'statsComputedOrder',
  'statsDisplayConfig',
  'currency',
  'devMode',
};
const Set<String> _knownCurrencyKeys = {'from', 'to'};
const Set<String> _knownDevModeKeys = {
  'enabled',
  'autoDiagnostic',
  'diagnosticDurationMs',
  'pinCode',
};

bool _isVersionString(String s) => RegExp(r'^\d+\.\d+\.\d+.*$').hasMatch(s);

const Set<String> _statsItemIds = {
  'mean',
  'sum',
  'variance',
  'sd',
  'median',
  'min',
  'max',
  'mode',
  'cv',
  'wmean',
  'wvar',
  'wsd',
  'wcv',
  'sampleVariance',
  'sampleSd',
  'range',
  'q1',
  'q3',
  'iqr',
  'meanAbsoluteDeviation',
  'geometricMean',
  'harmonicMean',
  'populationSkewness',
  'sampleSkewness',
  'populationExcessKurtosis',
  'sampleExcessKurtosis',
};

void _validateStatsDisplayConfig(dynamic raw, ValidationResult res) {
  if (raw is! Map) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.statsDisplayConfig',
        message: 'statsDisplayConfig musi byt objekt.',
        code: 'type',
      ),
    );
    return;
  }
  final config = Map<String, dynamic>.from(raw);
  final path = 'globalSettings.statsDisplayConfig';
  if (!{'basic', 'extended', 'complete', 'custom'}.contains(config['preset'])) {
    res.errors.add(
      ValidationIssue(
        path: '$path.preset',
        message: 'Neplatne prednastaveni statistik.',
        code: 'enum',
      ),
    );
  }
  if (config['customShowN'] is! bool) {
    res.errors.add(
      ValidationIssue(
        path: '$path.customShowN',
        message: 'customShowN musi byt bool.',
        code: 'type',
      ),
    );
  }
  final visible = config['customVisibleItems'];
  if (visible is! List) {
    res.errors.add(
      ValidationIssue(
        path: '$path.customVisibleItems',
        message: 'customVisibleItems musi byt pole.',
        code: 'type',
      ),
    );
  } else {
    if (visible.toSet().length != visible.length) {
      res.errors.add(
        ValidationIssue(
          path: '$path.customVisibleItems',
          message: 'Polozky musi byt unikatni.',
          code: 'unique',
        ),
      );
    }
    for (var i = 0; i < visible.length; i++) {
      if (!_statsItemIds.contains(visible[i])) {
        res.errors.add(
          ValidationIssue(
            path: '$path.customVisibleItems[$i]',
            message: 'Neznamy identifikator statistiky.',
            code: 'enum',
          ),
        );
      }
    }
  }
  final percentileRaw = config['percentiles'];
  final percentileIds = <String>{};
  final percentileValues = <double>{};
  if (percentileRaw is! List) {
    res.errors.add(
      ValidationIssue(
        path: '$path.percentiles',
        message: 'percentiles musi byt pole.',
        code: 'type',
      ),
    );
  } else {
    for (var i = 0; i < percentileRaw.length; i++) {
      final item = percentileRaw[i];
      final itemPath = '$path.percentiles[$i]';
      if (item is! Map) {
        res.errors.add(
          ValidationIssue(
            path: itemPath,
            message: 'Percentil musi byt objekt.',
            code: 'type',
          ),
        );
        continue;
      }
      final map = Map<String, dynamic>.from(item);
      final id = map['id'];
      final p = map['p'];
      if (id is! String || id.isEmpty || !percentileIds.add(id)) {
        res.errors.add(
          ValidationIssue(
            path: '$itemPath.id',
            message: 'ID percentilu musi byt neprazdne a unikatni.',
            code: 'unique',
          ),
        );
      }
      if (p is! num ||
          !p.toDouble().isFinite ||
          p < 0 ||
          p > 100 ||
          {0, 25, 50, 75, 100}.contains(p.toDouble()) ||
          !percentileValues.add(p.toDouble())) {
        res.errors.add(
          ValidationIssue(
            path: '$itemPath.p',
            message:
                'p musi byt unikatni hodnota mezi 0 a 100 a nesmi byt 0, 25, 50, 75 ani 100.',
            code: 'range',
          ),
        );
      }
      if (map['visible'] is! bool) {
        res.errors.add(
          ValidationIssue(
            path: '$itemPath.visible',
            message: 'visible musi byt bool.',
            code: 'type',
          ),
        );
      }
    }
  }
  final order = config['order'];
  if (order is! List) {
    res.errors.add(
      ValidationIssue(
        path: '$path.order',
        message: 'order musi byt pole.',
        code: 'type',
      ),
    );
  } else {
    final orderIds = <String>{};
    for (var i = 0; i < order.length; i++) {
      final item = order[i];
      final itemPath = '$path.order[$i]';
      if (item is! Map) {
        res.errors.add(
          ValidationIssue(
            path: itemPath,
            message: 'Polozka poradi musi byt objekt.',
            code: 'type',
          ),
        );
        continue;
      }
      final map = Map<String, dynamic>.from(item);
      final kind = map['kind'];
      final id = map['id'];
      final valid =
          id is String &&
          ((kind == 'fixed' && _statsItemIds.contains(id)) ||
              (kind == 'percentile' && percentileIds.contains(id)));
      if (!valid || !orderIds.add('$kind:$id')) {
        res.errors.add(
          ValidationIssue(
            path: itemPath,
            message: 'Neplatna nebo duplicitni polozka poradi.',
            code: 'enum',
          ),
        );
      }
    }
  }
}

void _collectUnknownKeys(Map<String, dynamic> data, ValidationResult res) {
  for (final k in data.keys) {
    if (!_knownRootKeys.contains(k)) {
      res.warnings.add(
        ValidationIssue(
          path: k,
          message: "Neznamy klic '$k' na rootu, ignoruje se.",
          code: 'unknownKey',
        ),
      );
    }
  }
  final comp = data['calculatorCompatibility'];
  if (comp is Map) {
    for (final k in comp.keys) {
      if (!_knownCompatKeys.contains(k.toString())) {
        res.warnings.add(
          ValidationIssue(
            path: 'calculatorCompatibility.$k',
            message: "Neznamy klic '$k' v calculatorCompatibility.",
            code: 'unknownKey',
          ),
        );
      }
    }
  }
  final profiles = data['profiles'];
  if (profiles is List) {
    for (int i = 0; i < profiles.length; i++) {
      final p = profiles[i];
      if (p is! Map) continue;
      for (final k in p.keys) {
        if (!_knownProfileKeys.contains(k.toString())) {
          res.warnings.add(
            ValidationIssue(
              path: 'profiles[$i].$k',
              message: "Neznamy klic '$k' v profilu.",
              code: 'unknownKey',
            ),
          );
        }
      }
      final settings = p['settings'];
      if (settings is Map) {
        for (final k in settings.keys) {
          if (!_knownSettingsKeys.contains(k.toString())) {
            res.warnings.add(
              ValidationIssue(
                path: 'profiles[$i].settings.$k',
                message: "Neznamy klic '$k' v settings, ignoruje se.",
                code: 'unknownKey',
              ),
            );
          }
        }
        final voice = settings['ttsVoice'];
        if (voice is Map) {
          for (final k in voice.keys) {
            if (!{'name', 'locale'}.contains(k.toString())) {
              res.warnings.add(
                ValidationIssue(
                  path: 'profiles[$i].settings.ttsVoice.$k',
                  message: "Neznamy klic '$k' v ttsVoice.",
                  code: 'unknownKey',
                ),
              );
            }
          }
        }
      }
    }
  }
  final gs = data['globalSettings'];
  if (gs is Map) {
    for (final k in gs.keys) {
      if (!_knownGlobalKeys.contains(k.toString())) {
        res.warnings.add(
          ValidationIssue(
            path: 'globalSettings.$k',
            message: "Neznamy klic '$k' v globalSettings.",
            code: 'unknownKey',
          ),
        );
      }
    }
    final cur = gs['currency'];
    if (cur is Map) {
      for (final k in cur.keys) {
        if (!_knownCurrencyKeys.contains(k.toString())) {
          res.warnings.add(
            ValidationIssue(
              path: 'globalSettings.currency.$k',
              message: "Neznamy klic '$k' v currency.",
              code: 'unknownKey',
            ),
          );
        }
      }
    }
    final dev = gs['devMode'];
    if (dev is Map) {
      for (final k in dev.keys) {
        if (!_knownDevModeKeys.contains(k.toString())) {
          res.warnings.add(
            ValidationIssue(
              path: 'globalSettings.devMode.$k',
              message: "Neznamy klic '$k' v devMode.",
              code: 'unknownKey',
            ),
          );
        }
      }
    }
  }
}

const int maxConfigFileBytes = 1024 * 1024; // 1 MiB
const int maxProfilesCount = 50;
const int maxIdentifierLength = 128;
const int maxNameLength = 200;
const int maxJsonDepth = 16;

bool _exceedsMaxDepth(dynamic node, int maxDepth, [int currentDepth = 0]) {
  if (currentDepth > maxDepth) return true;
  if (node is Map) {
    for (final value in node.values) {
      if (_exceedsMaxDepth(value, maxDepth, currentDepth + 1)) return true;
    }
  } else if (node is List) {
    for (final item in node) {
      if (_exceedsMaxDepth(item, maxDepth, currentDepth + 1)) return true;
    }
  }
  return false;
}

ValidationResult validateContract(dynamic data) {
  final result = ValidationResult();
  if (data is! Map) {
    result.errors.add(
      ValidationIssue(path: '', message: 'Root musi byt objekt.', code: 'type'),
    );
    return result;
  }
  if (_exceedsMaxDepth(data, maxJsonDepth)) {
    result.errors.add(
      ValidationIssue(
        path: '',
        message: 'Konfigurace prekracuje maximalni povolenou hloubku vnoreni ($maxJsonDepth).',
        code: 'max_depth',
      ),
    );
    return result;
  }
  final map = Map<String, dynamic>.from(data as Map);
  final activeProfileId = map['activeProfileId'];
  if (activeProfileId is String && activeProfileId.length > maxIdentifierLength) {
    result.errors.add(
      ValidationIssue(
        path: 'activeProfileId',
        message: 'activeProfileId prekracuje maximalni delku ($maxIdentifierLength).',
        code: 'max_length',
      ),
    );
  }
  final profilesRaw = map['profiles'];
  if (profilesRaw is List) {
    if (profilesRaw.length > maxProfilesCount) {
      result.errors.add(
        ValidationIssue(
          path: 'profiles',
          message: 'Pocet profilu (${profilesRaw.length}) prekracuje limit ($maxProfilesCount).',
          code: 'max_items',
        ),
      );
    }
    for (var i = 0; i < profilesRaw.length; i++) {
      final p = profilesRaw[i];
      if (p is Map) {
        final id = p['id'];
        if (id is String && id.length > maxIdentifierLength) {
          result.errors.add(
            ValidationIssue(
              path: 'profiles[$i].id',
              message: 'ID profilu prekracuje maximalni delku ($maxIdentifierLength).',
              code: 'max_length',
            ),
          );
        }
        final name = p['name'];
        if (name is String && name.length > maxNameLength) {
          result.errors.add(
            ValidationIssue(
              path: 'profiles[$i].name',
              message: 'Nazev profilu prekracuje maximalni delku ($maxNameLength).',
              code: 'max_length',
            ),
          );
        }
      }
    }
  }
  // schemaVersion
  final sv = map['schemaVersion'];
  if (sv == null) {
    result.errors.add(
      ValidationIssue(
        path: 'schemaVersion',
        message: 'Chybi schemaVersion.',
        code: 'required',
      ),
    );
    return result;
  }
  if (sv is! int) {
    result.errors.add(
      ValidationIssue(
        path: 'schemaVersion',
        message: 'schemaVersion musi byt integer.',
        code: 'type',
      ),
    );
    return result;
  }
  if (sv != 1 && sv != 2 && sv != 3) {
    if (sv > 1) {
      result.errors.add(
        ValidationIssue(
          path: 'schemaVersion',
          message:
              'Nepodporovana budouci verze schemaVersion=$sv (podporovane jsou 1, 2 a 3). Aktualizujte kalkulacku.',
          code: 'futureVersion',
        ),
      );
    } else {
      result.errors.add(
        ValidationIssue(
          path: 'schemaVersion',
          message:
              'Nepodporovana stara verze schemaVersion=$sv (podporovane jsou 1, 2 a 3).',
          code: 'unsupportedVersion',
        ),
      );
    }
    return result;
  }
  // required keys
  for (final k in [
    if (sv >= 3) 'activeProfileId',
    'profiles',
    'globalSettings',
  ]) {
    if (!map.containsKey(k)) {
      result.errors.add(
        ValidationIssue(
          path: k,
          message: 'Chybi povinne pole $k.',
          code: 'required',
        ),
      );
    }
  }
  // profiles
  final profiles = map['profiles'];
  if (profiles != null) {
    if (profiles is! List) {
      result.errors.add(
        ValidationIssue(
          path: 'profiles',
          message: 'profiles musi byt pole.',
          code: 'type',
        ),
      );
    } else {
      if (profiles.isEmpty) {
        result.errors.add(
          ValidationIssue(
            path: 'profiles',
            message: 'profiles nesmi byt prazdne.',
            code: 'minItems',
          ),
        );
      }
      for (int i = 0; i < profiles.length; i++) {
        final p = profiles[i];
        if (p is! Map) {
          result.errors.add(
            ValidationIssue(
              path: 'profiles[$i]',
              message: 'profil musi byt objekt.',
              code: 'type',
            ),
          );
          continue;
        }
        final pm = Map<String, dynamic>.from(p as Map);
        for (final rk in ['id', 'name', 'isBuiltIn', 'settings']) {
          if (!pm.containsKey(rk))
            result.errors.add(
              ValidationIssue(
                path: 'profiles[$i].$rk',
                message: 'Chybi $rk',
                code: 'required',
              ),
            );
        }
        final id = pm['id'];
        if (id is! String || id.isEmpty)
          result.errors.add(
            ValidationIssue(
              path: 'profiles[$i].id',
              message: 'id musi byt neprazdny string.',
              code: 'type',
            ),
          );
        final name = pm['name'];
        if (name is! String || name.isEmpty)
          result.errors.add(
            ValidationIssue(
              path: 'profiles[$i].name',
              message: 'name musi byt neprazdny string.',
              code: 'type',
            ),
          );
        if (pm['isBuiltIn'] is! bool)
          result.errors.add(
            ValidationIssue(
              path: 'profiles[$i].isBuiltIn',
              message: 'isBuiltIn musi byt bool.',
              code: 'type',
            ),
          );
        final settings = pm['settings'];
        if (settings is! Map) {
          result.errors.add(
            ValidationIssue(
              path: 'profiles[$i].settings',
              message: 'settings musi byt objekt.',
              code: 'type',
            ),
          );
        } else {
          _validateSettings(
            Map<String, dynamic>.from(settings as Map),
            'profiles[$i].settings',
            result,
            sv,
          );
        }
      }
      // unique ids
      final ids = profiles
          .whereType<Map>()
          .map((e) => e['id'])
          .whereType<String>()
          .toList();
      if (ids.length != ids.toSet().length) {
        result.errors.add(
          ValidationIssue(
            path: 'profiles',
            message: 'ID profilu musi byt unikatni.',
            code: 'unique',
          ),
        );
      }
      for (int i = 0; i < profiles.length; i++) {
        final p = profiles[i];
        if (p is Map && p['isBuiltIn'] == true) {
          final pid = p['id'];
          if (pid != 'standard' && pid != 'blind' && pid != 'lowvision') {
            result.errors.add(
              ValidationIssue(
                path: 'profiles[$i].isBuiltIn',
                message:
                    'isBuiltIn=true povoleno pouze pro standard/blind/lowvision.',
                code: 'enum',
              ),
            );
          }
        }
      }
      final active = map['activeProfileId'];
      if (sv >= 3 && active is String && !ids.contains(active)) {
        result.errors.add(
          ValidationIssue(
            path: 'activeProfileId',
            message: "activeProfileId '$active' neexistuje v profiles.",
            code: 'existence',
          ),
        );
      }
    }
  }
  final gs = map['globalSettings'];
  if (gs is Map) {
    _validateGlobalSettings(Map<String, dynamic>.from(gs as Map), result, sv);
  } else if (gs != null) {
    result.errors.add(
      ValidationIssue(
        path: 'globalSettings',
        message: 'globalSettings musi byt objekt.',
        code: 'type',
      ),
    );
  }
  final comp = map['calculatorCompatibility'];
  if (comp is Map) {
    final mv = (comp as Map)['minVersion'];
    if (mv is String && !_isVersionString(mv)) {
      result.errors.add(
        ValidationIssue(
          path: 'calculatorCompatibility.minVersion',
          message: "Neplatny format verze '$mv'.",
          code: 'format',
        ),
      );
    }
  }
  _collectUnknownKeys(map, result);
  return result;
}

void _validateSettings(
  Map<String, dynamic> s,
  String path,
  ValidationResult res,
  int schemaVersion,
) {
  final requiredKeys = [
    'accessibilityType',
    'fontSizeMultiplier',
    'dialogFontScale',
    'dotMatrixZoom',
    'resultZoom',
    'thousandGroupGap',
    'dialogSize',
    'useSixteenSegment',
    'usePeriodicNotation',
    'announceExpression',
    'readStatsMemoryValues',
    'autoReadStatsSummary',
    'showStatsNavigationHint',
    'alignInputLeft',
    'overlineThickness',
    'overlineHeight',
  ];
  if (schemaVersion < 3) {
    requiredKeys.addAll([
      'screenReaderMode',
      'speechRate',
      'speechVolume',
      'ttsEnabled',
    ]);
  }
  for (final k in requiredKeys) {
    if (!s.containsKey(k))
      res.errors.add(
        ValidationIssue(
          path: '$path.$k',
          message: 'Chybi $k',
          code: 'required',
        ),
      );
  }
  void checkEnum(String key, Set<String> allowed) {
    final v = s[key];
    if (v != null && !allowed.contains(v)) {
      res.errors.add(
        ValidationIssue(
          path: '$path.$key',
          message: "$key musi byt jedno z ${allowed.join(', ')}",
          code: 'enum',
        ),
      );
    }
  }

  checkEnum('accessibilityType', {'none', 'blind', 'visuallyImpaired'});
  if (schemaVersion < 3) {
    checkEnum('screenReaderMode', {'auto', 'on', 'off'});
  }
  checkEnum('thousandGroupGap', {'small', 'medium', 'large'});
  checkEnum('dialogSize', {'compact', 'wide', 'fullscreen'});
  // Volitelný klíč (starší exporty ho nemají) — neznámá hodnota je chyba,
  // chybějící klíč znamená segment (řeší _resultDisplayModeFromString).
  if (schemaVersion < 3) {
    checkEnum('resultDisplayMode', {'segment', 'text', 'auto'});
  } else {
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
      'showIntermediateStepsAutomatically',
    ]) {
      if (s.containsKey(key)) {
        res.errors.add(
          ValidationIssue(
            path: '$path.$key',
            message: '$key je v kontraktu v3 globální nastavení.',
            code: 'profileGlobalSetting',
          ),
        );
      }
    }
  }
  if (s['inverseFormatPreference'] != null &&
      s['inverseFormatPreference'] != 'dms' &&
      s['inverseFormatPreference'] != 'decimal') {
    res.errors.add(
      ValidationIssue(
        path: '$path.inverseFormatPreference',
        message: 'inverseFormatPreference musi byt dms/decimal/null',
        code: 'enum',
      ),
    );
  }
  void checkRange(String key, double min, double max) {
    final v = s[key];
    if (v is num) {
      final d = v.toDouble();
      if (d < min || d > max)
        res.errors.add(
          ValidationIssue(
            path: '$path.$key',
            message: '$key mimo rozsah $min..$max',
            code: 'range',
          ),
        );
    } else if (v != null) {
      res.errors.add(
        ValidationIssue(
          path: '$path.$key',
          message: '$key musi byt cislo.',
          code: 'type',
        ),
      );
    }
  }

  checkRange('fontSizeMultiplier', 0.7, 2.5);
  checkRange('dialogFontScale', 0.5, 5.0);
  checkRange('dotMatrixZoom', 0.5, 5.0);
  checkRange('resultZoom', 0.5, 5.0);
  checkRange('overlineThickness', 0.8, 4.0);
  checkRange('overlineHeight', 0.5, 2.0);
  if (schemaVersion < 3) {
    checkRange('speechRate', 0.1, 1.0);
    checkRange('speechVolume', 0.0, 1.0);
  }
  for (final k in [
    'useSixteenSegment',
    'usePeriodicNotation',
    'announceExpression',
    'readStatsMemoryValues',
    'autoReadStatsSummary',
    'showStatsNavigationHint',
    'alignInputLeft',
  ]) {
    if (s.containsKey(k) && s[k] is! bool)
      res.errors.add(
        ValidationIssue(
          path: '$path.$k',
          message: '$k musi byt bool.',
          code: 'type',
        ),
      );
  }
  if (schemaVersion < 3 &&
      s.containsKey('ttsEnabled') &&
      s['ttsEnabled'] is! bool) {
    res.errors.add(
      ValidationIssue(
        path: '$path.ttsEnabled',
        message: 'ttsEnabled musi byt bool.',
        code: 'type',
      ),
    );
  }
  final ttsVoice = schemaVersion < 3 ? s['ttsVoice'] : null;
  if (ttsVoice != null && ttsVoice is! Map) {
    res.errors.add(
      ValidationIssue(
        path: '$path.ttsVoice',
        message: 'ttsVoice musi byt objekt nebo null.',
        code: 'type',
      ),
    );
  } else if (ttsVoice is Map) {
    final m = Map<String, dynamic>.from(ttsVoice as Map);
    if (!m.containsKey('name') || !m.containsKey('locale'))
      res.errors.add(
        ValidationIssue(
          path: '$path.ttsVoice',
          message: 'ttsVoice musi mit name+locale.',
          code: 'required',
        ),
      );
    if (m['name'] is! String || (m['name'] as String).isEmpty)
      res.errors.add(
        ValidationIssue(
          path: '$path.ttsVoice.name',
          message: 'name musi byt neprazdny string.',
          code: 'type',
        ),
      );
    if (m['locale'] is! String || (m['locale'] as String).isEmpty)
      res.errors.add(
        ValidationIssue(
          path: '$path.ttsVoice.locale',
          message: 'locale musi byt neprazdny string.',
          code: 'type',
        ),
      );
  }
  if (schemaVersion < 3 && s['ttsEngine'] != null && s['ttsEngine'] is! String)
    res.errors.add(
      ValidationIssue(
        path: '$path.ttsEngine',
        message: 'ttsEngine musi byt string/null.',
        code: 'type',
      ),
    );
  if (schemaVersion < 3 &&
      s['ttsVoiceName'] != null &&
      s['ttsVoiceName'] is! String)
    res.errors.add(
      ValidationIssue(
        path: '$path.ttsVoiceName',
        message: 'ttsVoiceName musi byt string/null.',
        code: 'type',
      ),
    );
}

void _validateGlobalSettings(
  Map<String, dynamic> gs,
  ValidationResult res,
  int schemaVersion,
) {
  for (final k in [
    'themeMode',
    'isDegreeMode',
    'defaultMode',
    'statsSummaryOrder',
    'statsComputedOrder',
    'currency',
    'devMode',
  ]) {
    if (!gs.containsKey(k))
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.$k',
          message: 'Chybi $k',
          code: 'required',
        ),
      );
  }
  if (schemaVersion >= 3) {
    for (final k in [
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
      if (!gs.containsKey(k)) {
        res.errors.add(
          ValidationIssue(
            path: 'globalSettings.$k',
            message: 'Chybi $k',
            code: 'required',
          ),
        );
      }
    }
    if (!{'auto', 'on', 'off'}.contains(gs['screenReaderMode'])) {
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.screenReaderMode',
          message: 'screenReaderMode musi byt auto/on/off',
          code: 'enum',
        ),
      );
    }
    for (final key in [
      'ttsEnabled',
      'announceFractionAvailability',
      'showIntermediateStepsAutomatically',
    ]) {
      if (gs[key] is! bool) {
        res.errors.add(
          ValidationIssue(
            path: 'globalSettings.$key',
            message: '$key musi byt bool',
            code: 'type',
          ),
        );
      }
    }
    for (final (key, min, max) in [
      ('speechRate', 0.1, 1.0),
      ('speechVolume', 0.0, 1.0),
    ]) {
      final value = gs[key];
      if (value is! num ||
          !value.toDouble().isFinite ||
          value < min ||
          value > max) {
        res.errors.add(
          ValidationIssue(
            path: 'globalSettings.$key',
            message: '$key musi být číslo v rozsahu $min..$max',
            code: 'range',
          ),
        );
      }
    }
    if (gs['ttsEngine'] != null && gs['ttsEngine'] is! String) {
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.ttsEngine',
          message: 'ttsEngine musí být string/null',
          code: 'type',
        ),
      );
    }
    if (gs['ttsVoiceName'] != null && gs['ttsVoiceName'] is! String) {
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.ttsVoiceName',
          message: 'ttsVoiceName musí být string/null',
          code: 'type',
        ),
      );
    }
    final voice = gs['ttsVoice'];
    if (voice != null) {
      if (voice is! Map ||
          voice['name'] is! String ||
          (voice['name'] as String).isEmpty ||
          voice['locale'] is! String ||
          (voice['locale'] as String).isEmpty) {
        res.errors.add(
          ValidationIssue(
            path: 'globalSettings.ttsVoice',
            message: 'ttsVoice musí být null nebo objekt {name, locale}',
            code: 'type',
          ),
        );
      }
    }
    final displayMode = gs['resultDisplayMode'];
    if (!{'segment', 'text', 'auto'}.contains(displayMode)) {
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.resultDisplayMode',
          message: 'resultDisplayMode musí být segment/text/auto',
          code: 'enum',
        ),
      );
    }
  }
  final tm = gs['themeMode'];
  if (tm != null && tm != 'light' && tm != 'dark')
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.themeMode',
        message: 'themeMode musi byt light/dark',
        code: 'enum',
      ),
    );
  if (gs['isDegreeMode'] != null && gs['isDegreeMode'] is! bool)
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.isDegreeMode',
        message: 'isDegreeMode musi byt bool',
        code: 'type',
      ),
    );
  final dm = gs['defaultMode'];
  if (dm != null &&
      !{
        'basic',
        'scientific',
        'statistics',
        'electrician',
        'unitConversion',
        'time',
        'currency',
        'financial',
      }.contains(dm)) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.defaultMode',
        message: 'defaultMode neplatny enum',
        code: 'enum',
      ),
    );
  }
  final electricianCalculation = gs['defaultElectricianCalculation'];
  if (gs.containsKey('defaultElectricianCalculation') &&
      (electricianCalculation is! String ||
          !{
            'voltage',
            'current',
            'resistance',
            'power',
            'acPower',
            'reactanceCapacitive',
            'reactanceInductive',
          }.contains(electricianCalculation))) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.defaultElectricianCalculation',
        message: 'defaultElectricianCalculation neplatny enum',
        code: 'enum',
      ),
    );
  }
  // Volitelné pro staré exporty (fallback řeší parseContract).
  final grdm = gs['resultDisplayMode'];
  if (grdm != null && !{'segment', 'text', 'auto'}.contains(grdm)) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.resultDisplayMode',
        message: 'resultDisplayMode musi byt jedno z segment, text, auto',
        code: 'enum',
      ),
    );
  }
  final grnp = gs['resultNotationPreference'];
  if (grnp != null && !{'decimal', 'fraction'}.contains(grnp)) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.resultNotationPreference',
        message: 'resultNotationPreference musi byt jedno z decimal, fraction',
        code: 'enum',
      ),
    );
  }
  final hef = gs['historyExactFormat'];
  if (hef != null && !{'numeric', 'exact'}.contains(hef)) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.historyExactFormat',
        message: 'historyExactFormat musi byt jedno z numeric, exact',
        code: 'enum',
      ),
    );
  }
  if (gs['announceFractionAvailability'] != null &&
      gs['announceFractionAvailability'] is! bool) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.announceFractionAvailability',
        message: 'announceFractionAvailability musi byt bool',
        code: 'type',
      ),
    );
  }
  final order = gs['statsSummaryOrder'];
  if (order is List) {
    if (order.length != 3)
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.statsSummaryOrder',
          message: 'statsSummaryOrder musi mit 3 polozky',
          code: 'length',
        ),
      );
    final allowed = {'header', 'dataValues', 'computed'};
    for (int i = 0; i < order.length; i++)
      if (!allowed.contains(order[i]))
        res.errors.add(
          ValidationIssue(
            path: 'globalSettings.statsSummaryOrder[$i]',
            message: 'neplatna hodnota',
            code: 'enum',
          ),
        );
    if (order.toSet().length != order.length)
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.statsSummaryOrder',
          message: 'musi obsahovat unikatni hodnoty',
          code: 'unique',
        ),
      );
  } else if (order != null) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.statsSummaryOrder',
        message: 'musi byt pole',
        code: 'type',
      ),
    );
  }
  final corder = gs['statsComputedOrder'];
  if (corder is List) {
    final legacyAllowed = {
      'mean',
      'sum',
      'variance',
      'sd',
      'median',
      'min',
      'max',
      'mode',
      'cv',
      'wmean',
      'wvar',
      'wsd',
      'wcv',
    };
    final v2Allowed = _statsItemIds;
    final allowed = schemaVersion == 1 ? legacyAllowed : v2Allowed;
    if (schemaVersion == 1
        ? corder.length < 10 || corder.length > 13
        : corder.isEmpty || corder.length > v2Allowed.length)
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.statsComputedOrder',
          message: schemaVersion == 1
              ? 'musi mit 10 az 13 polozek'
              : 'musi obsahovat 1 az ${v2Allowed.length} polozek',
          code: 'length',
        ),
      );
    for (int i = 0; i < corder.length; i++)
      if (!allowed.contains(corder[i]))
        res.errors.add(
          ValidationIssue(
            path: 'globalSettings.statsComputedOrder[$i]',
            message: 'neplatna hodnota',
            code: 'enum',
          ),
        );
    if (corder.toSet().length != corder.length)
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.statsComputedOrder',
          message: 'musi obsahovat unikatni hodnoty',
          code: 'unique',
        ),
      );
  } else if (corder != null) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.statsComputedOrder',
        message: 'musi byt pole',
        code: 'type',
      ),
    );
  }
  if (schemaVersion == 2) {
    if (!gs.containsKey('statsDisplayConfig')) {
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.statsDisplayConfig',
          message: 'Chybi statsDisplayConfig pro schemaVersion 2.',
          code: 'required',
        ),
      );
    } else {
      _validateStatsDisplayConfig(gs['statsDisplayConfig'], res);
    }
  }
  final cur = gs['currency'];
  if (cur is Map) {
    if (!cur.containsKey('from') || !cur.containsKey('to'))
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.currency',
          message: 'currency musi mit from+to',
          code: 'required',
        ),
      );
    if (cur['from'] is! String || (cur['from'] as String).isEmpty)
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.currency.from',
          message: 'from musi byt neprazdny string',
          code: 'type',
        ),
      );
    if (cur['to'] is! String || (cur['to'] as String).isEmpty)
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.currency.to',
          message: 'to musi byt neprazdny string',
          code: 'type',
        ),
      );
  } else if (cur != null) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.currency',
        message: 'currency musi byt objekt',
        code: 'type',
      ),
    );
  }
  final dev = gs['devMode'];
  if (dev is Map) {
    final dm2 = Map<String, dynamic>.from(dev as Map);
    if (dm2['enabled'] is! bool)
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.devMode.enabled',
          message: 'enabled musi byt bool',
          code: 'type',
        ),
      );
    if (dm2['autoDiagnostic'] is! bool)
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.devMode.autoDiagnostic',
          message: 'autoDiagnostic musi byt bool',
          code: 'type',
        ),
      );
    if (dm2['diagnosticDurationMs'] is! int)
      res.errors.add(
        ValidationIssue(
          path: 'globalSettings.devMode.diagnosticDurationMs',
          message: 'diagnosticDurationMs musi byt int',
          code: 'type',
        ),
      );
    else {
      final v = dm2['diagnosticDurationMs'] as int;
      if (v < 200 || v > 3000)
        res.errors.add(
          ValidationIssue(
            path: 'globalSettings.devMode.diagnosticDurationMs',
            message: 'mimo rozsah 200..3000',
            code: 'range',
          ),
        );
    }
    if (dm2.containsKey('pinCode') && dm2['pinCode'] != null) {
      if (dm2['pinCode'] is! String ||
          !RegExp(r'^\d{4}$').hasMatch(dm2['pinCode'] as String)) {
        res.errors.add(
          ValidationIssue(
            path: 'globalSettings.devMode.pinCode',
            message: 'pinCode musi byt 4 cislice',
            code: 'format',
          ),
        );
      }
    }
  } else if (dev != null) {
    res.errors.add(
      ValidationIssue(
        path: 'globalSettings.devMode',
        message: 'devMode musi byt objekt',
        code: 'type',
      ),
    );
  }
}
