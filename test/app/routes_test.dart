import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/app/app_info.dart';
import 'package:wpa_app/app/router/routes.dart';
import 'package:wpa_app/presentation/foundation/navigation/app_navigator.dart';

/// Matches [location] against a relative child [pattern] of [parent] and
/// returns the path parameters (mirrors go_router matching for these simple
/// patterns).
Map<String, String>? match(String parent, String pattern, Uri location) {
  final segments = location.pathSegments;
  final expected = '$parent/$pattern'.split('/').where((s) => s.isNotEmpty);
  if (segments.length != expected.length) return null;
  final params = <String, String>{};
  for (final (i, part) in expected.indexed) {
    if (part.startsWith(':')) {
      params[part.substring(1)] = segments[i];
    } else if (part != segments[i]) {
      return null;
    }
  }
  return params;
}

void main() {
  group('typed routes round-trip through their path patterns', () {
    test('bible series', () {
      const route = BibleSeriesRoute(seriesId: 'abc');
      final params = match(Paths.engage, Paths.seriesDetail, route.uri)!;
      expect(BibleSeriesRoute.parse(params).seriesId, 'abc');
    });

    test('content keeps its type', () {
      const route = ContentRoute(
        seriesId: 's',
        contentId: 'c',
        contentType: 'READ',
      );
      final uri = route.uri;
      final parsed = ContentRoute.parse(
        match(Paths.engage, Paths.content, uri)!,
        uri.queryParameters,
      );
      expect(parsed.seriesId, 's');
      expect(parsed.contentId, 'c');
      expect(parsed.contentType, 'READ');
    });

    test('featured verse', () {
      const route = FeaturedContentRoute(featuredId: 'ILrmb KPT6');
      expect(route.location, '/engage/featured/ILrmb%20KPT6');
      final params = match(Paths.engage, Paths.featuredContent, route.uri)!;
      expect(FeaturedContentRoute.parse(params).featuredId, 'ILrmb KPT6');
    });

    test('forum and thread', () {
      expect(
        ForumRoute.parse(match(
          Paths.engage,
          Paths.forum,
          const ForumRoute(forumId: 'f').uri,
        )!)
            .forumId,
        'f',
      );
      const thread =
          ThreadDetailRoute(forumId: 'f', threadId: 't', focusCommentId: 'c');
      final parsed = ThreadDetailRoute.parse(
        match(Paths.engage, Paths.thread, thread.uri)!,
        thread.uri.queryParameters,
      );
      expect(
        [parsed.forumId, parsed.threadId, parsed.focusCommentId],
        ['f', 't', 'c'],
      );
    });

    test('community sections and post tabs', () {
      for (final section in CommunitySection.values) {
        for (final tab in PostsTab.values) {
          final route = CommunityRoute(section: section, tab: tab);
          final parsed = CommunityRoute.parse(route.uri.queryParameters);
          expect(parsed.section, section);
          final hasTabs = section == CommunitySection.prayer ||
              section == CommunitySection.testimonies;
          expect(parsed.tab, hasTabs ? tab : PostsTab.all);
          expect(route.uri.path, Paths.community);
        }
      }
      expect(const CommunityRoute().location, '/community');
      expect(
        const CommunityRoute(
          section: CommunitySection.prayer,
          tab: PostsTab.mine,
        ).location,
        '/community?section=prayer&tab=mine',
      );
      expect(
        const CommunityRoute(section: CommunitySection.devotionals).location,
        '/community?section=devotionals',
      );
      expect(parsePostsTab('bogus'), PostsTab.all);
      expect(parseCommunitySection('bogus'), CommunitySection.groups);
    });

    test('devotional', () {
      const route = DevotionalRoute(devotionalId: 'a b');
      expect(route.location, '/community/devotionals/a%20b');
      expect(
        DevotionalRoute.parse(
                match(Paths.community, Paths.devotional, route.uri)!)
            .devotionalId,
        'a b',
      );
    });

    test('challenge group and invite', () {
      const group = ChallengeGroupRoute(groupId: 'ABC234');
      expect(group.location, '/community/groups/ABC234');
      expect(
        ChallengeGroupRoute.parse(
                match(Paths.community, Paths.challengeGroup, group.uri)!)
            .groupId,
        'ABC234',
      );
      const invite = InviteMembersRoute(groupId: 'ABC234');
      expect(invite.location, '/community/groups/ABC234/invite');
      expect(
        InviteMembersRoute.parse(
                match(Paths.community, Paths.inviteMembers, invite.uri)!)
            .groupId,
        'ABC234',
      );
    });

    test('fixed routes', () {
      expect(Routes.community.location, '/community');
      expect(Routes.notificationSettings.location,
          '/profile/notification-settings');
      expect(Routes.bibleNotes.location, '/profile/bible-notes');
      expect(Routes.reportProblem.location, '/profile/report-problem');
      expect(Routes.userVerification.location, '/admin/user-verification');
      expect(Routes.allSeries.location, '/engage/series');
    });
  });

  test('default APP_VERSION matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version =
        RegExp(r'^version:\s*([^+\s]+)', multiLine: true).firstMatch(pubspec)!;
    expect(AppInfo.version, version.group(1));
  });
}
