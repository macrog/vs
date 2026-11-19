import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/l10n/strings.dart';
import 'package:volleyball_stats/ui/screens/guide_screen.dart';
import 'package:volleyball_stats/ui/screens/settings_screen.dart';
import 'package:volleyball_stats/ui/store_scope.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('guide follows the selected language and supports swiping', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(400, 888)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final store = await AppStore.load();
    store.setLanguage(AppLanguage.es);

    await tester.pumpWidget(
      MaterialApp(
        home: StoreScope(store: store, child: const SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.guide));
    await tester.pumpAndSettle();

    expect(find.byType(GuideScreen), findsOneWidget);
    expect(find.text(S.guidePageTitle(0)), findsOneWidget);
    expect(find.text(S.guideBasics), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();

    expect(find.text(S.guidePageTitle(1)), findsOneWidget);
    expect(find.text(S.guidePageCount(2, 10)), findsOneWidget);

    for (var page = 2; page < 10; page++) {
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();
    }

    expect(find.text(S.guidePageTitle(9)), findsOneWidget);
    expect(find.text(S.guidePageBody(9)), findsOneWidget);
    expect(find.text(S.guideStatsReference), findsOneWidget);
    expect(find.text(S.guidePageCount(10, 10)), findsOneWidget);
    for (final (label, meaning) in S.statsLegend) {
      expect(find.textContaining('$label: $meaning'), findsOneWidget);
    }
  });
}
