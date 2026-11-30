import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/notification_settings/notification_settings_cubit.dart';
import '../../../domain/notification_settings/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';

typedef _SettingCopy = (NotificationSetting, String, String?);

const _general = <_SettingCopy>[
  (
    NotificationSetting.dailyEngagementReminder,
    'Daily Engagement Reminder',
    null
  ),
  (
    NotificationSetting.prayers,
    'Prayers',
    'Notify me when someone prays for my request'
  ),
  (
    NotificationSetting.newPrayerRequest,
    'New Prayer Requests',
    'Notify me when someone adds a new prayer request'
  ),
  (
    NotificationSetting.testimonies,
    'Testimonies',
    'Notify me when someone reacts to my testimony'
  ),
  (
    NotificationSetting.newTestimony,
    'New Testimonies',
    'Notify me when someone adds a new testimony'
  ),
];

const _groups = <_SettingCopy>[
  (
    NotificationSetting.challengeGroupNudges,
    'Nudges',
    'Notify me when someone in my group nudges me'
  ),
  (
    NotificationSetting.challengeGroupUpdates,
    'Group Updates',
    'Notify me of invites and changes to my groups'
  ),
  (
    NotificationSetting.challengeGroupReminders,
    'Group Reminders',
    "Remind me to keep up with my group's reading"
  ),
];

const _forum = <_SettingCopy>[
  (
    NotificationSetting.newForumThread,
    'New Threads',
    'Notify me when a new thread is created'
  ),
  (
    NotificationSetting.forumCommentReplies,
    'Replies',
    'Notify me of replies to my comments'
  ),
  (
    NotificationSetting.forumThreadComments,
    'Thread Comments',
    'Notify me of new comments in threads that I am following'
  ),
  (
    NotificationSetting.forumCommentLikes,
    'Comment Likes',
    'Notify me when someone likes my comment'
  ),
];

/// Push notification preferences. Expects a [NotificationSettingsCubit].
///
/// One column of grouped switches (General, Challenge Groups, Discussion
/// Forum); on wide windows General sits on the left, the other two on the
/// right.
class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<NotificationSettingsCubit, NotificationSettingsState>(
      listenWhen: (a, b) => a.errorId != b.errorId && b.errorMessage != null,
      listener: (context, s) => AppToast.error(context, s.errorMessage!),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const AppHeader(
                title: 'Notification Settings',
                eyebrow: 'Your preferences',
              ),
              Expanded(
                child: BlocBuilder<NotificationSettingsCubit,
                    NotificationSettingsState>(
                  builder: (context, state) {
                    final cubit = context.read<NotificationSettingsCubit>();
                    Widget group(String label, List<_SettingCopy> rows) =>
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LabeledDivider(label),
                            RowGroup(
                              children: [
                                for (final copy in rows)
                                  SwitchRow(
                                    title: copy.$2,
                                    subtitle: copy.$3,
                                    value: state.valueOf(copy.$1),
                                    enabled: state.isEnabled,
                                    onChanged: (v) => cubit.toggle(copy.$1, v),
                                  ),
                              ],
                            ),
                          ],
                        );
                    return PageScrollView(
                      safeTop: false,
                      children: [
                        TwoColumn(
                          breakpoint: 760,
                          stackedGap: 0,
                          start: group('General', _general),
                          end: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              group('Challenge Groups', _groups),
                              group('Discussion Forum', _forum),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
