import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wpa_app/application/audio_player/audio_player_cubit.dart';
import 'package:wpa_app/application/bible_series/bible_series_detail_cubit.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/presentation/design_system/theme.dart';
import 'package:wpa_app/presentation/features/bible_series/bible_series_detail_page.dart';
import 'package:wpa_app/presentation/features/bible_series/series_day_widgets.dart';
import 'package:wpa_app/presentation/foundation/navigation/app_navigator.dart';

import '../helpers/fakes.dart';

class _MockNavigator extends Mock implements AppNavigator {}

void main() {
  late _MockNavigator navigator;

  /// Pumps the page for a 3-day series at [size]. The clock is before the
  /// series, so day 1 is selected.
  Future<void> pumpPage(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    navigator = _MockNavigator();
    final series = buildSeries(days: [
      DateTime(2026, 3, 1),
      DateTime(2026, 3, 2),
      DateTime(2026, 3, 3),
    ]);
    final repository = FakeBibleSeriesRepository()
      ..seriesById[series.id] = series;
    await tester.pumpWidget(
      RepositoryProvider<AppNavigator>.value(
        value: navigator,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => AudioPlayerCubit(FakeAudioPlayer())),
            BlocProvider(
              create: (_) => BibleSeriesDetailCubit(
                bibleSeriesId: series.id,
                bibleSeriesRepository: repository,
                completionsRepository: FakeCompletionsRepository(),
                analytics: FakeAnalytics(),
                events: AppEventBus(),
                clock: () => DateTime(2026, 2, 1),
              )..load(),
            ),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const BibleSeriesDetailPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Iterable<ScrollableState> verticalScrollables(WidgetTester tester) => tester
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((s) => axisDirectionToAxis(s.axisDirection) == Axis.vertical);

  group('phone', () {
    testWidgets('scrolls as one page, ending at the last card', (tester) async {
      await pumpPage(tester, const Size(390, 700));
      expect(verticalScrollables(tester), hasLength(1));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      // The completion note is the last card; only the page's bottom padding
      // (40) is left below it.
      final note = tester.getRect(find.byType(DayCompletionNote));
      expect(note.bottom, closeTo(700 - 40, 1));
    });

    testWidgets('does not scroll when the day fits on screen', (tester) async {
      await pumpPage(tester, const Size(390, 1400));
      expect(verticalScrollables(tester).single.position.maxScrollExtent, 0);
    });

    testWidgets('keeps Back and Discussion on screen while scrolled',
        (tester) async {
      await pumpPage(tester, const Size(390, 700));
      expect(find.text('Discussion'), findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back').hitTestable(), findsOneWidget);
      expect(find.text('Discussion').hitTestable(), findsOneWidget);

      await tester.tap(find.text('Discussion'));
      verify(() => navigator.openForum('series-1')).called(1);
    });

    testWidgets('dragging from the top of the hero scrolls the page',
        (tester) async {
      await pumpPage(tester, const Size(390, 700));
      final scrollable = verticalScrollables(tester).single;
      // Just right of the back button, on the see-through pinned bar.
      final back = tester.getRect(find.byTooltip('Back'));
      await tester.dragFrom(
          back.centerRight + const Offset(24, 0), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, greaterThan(0));
    });

    testWidgets('swiping sideways changes the day', (tester) async {
      await pumpPage(tester, const Size(390, 700));
      expect(find.text('DAY 1 OF 3'), findsOneWidget);

      await tester.fling(
          find.byType(ContentRow).first, const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('DAY 2 OF 3'), findsOneWidget);

      await tester.fling(
          find.byType(ContentRow).first, const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('DAY 1 OF 3'), findsOneWidget);
    });

    testWidgets('picking a date shows that day', (tester) async {
      await pumpPage(tester, const Size(390, 700));
      await tester.tap(find.byType(DayTab).at(2));
      await tester.pumpAndSettle();
      expect(find.text('DAY 3 OF 3'), findsOneWidget);
    });
  });

  testWidgets('tablet keeps the hero fixed beside the day pages',
      (tester) async {
    await pumpPage(tester, const Size(1194, 834));
    expect(find.text('Discussion'), findsOneWidget);
    expect(find.byType(TabBarView), findsOneWidget);
    expect(find.text('DAY 1 OF 3'), findsOneWidget);
  });
}
