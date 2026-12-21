/// Testy exportu/importu zálohy (`lib/backup_archive.dart`).
///
/// Pokrývá:
/// * allowlist klíčů (export i import),
/// * roundtrip export → parse,
/// * ochrany proti ZIP bombě, path traversal, duplicitám a cizím vstupům,
/// * transakčnost obnovy (rollback při selhání),
/// * zpětnou kompatibilitu se starým JSON exportem,
/// * pokrytí všech klíčů `SharedPreferences` používaných v `lib/`.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mluvici_kalkulacka/backup_archive.dart';

/// Matcher: výjimka [BackupException] s daným [BackupErrorKind].
///
/// Záměrně vrací `throwsA(...)` – volá se vždycky jako
/// `expect(() => …, _kind(...))`.
Matcher _kind(BackupErrorKind k) => throwsA(
  isA<BackupException>().having((e) => e.kind, 'kind', k),
);

/// ZIP se zadanými soubory (libovolnými názvy – protože jinak nevzniknou).
Uint8List _zipWith(Map<String, String> entries) {
  final archive = Archive();
  entries.forEach(
    (name, content) => archive.addFile(ArchiveFile.string(name, content)),
  );
  return ZipEncoder().encodeBytes(archive);
}

/// Správně vypadající manifest pro testy.
String _manifest([int formatVersion = kBackupFormatVersion]) =>
    jsonEncode({'formatVersion': formatVersion, 'createdAt': '2026-01-01'});

List<int> _u16(int v) => [v & 0xff, (v >> 8) & 0xff];

List<int> _u32(int v) =>
    [v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff];

/// Ručně sestavený ZIP přímo z bajtů.
///
/// Knihovna `Archive` duplicitní názvy tiše slučuje (platí poslední), takže
/// ZIP s dvěma `prefs.json` jinak než z bajtů nevznikne. Stejně tak tady
/// můžeme lhát v hlavičce.
Uint8List _rawZip(List<(String, List<int>)> entries) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  var offset = 0;

  for (final (name, data) in entries) {
    final nameBytes = utf8.encode(name);
    final crc = getCrc32(data);

    // Lokální hlavička (30 B + název + data)
    out.add(const [0x50, 0x4B, 0x03, 0x04]);
    out.add(_u16(20)); // version needed
    out.add(_u16(0)); // flags
    out.add(_u16(0)); // method = stored
    out.add(_u16(0)); // time
    out.add(_u16(0)); // date
    out.add(_u32(crc));
    out.add(_u32(data.length));
    out.add(_u32(data.length));
    out.add(_u16(nameBytes.length));
    out.add(_u16(0)); // extra length
    out.add(nameBytes);
    out.add(data);
    final localLength = nameBytes.length + data.length + 30;
    offset += localLength;

    // Centrální záznam (46 B + název)
    central.add(const [0x50, 0x4B, 0x01, 0x02]);
    central.add(_u16(20)); // version made by
    central.add(_u16(20)); // version needed
    central.add(_u16(0)); // flags
    central.add(_u16(0)); // method
    central.add(_u16(0)); // time
    central.add(_u16(0)); // date
    central.add(_u32(crc));
    central.add(_u32(data.length));
    central.add(_u32(data.length));
    central.add(_u16(nameBytes.length));
    central.add(_u16(0)); // extra length
    central.add(_u16(0)); // comment length
    central.add(_u16(0)); // disk number
    central.add(_u16(0)); // internal attrs
    central.add(_u32(0)); // external attrs
    central.add(_u32(offset - localLength));
    central.add(nameBytes);
  }

  final centralBytes = central.toBytes();
  out.add(centralBytes);

  // Konečný záznam EOCD (22 B)
  out.add(const [0x50, 0x4B, 0x05, 0x06]);
  out.add(_u16(0)); // disk
  out.add(_u16(0)); // disk s centrálním záznamem
  out.add(_u16(entries.length));
  out.add(_u16(entries.length));
  out.add(_u32(centralBytes.length));
  out.add(_u32(offset));
  out.add(_u16(0)); // comment length

  return out.toBytes();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('export', () {
    test('allowlist vynechá devPinCode a cizí klíče', () {
      final bytes = createBackupArchive(
        prefs: <String, Object?>{
          'themeMode': 2,
          'devPinCode': '1234',
          'ciziKlic': 'hodnota',
        },
        statsJson: null,
        createdAt: '2026-01-01T00:00:00.000Z',
        appVersion: '27.3.1',
      );

      final parsed = parseBackupArchive(bytes);
      expect(parsed.prefs.containsKey('devPinCode'), isFalse);
      expect(parsed.prefs.containsKey('ciziKlic'), isFalse);
      expect(parsed.prefs['themeMode'], 2);
      // Co exportér vynechal, je v manifestu (z archivu se to pochopitelně
      // nedozvíme – ten obsahuje jen povolené klíče).
      expect(
        parsed.manifest['ignoredPrefsKeys'],
        containsAll(<String>['devPinCode', 'ciziKlic']),
      );
      expect(parsed.manifest['appVersion'], '27.3.1');
      expect(parsed.manifest['formatVersion'], kBackupFormatVersion);
    });

    test('roundtrip: export → parse dá stejná data včetně statistik', () {
      const statsJson = '{"sets":[],"folders":[],"currentIndex":0}';
      final source = <String, Object?>{
        'themeMode': 1,
        'isDegreeMode': false,
        'currencyFrom': 'CZK',
        'history': <String>['1+1', '2*3'],
        'modeUsageCounts': '{"calc":5}',
      };

      final parsed = parseBackupArchive(
        createBackupArchive(
          prefs: source,
          statsJson: statsJson,
          createdAt: '2026-01-01T00:00:00.000Z',
        ),
      );

      expect(parsed.prefs, source);
      expect(parsed.statsJson, statsJson);
      expect(parsed.ignoredPrefsKeys, isEmpty);
      expect(parsed.manifest['hasStats'], isTrue);
    });

    test('statistiky nejsou v archivu, když se nedodají', () {
      final parsed = parseBackupArchive(
        createBackupArchive(
          prefs: {'themeMode': 0},
          statsJson: null,
          createdAt: '2026-01-01T00:00:00.000Z',
        ),
      );
      expect(parsed.statsJson, isNull);
      expect(parsed.manifest['hasStats'], isFalse);
    });
  });

  group('import – ochrany', () {
    test('odmítne vstup větší než limit', () {
      final tooBig = Uint8List(maxBackupArchiveBytes + 1);
      expect(
        () => parseBackupArchive(tooBig),
        _kind(BackupErrorKind.tooLarge),
      );
    });

    test('odmítne soubor, který není ZIP', () {
      expect(
        () => parseBackupArchive(utf8.encode('tohle určitě není archiv')),
        _kind(BackupErrorKind.notAnArchive),
      );
    });

    test('odmítne path traversal (../)', () {
      final bytes = _zipWith({
        'manifest.json': _manifest(),
        'prefs.json': '{}',
        '../../evil.json': 'x',
      });
      expect(
        () => parseBackupArchive(bytes),
        _kind(BackupErrorKind.unsafeEntryName),
      );
    });

    test('odmítne podadresář v názvu souboru', () {
      final bytes = _zipWith({
        'manifest.json': _manifest(),
        'sub/prefs.json': '{}',
      });
      expect(
        () => parseBackupArchive(bytes),
        _kind(BackupErrorKind.unsafeEntryName),
      );
    });

    test('odmítne absolutní cestu', () {
      final bytes = _zipWith({
        'manifest.json': _manifest(),
        '/etc/passwd': 'x',
      });
      expect(
        () => parseBackupArchive(bytes),
        _kind(BackupErrorKind.unsafeEntryName),
      );
    });

    test('odmítne duplicitní názvy souborů', () {
      // Jediný způsob, jak duplicitu vytvořit – ručně z bajtů.
      final bytes = _rawZip([
        ('manifest.json', utf8.encode(_manifest())),
        ('prefs.json', utf8.encode('{"themeMode":1}')),
        ('prefs.json', utf8.encode('{"themeMode":2}')),
      ]);
      expect(
        () => parseBackupArchive(bytes),
        _kind(BackupErrorKind.duplicateEntry),
      );
    });

    test('odmítne víc souborů než je limit', () {
      final entries = <String, String>{
        'manifest.json': _manifest(),
        for (var i = 0; i < 10; i++) 'extra$i.json': '{}',
      };
      expect(
        () => parseBackupArchive(_zipWith(entries)),
        _kind(BackupErrorKind.tooManyEntries),
      );
    });

    test('odmítne ZIP bombu (rozdbalená velikost nad limitem)', () {
      final bomb = _zipWith({
        'manifest.json': _manifest(),
        'prefs.json': ''.padRight(maxBackupUncompressedBytes + 1, 'a'),
      });
      expect(bomb.length, lessThan(maxBackupArchiveBytes));
      expect(
        () => parseBackupArchive(bomb),
        _kind(BackupErrorKind.uncompressedTooLarge),
      );
    });

    test('odmítne archiv bez manifestu', () {
      final bytes = _zipWith({'prefs.json': '{}'});
      expect(
        () => parseBackupArchive(bytes),
        _kind(BackupErrorKind.unsupportedFormat),
      );
    });

    test('odmítne novější verzi formátu', () {
      final bytes = _zipWith({
        'manifest.json': _manifest(kBackupFormatVersion + 1),
        'prefs.json': '{}',
      });
      expect(
        () => parseBackupArchive(bytes),
        _kind(BackupErrorKind.unsupportedFormat),
      );
    });

    test('odmítne poškozený JSON v manifestu', () {
      final bytes = _zipWith({
        'manifest.json': 'tohle není json {',
        'prefs.json': '{}',
      });
      expect(() => parseBackupArchive(bytes), _kind(BackupErrorKind.invalidJson));
    });

    test('odmítne manifest, který není objekt', () {
      final bytes = _zipWith({
        'manifest.json': '[1,2,3]',
        'prefs.json': '{}',
      });
      expect(() => parseBackupArchive(bytes), _kind(BackupErrorKind.invalidJson));
    });

    test('odmítne hodnotu nepřípustného typu', () {
      final bytes = _zipWith({
        'manifest.json': _manifest(),
        'prefs.json': '{"themeMode":{"prepinac":true}}',
      });
      expect(() => parseBackupArchive(bytes), _kind(BackupErrorKind.invalidValue));
    });

    test('odmítne seznam, který není seznam stringů', () {
      final bytes = _zipWith({
        'manifest.json': _manifest(),
        'prefs.json': '{"history":[1,2,3]}',
      });
      expect(() => parseBackupArchive(bytes), _kind(BackupErrorKind.invalidValue));
    });

    test('odmítne poškozený JSON v prefs.json', () {
      final bytes = _zipWith({
        'manifest.json': _manifest(),
        'prefs.json': '{"themeMode":',
      });
      expect(() => parseBackupArchive(bytes), _kind(BackupErrorKind.invalidJson));
    });
  });

  group('import – allowlist', () {
    test('cizí klíče se do obnovy nedostanou', () {
      final bytes = _zipWith({
        'manifest.json': _manifest(),
        'prefs.json': jsonEncode({
          'themeMode': 3,
          'devPinCode': '9999',
          'ciziKlic': 'x',
        }),
      });

      final parsed = parseBackupArchive(bytes);
      expect(parsed.prefs.containsKey('themeMode'), isTrue);
      expect(parsed.prefs.containsKey('devPinCode'), isFalse);
      expect(parsed.prefs.containsKey('ciziKlic'), isFalse);
      expect(
        parsed.ignoredPrefsKeys,
        containsAll(<String>['devPinCode', 'ciziKlic']),
      );
    });
  });

  group('obnova – transakčnost', () {
    test('zapíše povolené klíče', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{'themeMode': 0});
      final prefs = await SharedPreferences.getInstance();

      final backup = parseBackupArchive(
        _zipWith({
          'manifest.json': _manifest(),
          'prefs.json': jsonEncode({
            'themeMode': 3,
            'isDegreeMode': false,
            'globalSettingsV3':
                '{"defaultElectricianCalculation":"acPower"}',
          }),
        }),
      );
      final result = await restoreBackup(backup, prefs: prefs);

      expect(result.restoredKeys, 3);
      expect(prefs.getInt('themeMode'), 3);
      expect(prefs.getBool('isDegreeMode'), isFalse);
      expect(
        prefs.getString('globalSettingsV3'),
        '{"defaultElectricianCalculation":"acPower"}',
      );
      expect(result.ignoredKeys, isEmpty);
    });

    test('při selhání zápisu se data vrátí do původního stavu', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'themeMode': 0,
        'defaultMode': 1,
      });
      final prefs = await SharedPreferences.getInstance();

      final backup = parseBackupArchive(
        _zipWith({
          'manifest.json': _manifest(),
          'prefs.json': jsonEncode({'themeMode': 3, 'defaultMode': 7}),
          'stats_sets_v2.json': '{"sets":[],"folders":[],"currentIndex":0}',
        }),
      );

      // Adresář místo souboru – zápis statistik nutně selže a spustí rollback.
      final dir = await Directory.systemTemp.createTemp('backup_test');
      addTearDown(() => dir.delete(recursive: true));

      await expectLater(
        restoreBackup(backup, prefs: prefs, statsFile: File(dir.path)),
        _kind(BackupErrorKind.restoreFailed),
      );

      expect(prefs.getInt('themeMode'), 0, reason: 'rollback: themeMode');
      expect(prefs.getInt('defaultMode'), 1, reason: 'rollback: defaultMode');
    });

    test('bez statistik v záloze se původní soubor nezmění', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      final dir = await Directory.systemTemp.createTemp('backup_test');
      addTearDown(() => dir.delete(recursive: true));
      final statsFile = File('${dir.path}/stats_sets_v2.json');
      await statsFile.writeAsString('PUVODNI_OBSAH', flush: true);

      final backup = parseBackupArchive(
        _zipWith({
          'manifest.json': _manifest(),
          'prefs.json': '{"themeMode":1}',
        }),
      );
      final result = await restoreBackup(backup, prefs: prefs, statsFile: statsFile);

      expect(result.statsRestored, isFalse);
      expect(await statsFile.readAsString(), 'PUVODNI_OBSAH');
    });

    test('se statistikami v záloze se soubor přepíše', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      final dir = await Directory.systemTemp.createTemp('backup_test');
      addTearDown(() => dir.delete(recursive: true));
      final statsFile = File('${dir.path}/stats_sets_v2.json');
      await statsFile.writeAsString('PUVODNI_OBSAH', flush: true);

      const fresh = '{"sets":[],"folders":[],"currentIndex":0}';
      final backup = parseBackupArchive(
        _zipWith({
          'manifest.json': _manifest(),
          'prefs.json': '{}',
          'stats_sets_v2.json': fresh,
        }),
      );
      final result = await restoreBackup(backup, prefs: prefs, statsFile: statsFile);

      expect(result.statsRestored, isTrue);
      expect(await statsFile.readAsString(), fresh);
    });
  });

  group('zpětná kompatibilita – starý JSON export', () {
    test('rozezná ZIP a JSON', () {
      expect(isZipArchive(_zipWith({'a': 'b'})), isTrue);
      expect(isZipArchive(utf8.encode('{"themeMode":1}')), isFalse);
      expect(isZipArchive(utf8.encode('')), isFalse);
      expect(isZipArchive(const [0x50, 0x4B]), isFalse);
    });

    test('starý JSON prochází stejným allowlistem', () {
      final legacy = utf8.encode(
        jsonEncode({
          'themeMode': 2,
          'devPinCode': '1234',
          'ciziKlic': 'x',
        }),
      );

      final parsed = parseLegacyJsonBackup(legacy);
      expect(parsed.prefs['themeMode'], 2);
      expect(parsed.prefs.containsKey('devPinCode'), isFalse);
      expect(parsed.prefs.containsKey('ciziKlic'), isFalse);
      expect(
        parsed.ignoredPrefsKeys,
        containsAll(<String>['devPinCode', 'ciziKlic']),
      );
      expect(parsed.manifest['legacy'], isTrue);
      expect(parsed.statsJson, isNull);
    });

    test('starý JSON odmítne větší soubor než je limit', () {
      final huge = utf8.encode('x' * (maxBackupArchiveBytes + 1));
      expect(
        () => parseLegacyJsonBackup(huge),
        _kind(BackupErrorKind.tooLarge),
      );
    });

    test('starý JSON odmítne neplatný obsah', () {
      expect(
        () => parseLegacyJsonBackup(utf8.encode('[1,2,3]')),
        _kind(BackupErrorKind.invalidJson),
      );
      expect(
        () => parseLegacyJsonBackup(utf8.encode('není to json')),
        _kind(BackupErrorKind.invalidJson),
      );
      expect(
        () => parseLegacyJsonBackup(const [0xff, 0xfe, 0x00]),
        _kind(BackupErrorKind.notAnArchive),
      );
    });
  });

  group('pokrytí allowlistu', () {
    test(
      'každý klíč SharedPreferences v lib/ je povolený nebo výslovně zakázaný',
      () {
        final found = <String>{};
        final libDir = Directory('lib');
        expect(libDir.existsSync(), isTrue, reason: 'test musí běžet z kořene');

        for (final entity in libDir.listSync(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.dart')) continue;
          final src = entity.readAsStringSync();

          // prefs.setString('literal', …) a podobně
          final literal = RegExp(
            r"prefs\.(?:get|set|remove)[A-Za-z]*\(\s*'([A-Za-z0-9_]+)'",
          );
          for (final m in literal.allMatches(src)) {
            found.add(m.group(1)!);
          }

          // prefs.getSome(konstanta) – musíme dohledat definici konstanty
          final byIdent = RegExp(
            r"prefs\.(?:get|set|remove)[A-Za-z]*\(\s*([A-Za-z_][A-Za-z0-9_]*)\s*[,)]",
          );
          for (final m in byIdent.allMatches(src)) {
            final ident = m.group(1)!;
            if (ident == 'key' || ident == 'k') continue; // proměnná, ne klíč
            final def = RegExp(
              "(?:const\\s+)?(?:String\\s+)?${RegExp.escape(ident)}"
              r"\s*=\s*'([A-Za-z0-9_]+)'",
            ).firstMatch(src);
            if (def != null) found.add(def.group(1)!);
          }
        }

        expect(found, isNotEmpty, reason: 'regex nic nenašel – je špatný?');

        final uncovered = found
            .where(
              (k) =>
                  !kBackupAllowedPrefsKeys.contains(k) &&
                  !kBackupNeverExportPrefsKeys.contains(k),
            )
            .toList()
          ..sort();
        expect(
          uncovered,
          isEmpty,
          reason:
              'Tyhle klíče aplikace ukládá, ale allowlist je nezná. '
              'Rozhodni, jestli patří do zálohy (kBackupAllowedPrefsKeys) '
              'nebo nikdy (kBackupNeverExportPrefsKeys): $uncovered',
        );
      },
    );

    test('žádný klíč není zároveň povolený i zakázaný', () {
      final both = kBackupAllowedPrefsKeys
          .intersection(kBackupNeverExportPrefsKeys)
          .toList();
      expect(both, isEmpty);
    });

    test('devPinCode je výslovně zakázaný', () {
      expect(kBackupNeverExportPrefsKeys, contains('devPinCode'));
      expect(kBackupAllowedPrefsKeys, isNot(contains('devPinCode')));
    });
  });
}
