import 'package:url_launcher/url_launcher.dart';

import 'dist_channel.dart';

/// Abstrakce chování aktualizací podle distribučního kanálu.
///
/// Dart kód (UI v `calculator_screen.dart`) nikdy nerozhoduje přímo, jestli
/// smí kontrolovat aktualizace nebo instalovat APK – vždy se zeptá tohoto
/// poskytovatele. Tím Play varianta nemůže omylem spustit GitHub flow.
///
/// Fyzické oddělení je na Android straně (kanál `app_updater` se v play
/// buildu vůbec neregistruje); toto rozhraní je chovací pojistka na Dart
/// straně, aby se nikdy nevolala metoda, kterou build nemá.
abstract class UpdaterProvider {
  /// Zda build umí stáhnout a nainstalovat APK přímo v aplikaci.
  ///
  /// `true` jen u kanálu [DistChannel.github] – ten jako jediný má
  /// `AppUpdaterHelper` a oprávnění `REQUEST_INSTALL_PACKAGES`.
  bool get supportsInAppInstall;

  /// Zda se mají po startu aplikace automaticky kontrolovat aktualizace.
  bool get autoCheckOnStartup;

  /// URL obchodu/pro stránky, kde jsou aktualizace k dispozici.
  ///
  /// `null` = nemá smysl otevírat žádnou stránku.
  String? get storeUrl;

  /// Otevře stránku s aktualizacemi (Play Store / GitHub Releases).
  ///
  /// Vrací `true`, se se otevřít podařilo. U kanálu bez [storeUrl] je to
  /// no-op a vrací `false`.
  Future<bool> openStorePage();
}

/// Kanál bez aktualizací – bezpečný výchozí stav.
class DisabledUpdaterProvider implements UpdaterProvider {
  const DisabledUpdaterProvider();

  @override
  bool get supportsInAppInstall => false;

  @override
  bool get autoCheckOnStartup => false;

  @override
  String? get storeUrl => null;

  @override
  Future<bool> openStorePage() async => false;
}

/// GitHub distribuce – vlastní aktualizátor (stažení APK + instalace).
class GitHubUpdaterProvider implements UpdaterProvider {
  const GitHubUpdaterProvider();

  static const String _releasesUrl =
      'https://github.com/Johny45-open/Mluvici_kalkulacka/releases';

  @override
  bool get supportsInAppInstall => true;

  @override
  bool get autoCheckOnStartup => true;

  @override
  String? get storeUrl => _releasesUrl;

  @override
  Future<bool> openStorePage() => _launchExternal(_releasesUrl);
}

/// Google Play distribuce – aktualizace zajišťuje Play, žádný vlastní
/// instalátor APK.
class PlayStoreUpdaterProvider implements UpdaterProvider {
  const PlayStoreUpdaterProvider();

  static const String _playStoreUrl =
      'https://play.google.com/store/apps/details?id=cz.johny45.mluvici_kalkulacka';

  @override
  bool get supportsInAppInstall => false;

  @override
  bool get autoCheckOnStartup => false;

  @override
  String? get storeUrl => _playStoreUrl;

  @override
  Future<bool> openStorePage() => _launchExternal(_playStoreUrl);
}

/// Vrátí poskytovatele pro daný kanál.
///
/// Neznámá hodnota nikdy nespadne – vrací se [DisabledUpdaterProvider].
UpdaterProvider updaterProviderFor(DistChannel channel) {
  switch (channel) {
    case DistChannel.github:
      return const GitHubUpdaterProvider();
    case DistChannel.playstore:
      return const PlayStoreUpdaterProvider();
    case DistChannel.disabled:
      return const DisabledUpdaterProvider();
  }
}

/// Výchozí poskytovatel podle compile-time konfigurace buildu.
UpdaterProvider get activeUpdaterProvider => updaterProviderFor(distChannel);

Future<bool> _launchExternal(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
