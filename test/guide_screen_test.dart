import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volleyball_stats/data/app_store.dart';
import 'package:volleyball_stats/l10n/strings.dart';
import 'package:volleyball_stats/ui/screens/guide_screen.dart';
import 'package:volleyball_stats/ui/screens/settings_screen.dart';
import 'package:volleyball_stats/ui/store_scope.dart';

Finder _assetImage(String asset) => find.byWidgetPredicate((widget) {
  if (widget is! Image) return false;
  final provider = widget.image;
  return provider is AssetImage && provider.keyName == asset;
});

Future<void> _swipeToNextPage(WidgetTester tester) async {
  await tester.drag(find.byType(PageView), const Offset(-300, 0));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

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

    expect(find.text(S.navSettings), findsNothing);
    expect(find.text(S.homeGuideButton), findsOneWidget);
    await tester.tap(find.text(S.homeGuideButton));
    await tester.pumpAndSettle();

    expect(find.byType(GuideScreen), findsOneWidget);
    expect(find.text(S.guidePageTitle(0)), findsOneWidget);
    expect(find.text(S.guideBasics), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    await _swipeToNextPage(tester);

    expect(find.text(S.guidePageTitle(1)), findsOneWidget);
    expect(find.text(S.guidePageCount(2, 10)), findsOneWidget);

    for (var page = 2; page < 10; page++) {
      await _swipeToNextPage(tester);
      final gif = switch (page) {
        3 => 'service-reception-es.gif',
        4 => 'attack-in-play-es.gif',
        5 => 'attack-kill-es.gif',
        6 => 'attack-error-es.gif',
        _ => null,
      };
      if (gif != null) {
        expect(_assetImage('assets/guide/$gif'), findsAtLeastNWidgets(1));
      }
    }

    expect(find.text(S.guidePageTitle(9)), findsOneWidget);
    expect(find.text(S.guidePageBody(9)), findsOneWidget);
    expect(find.text(S.guideStatsReference), findsOneWidget);
    expect(find.text(S.guidePageCount(10, 10)), findsOneWidget);
    for (final (label, meaning) in S.statsLegend) {
      expect(find.textContaining('$label: $meaning'), findsOneWidget);
    }
  });

  testWidgets('English guide keeps the static reception image', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 888)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final store = await AppStore.load();
    store.setLanguage(AppLanguage.en);

    await tester.pumpWidget(
      MaterialApp(
        home: StoreScope(store: store, child: const SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.homeGuideButton));
    await tester.pumpAndSettle();

    for (var page = 0; page < 3; page++) {
      await _swipeToNextPage(tester);
    }

    expect(
      _assetImage('assets/guide/04_service_reception.png'),
      findsAtLeastNWidgets(1),
    );
    expect(_assetImage('assets/guide/service-reception-es.gif'), findsNothing);
  });
}
