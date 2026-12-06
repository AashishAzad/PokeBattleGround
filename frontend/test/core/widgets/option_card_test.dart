import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/features/type_clash/presentation/widgets/difficulty_selector.dart';

/// Regression test: option cards (e.g. "Choose a difficulty") must never
/// overflow, whatever the screen size or system text size. Any RenderFlex
/// overflow fails a widget test automatically.
void main() {
  const screenSizes = [
    Size(320, 568), // small phone, portrait
    Size(568, 320), // small phone, landscape (Type Clash is landscape-locked)
    Size(844, 390), // modern phone, landscape
    Size(1280, 800), // tablet / desktop
  ];
  const textScales = [1.0, 1.3, 2.0];

  for (final size in screenSizes) {
    for (final scale in textScales) {
      testWidgets(
        'DifficultySelector fits at ${size.width.toInt()}x'
        '${size.height.toInt()}, text x$scale',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.dark,
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(scale),
                ),
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: DifficultySelector(onSelect: (_) {}),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Hard'), findsOneWidget);
        },
      );
    }
  }
}
