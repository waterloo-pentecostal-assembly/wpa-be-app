import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/application/appearance/appearance_cubit.dart';
import 'package:wpa_app/application/bible/scripture_cubit.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/completions/content_detail_cubit.dart';
import 'package:wpa_app/domain/bible_series/entities.dart';
import 'package:wpa_app/infrastructure/appearance/appearance_settings_store.dart';
import 'package:wpa_app/presentation/design_system/theme.dart';
import 'package:wpa_app/presentation/features/bible_series/content_detail_page.dart';

import '../helpers/fakes.dart';

final _questions = SeriesContent(
  id: 'q',
  contentType: 'REFLECT',
  date: DateTime(2026, 3, 2),
  title: 'Day 2',
  subTitle: 'Reflect',
  body: const [
    TextBody(paragraphs: ['Think about it']),
    QuestionBody(questions: [
      Question(question: 'What stood out?', location: [1, 0]),
      Question(question: 'What will you do?', location: [1, 1]),
    ]),
    ImageInputBody(),
  ],
);

final _readOnly = SeriesContent(
  id: 'r',
  contentType: 'READ',
  date: DateTime(2026, 3, 2),
  title: 'Day 2',
  subTitle: 'Read',
  body: const [
    TextBody(paragraphs: ['Read this'])
  ],
);

void main() {
  late FakeBibleSeriesRepository series;
  late FakeCompletionsRepository completions;
  late ContentDetailCubit cubit;

  setUp(() {
    series = FakeBibleSeriesRepository()
      ..contents['q'] = _questions
      ..contents['r'] = _readOnly;
    completions = FakeCompletionsRepository();
  });

  /// A home screen with "Open", which pushes the content screen.
  Future<void> pumpOpened(
    WidgetTester tester, {
    String contentId = 'q',
    TargetPlatform platform = TargetPlatform.iOS,
  }) async {
    // Tall enough for the whole content, buttons included.
    tester.view
      ..physicalSize = const Size(800, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final events = AppEventBus();
    addTearDown(events.dispose);
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AppearanceCubit(InMemoryAppearanceSettings()),
        child: MaterialApp(
          theme: buildAppTheme().copyWith(platform: platform),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MultiBlocProvider(
                        providers: [
                          BlocProvider(
                            create: (_) => cubit = ContentDetailCubit(
                              bibleSeriesId: 's1',
                              contentId: contentId,
                              bibleSeriesRepository: series,
                              completionsRepository: completions,
                              analytics: FakeAnalytics(),
                              events: events,
                              session: FakeSession(buildUser(id: 'user-1')),
                            )..load(),
                          ),
                          BlocProvider(
                            create: (_) => ScriptureCubit(
                              source: SeriesDayScripture(
                                seriesId: 's1',
                                contentId: contentId,
                              ),
                              bibleSeriesRepository: series,
                              biblePassageRepository:
                                  FakeBiblePassageRepository(),
                              bibleVersionRepository:
                                  FakeBibleVersionRepository(),
                              bibleReaderRepository:
                                  FakeBibleReaderRepository(),
                              events: events,
                            ),
                          ),
                        ],
                        child: const ContentDetailPage(contentType: 'REFLECT'),
                      ),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  bool isOpen() => find.byType(ContentDetailPage).evaluate().isNotEmpty;

  Future<void> swipeBack(WidgetTester tester) async {
    await tester.dragFrom(const Offset(2, 300), const Offset(600, 0));
    await tester.pumpAndSettle();
  }

  Future<void> answerFirst(WidgetTester tester, String text) async {
    final field = find.byType(TextFormField).first;
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    await tester.pump();
  }

  Finder saveForLater() => find.byKey(const Key('save-for-later'));

  group('back', () {
    testWidgets('the iOS edge swipe closes the screen', (tester) async {
      await pumpOpened(tester, contentId: 'r');
      expect(isOpen(), isTrue);

      await swipeBack(tester);
      expect(isOpen(), isFalse);
    });

    testWidgets('leaving with answers saves a draft and says so',
        (tester) async {
      await pumpOpened(tester);
      await answerFirst(tester, 'Grace');

      await swipeBack(tester);
      expect(isOpen(), isFalse);
      expect(find.text('Draft saved'), findsOneWidget);
      final stored = completions.completions['q']!;
      expect(stored.isDraft, isTrue);
      expect(completions.responses[stored.id]?.at(1, 0)?.response, 'Grace');
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('leaving with nothing entered says nothing', (tester) async {
      await pumpOpened(tester);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(isOpen(), isFalse);
      expect(find.text('Draft saved'), findsNothing);
      expect(completions.calls, isNot(contains('putResponses')));
    });

    testWidgets('is blocked while an image uploads', (tester) async {
      await pumpOpened(tester);
      unawaited(cubit.uploadImage(2, buildImage()));
      // The upload spinner never settles: pump frames instead.
      await settle(tester);

      await tester.dragFrom(const Offset(2, 300), const Offset(600, 0));
      await settle(tester);
      expect(isOpen(), isTrue);

      // System back explains why.
      unawaited(tester.binding.handlePopRoute());
      await settle(tester);
      expect(isOpen(), isTrue);
      expect(find.text('Image upload in progress'), findsOneWidget);

      completions.nextUpload.finish('gs://b/responses/user-1/i.jpg');
      await settle(tester);
    });
  });

  group('save and finish later', () {
    testWidgets('is disabled until something is entered, then saves and closes',
        (tester) async {
      await pumpOpened(tester);
      await tester.ensureVisible(saveForLater());
      await tester.tap(saveForLater());
      await tester.pump();
      expect(isOpen(), isTrue);
      expect(completions.calls, isNot(contains('putResponses')));

      await answerFirst(tester, 'Grace');
      await tester.ensureVisible(saveForLater());
      await tester.tap(saveForLater());
      await tester.pumpAndSettle();

      expect(isOpen(), isFalse);
      expect(find.text('Saved. You can finish it later.'), findsOneWidget);
      // Saved once: leaving doesn't save it again or add a toast.
      expect(find.text('Draft saved'), findsNothing);
      expect(completions.callCount('putResponses'), 1);
      expect(completions.completions['q']!.isDraft, isTrue);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('stays open when saving fails', (tester) async {
      await pumpOpened(tester);
      await answerFirst(tester, 'Grace');
      completions.failOn('markAsComplete');

      await tester.ensureVisible(saveForLater());
      await tester.tap(saveForLater());
      await tester.pumpAndSettle();
      expect(isOpen(), isTrue);
      expect(find.text('Saved. You can finish it later.'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('is not offered on contents without questions', (tester) async {
      await pumpOpened(tester, contentId: 'r');
      expect(find.text('Mark as complete'), findsOneWidget);
      expect(saveForLater(), findsNothing);
    });
  });
}

/// Pumps frames without waiting for endless animations (upload spinner).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
