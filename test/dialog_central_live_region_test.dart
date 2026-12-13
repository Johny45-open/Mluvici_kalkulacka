import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regresní testy centrální oznamovací oblasti dialogů.
///
/// `showAppDialog` přidává KAŽDÉ dialogové trase vlastní
/// `_DialogAnnouncementRegion` (bez zásahu do jednotlivých AlertDialogů),
/// takže oznámení přes `announceEvent` je vždy vidět okamžitě – živý
/// region leží uvnitř trasy, nad její vlastní modální bariérou (která by
/// jinak sémantiku hlavní obrazovky zablokovala a oznámení se ozvalo až
/// po zavření dialogu). Vnořené dialogy řeší zásobník publisherů:
/// aktivní je vždy nejvýše otevřený dialog, po jeho zavření se vrátí
/// rodič a po zavření posledního globální oblast.
///
/// Poznámka k hledání: oznamovací oblast je SOUROZENEC `AlertDialog`
/// (oba leží ve stavbě dialogové trasy), proto se hledá přes svůj klíč
/// `dialog_announcement_live_region` a vlastnictví zprávy se ověřuje přes
/// ancestor `_DialogAnnouncementRegion` – nikoli přes `find.descendant(of:
/// AlertDialog)`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const dialogLiveRegionKey = ValueKey<String>(
    'dialog_announcement_live_region',
  );
  const globalLiveRegionKey = ValueKey<String>(
    'global_announcement_live_region',
  );

  final List<String> ttsLog = <String>[];
  bool? accessibilityMockResult = false;
  bool hangAccessibilityDetection = false;

  setUp(() {
    ttsLog.clear();
    accessibilityMockResult = false;
    hangAccessibilityDetection = false;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'modeQuestionAsked': true,
      'quickSetupCompleted': true,
      'quickAccessFunctions': <String>[],
    });

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
      MethodCall call,
    ) async {
      if (call.method == 'speak') {
        ttsLog.add(call.arguments as String? ?? '');
      }
      return 1;
    });
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.example.mluvici_kalkulacka/accessibility'),
      (MethodCall call) async {
        if (hangAccessibilityDetection) {
          await Completer<bool?>().future;
          return null;
        }
        return accessibilityMockResult;
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (MethodCall call) async => <String, Object>{
        'appName': 'mluvici_kalkulacka',
        'packageName': 'com.example.mluvici_kalkulacka',
        'version': '6.2.0',
        'buildNumber': '1',
      },
    );
  });

  Future<dynamic> pumpApp(
    WidgetTester tester, {
    ScreenReaderMode mode = ScreenReaderMode.on,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'modeQuestionAsked': true,
      'quickSetupCompleted': true,
      'quickAccessFunctions': <String>[],
      'globalSettingsV3': jsonEncode(
        GlobalSettings.defaults().copyWith(screenReaderMode: mode).toJson(),
      ),
    });
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.localeTestValue = const Locale('cs');
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const ScientificCalculatorApp());
    await tester.pumpAndSettle();
    final state = tester.state(find.byType(CalculatorScreen)) as dynamic;
    (state.mainFocusNodeForTest as FocusNode).requestFocus();
    await tester.pump();
    final bool? expectedActive = switch (mode) {
      ScreenReaderMode.on => true,
      ScreenReaderMode.off => false,
      ScreenReaderMode.auto => accessibilityMockResult,
    };
    expect(state.isScreenReaderActiveForTest, expectedActive);
    // Uvítací hláška při startu (v OFF režimu přes TTS, v ON přes live
    // region) nesmí zůstat v logu ani v regionu – nechat ji vypršet.
    await tester.pump(const Duration(seconds: 5));
    ttsLog.clear();
    return state;
  }

  /// Otevře vědecký režim (stejná cesta jako existující quick_access test).
  Future<dynamic> pumpAppInScientificMode(WidgetTester tester) async {
    final state = await pumpApp(tester);
    state.switchModeForTest(CalculatorMode.scientific);
    await tester.pump();
    return state;
  }

  List<SemanticsNode> semanticsNodes(WidgetTester tester) {
    // Test binding vystavuje aktivní sémantický strom přes tohoto ownera.
    // ignore: deprecated_member_use
    final owner = tester.binding.pipelineOwner.semanticsOwner;
    expect(owner, isNotNull, reason: 'Vyžaduje ensureSemantics()');
    final nodes = <SemanticsNode>[];
    void visit(SemanticsNode node) {
      nodes.add(node);
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }

    visit(owner!.rootSemanticsNode!);
    return nodes;
  }

  List<SemanticsNode> nodesWithLabel(WidgetTester tester, String label) =>
      semanticsNodes(
        tester,
      ).where((node) => node.getSemanticsData().label == label).toList();

  /// Widgety oznamovacích oblastí dialogů (v pořadí stromu: první = nejnižší
  /// dialog, poslední = nejvýše otevřený). Globální oblast má jiný typ
  /// widgetu, takže sem nevstupuje.
  Finder regionWidgets() => find.byWidgetPredicate(
    (widget) => widget.runtimeType.toString() == '_DialogAnnouncementRegion',
  );

  /// Transientní živý uzel dialogové oblasti – vzniká až při publikování
  /// (prázdný controller renderuje jen `SizedBox` bez sémantiky).
  Finder dialogLiveRegion() => find.byKey(dialogLiveRegionKey);

  /// Oblast, která vlastní právě publikovanou zprávu: její transientní
  /// `Semantics` uzel je potomkem widgetu `_DialogAnnouncementRegion`.
  Finder owningRegionOfMessage() => find.ancestor(
    of: dialogLiveRegion(),
    matching: regionWidgets(),
  );

  Future<void> pumpAnnouncement(WidgetTester tester) async {
    await tester.pump(Duration.zero);
    await tester.pump(Duration.zero);
  }

  void expectRegionMessage(WidgetTester tester, Finder region, String message) {
    expect(region, findsOneWidget);
    final data = tester.getSemantics(region).getSemanticsData();
    expect(data.flagsCollection.isLiveRegion, isTrue);
    expect(data.label, message);
  }

  /// Zpráva je v oblasti **nejvýše otevřeného** dialogu (poslední
  /// `_DialogAnnouncementRegion` ve stromu), nikoli v rodičovské oblasti
  /// ani v globální oblasti za bariérou.
  void expectMessageInTopDialogRegion(WidgetTester tester, String message) {
    expectRegionMessage(tester, dialogLiveRegion(), message);
    final regions = regionWidgets().evaluate();
    expect(regions, isNotEmpty, reason: 'musí existovat dialogová oblast');
    final owner = owningRegionOfMessage().evaluate();
    expect(owner, hasLength(1));
    expect(
      identical(owner.single, regions.last),
      isTrue,
      reason: 'zpráva musí být v oblasti nejvýše otevřeného dialogu',
    );
    // Globální oblast za bariérou zprávu nemá.
    final global = find.byKey(globalLiveRegionKey);
    if (global.evaluate().isNotEmpty) {
      expect(
        tester.getSemantics(global).getSemanticsData().label,
        isNot(message),
      );
    }
  }

  /// Zpráva je v globální oblasti (žádný dialog není otevřený).
  void expectMessageInGlobalRegion(WidgetTester tester, String message) {
    expect(dialogLiveRegion(), findsNothing);
    expectRegionMessage(tester, find.byKey(globalLiveRegionKey), message);
    expect(nodesWithLabel(tester, message), hasLength(1));
  }

  /// Každý otevřený dialog (jedna dialogová trasa = jeden `AlertDialog`)
  /// musí mít právě jednu oznamovací oblast – centrálně ze `showAppDialog`,
  /// bez ručního vkládání do `actions`.
  void expectRegionsMatchOpenDialogs() {
    final dialogCount = find.byType(AlertDialog).evaluate().length;
    expect(dialogCount, greaterThan(0), reason: 'musí být otevřený dialog');
    expect(
      regionWidgets(),
      findsNWidgets(dialogCount),
      reason: 'každý otevřený dialog musí mít právě jednu oblast',
    );
  }

  Future<void> closeTopDialog(WidgetTester tester) async {
    Navigator.of(tester.element(find.byType(AlertDialog).last)).pop();
    await tester.pumpAndSettle();
  }

  /// Ukončí test bez pending timeru: živý region má 5sekundovou expiraci.
  Future<void> expireLiveRegions(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
  }

  /// Otevře Nastavení přístupnosti a nad něj vnořený editor profilu
  /// (stejná dvojice jako v reálném scénáři: uživatel upravuje profil
  /// z dialogu Nastavení přístupnosti).
  Future<dynamic> openNestedEditor(WidgetTester tester) async {
    final state = await pumpApp(tester);
    state.showAccessibilityDialogForTest();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(state.startEditingForTest('standard'), isTrue);
    state.openEditorDialogForTest();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNWidgets(2));
    return state;
  }

  group('centrální oznamovací oblast dialogu', () {
    testWidgets('oznámení je okamžitě v oblasti otevřeného dialogu', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      state.showAccessibilityDialogForTest();
      await tester.pumpAndSettle();
      expectRegionsMatchOpenDialogs();

      const message = 'Změna byla uložena.';
      final countBefore = state.publishedAnnouncementCountForTest as int;
      await state.announceEvent(
        message,
        category: SpeechCategory.actionConfirm,
      );
      await pumpAnnouncement(tester);

      expectMessageInTopDialogRegion(tester, message);
      // Právě jeden uzel se touto label v celém stromě → za bariérou
      // dialogu žádná druhá (globální) kopie nevznikla.
      expect(nodesWithLabel(tester, message), hasLength(1));
      expect(
        state.publishedAnnouncementCountForTest as int,
        countBefore + 1,
      );
      expect(ttsLog, isEmpty);

      await closeTopDialog(tester);
      await expireLiveRegions(tester);
    });

    testWidgets('druhá změna přepíše label téže oblasti', (tester) async {
      final state = await pumpApp(tester);
      state.showAccessibilityDialogForTest();
      await tester.pumpAndSettle();

      const first = 'První změna byla uložena.';
      const second = 'Druhá změna byla uložena.';
      final countBefore = state.publishedAnnouncementCountForTest as int;

      await state.announceEvent(
        first,
        category: SpeechCategory.actionConfirm,
      );
      await pumpAnnouncement(tester);
      expectMessageInTopDialogRegion(tester, first);

      await state.announceEvent(
        second,
        category: SpeechCategory.actionConfirm,
      );
      await pumpAnnouncement(tester);
      expectMessageInTopDialogRegion(tester, second);
      expect(nodesWithLabel(tester, first), isEmpty);
      expect(nodesWithLabel(tester, second), hasLength(1));
      expect(
        state.publishedAnnouncementCountForTest as int,
        countBefore + 2,
      );
      expect(ttsLog, isEmpty);

      await closeTopDialog(tester);
      await expireLiveRegions(tester);
    });

    testWidgets('stejná zpráva dvakrát vyprázdní a znovu naplní region', (
      tester,
    ) async {
      final state = await pumpApp(tester);
      state.showAccessibilityDialogForTest();
      await tester.pumpAndSettle();

      const message = 'Hodnota byla zkopírována.';
      final countBefore = state.publishedAnnouncementCountForTest as int;
      for (var i = 0; i < 2; i++) {
        await state.announceEvent(
          message,
          category: SpeechCategory.actionConfirm,
        );
        await tester.pump(Duration.zero);
        // První pump: region je kvůli detekci opakování prázdný.
        expect(dialogLiveRegion(), findsNothing);
        await tester.pump(Duration.zero);
        expectMessageInTopDialogRegion(tester, message);
        expect(nodesWithLabel(tester, message), hasLength(1));
      }
      expect(
        state.publishedAnnouncementCountForTest as int,
        countBefore + 2,
      );
      expect(ttsLog, isEmpty);

      await closeTopDialog(tester);
      await expireLiveRegions(tester);
    });

    testWidgets('vnořený dialog: zpráva jde do oblasti horního dialogu', (
      tester,
    ) async {
      final state = await openNestedEditor(tester);

      const message = 'Profil byl uložen.';
      final countBefore = state.publishedAnnouncementCountForTest as int;
      await state.announceEvent(
        message,
        category: SpeechCategory.actionConfirm,
      );
      await pumpAnnouncement(tester);

      // Oba dialogy mají vlastní oblast, zpráva je v té horní (editor).
      expectRegionsMatchOpenDialogs();
      expectMessageInTopDialogRegion(tester, message);
      expect(nodesWithLabel(tester, message), hasLength(1));
      expect(
        state.publishedAnnouncementCountForTest as int,
        countBefore + 1,
      );
      expect(ttsLog, isEmpty);

      await closeTopDialog(tester);
      await expireLiveRegions(tester);
    });

    testWidgets('po zavření vnořeného dialogu se oznámení vrátí rodiči', (
      tester,
    ) async {
      final state = await openNestedEditor(tester);

      // Zavřít vnořený dialog (editor) → zásobník publisherů vrátí
      // rodiče (Nastavení přístupnosti), nikoli prázdný slot.
      await closeTopDialog(tester);
      expect(find.byType(AlertDialog), findsOneWidget);

      const message = 'Velikost písma byla upravena.';
      final countBefore = state.publishedAnnouncementCountForTest as int;
      await state.announceEvent(
        message,
        category: SpeechCategory.actionConfirm,
      );
      await pumpAnnouncement(tester);

      expectMessageInTopDialogRegion(tester, message);
      expect(nodesWithLabel(tester, message), hasLength(1));
      expect(
        state.publishedAnnouncementCountForTest as int,
        countBefore + 1,
      );
      expect(ttsLog, isEmpty);

      await closeTopDialog(tester);
      await expireLiveRegions(tester);
    });

    testWidgets('po zavření posledního dialogu se oznámení vrátí do globální '
        'oblasti', (tester) async {
      final state = await pumpApp(tester);
      state.showAccessibilityDialogForTest();
      await tester.pumpAndSettle();
      await closeTopDialog(tester);
      expect(find.byType(AlertDialog), findsNothing);

      const message = 'Režim byl přepnut.';
      final countBefore = state.publishedAnnouncementCountForTest as int;
      await state.announceEvent(
        message,
        category: SpeechCategory.actionConfirm,
      );
      await pumpAnnouncement(tester);

      expectMessageInGlobalRegion(tester, message);
      expect(
        state.publishedAnnouncementCountForTest as int,
        countBefore + 1,
      );
      expect(ttsLog, isEmpty);

      await expireLiveRegions(tester);
    });
  });

  group('výběr kanálu podle aktivní čtečky', () {
    testWidgets('čtečka ON: jen Semantics kanál, žádné vlastní TTS', (
      tester,
    ) async {
      final state = await pumpApp(tester, mode: ScreenReaderMode.on);
      state.showAccessibilityDialogForTest();
      await tester.pumpAndSettle();
      ttsLog.clear();

      const message = 'Přepínač byl zapnut.';
      final countBefore = state.publishedAnnouncementCountForTest as int;
      await state.announceEvent(
        message,
        category: SpeechCategory.actionConfirm,
      );
      await pumpAnnouncement(tester);

      expect(ttsLog, isEmpty);
      expect(
        state.publishedAnnouncementCountForTest as int,
        countBefore + 1,
      );
      expectMessageInTopDialogRegion(tester, message);

      await closeTopDialog(tester);
      await expireLiveRegions(tester);
    });

    testWidgets('čtečka OFF: jen vlastní TTS, žádná změna live regionu', (
      tester,
    ) async {
      final state = await pumpApp(tester, mode: ScreenReaderMode.off);
      state.showAccessibilityDialogForTest();
      await tester.pumpAndSettle();
      ttsLog.clear();

      const message = 'Přepínač byl vypnut.';
      final countBefore = state.publishedAnnouncementCountForTest as int;
      await state.announceEvent(
        message,
        category: SpeechCategory.actionConfirm,
      );
      await tester.pumpAndSettle();

      expect(ttsLog, <String>[state.sentenceToSpeechForTest(message)]);
      expect(state.publishedAnnouncementCountForTest as int, countBefore);
      // Při vypnuté čtečce se live region neplní.
      expect(dialogLiveRegion(), findsNothing);

      await closeTopDialog(tester);
      await expireLiveRegions(tester);
    });
  });

  group('centrální injektce místo ručního vkládání', () {
    testWidgets('každý dialog otevřený přes showAppDialog má oblast právě '
        'jednou', (tester) async {
      final state = await pumpApp(tester);

      state.showAccessibilityDialogForTest();
      await tester.pumpAndSettle();
      expectRegionsMatchOpenDialogs();
      await closeTopDialog(tester);

      // Future se smí čekat AŽ po zavření dialogu (dokončí se při popu) –
      // předčasné await by test zablokovalo na 10 minut.
      final quickSetupDone = state.showQuickSetupDialogForTest();
      await tester.pumpAndSettle();
      expectRegionsMatchOpenDialogs();
      await closeTopDialog(tester);
      await quickSetupDone;

      state.showStatsSetsDialogForTest();
      await tester.pumpAndSettle();
      expectRegionsMatchOpenDialogs();
      await closeTopDialog(tester);

      await expireLiveRegions(tester);
    });

    test('lib obsahuje právě jediné volání showDialog a žádné Navigator.push', () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue, reason: 'běh z kořene projektu');

      final showDialogFiles = <String>[];
      final navigatorPushFiles = <String>[];
      final showDialogCall = RegExp(r'\bshowDialog\b\s*\(');
      final showDialogTyped = RegExp(r'\bshowDialog\s*<');
      final navigatorPush = RegExp(r'\bNavigator\s*\.\s*push\b');

      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final content = entity.readAsStringSync();
        if (showDialogCall.hasMatch(content) ||
            showDialogTyped.hasMatch(content)) {
          showDialogFiles.add(entity.path);
        }
        if (navigatorPush.hasMatch(content)) {
          navigatorPushFiles.add(entity.path);
        }
      }

      expect(
        showDialogFiles,
        <String>['lib${Platform.pathSeparator}calculator_screen.dart'],
        reason:
            'otevírání dialogů musí zůstat soustředěné v showAppDialog – '
            'jinak by nový dialog nedostal oznamovací oblast automaticky',
      );
      expect(
        navigatorPushFiles,
        isEmpty,
        reason: 'dialogy se nesmějí otevírat přes Navigator.push',
      );
    });
  });
}
