import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:mluvici_kalkulacka/auto_import.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('readAutoImportFile', () {
    test(
      'auto-import reads the expected file and computes a stable hash',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'mluvici-auto-import-',
        );
        addTearDown(() => directory.delete(recursive: true));
        final file = File(
          '${directory.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v3.json',
        );
        await file.writeAsString(jsonEncode({'schemaVersion': 3}));

        final outcome = await readAutoImportFile(directory.path);
        expect(outcome.status, AutoImportStatus.success);
        expect(outcome.file, isNotNull);
        expect(outcome.file!.path, file.path);
        expect(outcome.file!.contract['schemaVersion'], 3);
        expect(outcome.file!.hash, hasLength(64));
        expect(validateAutoImportFile(outcome.file!).ok, isFalse);
      },
    );

    test('content URI is read through the Android SAF channel', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'readTreeFile');
        return utf8.encode(jsonEncode({'schemaVersion': 3}));
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.success);
      expect(outcome.file, isNotNull);
      expect(outcome.file!.contract['schemaVersion'], 3);
    });

    test('returns fileNotFound when local file does not exist', () async {
      final directory = await Directory.systemTemp.createTemp(
        'mluvici-auto-import-',
      );
      addTearDown(() => directory.delete(recursive: true));
      // Don't create the file
      final outcome = await readAutoImportFile(directory.path);
      expect(outcome.status, AutoImportStatus.fileNotFound);
      expect(outcome.file, isNull);
      expect(outcome.details, isNotNull);
    });

    test('returns invalidJson when file contains invalid JSON', () async {
      final directory = await Directory.systemTemp.createTemp(
        'mluvici-auto-import-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File(
        '${directory.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v3.json',
      );
      await file.writeAsString('not valid json');

      final outcome = await readAutoImportFile(directory.path);
      expect(outcome.status, AutoImportStatus.invalidJson);
      expect(outcome.file, isNull);
      expect(outcome.details, isNotNull);
    });

    test('returns invalidJson when JSON is not an object', () async {
      final directory = await Directory.systemTemp.createTemp(
        'mluvici-auto-import-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File(
        '${directory.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v3.json',
      );
      await file.writeAsString(jsonEncode(['not', 'an', 'object']));

      final outcome = await readAutoImportFile(directory.path);
      expect(outcome.status, AutoImportStatus.invalidJson);
      expect(outcome.file, isNull);
      expect(outcome.details, isNotNull);
    });

    test('returns fileNotFound when SAF channel returns null', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'readTreeFile');
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.fileNotFound);
      expect(outcome.file, isNull);
      expect(outcome.details, contains('No supported config file found'));
    });

    test('maps PlatformException with AUTO_IMPORT_ERROR and File not found to fileNotFound', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'AUTO_IMPORT_ERROR',
          message: 'File not found',
        );
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.fileNotFound);
      expect(outcome.file, isNull);
      expect(outcome.details, 'File not found');
    });

    test('maps PlatformException with AUTO_IMPORT_ERROR and Cannot read file to permissionDenied', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'AUTO_IMPORT_ERROR',
          message: 'Cannot read file',
        );
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.permissionDenied);
      expect(outcome.file, isNull);
      expect(outcome.details, 'Cannot read file');
    });

    test('maps generic PlatformException to failure', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'OTHER_ERROR',
          message: 'Something went wrong',
        );
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.failure);
      expect(outcome.file, isNull);
      expect(outcome.details, contains('Platform error'));
    });

    test('finds v3 config when v1, v2, v3 all exist', () async {
      final directory = await Directory.systemTemp.createTemp(
        'mluvici-auto-import-',
      );
      addTearDown(() => directory.delete(recursive: true));
      await File(
        '${directory.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v1.json',
      ).writeAsString(jsonEncode({'schemaVersion': 1}));
      await File(
        '${directory.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v2.json',
      ).writeAsString(jsonEncode({'schemaVersion': 2}));
      await File(
        '${directory.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v3.json',
      ).writeAsString(jsonEncode({'schemaVersion': 3}));

      final outcome = await readAutoImportFile(directory.path);
      expect(outcome.status, AutoImportStatus.success);
      expect(outcome.file!.contract['schemaVersion'], 3);
    });

    test('finds v2 config when only v1 and v2 exist', () async {
      final directory = await Directory.systemTemp.createTemp(
        'mluvici-auto-import-',
      );
      addTearDown(() => directory.delete(recursive: true));
      await File(
        '${directory.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v1.json',
      ).writeAsString(jsonEncode({'schemaVersion': 1}));
      await File(
        '${directory.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v2.json',
      ).writeAsString(jsonEncode({'schemaVersion': 2}));

      final outcome = await readAutoImportFile(directory.path);
      expect(outcome.status, AutoImportStatus.success);
      expect(outcome.file!.contract['schemaVersion'], 2);
    });

    test('finds v1 config when only v1 exists', () async {
      final directory = await Directory.systemTemp.createTemp(
        'mluvici-auto-import-',
      );
      addTearDown(() => directory.delete(recursive: true));
      await File(
        '${directory.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v1.json',
      ).writeAsString(jsonEncode({'schemaVersion': 1}));

      final outcome = await readAutoImportFile(directory.path);
      expect(outcome.status, AutoImportStatus.success);
      expect(outcome.file!.contract['schemaVersion'], 1);
    });

    test('returns fileNotFound for empty local directory', () async {
      final directory = await Directory.systemTemp.createTemp(
        'mluvici-auto-import-',
      );
      addTearDown(() => directory.delete(recursive: true));

      final outcome = await readAutoImportFile(directory.path);
      expect(outcome.status, AutoImportStatus.fileNotFound);
      expect(outcome.file, isNull);
    });

    test('returns failure for SAF QUERY_FAILED error', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'AUTO_IMPORT_ERROR',
          message: 'QUERY_FAILED: Unable to list directory contents',
        );
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.failure);
      expect(outcome.details, contains('QUERY_FAILED'));
    });

    test('returns failure for SAF MISSING_COLUMNS error', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'AUTO_IMPORT_ERROR',
          message: 'MISSING_COLUMNS: Required document columns unavailable',
        );
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.failure);
      expect(outcome.details, contains('MISSING_COLUMNS'));
    });

    test('returns permissionDenied for SAF READ_FAILED error', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'AUTO_IMPORT_ERROR',
          message: 'READ_FAILED: Cannot read file content',
        );
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.permissionDenied);
      expect(outcome.details, contains('READ_FAILED'));
    });

    test('returns fileNotFound for SAF FILE_NOT_FOUND error', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(
          code: 'AUTO_IMPORT_ERROR',
          message: "FILE_NOT_FOUND: 'config.json' not in directory",
        );
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.fileNotFound);
      expect(outcome.details, contains('FILE_NOT_FOUND'));
    });

    test('returns invalidJson for malformed SAF JSON', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        return utf8.encode('not valid json');
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.invalidJson);
      expect(outcome.file, isNull);
    });

    test('SAF: finds v3 when only v3 exists', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        final fileName = call.arguments?['fileName'] as String?;
        if (fileName == 'mluvici_kalkulacka_config_v3.json') {
          return utf8.encode(jsonEncode({'schemaVersion': 3}));
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.success);
      expect(outcome.file, isNotNull);
      expect(outcome.file!.contract['schemaVersion'], 3);
    });

    test('SAF: finds v2 when only v2 exists', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        final fileName = call.arguments?['fileName'] as String?;
        if (fileName == 'mluvici_kalkulacka_config_v2.json') {
          return utf8.encode(jsonEncode({'schemaVersion': 2}));
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.success);
      expect(outcome.file, isNotNull);
      expect(outcome.file!.contract['schemaVersion'], 2);
    });

    test('SAF: finds v1 when only v1 exists', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        final fileName = call.arguments?['fileName'] as String?;
        if (fileName == 'mluvici_kalkulacka_config_v1.json') {
          return utf8.encode(jsonEncode({'schemaVersion': 1}));
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.success);
      expect(outcome.file, isNotNull);
      expect(outcome.file!.contract['schemaVersion'], 1);
    });

    test('SAF: finds v2 when v1 and v2 exist but v3 missing', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        final fileName = call.arguments?['fileName'] as String?;
        if (fileName == 'mluvici_kalkulacka_config_v3.json') {
          return null;
        }
        if (fileName == 'mluvici_kalkulacka_config_v2.json') {
          return utf8.encode(jsonEncode({'schemaVersion': 2}));
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.success);
      expect(outcome.file, isNotNull);
      expect(outcome.file!.contract['schemaVersion'], 2);
    });

    test('SAF: returns fileNotFound when no supported config exists', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final channel = const MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final outcome = await readAutoImportFile('content://tree/abc');
      expect(outcome.status, AutoImportStatus.fileNotFound);
      expect(outcome.file, isNull);
      expect(outcome.details, contains('No supported config file found'));
    });
  });

  group('AutoImportOutcome factories', () {
    test('success factory creates correct outcome', () {
      const file = AutoImportFile(contract: {}, hash: 'abc', path: '/path');
      final outcome = AutoImportOutcome.success(file);
      expect(outcome.status, AutoImportStatus.success);
      expect(outcome.file, file);
      expect(outcome.details, isNull);
    });

    test('unchanged factory creates correct outcome', () {
      final outcome = AutoImportOutcome.unchanged();
      expect(outcome.status, AutoImportStatus.unchanged);
      expect(outcome.file, isNull);
      expect(outcome.details, isNull);
    });

    test('cancelled factory creates correct outcome', () {
      final outcome = AutoImportOutcome.cancelled();
      expect(outcome.status, AutoImportStatus.cancelled);
      expect(outcome.file, isNull);
      expect(outcome.details, isNull);
    });

    test('fileNotFound factory creates correct outcome', () {
      final outcome = AutoImportOutcome.fileNotFound('details');
      expect(outcome.status, AutoImportStatus.fileNotFound);
      expect(outcome.details, 'details');
    });

    test('invalidJson factory creates correct outcome', () {
      final outcome = AutoImportOutcome.invalidJson('details');
      expect(outcome.status, AutoImportStatus.invalidJson);
      expect(outcome.details, 'details');
    });

    test('invalidConfiguration factory creates correct outcome', () {
      final outcome = AutoImportOutcome.invalidConfiguration('details');
      expect(outcome.status, AutoImportStatus.invalidConfiguration);
      expect(outcome.details, 'details');
    });

    test('permissionDenied factory creates correct outcome', () {
      final outcome = AutoImportOutcome.permissionDenied('details');
      expect(outcome.status, AutoImportStatus.permissionDenied);
      expect(outcome.details, 'details');
    });

    test('failure factory creates correct outcome', () {
      final outcome = AutoImportOutcome.failure('details');
      expect(outcome.status, AutoImportStatus.failure);
      expect(outcome.details, 'details');
    });
  });

  group('diagnoseAutoImportDirectory', () {
    test('returns SAF diagnostics from MethodChannel for content URI', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel(
        'com.example.mluvici_kalkulacka/auto_import',
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'diagnoseTreeUri');
        return <String, dynamic>{
          'treeUri': 'content://com.android.externalstorage.documents/tree/primary%3ADocuments',
          'authority': 'com.android.externalstorage.documents',
          'treeDocumentId': 'primary:Documents',
          'hasPersistedPermission': true,
          'itemCount': 1,
          'items': [
            <String, dynamic>{
              'displayName': 'mluvici_kalkulacka_config_v3.json',
              'documentId': 'primary:Documents/mluvici_kalkulacka_config_v3.json',
            },
          ],
          'matchedFile': 'mluvici_kalkulacka_config_v3.json',
          'status': 'ok',
          'error': null,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final diag = await diagnoseAutoImportDirectory(
        'content://com.android.externalstorage.documents/tree/primary%3ADocuments',
      );
      expect(diag.status, 'ok');
      expect(diag.authority, 'com.android.externalstorage.documents');
      expect(diag.hasPersistedPermission, isTrue);
      expect(diag.itemCount, 1);
      expect(diag.matchedFile, 'mluvici_kalkulacka_config_v3.json');
      expect(diag.items.single.displayName, 'mluvici_kalkulacka_config_v3.json');
    });

    test('diagnoses local directory with no matching config file', () async {
      final directory = await Directory.systemTemp.createTemp(
        'mluvici-auto-import-diag-',
      );
      addTearDown(() => directory.delete(recursive: true));
      await File(
        '${directory.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v3.JSON',
      ).writeAsString('{}');

      final diag = await diagnoseAutoImportDirectory(directory.path);
      expect(diag.status, 'file_not_found');
      expect(diag.itemCount, 1);
      expect(diag.matchedFile, isNull);
    });
  });
}
