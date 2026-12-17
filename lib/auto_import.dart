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

String _resolveLocalDirectoryPath(String directory) {
  if (directory.startsWith('file://')) {
    return Uri.parse(directory).toFilePath();
  }
  return directory;
}

Future<Uint8List?> _readConfigBytes(String directory, String fileName) async {
  if (directory.startsWith('content://')) {
    final raw = await _autoImportChannel.invokeMethod<List<dynamic>>(
      'readTreeFile',
      {
        'treeUri': directory,
        'fileName': fileName,
        'maxBytes': maxConfigFileBytes,
      },
    );
    if (raw == null) return null;
    if (raw.length > maxConfigFileBytes) {
      throw const FormatException('Configuration file exceeds maximum size limit');
    }
    return Uint8List.fromList(raw.cast<int>());
  } else {
    final localDir = _resolveLocalDirectoryPath(directory);
    final file = File('$localDir${Platform.pathSeparator}$fileName');
    if (!await file.exists()) return null;
    final length = await file.length();
    if (length > maxConfigFileBytes) {
      throw const FormatException('Configuration file exceeds maximum size limit');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > maxConfigFileBytes) {
      throw const FormatException('Configuration file exceeds maximum size limit');
    }
    return bytes;
  }
}

Future<AutoImportOutcome> findConfigFile(String directory) async {
  for (final fileName in _supportedConfigFiles) {
    final Uint8List? bytes;
    try {
      bytes = await _readConfigBytes(directory, fileName);
    } on FormatException catch (e) {
      return AutoImportOutcome.invalidConfiguration(e.message);
    }
    if (bytes == null) continue;
    final path = directory.startsWith('content://')
        ? '$directory/$fileName'
        : File('${_resolveLocalDirectoryPath(directory)}${Platform.pathSeparator}$fileName').path;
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
      if (message.startsWith('READ_FAILED:') ||
          message.startsWith('PERMISSION_DENIED:')) {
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

class AutoImportDiagnosticItem {
  final String? displayName;
  final String? documentId;

  const AutoImportDiagnosticItem({
    this.displayName,
    this.documentId,
  });
}

class AutoImportDiagnostics {
  final String treeUri;
  final String? authority;
  final String? treeDocumentId;
  final bool? hasPersistedPermission;
  final int itemCount;
  final List<AutoImportDiagnosticItem> items;
  final String? matchedFile;
  final String status;
  final String? error;

  const AutoImportDiagnostics({
    required this.treeUri,
    this.authority,
    this.treeDocumentId,
    this.hasPersistedPermission,
    required this.itemCount,
    required this.items,
    this.matchedFile,
    required this.status,
    this.error,
  });
}

Future<AutoImportDiagnostics> diagnoseAutoImportDirectory(String directory) async {
  if (directory.startsWith('content://')) {
    try {
      final raw = await _autoImportChannel.invokeMapMethod<String, dynamic>(
        'diagnoseTreeUri',
        {
          'treeUri': directory,
          'expectedFiles': _supportedConfigFiles,
        },
      );
      if (raw == null) {
        return AutoImportDiagnostics(
          treeUri: directory,
          itemCount: 0,
          items: const [],
          status: 'provider_error',
          error: 'Empty diagnostic response from Android',
        );
      }
      final rawItems = (raw['items'] as List<dynamic>?) ?? const [];
      final items = rawItems.map((entry) {
        final map = Map<String, dynamic>.from(entry as Map);
        return AutoImportDiagnosticItem(
          displayName: map['displayName'] as String?,
          documentId: map['documentId'] as String?,
        );
      }).toList();
      return AutoImportDiagnostics(
        treeUri: (raw['treeUri'] as String?) ?? directory,
        authority: raw['authority'] as String?,
        treeDocumentId: raw['treeDocumentId'] as String?,
        hasPersistedPermission: raw['hasPersistedPermission'] as bool?,
        itemCount: (raw['itemCount'] as int?) ?? items.length,
        items: items,
        matchedFile: raw['matchedFile'] as String?,
        status: (raw['status'] as String?) ?? 'unknown',
        error: raw['error'] as String?,
      );
    } on PlatformException catch (e) {
      return AutoImportDiagnostics(
        treeUri: directory,
        itemCount: 0,
        items: const [],
        status: 'provider_error',
        error: '${e.code}: ${e.message ?? 'Unknown platform error'}',
      );
    } catch (e) {
      return AutoImportDiagnostics(
        treeUri: directory,
        itemCount: 0,
        items: const [],
        status: 'provider_error',
        error: '$e',
      );
    }
  }

  try {
    final localDir = _resolveLocalDirectoryPath(directory);
    final dir = Directory(localDir);
    if (!await dir.exists()) {
      return AutoImportDiagnostics(
        treeUri: directory,
        itemCount: 0,
        items: const [],
        status: 'directory_not_found',
        error: 'Directory does not exist',
      );
    }
    final entities = await dir.list(followLinks: false).toList();
    final items = entities.map((e) {
      final name = e.uri.pathSegments.where((s) => s.isNotEmpty).lastOrNull;
      return AutoImportDiagnosticItem(displayName: name, documentId: e.path);
    }).toList();
    String? matched;
    for (final expected in _supportedConfigFiles) {
      if (items.any((item) => item.displayName == expected)) {
        matched = expected;
        break;
      }
    }
    return AutoImportDiagnostics(
      treeUri: directory,
      itemCount: items.length,
      items: items,
      matchedFile: matched,
      status: items.isEmpty
          ? 'empty_directory'
          : (matched == null ? 'file_not_found' : 'ok'),
    );
  } catch (e) {
    return AutoImportDiagnostics(
      treeUri: directory,
      itemCount: 0,
      items: const [],
      status: 'permission_denied',
      error: '$e',
    );
  }
}
