import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/core/theme/app_theme.dart';
import 'package:iqra/features/home/presentation/home_shell.dart';
import 'package:iqra/models/profile.dart';

void main() {
  for (final width in [320.0, 960.0, 1440.0]) {
    testWidgets('Reader navigation at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const HomeShell(
            profile: Profile(
              id: '1',
              username: 'Reader',
              email: 'reader@example.org',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final nav = find.byType(width < 900 ? NavigationBar : NavigationRail);
      for (final label in ['My library', 'Readers', 'Profile', 'Discover']) {
        await tester.tap(
          find.descendant(of: nav, matching: find.text(label)).last,
        );
        await tester.pumpAndSettle();
        if (label == 'My library') {
          await tester.tap(find.widgetWithText(ChoiceChip, 'Read'));
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Read'))
                .selected,
            isTrue,
          );
        }
        if (label == 'Profile') expect(find.text('My profile'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
