/// Export a import zálohy aplikace ve formátu ZIP.
///
/// Záloha je ZIP archiv se třemi soubory:
///
/// * `manifest.json` – metadaten (verze formátu, čas vytvoření, verze app),
/// * `prefs.json` – data `SharedPreferences`, **jen klíče z allowlistu**
///   [kBackupAllowedPrefsKeys],
/// * `stats_sets_v2.json` – statistické soubory z documents (volitelně).
///
/// JSON soubory se záměrně neberou přes `config_contract` – ten má vlastní
/// kontrakt a jiný účel. Tady jde o co nejúplnější přenos uživatelských dat.
///
/// ## Bezpečnostní vlastnosti (fail-closed)
///
/// Import je navržen tak, aby **nikdy nepřijal nebezpečný archiv**:
///
/// * limit velikosti vstupu i celkové rozbalené velikosti (ZIP bomba),
/// * jen povolené názvy souborů, žádné cesty (`..`, `/`, `\`) – path traversal,
/// * žádné duplicitní názvy souborů,
/// * jen klíče z allowlistu – cizí klíče se ignorují,
/// * jen přípustné typy hodnot (jinak chyba, ne tichý převod),
/// * podporovaná verze formátu (novější odmítnuta),
/// * zápis je transakční: při chybě se data vrátí do původního stavu.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// Limity
// ---------------------------------------------------------------------------

/// Verze formátu zálohy. Vyšší verzi stará aplikace odmítne.
const int kBackupFormatVersion = 1;

/// Maximální velikost vstupního ZIP souboru.
const int maxBackupArchiveBytes = 2 * 1024 * 1024; // 2 MiB

/// Maximální celková rozbalená velikost všech souborů v archivu.
///
/// Spolu s [maxBackupArchiveBytes] omezuje poměr komprimace, takže ZIP bomba
/// nemůže vyplnit paměť.
const int maxBackupUncompressedBytes = 8 * 1024 * 1024; // 8 MiB

/// Maximální počet souborů v archivu (my očekáváme tři).
const int maxBackupEntries = 8;

/// Názvy souborů povolené v archivu.
const String kBackupManifestEntry = 'manifest.json';
const String kBackupPrefsEntry = 'prefs.json';
const String kBackupStatsEntry = 'stats_sets_v2.json';

// ---------------------------------------------------------------------------
// Allowlist klíčů
// ---------------------------------------------------------------------------

/// Klíče `SharedPreferences`, které se do zálohy ukládají a z ní obnovují.
///
/// **Úmyslně vynechané klíče:**
///
/// * `devPinCode` – přístupový PIN, jde o tajemství; v záloze nesmí být
///   (po obnově se znovu nastaví v režimu vývojáře).
/// * jakékoli klíče, které aplikace používá, ale zde nejsou uvedeny –
///   při importu se přeskočí, při exportu se neuloží. Úplnost hlídá test
///   `test/backup_archive_test.dart`.
const Set<String> kBackupAllowedPrefsKeys = <String>{
  // Nastavení a přístupnost
  'themeMode',
  'globalSettingsV3',
  'globalSettingsMigratedV3',
  'accessibility_profiles_v2',
  'activeProfileId',
  'modeQuestionAsked',
  'accessibilityType',
  'screenReaderMode',
  // Výpočetní režim a formát
  'defaultMode',
  'isDegreeMode',
  'modeUsageCounts',
  'lastSuggestedMode',
  'resultDisplayMode',
  'announceFractionAvailability',
  'resultNotationPreference',
  'historyExactFormat',
  'quickAccessFunctions',
  'history',
  'memoryVariables',
  'memoryOccupied',
  'statsSummaryOrder',
  'statsComputedOrder',
  'statsDisplayConfig',
  // Měny
  'currencyRates',
  'currencyFrom',
  'currencyTo',
  'currencyLastUpdate',
  // Novinky
  'news_cache_json',
  'news_cache_timestamp',
  'lastSeenNewsVersion',
  // Statistiky (záložní uložení v prefs)
  'statsSets',
  'currentStatsSetIndex',
  'statsFolders',
  // Auto-import
  'autoImportUri',
  'autoImportEnabled',
  'autoImportLastHash',
  // Režim vývojáře (bez PINu)
  'devModeEnabled',
  'devAutoDiagnosticEnabled',
  'devDiagnosticDurationMs',
  // Jednorázové migrační markery – bez nich by se migrace po obnově
  // spustila znovu a přepsala by vrácené nastavení (třeba téma).
  'themeMigratedToDark_v780',
  'globalSettingsMigrationSnapshotV1',
  // Kontrakt (snímky pro čtečku)
  'config_contract_v1',
  'config_contract_v2',
  'config_contract_v3',
  // Průvodce nastavením
  'quickSetupCompleted',
};

/// Klíče, které se **nikdy** nesmí dostat do zálohy.
///
/// Na rozdíl od [kBackupAllowedPrefsKeys] (allowlist) je to výslovný
/// zakazovací seznam. Slouží k dokumentaci a k tomu, aby test
/// `test/backup_archive_test.dart` mohl ověřit, že **každý** klíč
/// používaný v `lib/` je buď povolený, nebo tady výslovně zakázaný –
/// nový klíč tak bez rozhodnutí neprojde.
const Set<String> kBackupNeverExportPrefsKeys = <String>{
  // Přístupový PIN do režimu vývojáře – tajemství, v záloze nesmí být.
  'devPinCode',
};

// ---------------------------------------------------------------------------
// Chyby
// ---------------------------------------------------------------------------

/// Důvod odmítnutí zálohy. Slouží pro výběr srozumitelné hlášky.
enum BackupErrorKind {
  /// Vstup je větší než [maxBackupArchiveBytes].
  tooLarge,

  /// Soubor není ZIP nebo je poškozený.
  notAnArchive,

  /// V archivu je víc souborů než [maxBackupEntries].
  tooManyEntries,

  /// Název souboru není v povolené sadě (včetně cest a traversal pokusů).
  unsafeEntryName,

  /// Stejný název souboru je v archivu dvakrát.
  duplicateEntry,

  /// Rozbalená velikost překročila [maxBackupUncompressedBytes].
  uncompressedTooLarge,

  /// Chybí `manifest.json` nebo má nepodporovanou verzi formátu.
  unsupportedFormat,

  /// Jeden ze souborů není validní JSON (nebo není objekt).
  invalidJson,

  /// Hodnota v `prefs.json` není přípustného typu.
  invalidValue,

  /// Zápis selhal a vrátil se zpět do původního stavu.
  restoreFailed,
}

/// Výjimka házená při odmítnutí nebo neúspěšné obnově zálohy.
class BackupException implements Exception {
  BackupException(this.kind, [this.detail]);

  final BackupErrorKind kind;

  /// Technický detail pro log (ne pro uživatele).
  final String? detail;

  @override
  String toString() => 'BackupException(${kind.name}: $detail)';
}

// ---------------------------------------------------------------------------
// Export
// ---------------------------------------------------------------------------

/// Sestaví ZIP archiv zálohy.
///
/// [prefs] je mapa klíč → hodnota z `SharedPreferences`; klíče mimo
/// [kBackupAllowedPrefsKeys] se vynechají (vrací se v [ignoredPrefsKeys]).
/// [statsJson] je obsah souboru `stats_sets_v2.json`, může být null.
Uint8List createBackupArchive({
  required Map<String, Object?> prefs,
  String? statsJson,
  required String createdAt,
  String? appVersion,
}) {
  final included = <String, Object?>{};
  final ignored = <String>[];
  for (final entry in prefs.entries) {
    if (kBackupAllowedPrefsKeys.contains(entry.key)) {
      included[entry.key] = entry.value;
    } else {
      ignored.add(entry.key);
    }
  }

  final manifest = <String, dynamic>{
    'formatVersion': kBackupFormatVersion,
    'createdAt': createdAt,
    if (appVersion != null && appVersion.isNotEmpty) 'appVersion': appVersion,
    'prefsCount': included.length,
    'ignoredPrefsKeys': ignored,
    'hasStats': statsJson != null,
  };

  final archive = Archive()
    ..addFile(
      ArchiveFile.string(kBackupManifestEntry, jsonEncode(manifest)),
    )
    ..addFile(
      ArchiveFile.string(
        kBackupPrefsEntry,
        const JsonEncoder.withIndent('  ').convert(included),
      ),
    );
  if (statsJson != null) {
    archive.addFile(ArchiveFile.string(kBackupStatsEntry, statsJson));
  }

  return ZipEncoder().encodeBytes(archive);
}

/// Klíče, které se při exportu přeskočily (nejsou v allowlistu).
///
/// Volá se po [createBackupArchive] nad stejnou vstupní mapou; odděleno
/// jen proto, aby se export nemusel volat dvakrát.
List<String> ignoredPrefsKeys(Map<String, Object?> prefs) => [
  for (final key in prefs.keys)
    if (!kBackupAllowedPrefsKeys.contains(key)) key,
];

// ---------------------------------------------------------------------------
// Import
// ---------------------------------------------------------------------------

/// Rozbalený a ověřený obsah zálohy.
class ParsedBackup {
  ParsedBackup({
    required this.manifest,
    required this.prefs,
    required this.ignoredPrefsKeys,
    required this.statsJson,
  });

  final Map<String, dynamic> manifest;

  /// Povolené klíče z `prefs.json` (již filtrované allowlistem).
  final Map<String, Object?> prefs;

  /// Klíče z `prefs.json`, které allowlist odmítl.
  final List<String> ignoredPrefsKeys;

  /// Obsah `stats_sets_v2.json`, null když v archivu není.
  final String? statsJson;
}

/// Rozbalí archiv a ověří všechna bezpečnostní pravidla.
///
/// Při jakémkoli problému hodí [BackupException] – žádné „skoro platné"
/// výsledky.
ParsedBackup parseBackupArchive(List<int> bytes) {
  if (bytes.length > maxBackupArchiveBytes) {
    throw BackupException(
      BackupErrorKind.tooLarge,
      'input=${bytes.length}B limit=${maxBackupArchiveBytes}B',
    );
  }

  final Archive archive;
  // Knihovna duplicitní názvy tiše slučuje (platí poslední), takže se jich
  // přes archive.files nedobereme. Callback ale dostane každý surový záznam,
  // takže duplicity zachytíme tady.
  final rawNames = <String>[];
  try {
    archive = ZipDecoder().decodeBytes(
      bytes,
      verify: true,
      throwOnError: true,
      callback: (entry) => rawNames.add(entry.name),
    );
  } on BackupException {
    rethrow;
  } catch (e) {
    throw BackupException(BackupErrorKind.notAnArchive, '$e');
  }

  // Počet kontrolujeme na surových záznamech – jinak by bomba s desítkami
  // tisíc vstupů prošla tím, že se jména slisí.
  if (rawNames.length > maxBackupEntries) {
    throw BackupException(
      BackupErrorKind.tooManyEntries,
      'count=${rawNames.length} limit=$maxBackupEntries',
    );
  }

  final seenRaw = <String>{};
  for (final name in rawNames) {
    if (!seenRaw.add(name)) {
      throw BackupException(BackupErrorKind.duplicateEntry, name);
    }
  }

  var totalUncompressed = 0;
  String? manifestJson;
  String? prefsJson;
  String? statsJson;

  for (final file in archive.files) {
    final name = file.name;

    // Názvy musí být přesně povolené – žádné cesty, žádné varianty.
    if (name != kBackupManifestEntry &&
        name != kBackupPrefsEntry &&
        name != kBackupStatsEntry) {
      throw BackupException(BackupErrorKind.unsafeEntryName, name);
    }
    // Deklarovaná velikost limituje i skutečnou dekomprimaci (knihovna
    // předává uncompressedSize jako maxOutputSize), takže tímhle kryjeme
    // i ZIP bombu s lživou hlavičkou.
    if (file.size > maxBackupUncompressedBytes) {
      throw BackupException(
        BackupErrorKind.uncompressedTooLarge,
        '$name=${file.size}B',
      );
    }
    totalUncompressed += file.size;
    if (totalUncompressed > maxBackupUncompressedBytes) {
      throw BackupException(
        BackupErrorKind.uncompressedTooLarge,
        'total=${totalUncompressed}B limit=$maxBackupUncompressedBytes',
      );
    }

    final String content;
    try {
      content = utf8.decode(file.content);
    } catch (e) {
      throw BackupException(BackupErrorKind.invalidJson, '$name: $e');
    }

    switch (name) {
      case kBackupManifestEntry:
        manifestJson = content;
      case kBackupPrefsEntry:
        prefsJson = content;
      case kBackupStatsEntry:
        statsJson = content;
    }
  }

  if (manifestJson == null) {
    throw BackupException(
      BackupErrorKind.unsupportedFormat,
      'chybí manifest.json',
    );
  }

  final manifest = _decodeObject(manifestJson, kBackupManifestEntry);
  final version = manifest['formatVersion'];
  if (version is! int || version < 1 || version > kBackupFormatVersion) {
    throw BackupException(
      BackupErrorKind.unsupportedFormat,
      'formatVersion=$version',
    );
  }

  final prefs = <String, Object?>{};
  final ignored = <String>[];
  if (prefsJson != null) {
    final decoded = _decodeObject(prefsJson, kBackupPrefsEntry);
    for (final entry in decoded.entries) {
      if (!kBackupAllowedPrefsKeys.contains(entry.key)) {
        // Cizí klíč se přeskočí, nezapíše se – ale je vidět v logu zálohy.
        ignored.add(entry.key);
        continue;
      }
      prefs[entry.key] = _coerceValue(entry.key, entry.value);
    }
  }

  // Statistiky musí být objekt (tvar čte `StatsStorage`), jinak je to
  // poškozený soubor.
  if (statsJson != null) {
    _decodeObject(statsJson, kBackupStatsEntry);
  }

  return ParsedBackup(
    manifest: manifest,
    prefs: prefs,
    ignoredPrefsKeys: ignored,
    statsJson: statsJson,
  );
}

/// Detekce ZIP archivu podle magických bajtů `PK\x03\x04`.
bool isZipArchive(List<int> bytes) =>
    bytes.length >= 4 &&
    bytes[0] == 0x50 &&
    bytes[1] == 0x4B &&
    (bytes[2] == 0x03 || bytes[2] == 0x05 || bytes[2] == 0x07) &&
    (bytes[3] == 0x04 || bytes[3] == 0x06 || bytes[3] == 0x08);

/// Rozbalí starý (před ZIP) export ve formátu jednoho JSON objektu.
///
/// Formát odpovídá exportu z dřívějších verzí: mapa klíč → hodnota
/// `SharedPreferences`. Prochází stejným allowlistem a stejnou kontrolou
/// typů jako ZIP import, takže i staré zálohy nepustí cizí klíče ani
/// `devPinCode`.
ParsedBackup parseLegacyJsonBackup(List<int> bytes) {
  if (bytes.length > maxBackupArchiveBytes) {
    throw BackupException(
      BackupErrorKind.tooLarge,
      'input=${bytes.length}B limit=${maxBackupArchiveBytes}B',
    );
  }

  final String content;
  try {
    content = utf8.decode(bytes);
  } catch (e) {
    throw BackupException(BackupErrorKind.notAnArchive, '$e');
  }

  final decoded = _decodeObject(content, 'legacy JSON');
  final prefs = <String, Object?>{};
  final ignored = <String>[];
  for (final entry in decoded.entries) {
    if (!kBackupAllowedPrefsKeys.contains(entry.key)) {
      ignored.add(entry.key);
      continue;
    }
    prefs[entry.key] = _coerceValue(entry.key, entry.value);
  }

  return ParsedBackup(
    manifest: <String, dynamic>{'formatVersion': 0, 'legacy': true},
    prefs: prefs,
    ignoredPrefsKeys: ignored,
    statsJson: null,
  );
}

Map<String, dynamic> _decodeObject(String json, String entryName) {  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } catch (e) {
    throw BackupException(BackupErrorKind.invalidJson, '$entryName: $e');
  }
  if (decoded is! Map<String, dynamic>) {
    throw BackupException(
      BackupErrorKind.invalidJson,
      '$entryName: není JSON objekt',
    );
  }
  return decoded;
}

/// Ověří, že hodnota odpovídá typu, který daný klíč v `SharedPreferences`
/// používá. Cokoli jiného je poškozený nebo nepovolený obsah.
Object? _coerceValue(String key, Object? value) {
  switch (value) {
    case null:
    case bool():
    case int():
    case double():
    case String():
      return value;
    case List():
      final items = <String>[];
      for (final item in value) {
        if (item is! String) {
          throw BackupException(
            BackupErrorKind.invalidValue,
            '$key: prvek seznamu není String (${item.runtimeType})',
          );
        }
        items.add(item);
      }
      return items;
    default:
      throw BackupException(
        BackupErrorKind.invalidValue,
        '$key: nepřípustný typ ${value.runtimeType}',
      );
  }
}

// ---------------------------------------------------------------------------
// Zápis s rollbackem
// ---------------------------------------------------------------------------

/// Výsledek obnovy zálohy.
class BackupRestoreResult {
  BackupRestoreResult({
    required this.restoredKeys,
    required this.ignoredKeys,
    required this.statsRestored,
  });

  /// Počet zapsaných klíčů.
  final int restoredKeys;

  /// Klíče odmítnuté allowlistem (nebyly zapsány).
  final List<String> ignoredKeys;

  /// Zda se přepsal soubor statistik.
  final bool statsRestored;
}

/// Zapíše data ze zálohy do aplikace.
///
/// **Transakčnost:** nejdřív se pořídí snapshot všech klíčů, které se mají
/// přepsat (a souboru statistik), teprve potom se zapisuje. Při jakékoli
/// chybě se všechny dotčené hodnoty vrátí do původního stavu – původní data
/// tedy zůstanou zachována i při selhání uprostřed zápisu.
Future<BackupRestoreResult> restoreBackup(
  ParsedBackup backup, {
  required SharedPreferences prefs,
  File? statsFile,
}) async {
  // --- Snapshot ----------------------------------------------------------
  final snapshot = <String, Object?>{};
  for (final key in backup.prefs.keys) {
    // null znamená „klíč doposud neexistoval" (viz _restoreSnapshot).
    snapshot[key] = prefs.get(key);
  }

  Uint8List? statsBackup;
  var statsExisted = false;
  if (statsFile != null && backup.statsJson != null) {
    statsExisted = await statsFile.exists();
    if (statsExisted) {
      statsBackup = await statsFile.readAsBytes();
    }
  }

  // --- Zápis -------------------------------------------------------------
  try {
    var written = 0;
    for (final entry in backup.prefs.entries) {
      final ok = await _setPref(prefs, entry.key, entry.value);
      if (!ok) {
        throw BackupException(
          BackupErrorKind.restoreFailed,
          'zapsání ${entry.key} selhalo',
        );
      }
      written++;
    }

    var statsWritten = false;
    if (statsFile != null && backup.statsJson != null) {
      await statsFile.writeAsString(backup.statsJson!, flush: true);
      statsWritten = true;
    }

    return BackupRestoreResult(
      restoredKeys: written,
      ignoredKeys: backup.ignoredPrefsKeys,
      statsRestored: statsWritten,
    );
  } catch (e) {
    // --- Rollback --------------------------------------------------------
    await _restoreSnapshot(prefs, snapshot);
    if (statsFile != null && statsBackup != null) {
      try {
        await statsFile.writeAsBytes(statsBackup, flush: true);
      } catch (_) {
        // Obnova souboru selhala – víc se dělat nedá, původní obsah je
        // stejně ztracený jen tehdy, kdyby zápis předtím proběhl.
      }
    } else if (statsFile != null && !statsExisted && backup.statsJson != null) {
      try {
        if (await statsFile.exists()) await statsFile.delete();
      } catch (_) {}
    }
    if (e is BackupException) rethrow;
    throw BackupException(BackupErrorKind.restoreFailed, '$e');
  }
}

Future<void> _restoreSnapshot(
  SharedPreferences prefs,
  Map<String, Object?> snapshot,
) async {
  for (final entry in snapshot.entries) {
    try {
      if (entry.value == null) {
        await prefs.remove(entry.key);
      } else {
        await _setPref(prefs, entry.key, entry.value);
      }
    } catch (_) {
      // Jednotlivý klíč se nepodařilo vrátit; pokračujeme, ať se vrátí
      // co nejvíc.
    }
  }
}

Future<bool> _setPref(SharedPreferences prefs, String key, Object? value) {
  switch (value) {
    case null:
      return prefs.remove(key);
    case bool():
      return prefs.setBool(key, value);
    case int():
      return prefs.setInt(key, value);
    case double():
      return prefs.setDouble(key, value);
    case String():
      return prefs.setString(key, value);
    case List():
      return prefs.setStringList(key, value.cast<String>());
    default:
      return Future.value(false);
  }
}
