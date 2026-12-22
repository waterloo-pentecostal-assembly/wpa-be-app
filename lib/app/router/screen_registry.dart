import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/admin/admin_queue_cubit.dart';
import '../../application/authentication/change_email_cubit.dart';
import '../../application/authentication/email_sign_in_cubit.dart';
import '../../application/authentication/finish_sign_up_cubit.dart';
import '../../application/bible/bible_notes_cubit.dart';
import '../../application/bible/scripture_cubit.dart';
import '../../application/bible_series/all_bible_series_cubit.dart';
import '../../application/bible_series/bible_series_detail_cubit.dart';
import '../../application/bug_reports/bug_report_cubit.dart';
import '../../application/challenge_groups/challenge_group_cubit.dart';
import '../../application/challenge_groups/community_cubit.dart';
import '../../application/challenge_groups/find_groups_cubit.dart';
import '../../application/challenge_groups/invite_members_cubit.dart';
import '../../application/community_posts/post_list_cubit.dart';
import '../../application/completions/content_detail_cubit.dart';
import '../../application/devotionals/devotional_detail_cubit.dart';
import '../../application/devotionals/devotionals_cubit.dart';
import '../../application/engage/engage_home_cubit.dart';
import '../../application/featured_content/featured_content_cubit.dart';
import '../../application/featured_content/featured_content_detail_cubit.dart';
import '../../application/forum/forum_cubit.dart';
import '../../application/forum/thread_cubit.dart';
import '../../application/notification_settings/notification_settings_cubit.dart';
import '../../application/prayer_requests/prayer_requests_cubits.dart';
import '../../application/profile/profile_cubit.dart';
import '../../application/testimonies/testimonies_cubits.dart';
import '../../domain/authentication/entities.dart';
import '../../domain/featured_content/entities.dart';
import '../../domain/prayer_requests/entities.dart';
import '../../domain/testimonies/entities.dart';
import '../../presentation/features/admin/admin_home_page.dart';
import '../../presentation/features/admin/admin_queue_page.dart';
import '../../presentation/features/auth/change_email_page.dart';
import '../../presentation/features/auth/pending_page.dart';
import '../../presentation/features/auth/sign_in_page.dart';
import '../../presentation/features/auth/splash_page.dart';
import '../../presentation/features/bible_notes/bible_notes_page.dart';
import '../../presentation/features/bible_series/all_bible_series_page.dart';
import '../../presentation/features/bible_series/bible_series_detail_page.dart';
import '../../presentation/features/bible_series/content_detail_page.dart';
import '../../presentation/features/community/challenge_group_page.dart';
import '../../presentation/features/community/community_page.dart';
import '../../presentation/features/community/find_groups_page.dart';
import '../../presentation/features/community/invite_members_page.dart';
import '../../presentation/features/devotionals/devotional_page.dart';
import '../../presentation/features/engage/engage_home_page.dart';
import '../../presentation/features/engage/widgets/life_together_section.dart';
import '../../presentation/features/featured_content/featured_content_page.dart';
import '../../presentation/features/forum/forum_page.dart';
import '../../presentation/features/forum/thread_detail_page.dart';
import '../../presentation/features/profile/notification_settings_page.dart';
import '../../presentation/features/profile/profile_page.dart';
import '../../presentation/features/profile/report_problem_page.dart';
import '../../presentation/design_system/components.dart'
    show LoadingPage, UnavailablePage;
import '../../presentation/foundation/feature_flags/feature_gate.dart';
import '../app_info.dart';
import '../constants.dart';
import '../injection.dart';
import 'routes.dart';

/// The only place that maps routes to screen widgets and creates their
/// cubits. A UI rebuild replaces the widget classes here; route paths and
/// parameters (routes.dart) stay the same.
abstract final class ScreenRegistry {
  // ---- authentication ----------------------------------------------------

  static Widget splash() => const SplashPage();

  static Widget signIn() => BlocProvider(
        create: (_) => EmailSignInCubit(getIt()),
        child: const SignInPage(),
      );

  static Widget pending() => BlocProvider(
        create: (_) => FinishSignUpCubit(getIt()),
        child: const PendingPage(),
      );

  static Widget changeEmail() => BlocProvider(
        create: (_) => ChangeEmailCubit(getIt()),
        child: const ChangeEmailPage(),
      );

  // ---- engage ------------------------------------------------------------

  static Widget engageHome() => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => EngageHomeCubit(
              bibleSeriesRepository: getIt(),
              achievementsRepository: getIt(),
              session: getIt(),
            )..load(),
          ),
          // What is featured now (the section is hidden when nothing is).
          BlocProvider(
            create: (_) => FeaturedContentCubit(
              featuredContentRepository: getIt(),
              scriptureFor: _featuredScripture,
            )..load(),
          ),
          // Home previews: life together and community devotionals.
          BlocProvider<AllPostsCubit<PrayerRequest>>(
            create: (_) => AllPrayerRequestsCubit(
              actions: prayerRequestActions(),
              events: getIt(),
              pageSize: kHomePreviewCount,
            )..load(),
          ),
          BlocProvider<AllPostsCubit<Testimony>>(
            create: (_) => AllTestimoniesCubit(
              actions: testimonyActions(),
              events: getIt(),
              pageSize: kHomePreviewCount,
            )..load(),
          ),
          BlocProvider(
            create: (_) => DevotionalsCubit(
              devotionalsRepository: getIt(),
              pageSize: kHomePreviewCount,
            )..load(),
          ),
        ],
        child: const EngageHomePage(fallbackGiveUrl: kWpaGiveUrl),
      );

  static Widget featuredContent(FeaturedContentRoute route) => BlocProvider(
        create: (_) => FeaturedContentDetailCubit(
          featuredId: route.featuredId,
          featuredContentRepository: getIt(),
          scriptureFor: _featuredScripture,
        )..load(),
        child: const FeaturedContentPage(),
      );

  /// The reader for a featured item's passage.
  static ScriptureCubit _featuredScripture(FeaturedContent item) =>
      ScriptureCubit(
        source: FeaturedContentScripture(featuredContentId: item.id),
        bibleSeriesRepository: getIt(),
        biblePassageRepository: getIt(),
        bibleVersionRepository: getIt(),
        bibleReaderRepository: getIt(),
        events: getIt(),
      );

  static Widget allBibleSeries() => BlocProvider(
        create: (_) => AllBibleSeriesCubit(getIt())..load(),
        child: const AllBibleSeriesPage(),
      );

  static Widget bibleSeriesDetail(BibleSeriesRoute route) => BlocProvider(
        create: (_) => BibleSeriesDetailCubit(
          bibleSeriesId: route.seriesId,
          bibleSeriesRepository: getIt(),
          completionsRepository: getIt(),
          analytics: getIt(),
          events: getIt(),
        )..load(),
        child: const BibleSeriesDetailPage(),
      );

  static Widget contentDetail(ContentRoute route) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => ContentDetailCubit(
              bibleSeriesId: route.seriesId,
              contentId: route.contentId,
              bibleSeriesRepository: getIt(),
              completionsRepository: getIt(),
              analytics: getIt(),
              events: getIt(),
              session: getIt(),
            )..load(),
          ),
          // Loaded by the page once the content's passage ids are known.
          BlocProvider(
            create: (_) => ScriptureCubit(
              source: SeriesDayScripture(
                seriesId: route.seriesId,
                contentId: route.contentId,
              ),
              bibleSeriesRepository: getIt(),
              biblePassageRepository: getIt(),
              bibleVersionRepository: getIt(),
              bibleReaderRepository: getIt(),
              events: getIt(),
            ),
          ),
        ],
        child: ContentDetailPage(contentType: route.contentType ?? ''),
      );

  static Widget forum(ForumRoute route) => BlocProvider(
        create: (_) => ForumCubit(
          forumId: route.forumId,
          forumRepository: getIt(),
          notificationSettings: getIt(),
          session: getIt(),
          events: getIt(),
        )..load(),
        child: const ForumPage(),
      );

  static Widget threadDetail(ThreadDetailRoute route) => BlocProvider(
        create: (_) => ThreadCubit(
          forumId: route.forumId,
          threadId: route.threadId,
          forumRepository: getIt(),
          notificationSettings: getIt(),
          session: getIt(),
          events: getIt(),
        )..load(),
        child: ThreadDetailPage(focusCommentId: route.focusCommentId),
      );

  static PrayerRequestActions prayerRequestActions() => PrayerRequestActions(
        repository: getIt(),
        analytics: getIt(),
        events: getIt(),
      );

  static TestimonyActions testimonyActions() => TestimonyActions(
        repository: getIt(),
        analytics: getIt(),
        events: getIt(),
      );

  // ---- community ---------------------------------------------------------

  /// The Community tab. Every section's cubits live here (created when the
  /// section is first shown), so switching sections keeps their lists.
  static Widget community(CommunityRoute route) {
    final prayerRequests = prayerRequestActions();
    final testimonies = testimonyActions();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => CommunityCubit(
            challengeGroupsRepository: getIt(),
            analytics: getIt(),
            session: getIt(),
          )..load(),
        ),
        BlocProvider<AllPostsCubit<PrayerRequest>>(
          create: (_) =>
              AllPrayerRequestsCubit(actions: prayerRequests, events: getIt())
                ..load(),
        ),
        BlocProvider<MyPostsCubit<PrayerRequest>>(
          create: (_) =>
              MyPrayerRequestsCubit(actions: prayerRequests, events: getIt())
                ..load(),
        ),
        BlocProvider<MyClosedPostsCubit<PrayerRequest>>(
          create: (_) => MyAnsweredPrayerRequestsCubit(
            actions: prayerRequests,
            events: getIt(),
          )..load(),
        ),
        BlocProvider<AllPostsCubit<Testimony>>(
          create: (_) =>
              AllTestimoniesCubit(actions: testimonies, events: getIt())
                ..load(),
        ),
        BlocProvider<MyPostsCubit<Testimony>>(
          create: (_) =>
              MyTestimoniesCubit(actions: testimonies, events: getIt())..load(),
        ),
        BlocProvider<MyClosedPostsCubit<Testimony>>(
          create: (_) =>
              MyArchivedTestimoniesCubit(actions: testimonies, events: getIt())
                ..load(),
        ),
        BlocProvider(
          create: (_) =>
              DevotionalsCubit(devotionalsRepository: getIt())..load(),
        ),
      ],
      child: CommunityPage(section: route.section, postsTab: route.tab),
    );
  }

  /// Gated: users who don't get [Feature.devotionals] see it's unavailable
  /// (and nothing is read).
  static Widget devotional(DevotionalRoute route) => FeatureGate(
        feature: Feature.devotionals,
        loading: const LoadingPage(title: 'Devotional'),
        fallback: const UnavailablePage(
          title: 'Devotional',
          message: 'Devotionals are not available yet.',
        ),
        child: BlocProvider(
          create: (_) => DevotionalDetailCubit(
            devotionalId: route.devotionalId,
            devotionalsRepository: getIt(),
          )..load(),
          child: const DevotionalPage(),
        ),
      );

  /// Public groups anyone can join; loaded each time the page opens.
  static Widget findGroups() => BlocProvider(
        create: (_) => FindGroupsCubit(
          challengeGroupsRepository: getIt(),
          analytics: getIt(),
          session: getIt(),
          events: getIt(),
        )..load(),
        child: const FindGroupsPage(),
      );

  static Widget challengeGroup(ChallengeGroupRoute route) => BlocProvider(
        create: (_) => ChallengeGroupCubit(
          groupId: route.groupId,
          challengeGroupsRepository: getIt(),
          achievementsRepository: getIt(),
          bibleSeriesRepository: getIt(),
          analytics: getIt(),
          session: getIt(),
          events: getIt(),
        )..load(),
        child: const ChallengeGroupPage(),
      );

  static Widget inviteMembers(InviteMembersRoute route) => BlocProvider(
        create: (_) => InviteMembersCubit(
          groupId: route.groupId,
          challengeGroupsRepository: getIt(),
          userDirectoryRepository: getIt(),
          analytics: getIt(),
        )..load(),
        child: const InviteMembersPage(),
      );

  // ---- profile -----------------------------------------------------------

  static Widget profile() => BlocProvider(
        create: (_) => ProfileCubit(getIt(), getIt()),
        child: const ProfilePage(appVersion: AppInfo.version),
      );

  static Widget notificationSettings() => BlocProvider(
        create: (_) => NotificationSettingsCubit(getIt())..load(),
        child: const NotificationSettingsPage(),
      );

  static Widget bibleNotes() => BlocProvider(
        create: (_) => BibleNotesCubit(
          bibleReaderRepository: getIt(),
          biblePassageRepository: getIt(),
          bibleSeriesRepository: getIt(),
          bibleVersionRepository: getIt(),
          events: getIt(),
        )..load(),
        child: const BibleNotesPage(),
      );

  static Widget reportProblem() => BlocProvider(
        create: (_) => BugReportCubit(
          repository: getIt(),
          diagnostics: getIt(),
        )..load(),
        child: const ReportProblemPage(),
      );

  // ---- admin -------------------------------------------------------------

  static Widget adminHome() => const AdminHomePage();

  static Widget userVerification() => BlocProvider(
        create: (_) => UserVerificationCubit(getIt())..load(),
        child: AdminQueuePage<LocalUser, UserVerificationCubit>(
          title: 'User Verification',
          itemBuilder: (_, user) => UnverifiedUserTile(user: user),
        ),
      );

  static Widget prayerRequestApproval() => BlocProvider(
        create: (_) => PrayerRequestApprovalCubit(getIt())..load(),
        child: AdminQueuePage<PrayerRequest, PrayerRequestApprovalCubit>(
          title: 'Prayer Request Approval',
          itemBuilder: (_, post) => PendingPostTile(post: post),
        ),
      );

  static Widget testimonyApproval() => BlocProvider(
        create: (_) => TestimonyApprovalCubit(getIt())..load(),
        child: AdminQueuePage<Testimony, TestimonyApprovalCubit>(
          title: 'Testimony Request Approval',
          itemBuilder: (_, post) => PendingPostTile(post: post),
        ),
      );
}
