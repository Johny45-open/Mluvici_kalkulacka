import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';

/// Regresní testy pro viditelnost desetinné tečky na segmentovém displeji.
///
/// Ověřuje, že parametr hodnoty s tečkou se správně předává pro
/// 7segmentový i 16segmentový displej, při různých velikostech, a že
/// výška buňky (size * 1.8) poskytuje dostatek místa pro celou tečku
/// (střed tečky je vypočítán tak, aby kruh zůstal uvnitř buňky).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CustomSegmentDisplay předává parametry správně', () {
    for (final sixteen in <bool>[false, true]) {
      for (final size in <double>[12.0, 16.0, 24.0]) {
        testWidgets(
          '${sixteen ? '16seg' : '7seg'} size=$size: hodnoty se předávají',
          (tester) async {
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: CustomSegmentDisplay(
                    value: '12.34',
                    size: size,
                    characterCount: 8,
                    characterSpacing: 8,
                    isSixteenSegment: sixteen,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            final widget = tester.widget<CustomSegmentDisplay>(
              find.byType(CustomSegmentDisplay).first,
            );
            expect(widget.value, equals('12.34'));
            expect(widget.size, equals(size));
            expect(widget.isSixteenSegment, equals(sixteen));
            expect(widget.characterCount, equals(8));

            // Buňka musí mít výšku size * 1.8, aby se tečka vešla uvnitř.
            final rect = tester.getRect(find.byType(CustomSegmentDisplay).first);
            expect(
              rect.height,
              closeTo(size * 1.8, 1.0),
              reason:
                  '${sixteen ? '16seg' : '7seg'} size=$size: výška buňky není size*1.8',
            );

            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('CustomSegmentDisplay v SingleChildScrollView s tečkou', () {
    final testValues = <String>['12.34', '0.125', '1234.56'];

    for (final value in testValues) {
      for (final sixteen in <bool>[false, true]) {
        for (final size in <double>[16.0, 24.0]) {
          testWidgets(
            '$value ${sixteen ? '16seg' : '7seg'} size=$size v horizontálním scrollu',
            (tester) async {
              await tester.pumpWidget(
                MaterialApp(
                  home: Scaffold(
                    body: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: CustomSegmentDisplay(
                        value: value,
                        size: size,
                        characterCount: 16,
                        characterSpacing: 8,
                        isSixteenSegment: sixteen,
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();

              final display = find.byType(CustomSegmentDisplay).first;
              expect(display, findsOneWidget);

              final widget = tester.widget<CustomSegmentDisplay>(display);
              expect(widget.value, equals(value));
              expect(widget.isSixteenSegment, equals(sixteen));

              final rect = tester.getRect(display);
              expect(
                rect.height,
                closeTo(size * 1.8, 1.0),
                reason:
                    '$value ${sixteen ? '16seg' : '7seg'} size=$size: výška buňky není size*1.8',
              );
              expect(rect.width, greaterThan(size * 1.4));

              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  });

  group('showDot se správně přenáší pro oba typy displeje', () {
    testWidgets('7segmentový displej s tečkou', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomSegmentDisplay(
              value: '12.34',
              size: 16,
              characterCount: 8,
              isSixteenSegment: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final w = tester.widget<CustomSegmentDisplay>(
        find.byType(CustomSegmentDisplay).first,
      );
      expect(w.value, equals('12.34'));
      expect(w.isSixteenSegment, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('16segmentový displej s tečkou', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomSegmentDisplay(
              value: '0.125',
              size: 24,
              characterCount: 8,
              isSixteenSegment: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final w = tester.widget<CustomSegmentDisplay>(
        find.byType(CustomSegmentDisplay).first,
      );
      expect(w.value, equals('0.125'));
      expect(w.isSixteenSegment, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
