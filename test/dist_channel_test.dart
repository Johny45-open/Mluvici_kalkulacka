import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/dist_channel.dart';
import 'package:mluvici_kalkulacka/updater_provider.dart';

void main() {
  group('parseDistChannel', () {
    test('github a playstore se rozpoznají (case-insensitive)', () {
      expect(parseDistChannel('github'), DistChannel.github);
      expect(parseDistChannel('GITHUB'), DistChannel.github);
      expect(parseDistChannel('playstore'), DistChannel.playstore);
      expect(parseDistChannel('PlayStore'), DistChannel.playstore);
    });

    test('cokoli jiného je disabled (fail-safe)', () {
      expect(parseDistChannel(''), DistChannel.disabled);
      expect(parseDistChannel('disabled'), DistChannel.disabled);
      expect(parseDistChannel('github2'), DistChannel.disabled);
      expect(parseDistChannel('play-store'), DistChannel.disabled);
      expect(parseDistChannel(' github '), DistChannel.github);
      expect(parseDistChannel('something-else'), DistChannel.disabled);
    });
  });

  group('výchozí stav buildu bez dart-define', () {
    test('rawDistChannel je disabled – žádné síťové volání', () {
      // Testy se spouštějí bez --dart-define, takže musí platit bezpečný
      // výchozí stav.
      expect(rawDistChannel, 'disabled');
      expect(distChannel, DistChannel.disabled);
    });
  });

  group('evaluateDistRuntimeCheck', () {
    test('shoda hodnot = match', () {
      expect(
        evaluateDistRuntimeCheck('github'),
        parseDistChannel('github') == distChannel
            ? DistRuntimeCheck.match
            : DistRuntimeCheck.mismatch,
      );
      expect(evaluateDistRuntimeCheck(null), DistRuntimeCheck.unavailable);
    });

    test('rozdílná hodnota = mismatch', () {
      // Compile-time kanál je disabled, BuildConfig tvrdí github → rozpor.
      final result = evaluateDistRuntimeCheck(
        distChannel == DistChannel.github ? 'playstore' : 'github',
      );
      expect(result, DistRuntimeCheck.mismatch);
    });

    test('neplatná hodnota z BuildConfig se rovná disabled', () {
      expect(parseDistChannel('garbage'), DistChannel.disabled);
      expect(
        evaluateDistRuntimeCheck('garbage'),
        distChannel == DistChannel.disabled
            ? DistRuntimeCheck.match
            : DistRuntimeCheck.mismatch,
      );
    });
  });

  group('updaterProviderFor', () {
    test('disabled vypíná vše', () {
      final p = updaterProviderFor(DistChannel.disabled);
      expect(p.supportsInAppInstall, isFalse);
      expect(p.autoCheckOnStartup, isFalse);
      expect(p.storeUrl, isNull);
    });

    test('github umí in-app instalaci i auto-kontrolu', () {
      final p = updaterProviderFor(DistChannel.github);
      expect(p.supportsInAppInstall, isTrue);
      expect(p.autoCheckOnStartup, isTrue);
      expect(p.storeUrl, contains('github.com'));
    });

    test('playstore neumí in-app instalaci, odkazuje na Play', () {
      final p = updaterProviderFor(DistChannel.playstore);
      expect(p.supportsInAppInstall, isFalse);
      expect(p.autoCheckOnStartup, isFalse);
      expect(p.storeUrl, contains('play.google.com'));
      expect(p.storeUrl, contains('cz.johny45.mluvici_kalkulacka'));
    });

    test('activeUpdaterProvider odpovídá compile-time kanálu', () {
      expect(
        activeUpdaterProvider.runtimeType,
        updaterProviderFor(distChannel).runtimeType,
      );
    });
  });
}
