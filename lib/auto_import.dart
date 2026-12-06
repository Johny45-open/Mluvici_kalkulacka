import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import 'config_validator.dart';

const autoImportFileName = 'mluvici_kalkulacka_config_v3.json';
const _autoImportChannel = MethodChannel(
  'com.example.mluvici_kalkulacka/auto_import',
);

enum AutoImportStatus {
  success,
  fileNotFound,
  invalidJson,
  invalidConfiguration,
  permissionDenied,
  cancelled,
  unchanged,
  failure,
}

class AutoImportOutcome {
  final AutoImportStatus status;
  final String? details;
  final AutoImportFile? file;

  const AutoImportOutcome({
    required this.status,
    this.details,
    this.file,
  });

  factory AutoImportOutcome.success(AutoImportFile file) =>
      AutoImportOutcome(status: AutoImportStatus.success, file: file);

  factory AutoImportOutcome.unchanged() =>
      const AutoImportOutcome(status: AutoImportStatus.unchanged);

  factory AutoImportOutcome.cancelled() =>
      const AutoImportOutcome(status: AutoImportStatus.cancelled);

  factory AutoImportOutcome.fileNotFound(String details) =>
      AutoImportOutcome(status: AutoImportStatus.fileNotFound, details: details);

  factory AutoImportOutcome.invalidJson(String details) =>
      AutoImportOutcome(status: AutoImportStatus.invalidJson, details: details);

  factory AutoImportOutcome.invalidConfiguration(String details) =>
      AutoImportOutcome(status: AutoImportStatus.invalidConfiguration, details: details);

  factory AutoImportOutcome.permissionDenied(String details) =>
      AutoImportOutcome(status: AutoImportStatus.permissionDenied, details: details);

  factory AutoImportOutcome.failure(String details) =>
      AutoImportOutcome(status: AutoImportStatus.failure, details: details);
}

class AutoImportFile {
  final Map<String, dynamic> contract;
  final String hash;
  final String path;

  const AutoImportFile({
    required this.contract,
    required this.hash,
    required this.path,
  });
}

Future<AutoImportOutcome> readAutoImportFile(String directory) async {
  try {
    late final Uint8List bytes;
    late final String path;
    if (directory.startsWith('content://')) {
      final raw = await _autoImportChannel.invokeMethod<List<dynamic>>(
        'readTreeFile',
        {'treeUri': directory, 'fileName': autoImportFileName},
      );
      if (raw == null) {
        return AutoImportOutcome.fileNotFound('SAF file is unavailable');
      }
      bytes = Uint8List.fromList(raw.cast<int>());
      path = '$directory/$autoImportFileName';
    } else {
      final file = File('$directory${Platform.pathSeparator}$autoImportFileName');
      if (!await file.exists()) {
        return AutoImportOutcome.fileNotFound('File does not exist');
      }
      bytes = await file.readAsBytes();
      path = file.path;
    }
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) {
      return AutoImportOutcome.invalidJson('Contract is not an object');
    }
    return AutoImportOutcome.success(
      AutoImportFile(
        contract: Map<String, dynamic>.from(decoded),
        hash: sha256.convert(bytes).toString(),
        path: path,
      ),
    );
  } on PlatformException catch (e) {
    final code = e.code;
    final message = e.message ?? 'Unknown platform error';
    if (code == 'AUTO_IMPORT_ERROR') {
      if (message.contains('File not found')) {
        return AutoImportOutcome.fileNotFound(message);
      }
      if (message.contains('Cannot read file') || message.contains('permission')) {
        return AutoImportOutcome.permissionDenied(message);
      }
      return AutoImportOutcome.failure(message);
    }
    return AutoImportOutcome.failure('Platform error: $code - $message');
  } on FileSystemException catch (e) {
    if (e.message.contains('Permission denied') || e.message.contains('permission')) {
      return AutoImportOutcome.permissionDenied(e.message);
    }
    return AutoImportOutcome.failure('File system error: ${e.message}');
  } on FormatException catch (e) {
    return AutoImportOutcome.invalidJson(e.message);
  } catch (e) {
    return AutoImportOutcome.failure('Unexpected error: $e');
  }
}

ValidationResult validateAutoImportFile(AutoImportFile file) =>
    validateContract(file.contract);
