import '../../domain/common/analytics.dart';
import '../../domain/notifications/entities.dart';
import '../../presentation/foundation/navigation/app_navigator.dart';
import 'routes.dart';

/// Builds the foreground banner content for a push message, with the same
/// fallbacks as before the refactor: "Notification" / "New notification
/// received", and the payload's `title` for data-only messages.
/// [hasNotification] is whether the message carried a notification block.
PushNotification bannerNotification({
  required bool hasNotification,
  String? title,
  String? body,
  required Map<String, dynamic> data,
}) {
  final dataTitle = data['title'];
  return PushNotification(
    title: !hasNotification && dataTitle is String
        ? dataTitle
        : title ?? 'Notification',
    body: body ?? 'New notification received',
    data: data,
  );
}

/// Forum notification types (routed to the thread, analytics logged).
const forumNotificationTypes = {
  'newForumThread',
  'newForumComment',
  'forumCommentReply',
  'forumCommentLike',
};

/// Maps a push notification payload to a location.
///
/// Returns an in-app location (no scheme) for app destinations, the external
/// URL for `link` notifications, or `null` when the payload is not routable.
/// Admin-only destinations are returned as-is; the router redirects
/// non-admins to the Engage root.
Uri? locationForNotification(Map<String, dynamic> data) {
  String? str(String key) {
    final value = data[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  final type = str('notificationType');
  switch (type) {
    case 'dailyEngagementReminder':
      final seriesId = str('bibleSeriesId');
      return seriesId == null
          ? Routes.engage.uri
          : BibleSeriesRoute(seriesId: seriesId).uri;
    // The author's own posts: someone prayed / praised, or an admin approved
    // or rejected it.
    case 'prayerRequestPrayed':
    case 'prayerRequestApproved':
    case 'prayerRequestRejected':
      return const CommunityRoute(
        section: CommunitySection.prayer,
        tab: PostsTab.mine,
      ).uri;
    case 'testimonyPraised':
    case 'testimonyApproved':
    case 'testimonyRejected':
      return const CommunityRoute(
        section: CommunitySection.testimonies,
        tab: PostsTab.mine,
      ).uri;
    case 'userSignUp':
      return Routes.userVerification.uri;
    // "You're in!": the app opens once approved.
    case 'accountApproved':
      return Routes.engage.uri;
    case 'newPrayerRequestForApproval':
      return Routes.prayerRequestApproval.uri;
    case 'newTestimonyForApproval':
      return Routes.testimonyApproval.uri;
    case 'newPrayerRequest':
      return const CommunityRoute(section: CommunitySection.prayer).uri;
    case 'newTestimony':
      return const CommunityRoute(section: CommunitySection.testimonies).uri;
    // Invites carry a groupId too, but the invitee isn't a member yet: the
    // invite is accepted from the Community tab.
    case 'challengeGroupInvite':
    case 'challengeGroupJoinPrompt':
      return Routes.community.uri;
    // Series reminders carry a groupId only when the member is in exactly one
    // group.
    case 'challengeGroupNudge':
    case 'challengeGroupOwnerAdded':
    case 'challengeGroupSeriesStarted':
      final groupId = str('groupId');
      return groupId == null
          ? Routes.community.uri
          : ChallengeGroupRoute(groupId: groupId).uri;
    case 'link':
      final link = str('link');
      return link == null ? null : Uri.tryParse(link);
    default:
      if (forumNotificationTypes.contains(type)) {
        final forumId = str('forumId');
        final threadId = str('threadId');
        if (forumId == null || threadId == null) return Routes.engage.uri;
        return ThreadDetailRoute(
          forumId: forumId,
          threadId: threadId,
          focusCommentId: str('commentId'),
        ).uri;
      }
      return null;
  }
}

/// Analytics event logged when a notification is opened, if any.
String? analyticsEventForNotification(Map<String, dynamic> data) {
  final type = data['notificationType'];
  if (type == 'dailyEngagementReminder') {
    return AnalyticsEvents.dailyEngagementNotificationClicked;
  }
  if (type is String && forumNotificationTypes.contains(type)) {
    return AnalyticsEvents.notificationClicked(type);
  }
  return null;
}

/// Opens a notification: logs analytics, then navigates in-app or launches the
/// external link.
class NotificationOpener {
  NotificationOpener({
    required IAnalytics analytics,
    required void Function(String location) go,
    required Future<void> Function(Uri uri) openExternal,
  })  : _analytics = analytics,
        _go = go,
        _openExternal = openExternal;

  final IAnalytics _analytics;
  final void Function(String location) _go;
  final Future<void> Function(Uri uri) _openExternal;

  Future<void> open(Map<String, dynamic> data) async {
    final event = analyticsEventForNotification(data);
    if (event != null) await _analytics.log(event);
    final location = locationForNotification(data);
    if (location == null) return;
    if (location.hasScheme) {
      await _openExternal(location);
    } else {
      _go(location.toString());
    }
  }
}
