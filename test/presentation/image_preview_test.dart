import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/presentation/design_system/components.dart';

const _thumb = 'https://example.com/thumb.jpg';
const _full = 'https://example.com/full.jpg';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: Center(child: child)),
    ));
  }

  // The network image never loads in tests, so the preview keeps its loading
  // state: pump a fixed time rather than settle.
  Future<void> tapAndOpen(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  ImagePreview shownPreview(WidgetTester tester) =>
      tester.widget<ImagePreview>(find.byType(ImagePreview));

  group('AppAvatar', () {
    testWidgets('tapping a photo opens it full screen with the name',
        (tester) async {
      await pump(
        tester,
        const AppAvatar(imageUrl: _thumb, name: 'Ada Lovelace'),
      );
      await tapAndOpen(tester, find.byType(AppAvatar));

      final preview = shownPreview(tester);
      expect(preview.url, _thumb);
      expect(preview.title, 'Ada Lovelace');
      expect(find.text('Ada Lovelace'), findsOneWidget);
    });

    testWidgets('opens previewUrl, with the thumbnail while it loads',
        (tester) async {
      await pump(
        tester,
        const AppAvatar(imageUrl: _thumb, previewUrl: _full, name: 'Ada'),
      );
      await tapAndOpen(tester, find.byType(AppAvatar));

      final preview = shownPreview(tester);
      expect(preview.url, _full);
      expect(preview.placeholderUrl, _thumb);
    });

    testWidgets('an empty previewUrl falls back to the photo', (tester) async {
      await pump(
        tester,
        const AppAvatar(imageUrl: _thumb, previewUrl: '', name: 'Ada'),
      );
      await tapAndOpen(tester, find.byType(AppAvatar));
      expect(shownPreview(tester).url, _thumb);
    });

    testWidgets('the close button dismisses the preview', (tester) async {
      await pump(tester, const AppAvatar(imageUrl: _thumb, name: 'Ada'));
      await tapAndOpen(tester, find.byType(AppAvatar));
      expect(find.byType(ImagePreview), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ImagePreview), findsNothing);
    });

    for (final url in [null, '']) {
      testWidgets('initials (photo ${url ?? 'null'}) are not tappable',
          (tester) async {
        await pump(tester, AppAvatar(imageUrl: url, name: 'Ada Lovelace'));
        expect(find.byType(GestureDetector), findsNothing);
        await tester.tap(find.byType(AppAvatar));
        await tester.pump();
        expect(find.byType(ImagePreview), findsNothing);
      });
    }

    testWidgets('previewable: false keeps the photo static', (tester) async {
      await pump(
        tester,
        const AppAvatar(imageUrl: _thumb, name: 'Ada', previewable: false),
      );
      expect(find.byType(GestureDetector), findsNothing);
      await tester.tap(find.byType(AppAvatar));
      await tester.pump();
      expect(find.byType(ImagePreview), findsNothing);
    });

    testWidgets('the tap wins over an enclosing card', (tester) async {
      var cardTaps = 0;
      await pump(
        tester,
        AppCard(
          onTap: () => cardTaps++,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppAvatar(imageUrl: _thumb, name: 'Ada'),
              SizedBox(width: 10),
              Text('Card body'),
            ],
          ),
        ),
      );

      await tapAndOpen(tester, find.byType(AppAvatar));
      expect(find.byType(ImagePreview), findsOneWidget);
      expect(cardTaps, 0);

      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Card body'));
      await tester.pump();
      expect(cardTaps, 1);
    });

    testWidgets('is announced as a button naming the person', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, const AppAvatar(imageUrl: _thumb, name: 'Ada'));
      expect(
        tester.getSemantics(find.byType(AppAvatar)),
        matchesSemantics(
          label: 'View photo of Ada',
          isButton: true,
          hasTapAction: true,
        ),
      );

      // A screen reader's double-tap opens it too.
      tester.semantics.tap(find.semantics.byLabel('View photo of Ada'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ImagePreview), findsOneWidget);
      handle.dispose();
    });
  });

  testWidgets('FacePile faces do not open previews', (tester) async {
    await pump(
      tester,
      const FacePile(people: [(_thumb, 'Ada'), (_full, 'Grace')]),
    );
    expect(find.byType(GestureDetector), findsNothing);
  });

  group('PreviewableImage', () {
    testWidgets('makes any image open full screen', (tester) async {
      await pump(
        tester,
        const PreviewableImage(
          url: _full,
          placeholderUrl: _thumb,
          child: SizedBox(
            key: ValueKey('img'),
            width: 120,
            height: 80,
            child: ColoredBox(color: Colors.grey),
          ),
        ),
      );
      await tapAndOpen(tester, find.byKey(const ValueKey('img')));

      final preview = shownPreview(tester);
      expect(preview.url, _full);
      expect(preview.placeholderUrl, _thumb);
      expect(preview.title, isNull);
    });

    testWidgets('without a url it is just the child', (tester) async {
      const child = SizedBox(key: ValueKey('img'), width: 120, height: 80);
      await pump(tester, const PreviewableImage(url: null, child: child));
      expect(find.byType(GestureDetector), findsNothing);
      expect(find.byKey(const ValueKey('img')), findsOneWidget);
    });

    testWidgets('covers the whole screen, above nested navigators',
        (tester) async {
      await pump(
        tester,
        SizedBox(
          width: 300,
          height: 300,
          child: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => const PreviewableImage(
                url: _full,
                child: SizedBox(
                  key: ValueKey('img'),
                  width: 50,
                  height: 50,
                  child: ColoredBox(color: Colors.grey),
                ),
              ),
            ),
          ),
        ),
      );
      await tapAndOpen(tester, find.byKey(const ValueKey('img')));
      expect(tester.getSize(find.byType(ImagePreview)), const Size(800, 1200));
    });
  });
}
