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

/// Služba pro bezpečné stažení, ověření a instalaci APK aktualizace na Androidu.
class AppUpdater {
  static const MethodChannel _channel = MethodChannel(
    'com.example.mluvici_kalkulacka/app_updater',
  );

  final http.Client _client;
  final Future<Directory> Function() _tempDirProvider;

  AppUpdater({
    http.Client? client,
    Future<Directory> Function()? tempDirProvider,
  }) : _client = client ?? http.Client(),
       _tempDirProvider = tempDirProvider ?? getTemporaryDirectory;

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
      throw const AppUpdateDownloadException('insufficient_storage');
    }

    final tempDir = await _tempDirProvider();
    final targetFile = File('${tempDir.path}/update_candidate.apk');
    if (await targetFile.exists()) {
      await targetFile.delete();
    }

    final request = http.Request('GET', Uri.parse(asset.downloadUrl));
    request.headers['User-Agent'] = 'MluviciKalkulackaApp';

    final streamedResponse = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));

    if (streamedResponse.statusCode != 200) {
      throw AppUpdateDownloadException(
        'http_error',
        'Status ${streamedResponse.statusCode}',
      );
    }

    final totalBytes = streamedResponse.contentLength ?? asset.size;
    var receivedBytes = 0;
    final sink = targetFile.openWrite();
    final hashSink = _DigestSink();
    final hasher = sha256.startChunkedConversion(hashSink);

    try {
      await for (final chunk in streamedResponse.stream.timeout(
        const Duration(seconds: 30),
      )) {
        if (isCancelled != null && isCancelled()) {
          throw const AppUpdateDownloadException('cancelled');
        }
        sink.add(chunk);
        hasher.add(chunk);
        receivedBytes += chunk.length;
        if (totalBytes > 0) {
          onProgress((receivedBytes / totalBytes).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();
      hasher.close();

      final actualHash = hashSink.digest.toString().toLowerCase();
      if (actualHash != expectedSha256.toLowerCase()) {
        if (await targetFile.exists()) {
          await targetFile.delete();
        }
        throw const AppUpdateDownloadException('checksum_mismatch');
      }

      return targetFile;
    } catch (e) {
      await sink.close();
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      rethrow;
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
