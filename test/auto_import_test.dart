import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/auto_import.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.example.mluvici_kalkulacka/auto_import');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('diagnoseAutoImportDirectory (desktop)', () {
    test('returns directory_not_found when directory does not exist', () async {
      final nonExistent =
          '${Directory.systemTemp.path}${Platform.pathSeparator}non_existent_dir_${DateTime.now().microsecondsSinceEpoch}';
      final diag = await diagnoseAutoImportDirectory(nonExistent);

      expect(diag.status, 'directory_not_found');
      expect(diag.itemCount, 0);
      expect(diag.error, 'Directory does not exist');
    });

    test('returns empty_directory when directory is empty', () async {
      final tempDir = await Directory.systemTemp.createTemp('auto_import_empty_');
      try {
        final diag = await diagnoseAutoImportDirectory(tempDir.path);
        expect(diag.status, 'empty_directory');
        expect(diag.itemCount, 0);
      } finally {
        await tempDir.delete(recursive: true);
      }
    });

    test('returns ok and matches v3 over v2 and v1', () async {
      final tempDir = await Directory.systemTemp.createTemp('auto_import_v3_');
      try {
        await File('${tempDir.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v1.json')
            .writeAsString('{}');
        await File('${tempDir.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v2.json')
            .writeAsString('{}');
        await File('${tempDir.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v3.json')
            .writeAsString('{}');

        final diag = await diagnoseAutoImportDirectory(tempDir.path);
        expect(diag.status, 'ok');
        expect(diag.matchedFile, 'mluvici_kalkulacka_config_v3.json');
      } finally {
        await tempDir.delete(recursive: true);
      }
    });

    test('supports file:// URI on desktop', () async {
      final tempDir = await Directory.systemTemp.createTemp('auto_import_uri_');
      try {
        await File('${tempDir.path}${Platform.pathSeparator}mluvici_kalkulacka_config_v2.json')
            .writeAsString('{"version": 2}');

        final diag = await diagnoseAutoImportDirectory(tempDir.uri.toString());
        expect(diag.status, 'ok');
        expect(diag.matchedFile, 'mluvici_kalkulacka_config_v2.json');

        final outcome = await readAutoImportFile(tempDir.uri.toString());
        expect(outcome.status, AutoImportStatus.success);
        expect(outcome.file?.contract['version'], 2);
      } finally {
        await tempDir.delete(recursive: true);
      }
    });
  });

  group('readAutoImportFile (Android SAF mock)', () {
    test('maps PERMISSION_DENIED PlatformException to permissionDenied', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'readTreeFile') {
          throw PlatformException(
            code: 'AUTO_IMPORT_ERROR',
            message: 'PERMISSION_DENIED: SecurityException',
          );
        }
        return null;
      });

      final outcome = await readAutoImportFile(
        'content://com.android.externalstorage.documents/tree/home%3AMluv%C3%ADc%C3%AD%20kalkula%C4%8Dka',
      );
      expect(outcome.status, AutoImportStatus.permissionDenied);
    });
  });
}
