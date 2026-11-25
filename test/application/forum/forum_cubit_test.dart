import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/forum/forum_cubit.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeForumRepository forum;
  late FakeNotificationSettingsService notifications;
  late ForumCubit cubit;

  setUp(() {
    forum = FakeForumRepository();
    notifications = FakeNotificationSettingsService();
    cubit = ForumCubit(
      forumId: 'f1',
      forumRepository: forum,
      notificationSettings: notifications,
      session: FakeSession(buildUser()),
      events: AppEventBus(),
    );
  });

  tearDown(() => cubit.close());

  group('createThread', () {
    test('posts the first comment, then follows the thread', () async {
      await cubit.createThread('Title', comment: '  First words  ');

      expect(forum.createdThreads.single.title, 'Title');
      final comment = forum.addedComments.single;
      expect(comment.threadId, forum.createdThreadId);
      expect(comment.body, 'First words');
      expect(comment.authorId, 'user-1');
      expect(comment.parentId, isNull);
      expect(forum.calls, ['createThread', 'addComment']);
      expect(notifications.followed, [forum.createdThreadId]);
      expect(cubit.state.followedThreadIds, {forum.createdThreadId});
      expect(cubit.state.message, isNull);
    });

    test('adds no comment when it is blank', () async {
      await cubit.createThread('Title', comment: ' \n ');

      expect(forum.createdThreads, hasLength(1));
      expect(forum.addedComments, isEmpty);
      expect(notifications.followed, [forum.createdThreadId]);
    });

    test('keeps the thread when the comment fails', () async {
      forum.failOn('addComment');

      await cubit.createThread('Title', comment: 'First words');

      expect(forum.createdThreads, hasLength(1));
      expect(cubit.state.message, contains("first comment wasn't"));
      expect(notifications.followed, [forum.createdThreadId]);
    });

    test('adds no comment when the thread fails', () async {
      forum.failOn('createThread');

      await cubit.createThread('Title', comment: 'First words');

      expect(forum.calls, ['createThread']);
      expect(cubit.state.message, 'Fake failure');
      expect(notifications.followed, isEmpty);
    });
  });
}
