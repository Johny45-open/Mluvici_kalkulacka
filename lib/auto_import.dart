import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import 'config_validator.dart';

const _supportedConfigFiles = [
  'mluvici_kalkulacka_config_v3.json',
  'mluvici_kalkulacka_config_v2.json',
  'mluvici_kalkulacka_config_v1.json',
];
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

Future<Uint8List?> _readConfigBytes(String directory, String fileName) async {
  if (directory.startsWith('content://')) {
    final raw = await _autoImportChannel.invokeMethod<List<dynamic>>(
      'readTreeFile',
      {'treeUri': directory, 'fileName': fileName},
    );
    if (raw == null) return null;
    return Uint8List.fromList(raw.cast<int>());
  } else {
    final file = File('$directory${Platform.pathSeparator}$fileName');
    if (!await file.exists()) return null;
    return await file.readAsBytes();
  }
}

Future<AutoImportOutcome> findConfigFile(String directory) async {
  for (final fileName in _supportedConfigFiles) {
    final bytes = await _readConfigBytes(directory, fileName);
    if (bytes == null) continue;
    final path = directory.startsWith('content://')
        ? '$directory/$fileName'
        : File('$directory${Platform.pathSeparator}$fileName').path;
    try {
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
    } on FormatException catch (e) {
      return AutoImportOutcome.invalidJson(e.message);
    }
  }
  return AutoImportOutcome.fileNotFound(
    'No supported config file found (tried: ${_supportedConfigFiles.join(', ')})',
  );
}

Future<AutoImportOutcome> readAutoImportFile(String directory) async {
  try {
    return await findConfigFile(directory);
  } on PlatformException catch (e) {
    final code = e.code;
    final message = e.message ?? 'Unknown platform error';
    if (code == 'AUTO_IMPORT_ERROR') {
      if (message.startsWith('FILE_NOT_FOUND:')) {
        return AutoImportOutcome.fileNotFound(message);
      }
      if (message.startsWith('QUERY_FAILED:')) {
        return AutoImportOutcome.failure('Unable to read directory: $message');
      }
      if (message.startsWith('MISSING_COLUMNS:')) {
        return AutoImportOutcome.failure('Directory listing incomplete: $message');
      }
      if (message.startsWith('READ_FAILED:')) {
        return AutoImportOutcome.permissionDenied(message);
      }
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
