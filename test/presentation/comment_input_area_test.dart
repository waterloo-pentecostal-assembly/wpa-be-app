import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/forum/thread_cubit.dart';
import 'package:wpa_app/domain/forum/policies.dart';
import 'package:wpa_app/presentation/design_system/components.dart';
import 'package:wpa_app/presentation/features/forum/comment_input_area.dart';
import 'package:wpa_app/presentation/features/forum/comment_length.dart';

import '../helpers/fakes.dart';

void main() {
  late TextEditingController controller;
  late FocusNode focusNode;

  setUp(() {
    controller = TextEditingController();
    focusNode = FocusNode();
  });

  tearDown(() {
    controller.dispose();
    focusNode.dispose();
  });

  Future<void> pumpComposer(WidgetTester tester) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => ThreadCubit(
          forumId: 'f1',
          threadId: 't1',
          forumRepository: FakeForumRepository(),
          notificationSettings: FakeNotificationSettingsService(),
          session: FakeSession(buildUser()),
          events: AppEventBus(),
        ),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            bottomNavigationBar: CommentInputArea(
              controller: controller,
              focusNode: focusNode,
              onSend: () {},
            ),
          ),
        ),
      ),
    );
  }

  final counter = find.textContaining('/$kMaxCommentLength');

  testWidgets('no counter until close to the limit', (tester) async {
    await pumpComposer(tester);
    await tester.enterText(find.byType(TextField), 'Amen to this.');
    await tester.pump();
    expect(counter, findsNothing);

    final near = kMaxCommentLength - kCommentCounterWithin;
    await tester.enterText(find.byType(TextField), 'x' * near);
    await tester.pump();
    expect(find.text('$near/$kMaxCommentLength'), findsOneWidget);
  });

  testWidgets('typing stops at the limit', (tester) async {
    await pumpComposer(tester);
    await tester.enterText(
      find.byType(TextField),
      'x' * (kMaxCommentLength + 10),
    );
    await tester.pump();
    expect(controller.text, hasLength(kMaxCommentLength));
    expect(find.text('$kMaxCommentLength/$kMaxCommentLength'), findsOneWidget);
  });

  testWidgets('an older, longer comment being edited shows its count in red',
      (tester) async {
    await pumpComposer(tester);
    controller.text = 'x' * (kMaxCommentLength + 5);
    await tester.pump();
    final text = tester.widget<Text>(
      find.text('${kMaxCommentLength + 5}/$kMaxCommentLength'),
    );
    expect(text.style?.color, AppPalette.light.error);
    expect(fitsInComment(controller.text), isFalse);
  });
}
