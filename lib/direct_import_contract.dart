part of 'main.dart';

const int directImportProtocolVersion = 1;
const int maxDirectImportBytes = 4 * 1024 * 1024;
const int maxDirectImportSets = 1000;
const int maxDirectImportFolders = 250;
const int maxDirectImportRecords = 250000;
const int maxDirectImportJsonDepth = 24;

enum DirectImportStatus {
  success,
  cancelled,
  invalidRequest,
  unsupportedProtocol,
  unsupportedConfiguration,
  storageError,
  runtimeApplyError,
  internalError,
}

class DirectImportRequest {
  final String requestId;
  final String nonce;
  final Map<String, dynamic> configuration;
  final Map<String, dynamic> statistics;

  const DirectImportRequest({
    required this.requestId,
    required this.nonce,
    required this.configuration,
    required this.statistics,
  });

  factory DirectImportRequest.fromJson(Map<String, dynamic> raw) {
    final protocolVersion = raw['protocolVersion'];
    if (protocolVersion != directImportProtocolVersion) {
      throw DirectImportException(
        DirectImportStatus.unsupportedProtocol,
        'Nepodporovaná verze komunikačního protokolu.',
      );
    }
    final requestId = raw['requestId'];
    if (requestId is! String || requestId.trim().isEmpty) {
      throw const DirectImportException(
        DirectImportStatus.invalidRequest,
        'Požadavek nemá platné requestId.',
      );
    }
    final nonce = raw['nonce'];
    if (nonce is! String || nonce.trim().isEmpty) {
      throw const DirectImportException(
        DirectImportStatus.invalidRequest,
        'Požadavek nemá platný jednorázový nonce.',
      );
    }
    final configuration = raw['configuration'];
    final statistics = raw['statistics'];
    if (configuration is! Map || statistics is! Map) {
      throw const DirectImportException(
        DirectImportStatus.invalidRequest,
        'Požadavek musí obsahovat configuration a statistics.',
      );
    }
    return DirectImportRequest(
      requestId: requestId,
      nonce: nonce,
      configuration: Map<String, dynamic>.from(configuration),
      statistics: Map<String, dynamic>.from(statistics),
    );
  }
}

class DirectImportException implements Exception {
  final DirectImportStatus status;
  final String message;

  const DirectImportException(this.status, this.message);

  Map<String, dynamic> response(String requestId) => directImportResponse(
    requestId: requestId,
    status: status,
    message: message,
  );
}

bool directImportJsonDepthValid(dynamic value, [int depth = 0]) {
  if (depth > maxDirectImportJsonDepth) return false;
  if (value is Map) {
    for (final item in value.values) {
      if (!directImportJsonDepthValid(item, depth + 1)) return false;
    }
  } else if (value is List) {
    for (final item in value) {
      if (!directImportJsonDepthValid(item, depth + 1)) return false;
    }
  }
  return true;
}

Map<String, dynamic> directImportResponse({
  required String requestId,
  required DirectImportStatus status,
  required String message,
  Map<String, dynamic>? details,
}) => {
  'protocolVersion': directImportProtocolVersion,
  'requestId': requestId,
  'status': switch (status) {
    DirectImportStatus.success => 'success',
    DirectImportStatus.cancelled => 'cancelled',
    DirectImportStatus.invalidRequest => 'invalid_request',
    DirectImportStatus.unsupportedProtocol => 'unsupported_protocol',
    DirectImportStatus.unsupportedConfiguration => 'unsupported_configuration',
    DirectImportStatus.storageError => 'storage_error',
    DirectImportStatus.runtimeApplyError => 'runtime_apply_error',
    DirectImportStatus.internalError => 'internal_error',
  },
  'message': message,
  if (details != null) 'details': details,
};

void validateDirectStatisticsShape(Map<String, dynamic> statistics) {
  if (statistics['schemaVersion'] != 1) {
    throw const DirectImportException(
      DirectImportStatus.unsupportedConfiguration,
      'Nepodporovaná verze statistik.',
    );
  }
  final folders = statistics['folders'];
  final sets = statistics['sets'];
  final currentIndex = statistics['currentIndex'];
  if (folders is! List || sets is! List || currentIndex is! int) {
    throw const DirectImportException(
      DirectImportStatus.invalidRequest,
      'Statistiky mají neplatnou strukturu.',
    );
  }
  if (folders.length > maxDirectImportFolders ||
      sets.length > maxDirectImportSets) {
    throw const DirectImportException(
      DirectImportStatus.invalidRequest,
      'Počet statistik překračuje povolený limit.',
    );
  }
  var recordCount = 0;
  for (final rawSet in sets) {
    if (rawSet is! Map) {
      throw const DirectImportException(
        DirectImportStatus.invalidRequest,
        'Statistická sada má neplatnou strukturu.',
      );
    }
    final records = rawSet['records'];
    if (records is! List) {
      throw const DirectImportException(
        DirectImportStatus.invalidRequest,
        'Statistická sada nemá platné záznamy.',
      );
    }
    recordCount += records.length;
  }
  if (recordCount > maxDirectImportRecords) {
    throw const DirectImportException(
      DirectImportStatus.invalidRequest,
      'Počet statistických záznamů překračuje povolený limit.',
    );
  }
}

String normalizeDirectImportName(String value) {
  const diacritics = {
    'á': 'a',
    'č': 'c',
    'ď': 'd',
    'é': 'e',
    'ě': 'e',
    'í': 'i',
    'ň': 'n',
    'ó': 'o',
    'ř': 'r',
    'š': 's',
    'ť': 't',
    'ú': 'u',
    'ů': 'u',
    'ý': 'y',
    'ž': 'z',
  };
  var normalized = value.trim().toLowerCase().replaceAll(RegExp(r'[.,]'), '');
  for (final entry in diacritics.entries) {
    normalized = normalized.replaceAll(entry.key, entry.value);
  }
  return normalized;
}
