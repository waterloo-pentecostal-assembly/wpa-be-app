import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Sections of the Community tab.
enum CommunitySection {
  /// Challenge groups (invites, my groups, find a group).
  groups,

  /// Prayer requests.
  prayer,

  /// Testimonies.
  testimonies,

  /// Devotionals written by the church family.
  devotionals,
}

/// Tabs of the prayer request / testimony sections.
enum PostsTab {
  /// All approved posts.
  all,

  /// My open posts.
  mine,

  /// My answered prayers / archived testimonies.
  closed,
}

/// Navigation API used by screens. Implemented by the app router
/// (`lib/app/router/app_navigator_impl.dart`), so screens never depend on
/// route paths or the routing package. Back navigation uses
/// `Navigator.maybePop(context)`.
abstract class AppNavigator {
  /// Change email (signed in, or waiting for approval).
  void openChangeEmail();

  void openAllBibleSeries();
  void openBibleSeries(String seriesId);
  void openContent({
    required String seriesId,
    required String contentId,
    String? contentType,
  });

  /// A featured verse or pastor's encouragement.
  void openFeaturedContent(String featuredId);

  /// The Community tab, showing [section].
  void openCommunity({CommunitySection section = CommunitySection.groups});

  /// The Community tab's prayer requests, on [tab].
  void openPrayerRequests({PostsTab tab = PostsTab.all});

  /// The Community tab's testimonies, on [tab].
  void openTestimonies({PostsTab tab = PostsTab.all});

  /// The Community tab's devotionals.
  void openDevotionals();

  /// One devotional (from the Community tab or the home screen).
  void openDevotional(String devotionalId);
  void openForum(String forumId);
  void openThread({
    required String forumId,
    required String threadId,
    String? focusCommentId,
  });

  /// "Find a group": public groups anyone can join (Community tab).
  void openFindGroups();

  /// A challenge group (Community tab).
  void openChallengeGroup(String groupId);

  /// Search people and invite them to a challenge group.
  void openInviteMembers(String groupId);

  void openNotificationSettings();

  /// The user's verse notes and saved verses.
  void openBibleNotes();

  /// The form for sending a bug report.
  void openReportProblem();

  void openUserVerification();
  void openPrayerRequestApproval();
  void openTestimonyApproval();

  /// Routes a tapped push notification (in-app banner "VIEW").
  void openNotification(Map<String, dynamic> data);
}

extension AppNavigatorContext on BuildContext {
  AppNavigator get navigator => RepositoryProvider.of<AppNavigator>(this);
}
