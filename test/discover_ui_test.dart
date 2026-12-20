import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/core/theme/app_theme.dart';
import 'package:iqra/features/home/presentation/home_page.dart';
import 'package:iqra/models/book.dart';
import 'package:iqra/models/profile.dart';

void main() {
  for (final width in [320.0, 1280.0]) {
    testWidgets('Discover and status picker at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 720);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey<HomePageState>();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: HomePage(
              key: key,
              profile: const Profile(id: '1', username: 'Reader', email: ''),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final state = key.currentState!;
      state.books = const [
        Book(
          title: 'البيان في تفسير القرآن الكريم وتاريخ علوم القرآن',
          author: 'أبو القاسم الخوئي',
          genre: 'تفسير',
          rate: 8,
        ),
      ];
      state.searchError = null;
      tester.element(find.byType(HomePage)).markNeedsBuild();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set status'));
      await tester.pumpAndSettle();
      expect(find.text('Currently reading'), findsOneWidget);
      expect(find.text('Want to read'), findsOneWidget);
      expect(find.text('Read'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
