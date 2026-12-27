import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class GitHubReleaseAsset {
  final String name;
  final String downloadUrl;
  final String contentType;
  final int size;
  final String? digestSha256;

  const GitHubReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.contentType,
    required this.size,
    this.digestSha256,
  });

  bool get isApk {
    final lowerName = name.toLowerCase();
    return contentType == 'application/vnd.android.package-archive' ||
        lowerName.endsWith('.apk');
  }

  bool isTrustedUrl({
    required String owner,
    required String repo,
  }) {
    final uri = Uri.tryParse(downloadUrl);
    if (uri == null || uri.scheme != 'https') {
      return false;
    }
    if (uri.host != 'github.com' &&
        !uri.host.endsWith('.githubusercontent.com')) {
      return false;
    }
    if (uri.host == 'github.com') {
      final expectedPrefix = '/$owner/$repo/releases/download/';
      return uri.path.startsWith(expectedPrefix);
    }
    return true;
  }
}

class GitHubReleaseInfo {
  final String tagName;
  final String? htmlUrl;
  final String? body;
  final List<GitHubReleaseAsset> assets;

  GitHubReleaseInfo({
    required this.tagName,
    this.htmlUrl,
    this.body,
    this.assets = const [],
  });

  String get normalizedVersion {
    final cleaned = tagName.trim();
    final match = RegExp(r'\d+(?:\.\d+)+').firstMatch(cleaned);
    if (match == null) {
      return cleaned;
    }

    return match.group(0)!;
  }

  String get shortBody {
    if (body == null || body!.trim().isEmpty) {
      return '';
    }

    return body!.trim().replaceAll('\r\n', '\n');
  }

  String get plainTextBody {
    final text = shortBody;
    if (text.isEmpty) {
      return '';
    }

    // Odstranění markdown syntaxe, aby se text dal přečíst hlasem.
    return text
        .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '')
        .replaceAll(RegExp(r'\*\*(.+?)\*\*', multiLine: true), r'$1')
        .replaceAll(RegExp(r'\*(.+?)\*', multiLine: true), r'$1')
        .replaceAll('`', '')
        .replaceAll('_', '');
  }

  String get releaseSummary {
    final text = shortBody;
    if (text.isEmpty) {
      return '';
    }

    final lines = text
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .toList();
    return lines.take(5).join('\n');
  }

  bool isNewerThan(String currentVersion) {
    final parsedCurrent = _parseVersion(currentVersion);
    final parsedLatest = _parseVersion(normalizedVersion);
    return _compareVersions(parsedLatest, parsedCurrent) > 0;
  }

  static List<int> _parseVersion(String version) {
    // Odstranění prefixu 'v' a build metadat (+...)
    final cleaned = version
        .trim()
        .replaceAll(RegExp(r'^v'), '')
        .split('+')
        .first;

    // Extrakce pouze číselných částí oddělených tečkou
    final parts = cleaned.split('.').where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) {
      return [];
    }

    return parts.map((part) {
      final digits = part.replaceAll(RegExp(r'[^0-9]'), '');
      return digits.isEmpty ? 0 : int.parse(digits);
    }).toList();
  }

  static int _compareVersions(List<int> left, List<int> right) {
    final length = left.length > right.length ? left.length : right.length;
    for (var index = 0; index < length; index++) {
      final leftValue = index < left.length ? left[index] : 0;
      final rightValue = index < right.length ? right[index] : 0;
      if (leftValue != rightValue) {
        return leftValue.compareTo(rightValue);
      }
    }
    return 0;
  }
}

class GitHubFetchResult {
  final List<GitHubReleaseInfo> releases;
  final String?
  errorType; // null=success, otherwise offline/timeout/rateLimit/notFound/serverError/generic

  const GitHubFetchResult({required this.releases, this.errorType});

  bool get isSuccess => errorType == null;
}

class GitHubReleaseChecker {
  GitHubReleaseChecker({http.Client? client, Duration? checkTimeout})
    : _client = client ?? http.Client(),
      _checkTimeout = checkTimeout ?? const Duration(seconds: 10);

  final http.Client _client;
  final Duration _checkTimeout;

  static Map<String, String> _headers() {
    return {
      'Accept': 'application/vnd.github+json',
      'User-Agent': 'MluviciKalkulackaApp',
    };
  }

  Future<GitHubReleaseInfo?> checkForUpdates({
    required String owner,
    required String repo,
    required String currentVersion,
  }) async {
    try {
      final uri = Uri.https(
        'api.github.com',
        '/repos/$owner/$repo/releases/latest',
      );
      final response = await _client
          .get(uri, headers: _headers())
          .timeout(_checkTimeout);

      if (response.statusCode != 200) {
        final snippet = response.body.length > 200
            ? '${response.body.substring(0, 200)}...'
            : response.body;
        debugPrint(
          'Failed to check for updates: ${response.statusCode} $snippet',
        );
        return null;
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final tagName = (json['tag_name'] as String?) ?? '';
      if (tagName.isEmpty) {
        debugPrint('GitHub release has empty tag_name');
        return null;
      }

      final release = _releaseFromJson(json);

      if (release.isNewerThan(currentVersion)) {
        return release;
      }

      return null;
    } on TimeoutException catch (e) {
      debugPrint('Timeout checking for updates: $e');
      return null;
    } on SocketException catch (e) {
      debugPrint('Offline checking for updates: $e');
      return null;
    } catch (e) {
      debugPrint('Error checking for updates: $e');
      return null;
    }
  }

  Future<List<GitHubReleaseInfo>> fetchRecentReleases({
    required String owner,
    required String repo,
    int perPage = 30,
    int page = 1,
  }) async {
    final result = await fetchRecentReleasesWithResult(
      owner: owner,
      repo: repo,
      perPage: perPage,
      page: page,
    );
    return result.releases;
  }

  Future<GitHubFetchResult> fetchRecentReleasesWithResult({
    required String owner,
    required String repo,
    int perPage = 30,
    int page = 1,
  }) async {
    try {
      final uri = Uri.https('api.github.com', '/repos/$owner/$repo/releases', {
        'per_page': '$perPage',
        'page': '$page',
      });
      final response = await _client
          .get(uri, headers: _headers())
          .timeout(_checkTimeout);

      if (response.statusCode != 200) {
        debugPrint(
          'Failed to fetch recent releases: ${response.statusCode} ${response.body}',
        );
        final errorType = _errorTypeFromStatus(response.statusCode);
        return GitHubFetchResult(releases: [], errorType: errorType);
      }

      final json = jsonDecode(response.body) as List<dynamic>;
      final releases = json
          .whereType<Map<String, dynamic>>()
          .map(_releaseFromJson)
          .toList();
      return GitHubFetchResult(releases: releases);
    } on TimeoutException catch (e) {
      debugPrint('Timeout fetching recent releases: $e');
      return const GitHubFetchResult(releases: [], errorType: 'timeout');
    } on SocketException catch (e) {
      debugPrint('Offline fetching recent releases: $e');
      return const GitHubFetchResult(releases: [], errorType: 'offline');
    } catch (e) {
      debugPrint('Error fetching recent releases: $e');
      // Rozlišení podle typu výjimky
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Failed host lookup')) {
        return const GitHubFetchResult(releases: [], errorType: 'offline');
      }
      return const GitHubFetchResult(releases: [], errorType: 'generic');
    }
  }

  static String _errorTypeFromStatus(int statusCode) {
    if (statusCode == 403 || statusCode == 429) return 'rateLimit';
    if (statusCode == 404) return 'notFound';
    if (statusCode >= 500) return 'serverError';
    return 'generic';
  }

  static GitHubReleaseInfo _releaseFromJson(Map<String, dynamic> json) {
    final rawAssets = (json['assets'] as List<dynamic>?) ?? const [];
    final assets = rawAssets
        .whereType<Map<String, dynamic>>()
        .map((assetJson) {
          final rawDigest = assetJson['digest'] as String?;
          String? digestSha256;
          if (rawDigest != null && rawDigest.startsWith('sha256:')) {
            digestSha256 = rawDigest.substring('sha256:'.length).toLowerCase();
          }
          return GitHubReleaseAsset(
            name: (assetJson['name'] as String?) ?? '',
            downloadUrl: (assetJson['browser_download_url'] as String?) ?? '',
            contentType: (assetJson['content_type'] as String?) ?? '',
            size: (assetJson['size'] as int?) ?? 0,
            digestSha256: digestSha256,
          );
        })
        .where((asset) => asset.name.isNotEmpty && asset.downloadUrl.isNotEmpty)
        .toList();

    return GitHubReleaseInfo(
      tagName: (json['tag_name'] as String?) ?? '',
      htmlUrl: json['html_url'] as String?,
      body: json['body'] as String?,
      assets: assets,
    );
  }

  /// Vybere nejvhodnější důvěryhodný APK asset pro dané ABI zařízení.
  static GitHubReleaseAsset? selectApkAsset(
    GitHubReleaseInfo release, {
    required String owner,
    required String repo,
    List<String> supportedAbis = const [],
  }) {
    final apkAssets = release.assets
        .where(
          (asset) =>
              asset.isApk &&
              asset.size > 0 &&
              asset.isTrustedUrl(owner: owner, repo: repo),
        )
        .toList();
    if (apkAssets.isEmpty) {
      return null;
    }
    if (apkAssets.length == 1) {
      return apkAssets.first;
    }

    for (final abi in supportedAbis) {
      final lowerAbi = abi.toLowerCase();
      for (final asset in apkAssets) {
        if (asset.name.toLowerCase().contains(lowerAbi)) {
          return asset;
        }
      }
    }

    for (final asset in apkAssets) {
      final lowerName = asset.name.toLowerCase();
      if (lowerName.contains('universal') || lowerName.contains('release')) {
        return asset;
      }
    }

    return apkAssets.first;
  }

  /// Získá očekávaný SHA-256 hash z digest pole assetu nebo z `SHA256SUMS.txt`.
  Future<String?> resolveExpectedSha256(
    GitHubReleaseInfo release,
    GitHubReleaseAsset apkAsset, {
    required String owner,
    required String repo,
  }) async {
    if (apkAsset.digestSha256 != null &&
        RegExp(r'^[a-f0-9]{64}$').hasMatch(apkAsset.digestSha256!)) {
      return apkAsset.digestSha256;
    }

    GitHubReleaseAsset? checksumAsset;
    for (final asset in release.assets) {
      final lower = asset.name.toLowerCase();
      if ((lower == 'sha256sums.txt' || lower == 'sha256sums') &&
          asset.isTrustedUrl(owner: owner, repo: repo)) {
        checksumAsset = asset;
        break;
      }
    }
    if (checksumAsset == null) {
      return null;
    }

    try {
      final response = await _client
          .get(Uri.parse(checksumAsset.downloadUrl), headers: _headers())
          .timeout(_checkTimeout);
      if (response.statusCode != 200) {
        return null;
      }
      return parseSha256FromSums(response.body, apkAsset.name);
    } catch (e) {
      debugPrint('Failed to fetch SHA256SUMS: $e');
      return null;
    }
  }

  static String? parseSha256FromSums(String content, String targetFileName) {
    final lines = content.split('\n');
    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final match = RegExp(
        r'^([a-fA-F0-9]{64})\s+\*?(.+)$',
      ).firstMatch(line);
      if (match == null) continue;
      final hash = match.group(1)!.toLowerCase();
      final fileName = match.group(2)!.trim();
      if (fileName == targetFileName ||
          fileName.endsWith('/$targetFileName') ||
          fileName.endsWith('\\$targetFileName')) {
        return hash;
      }
    }
    return null;
  }

  /// Ověří SHA-256 souboru na disku.
  static Future<bool> verifyFileSha256(File file, String expectedSha256) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase() == expectedSha256.toLowerCase();
  }

  void close() {
    _client.close();
  }
}
