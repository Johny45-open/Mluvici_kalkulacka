/// Distribuční kanál, pro který byla aplikace sestavena.
///
/// Hodnota se do Dartu dostává při kompilaci přes `--dart-define=DIST_CHANNEL=...`
/// (viz `String.fromEnvironment` níže). Jde o **jednu ze tří úrovní** konfigurace,
/// které se musí shodovat:
///
/// 1. Product flavor v Gradle (`github` / `playstore`) – určuje zdrojové sady,
///    manifest a signing,
/// 2. `BuildConfig.DIST_CHANNEL` (nastavuje Gradle přes `buildConfigField`),
/// 3. Tato Dart konstanta (plní CI přes `--dart-define`).
///
/// Shodu všech tří úrovní vynucuje `tool/verify_dist_config.dart` – při jakémkoli
/// rozporu build selže. Za běhu navíc existuje pojistka: `MainActivity`
/// poskytuje kanál `dist_info` s hodnotou z `BuildConfig` a Dart ji porovnává
/// se svou compile-time hodnotou (viz [DistRuntimeCheck]).
///
/// **Bezpečný výchozí stav je [DistChannel.disabled]** – cokoli jiného než
/// přesně `github` nebo `playstore` se vyhodnotí jako `disabled`, tedy žádné
/// síťové volání aktualizátoru.
library;

import 'package:flutter/services.dart';

/// Surová hodnota z `--dart-define` (výchozí `disabled`).
///
/// Držíme ji jako samostatnou konstantu, aby ji šlo testovat bez závislosti
/// na compile-time prostředí buildu.
const String rawDistChannel = String.fromEnvironment(
  'DIST_CHANNEL',
  defaultValue: 'disabled',
);

enum DistChannel {
  /// Vypnuto – žádná kontrola aktualizací, žádné síťové volání.
  disabled,

  /// GitHub distribuce – vlastní aktualizátor (stažení APK + instalace).
  github,

  /// Google Play distribuce – aktualizace zajišťuje Play, žádný vlastní
  /// instalátor APK.
  playstore,
}

/// Zparsuje surovou hodnotu na [DistChannel].
///
/// Neplatná nebo neznámá hodnota → [DistChannel.disabled] (fail-safe).
DistChannel parseDistChannel(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'github':
      return DistChannel.github;
    case 'playstore':
      return DistChannel.playstore;
    default:
      return DistChannel.disabled;
  }
}

/// Aktivní distribuční kanál této build varianty.
DistChannel get distChannel => parseDistChannel(rawDistChannel);

/// Název kanálu pro `BuildConfig` a diagnostiku (`disabled`/`github`/`playstore`).
String distChannelName(DistChannel channel) => channel.name;

/// Výsledek porovnání Dart compile-time hodnoty s hodnotou z `BuildConfig`.
///
/// Hodnoty musí být stejná. Při rozporu se má aplikace chovat jako
/// [DistChannel.disabled] a rozpor oznámit.
enum DistRuntimeCheck {
  /// Shoda – konfigurace je konzistentní.
  match,

  /// Rozpor – Dart compile-time hodnota ≠ `BuildConfig.DIST_CHANNEL`.
  mismatch,

  /// Hodnotu z `BuildConfig` se nepodařilo získat (kanál nedostupný).
  unavailable,
}

/// Vyhodnotí shodu mezi Dart compile-time kanálem a hodnotou z `BuildConfig`.
DistRuntimeCheck evaluateDistRuntimeCheck(String? buildConfigValue) {
  if (buildConfigValue == null) return DistRuntimeCheck.unavailable;
  return parseDistChannel(buildConfigValue) == distChannel
      ? DistRuntimeCheck.match
      : DistRuntimeCheck.mismatch;
}

/// Kanál poskytující `BuildConfig.DIST_CHANNEL` (registruje `MainActivity`).
///
/// Mimo Android (a mimo build s touto registrací) volání skončí
/// `MissingPluginException`, které [checkDistRuntimeChannel] převede na
/// [DistRuntimeCheck.unavailable].
const MethodChannel distInfoChannel = MethodChannel(
  'com.example.mluvici_kalkulacka/dist_info',
);

/// Načte hodnotu z `BuildConfig` přes kanál `dist_info` a porovná ji se
/// svou compile-time hodnotou.
///
/// Nikdy nespadne: chybějící kanál → [DistRuntimeCheck.unavailable].
Future<DistRuntimeCheck> checkDistRuntimeChannel() async {
  try {
    final value = await distInfoChannel.invokeMethod<String>('getDistChannel');
    return evaluateDistRuntimeCheck(value);
  } catch (_) {
    return DistRuntimeCheck.unavailable;
  }
}
