import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:neurotrack/theme/platform_tokens.dart';
import 'package:neurotrack/ui/adaptive/adaptive_button.dart';
import 'package:neurotrack/ui/adaptive/adaptive_card.dart';

void main() {
  testWidgets('Adaptive components render with PlatformTokens', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTokens.buildThemeData(),
        home: Scaffold(
          body: AdaptiveCard(
            elevated: true,
            child: AdaptiveButton(
              label: 'Start Block',
              variant: AdaptiveButtonVariant.primary,
              onPressed: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Start Block'), findsOneWidget);
    await tester.tap(find.text('Start Block'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });
}