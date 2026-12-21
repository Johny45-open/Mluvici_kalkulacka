// Fail-closed kontrola souladu distribuční konfigurace.
//
// Hledá rozpor mezi třemi úrovněmi, které se musí shodovat:
//   1. product flavor v `android/app/build.gradle.kts` (zdrojové sady, manifest),
//   2. `BuildConfig.DIST_CHANNEL` (stejný Gradle soubor, buildConfigField),
//   3. Dart `--dart-define=DIST_CHANNEL` (vyplňuje CI, výchozí `disabled`),
// a zároveň hlídá, že Play varianta fyzicky neobsahuje aktualizátor APK.
//
// Spouští se v CI před buildem. Jakýkoli rozpor = exit 1, build se nesmí
// pustit dál. Žádné hledání textu v binárce – kontrolují se jen zdrojáky.
//
// Použití: dart run tool/verify_dist_config.dart

import 'dart:io';

// MEZIKROK MIGRACE: dočasně com.example (GitHub instalace potřebují přijmout
// aktualizaci se ZIP zálohou). Cílový stav po migraci: cz.johny45.mluvici_kalkulacka.
const String expectedApplicationId = 'com.example.mluvici_kalkulacka';
const String expectedNamespace = 'com.example.mluvici_kalkulacka';

final List<String> _errors = <String>[];

void _fail(String message) => _errors.add(message);

/// Vrátí obsah souboru, nebo hlásí chybu a vrátí null.
String? _read(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    _fail('Soubor chybí: $path');
    return null;
  }
  return file.readAsStringSync();
}

void _requireContains(String source, String needle, String what) {
  if (!source.contains(needle)) {
    _fail('$what: nenalezeno `$needle`');
  }
}

void _requireNotContains(String source, String needle, String what) {
  if (source.contains(needle)) {
    _fail('$what: nesmí obsahovat `$needle`');
  }
}

void main() {
  // --- 1. Gradle: applicationId, namespace, flavory, BuildConfig ----------
  final gradle = _read('android/app/build.gradle.kts');
  if (gradle != null) {
    _requireContains(
      gradle,
      'applicationId = "$expectedApplicationId"',
      'build.gradle.kts (stejné applicationId pro obě varianty)',
    );
    _requireContains(
      gradle,
      'namespace = "$expectedNamespace"',
      'build.gradle.kts (namespace se nesměňuje – MethodChannel názvy)',
    );
    _requireContains(
      gradle,
      'create("github")',
      'build.gradle.kts (flavor github)',
    );
    _requireContains(
      gradle,
      'create("playstore")',
      'build.gradle.kts (flavor playstore)',
    );
    _requireContains(
      gradle,
      'buildConfigField("String", "DIST_CHANNEL", "\\"github\\"")',
      'build.gradle.kts (BuildConfig pro github)',
    );
    _requireContains(
      gradle,
      'buildConfigField("String", "DIST_CHANNEL", "\\"playstore\\"")',
      'build.gradle.kts (BuildConfig pro playstore)',
    );
  }

  // --- 2. Dart: bezpečný výchozí stav ------------------------------------
  final distChannel = _read('lib/dist_channel.dart');
  if (distChannel != null) {
    _requireContains(
      distChannel,
      "defaultValue: 'disabled'",
      'dist_channel.dart (výchozí DIST_CHANNEL musí být disabled)',
    );
  }

  // --- 3. CI: github build míří na github flavor --------------------------
  final workflow = _read('.github/workflows/flutter_release.yml');
  if (workflow != null) {
    _requireContains(
      workflow,
      '--flavor github',
      'workflow (APK build musí cílit flavor github)',
    );
    _requireContains(
      workflow,
      '--dart-define=DIST_CHANNEL=github',
      'workflow (APK build musí dostat DIST_CHANNEL=github)',
    );
    _requireContains(
      workflow,
      '--flavor playstore',
      'workflow (AAB build musí cílit flavor playstore)',
    );
    _requireContains(
      workflow,
      '--dart-define=DIST_CHANNEL=playstore',
      'workflow (AAB build musí dostat DIST_CHANNEL=playstore)',
    );
    // Fail-closed: bez vyplněného očekávaného otisku se nesmí build pustit.
    _requireContains(
      workflow,
      'EXPECTED_CERT_SHA256 je povinné',
      'workflow (povinná kontrola očekávaného otisku certifikátu)',
    );
  }

  // --- 4. Oprávnění a aktualizátor jen ve flavor github -------------------
  final mainManifest = _read('android/app/src/main/AndroidManifest.xml');
  if (mainManifest != null) {
    _requireNotContains(
      mainManifest,
      'REQUEST_INSTALL_PACKAGES',
      'main manifest (Play varianta nesmí mít oprávnění na instalaci APK)',
    );
  }

  final githubManifest = _read('android/app/src/github/AndroidManifest.xml');
  if (githubManifest != null) {
    _requireContains(
      githubManifest,
      'REQUEST_INSTALL_PACKAGES',
      'github manifest (bez něj github updater nefunguje)',
    );
  }

  final playstoreDir = Directory('android/app/src/playstore');
  if (playstoreDir.existsSync()) {
    final playstoreUpdater = File(
      'android/app/src/playstore/kotlin/com/example/mluvici_kalkulacka/'
      'AppUpdaterHelper.kt',
    );
    if (playstoreUpdater.existsSync()) {
      _fail('Playstore flavor nesmí obsahovat AppUpdaterHelper.kt');
    }
  }

  final mainUpdater = File(
    'android/app/src/main/kotlin/com/example/mluvici_kalkulacka/'
    'AppUpdaterHelper.kt',
  );
  if (mainUpdater.existsSync()) {
    _fail('AppUpdaterHelper.kt musí být jen ve flavor github, ne v src/main');
  }

  // --- Výsledek -----------------------------------------------------------
  if (_errors.isEmpty) {
    stdout.writeln('verify_dist_config: konfigurace kanálů je konzistentní.');
    return;
  }

  stderr.writeln('verify_dist_config: NÁLEZY (${_errors.length}):');
  for (final error in _errors) {
    stderr.writeln('  - $error');
  }
  exit(1);
}
