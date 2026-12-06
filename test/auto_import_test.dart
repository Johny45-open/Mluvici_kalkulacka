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
          '${directory.path}${Platform.pathSeparator}$autoImportFileName',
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
        '${directory.path}${Platform.pathSeparator}$autoImportFileName',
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
        '${directory.path}${Platform.pathSeparator}$autoImportFileName',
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
      expect(outcome.details, 'SAF file is unavailable');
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
}
