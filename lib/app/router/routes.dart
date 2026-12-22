/// Route paths and typed route helpers. Paths and parameters are a contract
/// (deep links, tests); screens never build paths themselves — they call the
/// `AppNavigator`, which uses these helpers.
///
/// List/detail pairs are identified purely by path parameters so a wide
/// layout can show both panes.
library;

import '../../presentation/foundation/navigation/app_navigator.dart';

abstract final class Paths {
  static const splash = '/splash';
  static const signIn = '/sign-in';

  /// Signed in but not in the app yet: "What's your name?", waiting for
  /// approval, or not approved.
  static const pending = '/pending';
  static const changeEmail = '/change-email';

  static const engage = '/engage';
  static const community = '/community';
  static const profile = '/profile';
  static const admin = '/admin';

  /// Unauthenticated routes.
  static const auth = {signIn};

  /// Routes of an account that isn't in the app yet ([pending]).
  static const waiting = {pending, changeEmail};

  // Children of [engage] (relative).
  static const allSeries = 'series';
  static const seriesDetail = 'series/:seriesId';
  static const content = 'series/:seriesId/content/:contentId';
  static const forum = 'forums/:forumId';
  static const thread = 'forums/:forumId/threads/:threadId';
  static const featuredContent = 'featured/:featuredId';

  /// Former locations of the prayer request / testimony screens; they
  /// redirect to the Community tab's sections ([CommunityRoute]).
  static const prayerRequests = 'prayer-requests';
  static const testimonies = 'testimonies';

  // Children of [community] (relative).
  static const findGroups = 'find-group';
  static const challengeGroup = 'groups/:groupId';
  static const inviteMembers = 'groups/:groupId/invite';
  static const devotional = 'devotionals/:devotionalId';

  // Children of [profile] (relative).
  static const notificationSettings = 'notification-settings';
  static const bibleNotes = 'bible-notes';
  static const reportProblem = 'report-problem';

  // Children of [admin] (relative).
  static const userVerification = 'user-verification';
  static const prayerRequestApproval = 'prayer-request-approval';
  static const testimonyApproval = 'testimony-approval';
}

/// A navigable location.
abstract class AppRoute {
  const AppRoute();

  Uri get uri;

  String get location => uri.toString();
}

class _Fixed extends AppRoute {
  const _Fixed(this.path);

  final String path;

  @override
  Uri get uri => Uri(path: path);
}

abstract final class Routes {
  static const splash = _Fixed(Paths.splash);
  static const signIn = _Fixed(Paths.signIn);
  static const pending = _Fixed(Paths.pending);
  static const changeEmail = _Fixed(Paths.changeEmail);
  static const engage = _Fixed(Paths.engage);
  static const allSeries = _Fixed('${Paths.engage}/${Paths.allSeries}');
  static const community = _Fixed(Paths.community);
  static const findGroups = _Fixed('${Paths.community}/${Paths.findGroups}');
  static const profile = _Fixed(Paths.profile);
  static const notificationSettings =
      _Fixed('${Paths.profile}/${Paths.notificationSettings}');
  static const bibleNotes = _Fixed('${Paths.profile}/${Paths.bibleNotes}');
  static const reportProblem =
      _Fixed('${Paths.profile}/${Paths.reportProblem}');
  static const admin = _Fixed(Paths.admin);
  static const userVerification =
      _Fixed('${Paths.admin}/${Paths.userVerification}');
  static const prayerRequestApproval =
      _Fixed('${Paths.admin}/${Paths.prayerRequestApproval}');
  static const testimonyApproval =
      _Fixed('${Paths.admin}/${Paths.testimonyApproval}');
}

String _seg(String value) => Uri.encodeComponent(value);

class BibleSeriesRoute extends AppRoute {
  const BibleSeriesRoute({required this.seriesId});

  static BibleSeriesRoute parse(Map<String, String> path) =>
      BibleSeriesRoute(seriesId: path['seriesId']!);

  final String seriesId;

  @override
  Uri get uri => Uri(path: '${Paths.engage}/series/${_seg(seriesId)}');
}

class ContentRoute extends AppRoute {
  const ContentRoute({
    required this.seriesId,
    required this.contentId,
    this.contentType,
  });

  static ContentRoute parse(
    Map<String, String> path,
    Map<String, String> query,
  ) =>
      ContentRoute(
        seriesId: path['seriesId']!,
        contentId: path['contentId']!,
        contentType: query['type'],
      );

  final String seriesId;
  final String contentId;

  /// Shown in the header while loading (e.g. `READ`).
  final String? contentType;

  @override
  Uri get uri => Uri(
        path: '${Paths.engage}/series/${_seg(seriesId)}/content/'
            '${_seg(contentId)}',
        queryParameters: contentType == null ? null : {'type': contentType},
      );
}

/// A featured verse or pastor's encouragement (opened from the home screen
/// or a saved verse).
class FeaturedContentRoute extends AppRoute {
  const FeaturedContentRoute({required this.featuredId});

  static FeaturedContentRoute parse(Map<String, String> path) =>
      FeaturedContentRoute(featuredId: path['featuredId']!);

  final String featuredId;

  @override
  Uri get uri => Uri(path: '${Paths.engage}/featured/${_seg(featuredId)}');
}

class ForumRoute extends AppRoute {
  const ForumRoute({required this.forumId});

  static ForumRoute parse(Map<String, String> path) =>
      ForumRoute(forumId: path['forumId']!);

  final String forumId;

  @override
  Uri get uri => Uri(path: '${Paths.engage}/forums/${_seg(forumId)}');
}

class ThreadDetailRoute extends AppRoute {
  const ThreadDetailRoute({
    required this.forumId,
    required this.threadId,
    this.focusCommentId,
  });

  static ThreadDetailRoute parse(
    Map<String, String> path,
    Map<String, String> query,
  ) =>
      ThreadDetailRoute(
        forumId: path['forumId']!,
        threadId: path['threadId']!,
        focusCommentId: query['comment'],
      );

  final String forumId;
  final String threadId;

  /// Comment to scroll to (from a notification).
  final String? focusCommentId;

  @override
  Uri get uri => Uri(
        path: '${Paths.engage}/forums/${_seg(forumId)}/threads/'
            '${_seg(threadId)}',
        queryParameters:
            focusCommentId == null ? null : {'comment': focusCommentId},
      );
}

PostsTab parsePostsTab(String? value) => PostsTab.values.firstWhere(
      (t) => t.name == value,
      orElse: () => PostsTab.all,
    );

CommunitySection parseCommunitySection(String? value) =>
    CommunitySection.values.firstWhere(
      (s) => s.name == value,
      orElse: () => CommunitySection.groups,
    );

/// The Community tab on one of its sections, e.g.
/// `/community?section=prayer&tab=mine`. [tab] only applies to the prayer
/// request and testimony sections.
class CommunityRoute extends AppRoute {
  const CommunityRoute({
    this.section = CommunitySection.groups,
    this.tab = PostsTab.all,
  });

  static CommunityRoute parse(Map<String, String> query) => CommunityRoute(
        section: parseCommunitySection(query['section']),
        tab: parsePostsTab(query['tab']),
      );

  final CommunitySection section;
  final PostsTab tab;

  bool get _hasTabs =>
      section == CommunitySection.prayer ||
      section == CommunitySection.testimonies;

  @override
  Uri get uri {
    final query = {
      if (section != CommunitySection.groups) 'section': section.name,
      if (_hasTabs && tab != PostsTab.all) 'tab': tab.name,
    };
    return Uri(
      path: Paths.community,
      queryParameters: query.isEmpty ? null : query,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CommunityRoute && other.location == location;

  @override
  int get hashCode => location.hashCode;
}

class ChallengeGroupRoute extends AppRoute {
  const ChallengeGroupRoute({required this.groupId});

  static ChallengeGroupRoute parse(Map<String, String> path) =>
      ChallengeGroupRoute(groupId: path['groupId']!);

  final String groupId;

  @override
  Uri get uri => Uri(path: '${Paths.community}/groups/${_seg(groupId)}');
}

class DevotionalRoute extends AppRoute {
  const DevotionalRoute({required this.devotionalId});

  static DevotionalRoute parse(Map<String, String> path) =>
      DevotionalRoute(devotionalId: path['devotionalId']!);

  final String devotionalId;

  @override
  Uri get uri =>
      Uri(path: '${Paths.community}/devotionals/${_seg(devotionalId)}');
}

class InviteMembersRoute extends AppRoute {
  const InviteMembersRoute({required this.groupId});

  static InviteMembersRoute parse(Map<String, String> path) =>
      InviteMembersRoute(groupId: path['groupId']!);

  final String groupId;

  @override
  Uri get uri => Uri(path: '${Paths.community}/groups/${_seg(groupId)}/invite');
}
