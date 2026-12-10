import '../../../domain/prayer_requests/rules.dart';
import '../../../domain/testimonies/rules.dart';
import '../../foundation/navigation/app_navigator.dart';

/// User-visible copy that differs between prayer requests and testimonies.
class PostCopy {
  const PostCopy._({
    required this.isPrayerRequest,
    required this.title,
    required this.tagline,
    required this.tabs,
    required this.newPostHint,
    required this.maxBodyLength,
    required this.shareLabel,
    required this.reactLabel,
    required this.reactedLabel,
    required this.reactionCountPrefix,
    required this.closeLabel,
    required this.submittedMessage,
    required this.loadError,
    required this.emptyAll,
    required this.emptyMine,
    required this.emptyClosed,
  });

  static const prayerRequests = PostCopy._(
    isPrayerRequest: true,
    title: 'Prayer Requests',
    tagline: 'Carry one another in prayer.',
    tabs: ['All', 'Mine', 'Answered'],
    newPostHint: 'Prayer Request',
    maxBodyLength: kMaxPrayerRequestBody,
    shareLabel: 'Share a request',
    reactLabel: 'PRAY',
    reactedLabel: 'PRAYED!',
    reactionCountPrefix: 'Prayed by',
    closeLabel: 'PRAYER ANSWERED',
    submittedMessage: 'Prayer request submitted for review',
    loadError: 'Unable to load prayer requests.',
    emptyAll: 'No prayer requests right now. Share what is on your heart '
        'and your church family will pray with you.',
    emptyMine: "You don't have any open prayer requests.",
    emptyClosed: 'No answered prayers yet. When God answers one of your '
        'requests, mark it as answered and it will be kept here.',
  );

  static const testimonies = PostCopy._(
    isPrayerRequest: false,
    title: 'Testimonies',
    tagline: 'Celebrate what God is doing.',
    tabs: ['All', 'Mine', 'Archived'],
    newPostHint: 'Testimony',
    maxBodyLength: kMaxTestimonyBody,
    shareLabel: 'Share a testimony',
    reactLabel: 'AMEN',
    reactedLabel: 'PRAISED!',
    reactionCountPrefix: 'Praised by',
    closeLabel: 'ARCHIVE',
    submittedMessage: 'Testimony submitted for review',
    loadError: 'Unable to load Testimonies.',
    emptyAll: 'No testimonies yet. Share where you have seen God at work '
        'and celebrate it together.',
    emptyMine: "You haven't shared a testimony yet.",
    emptyClosed: 'No archived testimonies.',
  );

  final bool isPrayerRequest;

  /// e.g. `Prayer Requests`.
  final String title;

  /// One line under the title on the home preview.
  final String tagline;

  /// All / my open / my closed tab labels.
  final List<String> tabs;
  final String newPostHint;

  /// Most characters in a post.
  final int maxBodyLength;

  /// Button of the home preview when there is nothing to show yet.
  final String shareLabel;
  final String reactLabel;
  final String reactedLabel;
  final String reactionCountPrefix;
  final String closeLabel;
  final String submittedMessage;
  final String loadError;

  /// Shown when the All tab is empty (also on the home preview).
  final String emptyAll;

  /// Shown when the user has no open posts.
  final String emptyMine;

  /// Shown when the user has no answered / archived posts.
  final String emptyClosed;

  String emptyFor(PostsTab tab) => switch (tab) {
        PostsTab.all => emptyAll,
        PostsTab.mine => emptyMine,
        PostsTab.closed => emptyClosed,
      };
}
