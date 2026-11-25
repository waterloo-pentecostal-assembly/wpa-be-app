import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/domain/forum/policies.dart';
import 'package:wpa_app/presentation/design_system/components.dart';
import 'package:wpa_app/presentation/features/forum/thread_form.dart';

void main() {
  final saved = <(String, String)>[];
  final title = find.byKey(const Key('thread-title'));
  final comment = find.byKey(const Key('thread-first-comment'));

  setUp(saved.clear);

  Future<void> pumpForm(WidgetTester tester, {String? initialTitle}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: ThreadForm(
            initialTitle: initialTitle,
            saveLabel: initialTitle == null ? 'POST' : 'SAVE',
            onCancel: () {},
            onSave: (title, comment) => saved.add((title, comment)),
          ),
        ),
      ),
    );
  }

  PillButton button(WidgetTester tester, String label) => tester.widget(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(PillButton),
        ),
      );

  group('new thread', () {
    testWidgets('posts the title with the first comment', (tester) async {
      await pumpForm(tester);
      expect(find.text('First comment (optional)'), findsOneWidget);

      await tester.enterText(title, 'How do you pray for your city?');
      await tester.enterText(comment, 'I start with my street.');
      await tester.pump();
      await tester.tap(find.text('POST'));

      expect(saved.single,
          ('How do you pray for your city?', 'I start with my street.'));
    });

    testWidgets('the first comment is optional', (tester) async {
      await pumpForm(tester);
      await tester.enterText(title, 'Just a question');
      await tester.pump();
      await tester.tap(find.text('POST'));
      expect(saved.single, ('Just a question', ''));
    });

    testWidgets('a blank title cannot be posted, even with a comment',
        (tester) async {
      await pumpForm(tester);
      expect(button(tester, 'POST').onPressed, isNull);
      await tester.enterText(title, '   ');
      await tester.enterText(comment, 'A comment');
      await tester.pump();
      expect(button(tester, 'POST').onPressed, isNull);
    });

    testWidgets(
        'the first comment stops at the limit; its counter shows '
        'near it', (tester) async {
      await pumpForm(tester);
      await tester.enterText(title, 'Title');
      await tester.enterText(comment, 'c' * 100);
      await tester.pump();
      expect(find.textContaining('/$kMaxCommentLength'), findsNothing);

      await tester.enterText(comment, 'c' * (kMaxCommentLength + 50));
      await tester.pump();
      expect(
        find.text('$kMaxCommentLength/$kMaxCommentLength'),
        findsOneWidget,
      );
      await tester.tap(find.text('POST'));
      expect(saved.single.$2, 'c' * kMaxCommentLength);
    });

    testWidgets('the title stops at the limit, with a counter', (tester) async {
      await pumpForm(tester);
      expect(find.text('0/$kMaxThreadTitleLength'), findsOneWidget);

      await tester.enterText(title, 'a' * 200);
      await tester.pump();

      expect(
        find.text('$kMaxThreadTitleLength/$kMaxThreadTitleLength'),
        findsOneWidget,
      );
      await tester.tap(find.text('POST'));
      expect(saved.single.$1, 'a' * kMaxThreadTitleLength);
    });
  });

  group('edit thread', () {
    testWidgets('has no comment box', (tester) async {
      await pumpForm(tester, initialTitle: 'Old title');
      expect(comment, findsNothing);
      await tester.enterText(title, 'New title');
      await tester.pump();
      await tester.tap(find.text('SAVE'));
      expect(saved.single, ('New title', ''));
    });

    testWidgets('an older title over the limit must be shortened to save',
        (tester) async {
      await pumpForm(tester, initialTitle: 'b' * (kMaxThreadTitleLength + 5));
      expect(
        find.text('${kMaxThreadTitleLength + 5}/$kMaxThreadTitleLength'),
        findsOneWidget,
      );
      expect(button(tester, 'SAVE').onPressed, isNull);

      await tester.enterText(title, 'Shorter title');
      await tester.pump();
      await tester.tap(find.text('SAVE'));
      expect(saved.single.$1, 'Shorter title');
    });
  });
}
