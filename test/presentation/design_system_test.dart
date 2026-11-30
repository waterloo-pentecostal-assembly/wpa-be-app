import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/community_posts/new_post_cubit.dart';
import 'package:wpa_app/application/prayer_requests/prayer_requests_cubits.dart';
import 'package:wpa_app/presentation/design_system/components.dart';
import 'package:wpa_app/presentation/features/community_posts/new_post_form.dart';
import 'package:wpa_app/presentation/features/community_posts/post_copy.dart';

import '../helpers/fakes.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(800, 1200),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ));
  }

  group('AdaptiveWrapGrid', () {
    Widget card(String key, double height) =>
        SizedBox(key: ValueKey(key), height: height);

    Rect rectOf(WidgetTester tester, String key) =>
        tester.getRect(find.byKey(ValueKey(key)));

    testWidgets('puts each card under the shortest column', (tester) async {
      await pump(
        tester,
        AdaptiveWrapGrid(
          maxColumns: 2,
          children: [card('a', 100), card('b', 400), card('c', 100)],
        ),
      );
      final a = rectOf(tester, 'a');
      final b = rectOf(tester, 'b');
      final c = rectOf(tester, 'c');
      expect(b.left, greaterThan(a.right));
      expect(b.top, a.top);
      // Under the short card, not below the long one.
      expect(c.left, a.left);
      expect(c.top, a.bottom + AppSpacing.md);
      expect(tester.getSize(find.byType(AdaptiveWrapGrid)).height, 400);
    });

    testWidgets('cards of one height sit in rows, left to right',
        (tester) async {
      await pump(
        tester,
        AdaptiveWrapGrid(
          maxColumns: 2,
          children: [for (final k in 'abcd'.split('')) card(k, 100)],
        ),
      );
      expect(rectOf(tester, 'b').top, rectOf(tester, 'a').top);
      expect(rectOf(tester, 'c').left, rectOf(tester, 'a').left);
      expect(rectOf(tester, 'd').left, rectOf(tester, 'b').left);
      expect(rectOf(tester, 'd').top, rectOf(tester, 'c').top);
    });

    testWidgets('right to left starts on the right', (tester) async {
      await pump(
        tester,
        Directionality(
          textDirection: TextDirection.rtl,
          child: AdaptiveWrapGrid(
            maxColumns: 2,
            children: [card('a', 100), card('b', 100)],
          ),
        ),
      );
      expect(rectOf(tester, 'a').left, greaterThan(rectOf(tester, 'b').right));
    });

    testWidgets('one column on phones', (tester) async {
      await pump(
        tester,
        AdaptiveWrapGrid(children: [card('a', 100), card('b', 100)]),
        size: const Size(390, 900),
      );
      expect(rectOf(tester, 'b').left, rectOf(tester, 'a').left);
      expect(
        rectOf(tester, 'b').top,
        rectOf(tester, 'a').bottom + AppSpacing.md,
      );
    });
  });

  group('TwoColumn with equal heights', () {
    // Grows to its min height constraint, like the current series card.
    Widget growing(String key, double minimum) => LayoutBuilder(
          key: ValueKey(key),
          builder: (_, constraints) => SizedBox(
            height: constraints.minHeight > minimum
                ? constraints.minHeight
                : minimum,
          ),
        );

    Rect rectOf(WidgetTester tester, String key) =>
        tester.getRect(find.byKey(ValueKey(key)));

    testWidgets('the shorter column is laid out as tall as the taller',
        (tester) async {
      await pump(
        tester,
        TwoColumn(
          startFlex: 23,
          endFlex: 17,
          equalHeights: true,
          start: growing('start', 300),
          end: const SizedBox(key: ValueKey('end'), height: 500),
        ),
      );
      final start = rectOf(tester, 'start');
      final end = rectOf(tester, 'end');
      expect(start.height, 500);
      expect(start.top, end.top);
      expect(end.left, start.right + AppSpacing.columnGap);
      expect(start.width / end.width, moreOrLessEquals(23 / 17));
      expect(tester.getSize(find.byType(TwoColumn)).height, 500);
    });

    testWidgets('a taller start gives the end its height', (tester) async {
      await pump(
        tester,
        TwoColumn(
          equalHeights: true,
          start: const SizedBox(key: ValueKey('start'), height: 600),
          end: growing('end', 200),
        ),
      );
      expect(rectOf(tester, 'end').height, 600);
    });

    testWidgets('right to left puts the start on the right', (tester) async {
      await pump(
        tester,
        Directionality(
          textDirection: TextDirection.rtl,
          child: TwoColumn(
            equalHeights: true,
            start: growing('start', 100),
            end: growing('end', 100),
          ),
        ),
      );
      expect(
        rectOf(tester, 'start').left,
        greaterThan(rectOf(tester, 'end').right),
      );
    });

    testWidgets('stacked when narrow', (tester) async {
      await pump(
        tester,
        TwoColumn(
          equalHeights: true,
          start: growing('start', 300),
          end: const SizedBox(key: ValueKey('end'), height: 500),
        ),
        size: const Size(390, 1200),
      );
      expect(rectOf(tester, 'start').height, 300);
      expect(
        rectOf(tester, 'end').top,
        rectOf(tester, 'start').bottom + AppSpacing.xl,
      );
    });
  });

  group('CardCarousel', () {
    Future<void> pumpCarousel(WidgetTester tester, int count) => pump(
          tester,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: CardCarousel(
              itemCount: count,
              minCardWidth: 300,
              maxPerView: 3,
              itemBuilder: (_, i) =>
                  SizedBox(key: ValueKey(i), height: 100 + i * 10),
            ),
          ),
          size: const Size(760, 900),
        );

    /// The card shown at [index] (not the invisible copy sizing it).
    Finder shown(int index) => find.descendant(
          of: find.byType(ListView),
          matching: find.byKey(ValueKey(index)),
        );

    testWidgets('with more cards than fit, the next one peeks in',
        (tester) async {
      // 720 wide: two of at least 300 side by side.
      await pumpCarousel(tester, 3);
      final first = tester.getRect(shown(0));
      final third = tester.getRect(shown(2));
      expect(first.width, (720 - 2 * AppSpacing.md - 28) / 2);
      expect(third.left, lessThan(740));
      expect(third.left, greaterThan(740 - 40));
    });

    testWidgets('on tablets the cards stay inside the carousel',
        (tester) async {
      await pumpCarousel(tester, 3);
      final list = tester.widget<ListView>(find.byType(ListView));
      expect(list.clipBehavior, Clip.hardEdge);
    });

    testWidgets('on phones they scroll out to the screen edge', (tester) async {
      await pump(
        tester,
        CardCarousel(
          itemCount: 3,
          itemBuilder: (_, i) => SizedBox(key: ValueKey(i), height: 100),
        ),
        size: const Size(390, 900),
      );
      final list = tester.widget<ListView>(find.byType(ListView));
      expect(list.clipBehavior, Clip.none);
    });

    testWidgets('cards that fit share the width, as tall as the tallest',
        (tester) async {
      await pumpCarousel(tester, 2);
      final first = tester.getRect(shown(0));
      expect(first.width, (720 - AppSpacing.md) / 2);
      expect(first.height, 110);
    });
  });

  group('hand icons', () {
    testWidgets('take their size and colour from the icon theme',
        (tester) async {
      await pump(
        tester,
        const IconTheme(
          data: IconThemeData(size: 30, color: Colors.red),
          child: Row(children: [PrayingHandsIcon(), PraiseHandsIcon()]),
        ),
      );
      expect(tester.getSize(find.byType(PrayingHandsIcon)), const Size(30, 30));
      expect(tester.getSize(find.byType(PraiseHandsIcon)), const Size(30, 30));
    });

    testWidgets('IconTile and SoftButton size them like icons', (tester) async {
      await pump(
        tester,
        Column(children: [
          const IconTile(iconWidget: PrayingHandsIcon(), size: 40),
          SoftButton(
            label: 'PRAY',
            iconWidget: const PraiseHandsIcon(),
            onPressed: () {},
          ),
        ]),
      );
      expect(tester.getSize(find.byType(PrayingHandsIcon)), const Size(20, 20));
      expect(tester.getSize(find.byType(PraiseHandsIcon)), const Size(16, 16));
    });
  });

  group('new post form', () {
    Future<void> pumpForm(WidgetTester tester) async {
      final events = AppEventBus();
      addTearDown(events.dispose);
      final cubit = NewPrayerRequestCubit(
        actions: PrayerRequestActions(
          repository: FakePrayerRequestsRepository(),
          analytics: FakeAnalytics(),
          events: events,
        ),
      );
      addTearDown(cubit.close);
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: BlocProvider<NewPostCubit>.value(
            value: cubit,
            child: Builder(
              builder: (context) => NewPostForm(
                copy: PostCopy.prayerRequests,
                onClose: () {},
                toastContext: context,
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
    }

    testWidgets('stops at 500 characters, with a counter near the limit',
        (tester) async {
      await pumpForm(tester);
      final field = find.byType(TextField);
      expect(tester.widget<TextField>(field).maxLength, 500);

      await tester.enterText(field, 'x' * 399);
      await tester.pump();
      expect(find.textContaining('/500'), findsNothing);

      await tester.enterText(field, 'x' * 450);
      await tester.pump();
      expect(find.text('450/500'), findsOneWidget);

      await tester.enterText(field, 'x' * 600);
      await tester.pump();
      expect(find.text('500/500'), findsOneWidget);
      // Exactly the limit can be posted.
      expect(find.text('500 character limit exceeded'), findsNothing);
    });
  });
}
