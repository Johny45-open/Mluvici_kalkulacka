import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'update_checker.dart';

enum AppInstallStatus {
  success,
  cancelled,
  permissionRequired,
  error,
}

class AppInstallResult {
  final AppInstallStatus status;
  final String? errorCode;
  final String? message;

  const AppInstallResult({
    required this.status,
    this.errorCode,
    this.message,
  });
}

class AppUpdateDownloadException implements Exception {
  final String code;
  final String? details;

  const AppUpdateDownloadException(this.code, [this.details]);

  @override
  String toString() => 'AppUpdateDownloadException($code, $details)';
}

/// Timeouty pro stahování aktualizace.
///
/// [connect] – maximální čas pro navázání spojení a získání hlaviček odpovědi.
/// [inactivity] – maximální nečinnost mezi datovými bloky během streamování.
class DownloadTimeouts {
  final Duration connect;
  final Duration inactivity;

  const DownloadTimeouts({
    this.connect = const Duration(seconds: 30),
    this.inactivity = const Duration(seconds: 60),
  });
}

/// Chybové kódy aktualizačního stahování.
abstract class AppUpdateErrorCode {
  static const String timeout = 'timeout';
  static const String connectionLost = 'connection_lost';
  static const String httpError = 'http_error';
  static const String writeError = 'write_error';
  static const String insufficientStorage = 'insufficient_storage';
  static const String invalidSize = 'invalid_size';
  static const String checksumMismatch = 'checksum_mismatch';
  static const String cancelled = 'cancelled';
}

/// Služba pro bezpečné stažení, ověření a instalaci APK aktualizace na Androidu.
class AppUpdater {
  static const MethodChannel _channel = MethodChannel(
    'com.example.mluvici_kalkulacka/app_updater',
  );

  final http.Client _client;
  final Future<Directory> Function() _tempDirProvider;
  final DownloadTimeouts _timeouts;

  AppUpdater({
    http.Client? client,
    Future<Directory> Function()? tempDirProvider,
    DownloadTimeouts? timeouts,
  }) : _client = client ?? http.Client(),
       _tempDirProvider = tempDirProvider ?? getTemporaryDirectory,
       _timeouts = timeouts ?? const DownloadTimeouts();

  Future<bool> canRequestPackageInstalls() async {
    if (!Platform.isAndroid) return false;
    final allowed = await _channel.invokeMethod<bool>(
      'canRequestPackageInstalls',
    );
    return allowed ?? false;
  }

  Future<void> openUnknownSourcesSettings() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<void>('openUnknownSourcesSettings');
  }

  Future<List<String>> getSupportedAbis() async {
    if (!Platform.isAndroid) return const [];
    final abis = await _channel.invokeListMethod<String>('getSupportedAbis');
    return abis ?? const [];
  }

  Future<int?> getAvailableCacheBytes() async {
    if (!Platform.isAndroid) return null;
    return _channel.invokeMethod<int>('getAvailableCacheBytes');
  }

  /// Stáhne APK do interní cache, průběžně počítá SHA-256 a ověří integritu.
  ///
  /// Používá samostatné timeouty pro připojení a nečinnost streamu, automatické
  /// opakování při dočasných chybách a povinné ověření SHA-256 i velikosti.
  Future<File> downloadAndVerifyApk({
    required GitHubReleaseAsset asset,
    required String expectedSha256,
    required void Function(double progress) onProgress,
    bool Function()? isCancelled,
  }) async {
    final availableBytes = await getAvailableCacheBytes();
    if (availableBytes != null &&
        asset.size > 0 &&
        availableBytes < asset.size + 1024 * 1024) {
      throw const AppUpdateDownloadException(
        AppUpdateErrorCode.insufficientStorage,
      );
    }

    final tempDir = await _tempDirProvider();
    final targetFile = File('${tempDir.path}/update_candidate.apk');
    if (await targetFile.exists()) {
      await targetFile.delete();
    }

    final expectedHash = expectedSha256.toLowerCase();
    int receivedBytes = 0;
    int? totalBytes;
    const maxAttempts = 3;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      final lastAttempt = attempt == maxAttempts;

      File? result;
      try {
        result = await _downloadOnce(
          asset: asset,
          expectedHash: expectedHash,
          onProgress: onProgress,
          isCancelled: isCancelled,
          timeouts: _timeouts,
          startAt: receivedBytes,
          totalBytes: totalBytes,
          targetFile: targetFile,
        );
        return result;
      } on AppUpdateDownloadException catch (e) {
        // Netýkavé chyby – neopakovat.
        if (e.code == AppUpdateErrorCode.cancelled ||
            e.code == AppUpdateErrorCode.checksumMismatch ||
            e.code == AppUpdateErrorCode.invalidSize ||
            e.code == AppUpdateErrorCode.insufficientStorage) {
          rethrow;
        }

        // HTTP chyba klienta (4xx) není vhodná k opakování (kromě 429).
        if (e.code == AppUpdateErrorCode.httpError) {
          final status = int.tryParse(e.details ?? '');
          if (status != null && status < 500 && status != 429) {
            rethrow;
          }
        }

        if (lastAttempt) {
          rethrow;
        }

        // Dočasná chyba – zkusit znovu s Range pokud je k dispozici částečný soubor.
        try {
          receivedBytes = await targetFile.length();
        } catch (_) {
          receivedBytes = 0;
        }
        totalBytes = null; // bude znovu zjištěno z hlaviček odpovědi
        if (await targetFile.exists()) {
          await targetFile.delete();
        }

        await _retryDelay(attempt);
      } catch (e) {
        if (lastAttempt) {
          throw AppUpdateDownloadException(
            AppUpdateErrorCode.connectionLost,
            e.toString(),
          );
        }
        receivedBytes = await _safeFileLength(targetFile);
        totalBytes = null;
        if (await targetFile.exists()) {
          await targetFile.delete();
        }
        await _retryDelay(attempt);
      }
    }

    throw const AppUpdateDownloadException(AppUpdateErrorCode.timeout);
  }

  /// Jedno pokusí o stažení a ověření APK.
  Future<File> _downloadOnce({
    required GitHubReleaseAsset asset,
    required String expectedHash,
    required void Function(double progress) onProgress,
    bool Function()? isCancelled,
    required DownloadTimeouts timeouts,
    required int startAt,
    required int? totalBytes,
    required File targetFile,
  }) async {
    final request = http.Request('GET', Uri.parse(asset.downloadUrl));
    request.headers['User-Agent'] = 'MluviciKalkulackaApp';

    // Range pouze když máme částečně stažený soubor stejného assetu.
    if (startAt > 0) {
      request.headers['Range'] = 'bytes=$startAt-';
    }

    http.StreamedResponse streamedResponse;
    try {
      streamedResponse = await _client.send(request).timeout(timeouts.connect);
    } on TimeoutException {
      throw const AppUpdateDownloadException(AppUpdateErrorCode.timeout);
    } on SocketException {
      throw const AppUpdateDownloadException(AppUpdateErrorCode.connectionLost);
    }

    if (streamedResponse.statusCode == 416) {
      // Range not satisfiable – zahazujeme částečný soubor a začínáme od nuly.
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      throw const AppUpdateDownloadException(AppUpdateErrorCode.invalidSize);
    }

    if (streamedResponse.statusCode != 200 && streamedResponse.statusCode != 206) {
      await streamedResponse.stream.drain();
      throw AppUpdateDownloadException(
        AppUpdateErrorCode.httpError,
        'Status ${streamedResponse.statusCode}',
      );
    }

    // Rozlišení celkové velikosti.
    int? resolvedTotal = totalBytes;
    if (streamedResponse.statusCode == 206) {
      final contentRange = streamedResponse.headers['content-range'];
      if (contentRange != null) {
        final match = RegExp(r'bytes \d+-\d+/(\d+)').firstMatch(contentRange);
        if (match != null) {
          resolvedTotal = int.parse(match.group(1)!);
        }
      }
      if (resolvedTotal == null && streamedResponse.contentLength != null) {
        resolvedTotal = startAt + streamedResponse.contentLength!;
      }
    } else {
      resolvedTotal = streamedResponse.contentLength ?? asset.size;
    }

    // Ověření, že velikost souhlasí s očekávanou velikostí assetu.
    if (resolvedTotal != null && resolvedTotal > 0 && asset.size > 0 &&
        resolvedTotal != asset.size) {
      await streamedResponse.stream.drain();
      throw const AppUpdateDownloadException(AppUpdateErrorCode.invalidSize);
    }

    final sink = targetFile.openWrite(
      mode: startAt > 0 ? FileMode.append : FileMode.write,
    );
    final hashSink = _DigestSink();
    final hasher = sha256.startChunkedConversion(hashSink);
    var received = startAt;

    try {
      final stream = streamedResponse.stream.timeout(timeouts.inactivity);
      await for (final chunk in stream) {
        if (isCancelled != null && isCancelled()) {
          throw const AppUpdateDownloadException(AppUpdateErrorCode.cancelled);
        }
        sink.add(chunk);
        hasher.add(chunk);
        received += chunk.length;
        if (resolvedTotal != null && resolvedTotal > 0) {
          onProgress((received / resolvedTotal).clamp(0.0, 1.0));
        }
      }
    } on TimeoutException {
      if (isCancelled != null && isCancelled()) {
        throw const AppUpdateDownloadException(AppUpdateErrorCode.cancelled);
      }
      throw const AppUpdateDownloadException(AppUpdateErrorCode.connectionLost);
    } on SocketException {
      throw const AppUpdateDownloadException(AppUpdateErrorCode.connectionLost);
    } on AppUpdateDownloadException {
      rethrow;
    } catch (e) {
      throw AppUpdateDownloadException(AppUpdateErrorCode.writeError,
          e.toString());
    } finally {
      await sink.close();
      hasher.close();
    }

    // Validace velikosti staženého souboru.
    if (resolvedTotal != null && resolvedTotal > 0 && received < resolvedTotal) {
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      throw const AppUpdateDownloadException(AppUpdateErrorCode.invalidSize);
    }

    // Povinné ověření SHA-256.
    final actualHash = hashSink.digest.toString().toLowerCase();
    if (actualHash != expectedHash) {
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      throw const AppUpdateDownloadException(AppUpdateErrorCode.checksumMismatch);
    }

    return targetFile;
  }

  /// Prodleva mezi pokusy (exponenciální backoff: 2 s, 4 s, 8 s).
  static Future<void> _retryDelay(int attempt) async {
    final delayMs = (2 * (1 << (attempt - 1))) * 1000;
    await Future.delayed(Duration(milliseconds: delayMs));
  }

  /// Délka souboru bez vyjímky, pokud soubor neexistuje nebo není čitelný.
  static Future<int> _safeFileLength(File file) async {
    try {
      return await file.length();
    } catch (_) {
      return 0;
    }
  }

  /// Předá ověřený APK systémovému PackageInstalleru na Androidu.
  Future<AppInstallResult> installApk(String filePath) async {
    if (!Platform.isAndroid) {
      return const AppInstallResult(
        status: AppInstallStatus.error,
        errorCode: 'unsupported_platform',
      );
    }

    final raw = await _channel.invokeMapMethod<String, dynamic>('installApk', {
      'filePath': filePath,
    });
    if (raw == null) {
      return const AppInstallResult(
        status: AppInstallStatus.error,
        errorCode: 'null_response',
      );
    }

    final statusStr = raw['status'] as String?;
    final errorCode = raw['errorCode'] as String?;
    final message = raw['message'] as String?;

    switch (statusStr) {
      case 'success':
        return const AppInstallResult(status: AppInstallStatus.success);
      case 'cancelled':
        return const AppInstallResult(status: AppInstallStatus.cancelled);
      case 'permission_required':
        return const AppInstallResult(
          status: AppInstallStatus.permissionRequired,
        );
      case 'signature_conflict':
        return AppInstallResult(
          status: AppInstallStatus.error,
          errorCode: 'podpisovy_konflikt',
          message: 'Nová verze má odlišný digitální podpis než nainstalovaná aplikace. Odinstalujte starou verzi a nainstalujte novou znovu.',
        );
      default:
        return AppInstallResult(
          status: AppInstallStatus.error,
          errorCode: errorCode,
          message: message,
        );
    }
  }

  void close() {
    _client.close();
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest digest;

  @override
  void add(Digest data) {
    digest = data;
  }

  @override
  void close() {}
}
