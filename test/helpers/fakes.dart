/// Hand-written fakes and test-data builders shared by application,
/// presentation and widget tests.
///
/// Every fake repository records the methods called in [FakeCalls.calls] and
/// can be told to fail a method with [FakeCalls.failOn]. Failing methods
/// throw (asynchronously for `Future` methods) the configured error.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:wpa_app/domain/achievements/entities.dart';
import 'package:wpa_app/domain/achievements/interfaces.dart';
import 'package:wpa_app/domain/audio/entities.dart';
import 'package:wpa_app/domain/audio/exceptions.dart';
import 'package:wpa_app/domain/audio/interfaces.dart';
import 'package:wpa_app/domain/admin/interfaces.dart';
import 'package:wpa_app/domain/authentication/entities.dart';
import 'package:wpa_app/domain/authentication/interfaces.dart';
import 'package:wpa_app/domain/authentication/session.dart';
import 'package:wpa_app/domain/authentication/value_objects.dart';
import 'package:wpa_app/domain/bible/entities.dart';
import 'package:wpa_app/domain/bible/exceptions.dart';
import 'package:wpa_app/domain/bible/interfaces.dart';
import 'package:wpa_app/domain/bible_series/entities.dart';
import 'package:wpa_app/domain/bible_series/exceptions.dart';
import 'package:wpa_app/domain/bible_series/interfaces.dart';
import 'package:wpa_app/domain/bug_reports/entities.dart';
import 'package:wpa_app/domain/bug_reports/interfaces.dart';
import 'package:wpa_app/domain/challenge_groups/entities.dart';
import 'package:wpa_app/domain/challenge_groups/interfaces.dart';
import 'package:wpa_app/domain/common/analytics.dart';
import 'package:wpa_app/domain/common/exceptions.dart';
import 'package:wpa_app/domain/common/media_upload.dart';
import 'package:wpa_app/domain/common/paging.dart';
import 'package:wpa_app/domain/completions/entities.dart';
import 'package:wpa_app/domain/completions/interfaces.dart';
import 'package:wpa_app/domain/devotionals/entities.dart';
import 'package:wpa_app/domain/devotionals/exceptions.dart';
import 'package:wpa_app/domain/devotionals/interfaces.dart';
import 'package:wpa_app/domain/feature_flags/entities.dart';
import 'package:wpa_app/domain/feature_flags/features.dart';
import 'package:wpa_app/domain/feature_flags/interfaces.dart';
import 'package:wpa_app/domain/featured_content/entities.dart';
import 'package:wpa_app/domain/featured_content/exceptions.dart';
import 'package:wpa_app/domain/featured_content/interfaces.dart';
import 'package:wpa_app/domain/forum/entities.dart';
import 'package:wpa_app/domain/forum/interfaces.dart';
import 'package:wpa_app/domain/links/entities.dart';
import 'package:wpa_app/domain/links/interface.dart';
import 'package:wpa_app/domain/notification_settings/entities.dart';
import 'package:wpa_app/domain/notification_settings/interfaces.dart';
import 'package:wpa_app/domain/prayer_requests/entities.dart';
import 'package:wpa_app/domain/prayer_requests/interfaces.dart';
import 'package:wpa_app/domain/testimonies/entities.dart';
import 'package:wpa_app/domain/testimonies/interfaces.dart';
import 'package:wpa_app/domain/user_profile/entities.dart';
import 'package:wpa_app/domain/user_profile/interfaces.dart';

// ---------------------------------------------------------------------------
// Infrastructure helpers
// ---------------------------------------------------------------------------

/// Default error thrown by failing fakes. Its message is user-safe.
const kFakeError = ApplicationException(
  code: ApplicationExceptionCode.unknown,
  message: 'Fake failure',
);

/// Call recording and failure injection shared by the fakes.
mixin FakeCalls {
  /// Names of the methods called, in order.
  final List<String> calls = [];
  final Map<String, Object> _failures = {};

  /// Makes [method] throw [error] until [succeedOn] is called.
  void failOn(String method, [Object error = kFakeError]) =>
      _failures[method] = error;

  void succeedOn(String method) => _failures.remove(method);

  int callCount(String method) => calls.where((c) => c == method).length;

  /// Records [method] and throws when it was configured to fail.
  void record(String method) {
    calls.add(method);
    final error = _failures[method];
    if (error != null) throw error;
  }
}

// ---------------------------------------------------------------------------
// Session & analytics
// ---------------------------------------------------------------------------

class FakeSession implements ISession {
  FakeSession([LocalUser? user]) : _user = user;

  LocalUser? _user;
  final _controller = StreamController<LocalUser?>.broadcast(sync: true);

  @override
  LocalUser? get currentUser => _user;

  /// Sets the user and notifies [changes] listeners synchronously.
  set user(LocalUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Stream<LocalUser?> get changes => _controller.stream;

  Future<void> dispose() => _controller.close();
}

class LoggedEvent {
  const LoggedEvent(this.name, this.params);
  final String name;
  final Map<String, Object>? params;

  @override
  String toString() => 'LoggedEvent($name, $params)';
}

class FakeAnalytics implements IAnalytics {
  final List<LoggedEvent> events = [];

  List<String> get names => events.map((e) => e.name).toList();

  @override
  Future<void> log(String name, [Map<String, Object>? params]) async {
    events.add(LoggedEvent(name, params));
  }
}

// ---------------------------------------------------------------------------
// Uploads
// ---------------------------------------------------------------------------

/// Upload controlled by the test: push progress with [emitProgress] and end it
/// with [finish] or [fail].
class FakeUploadHandle implements UploadHandle {
  final _progress = StreamController<UploadProgress>.broadcast();
  final _location = Completer<String>();

  @override
  Stream<UploadProgress> get progress => _progress.stream;

  @override
  Future<String> get location => _location.future;

  void emitProgress(int transferred, int total) => _progress
      .add(UploadProgress(bytesTransferred: transferred, totalBytes: total));

  void finish(String location) {
    _location.complete(location);
    _progress.close();
  }

  void fail([Object error = kFakeError]) {
    _location.completeError(error);
    _progress.close();
  }
}

ImageData buildImage([String fileName = 'photo.jpg']) =>
    ImageData(bytes: Uint8List.fromList([1, 2, 3]), fileName: fileName);

// ---------------------------------------------------------------------------
// Test data builders
// ---------------------------------------------------------------------------

LocalUser buildUser({
  String id = 'user-1',
  String firstName = 'Jane',
  String lastName = 'Doe',
  bool isAdmin = false,
  String? profilePhotoUrl,
  String? profilePhoto,
  String? email,
}) =>
    LocalUser(
      id: id,
      firstName: firstName,
      lastName: lastName,
      email: email ?? '$id@example.com',
      reports: 0,
      thumbnailUrl: null,
      thumbnail: null,
      profilePhotoUrl: profilePhotoUrl,
      profilePhoto: profilePhoto,
      isAdmin: isAdmin,
      isVerified: true,
    );

const kSnippet = UserSnippet(
  firstName: 'Jane',
  lastName: 'Doe',
  thumbnailUrl: null,
  thumbnail: null,
);

PrayerRequest buildPrayerRequest(
  String id, {
  String request = 'Please pray',
  bool isMine = false,
  bool isAnswered = false,
  bool hasPrayed = false,
  bool isApproved = true,
  bool isRejected = false,
  bool isAnonymous = false,
}) =>
    PrayerRequest(
      id: id,
      userId: isMine ? 'user-1' : 'other',
      request: request,
      prayedBy: const [],
      reportedBy: const [],
      hasPrayed: hasPrayed,
      hasReported: false,
      isMine: isMine,
      isApproved: isApproved,
      isRejected: isRejected,
      date: DateTime(2026, 1, 1),
      isAnonymous: isAnonymous,
      userSnippet: kSnippet,
      isAnswered: isAnswered,
    );

Testimony buildTestimony(
  String id, {
  String request = 'Praise report',
  bool isMine = false,
  bool isArchived = false,
  bool hasPraised = false,
  bool isApproved = true,
  bool isRejected = false,
  bool isAnonymous = false,
}) =>
    Testimony(
      id: id,
      userId: isMine ? 'user-1' : 'other',
      request: request,
      praisedBy: const [],
      reportedBy: const [],
      hasPraised: hasPraised,
      hasReported: false,
      isMine: isMine,
      isApproved: isApproved,
      isRejected: isRejected,
      date: DateTime(2026, 1, 1),
      isAnonymous: isAnonymous,
      userSnippet: kSnippet,
      isArchived: isArchived,
    );

/// A series with one day per entry of [days]; day `i` holds the contents
/// `day{i}-read` (READ) and `day{i}-reflect` (REFLECT).
BibleSeries buildSeries({
  String id = 'series-1',
  required List<DateTime> days,
  bool isActive = true,
}) =>
    BibleSeries(
      id: id,
      title: 'Series $id',
      subTitle: 'Sub',
      imageUrl: 'https://img/$id',
      imageGsLocation: 'gs://img/$id',
      startDate: days.isEmpty ? DateTime(2026) : days.first,
      endDate: days.isEmpty ? DateTime(2026) : days.last,
      isActive: isActive,
      isVisible: true,
      scriptureBibleId: 'bible-$id',
      seriesContentSnippet: [
        for (var i = 0; i < days.length; i++)
          SeriesContentSnippet(
            date: days[i],
            availableContentTypes: [
              AvailableContentType(
                  seriesContentType: 'READ', contentId: 'day$i-read'),
              AvailableContentType(
                  seriesContentType: 'REFLECT', contentId: 'day$i-reflect'),
            ],
          ),
      ],
    );

CompletionDetails buildCompletion(
  String contentId, {
  String? id,
  String seriesId = 'series-1',
  bool isDraft = false,
  bool isOnTime = true,
}) =>
    CompletionDetails(
      id: id ?? 'completion-$contentId',
      seriesId: seriesId,
      contentId: contentId,
      isOnTime: isOnTime,
      isDraft: isDraft,
      completionDate: DateTime(2026, 1, 1),
    );

ForumThread buildThread({
  String id = 'thread-1',
  String forumId = 'forum-1',
  String authorId = 'user-1',
  required DateTime createdAt,
  bool isFrozen = false,
  bool isHidden = false,
}) =>
    ForumThread(
      id: id,
      forumId: forumId,
      title: 'Thread $id',
      authorId: authorId,
      authorName: 'Jane Doe',
      createdAt: createdAt,
      updatedAt: createdAt,
      commentCount: 0,
      isFrozen: isFrozen,
      isHidden: isHidden,
    );

Comment buildComment(
  String id, {
  String threadId = 'thread-1',
  String authorId = 'user-1',
  required DateTime createdAt,
  String? parentId,
  bool isDeleted = false,
  List<String> likedBy = const [],
}) =>
    Comment(
      id: id,
      threadId: threadId,
      body: 'Comment $id',
      authorId: authorId,
      authorName: 'Jane Doe',
      createdAt: createdAt,
      updatedAt: createdAt,
      parentId: parentId,
      isHidden: false,
      isDeleted: isDeleted,
      likedBy: likedBy,
      reportCount: 0,
    );

NotificationSettingsEntity buildNotificationSettings({
  bool enabled = true,
  List<String> threadsFollowed = const [],
  ReminderTime dailyReminderTime = ReminderTime.defaultTime,
}) =>
    NotificationSettingsEntity(
      id: 'settings-1',
      dailyEngagementReminder: enabled,
      prayers: enabled,
      newPrayerRequest: enabled,
      testimonies: enabled,
      newTestimony: enabled,
      newForumThread: enabled,
      forumCommentReplies: enabled,
      forumThreadComments: enabled,
      forumCommentLikes: enabled,
      challengeGroupNudges: enabled,
      challengeGroupUpdates: enabled,
      challengeGroupReminders: enabled,
      threadsFollowed: threadsFollowed,
      dailyReminderTime: dailyReminderTime,
    );

// ---------------------------------------------------------------------------
// Authentication
// ---------------------------------------------------------------------------

class FakeAuthenticationFacade with FakeCalls implements IAuthenticationFacade {
  FakeAuthenticationFacade({this.session, LocalUser? user})
      : user = user ?? buildUser();

  /// When set, an approved sign-in / sign-out / deletion updates this
  /// session like the real facade does.
  final FakeSession? session;

  /// The approved user ([Approved] status).
  LocalUser user;

  /// What [loadAccount] and [verifySignInCode] return; defaults to
  /// [Approved] with [user].
  AccountStatus? status;
  bool deviceTokenExistsResult = true;

  /// Makes the next code calls throw.
  Object? sendCodeError;
  Object? verifyError;
  Object? completeProfileError;

  final _changes = StreamController<AccountStatus>.broadcast();

  /// What [watchAccount] emits (push with [watch]).
  final watchController = StreamController<AccountStatus>.broadcast();

  EmailAddress? lastEmail;
  SignInCode? lastCode;
  Name? lastFirstName;
  Name? lastLastName;
  String? lastDeletedUserId;
  String? lastDeviceTokenUserId;

  AccountStatus get _current => status ?? Approved(user);

  AccountStatus _publish(AccountStatus status) {
    if (status is Approved) session?.user = status.user;
    _changes.add(status);
    return status;
  }

  /// Emits [status] from [watchAccount].
  void watch(AccountStatus status) {
    if (status is Approved) session?.user = status.user;
    watchController.add(status);
  }

  @override
  Stream<AccountStatus> get accountChanges => _changes.stream;

  @override
  Future<bool> deviceTokenExists(String userId) async {
    record('deviceTokenExists');
    return deviceTokenExistsResult;
  }

  @override
  Future<void> addDeviceToken(String userId) async {
    record('addDeviceToken');
    lastDeviceTokenUserId = userId;
  }

  @override
  Future<AccountStatus> loadAccount() async {
    record('loadAccount');
    return _publish(_current);
  }

  @override
  Stream<AccountStatus> watchAccount() {
    record('watchAccount');
    return watchController.stream;
  }

  @override
  Future<void> sendSignInCode(EmailAddress email) async {
    lastEmail = email;
    record('sendSignInCode');
    final error = sendCodeError;
    if (error != null) throw error;
  }

  @override
  Future<AccountStatus> verifySignInCode({
    required EmailAddress email,
    required SignInCode code,
  }) async {
    lastEmail = email;
    lastCode = code;
    record('verifySignInCode');
    final error = verifyError;
    if (error != null) throw error;
    return _publish(_current);
  }

  @override
  Future<AccountStatus> completeProfile({
    required Name firstName,
    required Name lastName,
  }) async {
    lastFirstName = firstName;
    lastLastName = lastName;
    record('completeProfile');
    final error = completeProfileError;
    if (error != null) throw error;
    final next = AwaitingApproval(PendingAccount(
      id: user.id,
      firstName: firstName.value,
      lastName: lastName.value,
      email: user.email,
    ));
    status = next;
    return _publish(next);
  }

  @override
  Future<void> sendEmailChangeCode(EmailAddress newEmail) async {
    lastEmail = newEmail;
    record('sendEmailChangeCode');
    final error = sendCodeError;
    if (error != null) throw error;
  }

  @override
  Future<AccountStatus> confirmEmailChange({
    required EmailAddress newEmail,
    required SignInCode code,
  }) async {
    lastEmail = newEmail;
    lastCode = code;
    record('confirmEmailChange');
    final error = verifyError;
    if (error != null) throw error;
    user = buildUser(id: user.id, email: newEmail.value);
    return _publish(_current);
  }

  @override
  Future<void> signOut() async {
    record('signOut');
    if (session?.currentUser != null) session?.user = null;
    _changes.add(const SignedOut());
  }

  @override
  Future<void> initiateDelete(String userId) async {
    lastDeletedUserId = userId;
    record('initiateDelete');
    if (session?.currentUser != null) session?.user = null;
  }
}

// ---------------------------------------------------------------------------
// Bible series, achievements, media, completions
// ---------------------------------------------------------------------------

class FakeBibleSeriesRepository
    with FakeCalls
    implements IBibleSeriesRepository {
  final Map<String, BibleSeries> seriesById = {};

  /// Returned by [getBibleSeries] (truncated to `limit`).
  List<BibleSeries> seriesList = [];
  bool hasActive = false;

  /// Keyed by content id.
  final Map<String, SeriesContent> contents = {};

  int? lastLimit;
  bool? lastIsActive;

  @override
  Future<BibleSeries> getBibleSeriesDetails(
      {required String bibleSeriesId}) async {
    record('getBibleSeriesDetails');
    final series = seriesById[bibleSeriesId];
    if (series == null) {
      throw const BibleSeriesException(
        code: BibleSeriesExceptionCode.noBibleSeries,
        message: 'Bible series not found',
      );
    }
    return series;
  }

  @override
  Future<bool> hasActiveBibleSeries() async {
    record('hasActiveBibleSeries');
    return hasActive;
  }

  @override
  Future<SeriesContent> getContentDetails({
    required String bibleSeriesId,
    required String seriesContentId,
  }) async {
    record('getContentDetails');
    final content = contents[seriesContentId];
    if (content == null) {
      throw const BibleSeriesException(
        code: BibleSeriesExceptionCode.noSeriesContent,
        message: 'Content not found',
      );
    }
    return content;
  }

  @override
  Future<List<BibleSeries>> getBibleSeries({
    required int limit,
    bool isActive = false,
  }) async {
    lastLimit = limit;
    lastIsActive = isActive;
    record('getBibleSeries');
    return seriesList.take(limit).toList();
  }
}

class FakeBiblePassageRepository
    with FakeCalls
    implements IBiblePassageRepository {
  /// Keyed by passage id; returned for any Bible (with its `bibleId` set).
  final Map<String, BiblePassage> passages = {};

  /// Keyed by `bibleId/passageId`; takes precedence over [passages].
  final Map<String, BiblePassage> passagesByBible = {};

  /// The `bibleId` of every [getPassage] call, in order.
  final List<String> bibleIds = [];

  /// The `passageId` of every [getPassage] call, in order.
  final List<String> passageIds = [];

  /// `passageId`s, or `bibleId/passageId`s, the API answers 404 for
  /// ([BibleExceptionCode.passageNotFound]).
  final Set<String> notFound = {};

  @override
  Future<BiblePassage> getPassage({
    required String bibleId,
    required String passageId,
  }) async {
    record('getPassage');
    bibleIds.add(bibleId);
    passageIds.add(passageId);
    if (notFound.contains(passageId) ||
        notFound.contains('$bibleId/$passageId')) {
      throw BibleException(
        code: BibleExceptionCode.passageNotFound,
        message: kPassageNotFoundMessage,
        details: '$bibleId/$passageId: 404',
      );
    }
    final passage = passagesByBible['$bibleId/$passageId'] ??
        passages[passageId]?.inBible(bibleId);
    if (passage == null) {
      throw BibleException(
        code: BibleExceptionCode.passageUnavailable,
        message: 'Unable to load scripture',
        details: '$passageId not found',
      );
    }
    return passage;
  }
}

extension on BiblePassage {
  BiblePassage inBible(String bibleId) => BiblePassage(
        id: id,
        bibleId: bibleId,
        reference: reference,
        blocks: blocks,
        copyright: copyright,
      );
}

/// A one-paragraph passage with [verses] (verse id -> text), e.g.
/// `{'JHN.3.16': 'For God so loved'}`.
BiblePassage buildPassage({
  required String id,
  required String reference,
  required Map<String, String> verses,
  String bibleId = 'bible-1',
  String copyright = '',
}) =>
    BiblePassage(
      id: id,
      bibleId: bibleId,
      reference: reference,
      copyright: copyright,
      blocks: [
        PassageParagraph([
          for (final MapEntry(key: verseId, value: text) in verses.entries) ...[
            VerseSegment(
              text: verseId.split('.').last,
              verseId: verseId,
              isVerseNumber: true,
            ),
            VerseSegment(text: '$text ', verseId: verseId),
          ],
        ]),
      ],
    );

class FakeBibleVersionRepository
    with FakeCalls
    implements IBibleVersionRepository {
  List<BibleVersion> versions = [];

  @override
  Future<List<BibleVersion>> getBibles() async {
    record('getBibles');
    return versions;
  }
}

class FakeBibleReaderRepository
    with FakeCalls
    implements IBibleReaderRepository {
  String? preferredBibleId;
  final List<SavedVerse> savedVerses = [];

  /// Every saved verse passed to [addSavedVerse].
  final List<NewSavedVerse> added = [];

  /// The content id of every [getSavedVersesForContent] call.
  final List<String> contentQueries = [];

  /// The featured verse id of every [getSavedVersesForFeaturedContent] call.
  final List<String> featuredQueries = [];
  int _nextId = 0;

  @override
  Future<String?> getPreferredBibleId() async {
    record('getPreferredBibleId');
    return preferredBibleId;
  }

  @override
  Future<void> setPreferredBibleId(String? bibleId) async {
    record('setPreferredBibleId');
    preferredBibleId = bibleId;
  }

  @override
  Future<List<SavedVerse>> getSavedVersesForContent(String contentId) async {
    record('getSavedVersesForContent');
    contentQueries.add(contentId);
    return [
      for (final v in savedVerses)
        if (v.origin case SeriesDayOrigin(contentId: final c)
            when c == contentId)
          v,
    ];
  }

  @override
  Future<List<SavedVerse>> getSavedVersesForFeaturedContent(
    String featuredContentId,
  ) async {
    record('getSavedVersesForFeaturedContent');
    featuredQueries.add(featuredContentId);
    return [
      for (final v in savedVerses)
        if (v.origin case FeaturedContentOrigin(featuredContentId: final f)
            when f == featuredContentId)
          v,
    ];
  }

  @override
  Future<PageResult<SavedVerse>> getSavedVersesPage({
    required int limit,
    PageCursor? after,
  }) async {
    record('getSavedVersesPage');
    final newestFirst = [...savedVerses]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _page(newestFirst, limit, after);
  }

  @override
  Future<SavedVerse> addSavedVerse(NewSavedVerse v) async {
    record('addSavedVerse');
    added.add(v);
    final now = DateTime(2026, 3, 2);
    final saved = SavedVerse(
      id: 'saved-${++_nextId}',
      verseIds: v.verseIds,
      reference: v.reference,
      note: v.note,
      origin: v.origin,
      createdAt: now,
      updatedAt: now,
    );
    savedVerses.add(saved);
    return saved;
  }

  @override
  Future<void> setNote({
    required String savedVerseId,
    required String? note,
  }) async {
    record('setNote');
    final i = savedVerses.indexWhere((v) => v.id == savedVerseId);
    savedVerses[i] = savedVerses[i].withNote(note);
  }

  @override
  Future<void> deleteSavedVerse(String savedVerseId) async {
    record('deleteSavedVerse');
    savedVerses.removeWhere((v) => v.id == savedVerseId);
  }
}

class FakeFeaturedContentRepository
    with FakeCalls
    implements IFeaturedContentRepository {
  /// Returned by [getCurrentContent].
  List<FeaturedContent> current = [];

  /// Returned by [getContent] (plus [current]).
  final Map<String, FeaturedContent> byId = {};

  @override
  Future<List<FeaturedContent>> getCurrentContent() async {
    record('getCurrentContent');
    return current;
  }

  @override
  Future<FeaturedContent> getContent(String id) async {
    record('getContent');
    final content = byId[id] ?? current.where((c) => c.id == id).firstOrNull;
    if (content == null) {
      throw const FeaturedContentException(
        code: FeaturedContentExceptionCode.notFound,
        message: 'This is no longer available',
      );
    }
    return content;
  }
}

class FakeDevotionalsRepository
    with FakeCalls
    implements IDevotionalsRepository {
  /// Published devotionals served page by page by [getDevotionals].
  List<Devotional> all = [];

  /// Cursors received by [getDevotionals], in order.
  final List<PageCursor?> requestedCursors = [];

  @override
  Future<PageResult<Devotional>> getDevotionals({
    required int limit,
    PageCursor? after,
  }) async {
    requestedCursors.add(after);
    record('getDevotionals');
    return _page(all, limit, after);
  }

  @override
  Future<Devotional> getDevotional(String id) async {
    record('getDevotional');
    final devotional = all.where((d) => d.id == id).firstOrNull;
    if (devotional == null) {
      throw const DevotionalsException(
        code: DevotionalsExceptionCode.notFound,
        message: 'This devotional is no longer available',
      );
    }
    return devotional;
  }
}

/// A devotional by Maya Roberts on Psalm 46:10.
Devotional buildDevotional(
  String id, {
  String title = 'Meeting God in the quiet',
  String body = 'Be still, and know that I am God.',
  String reference = 'Psalm 46:10',
  UserSnippet? author = const UserSnippet(
    firstName: 'Maya',
    lastName: 'Roberts',
    thumbnailUrl: null,
    thumbnail: null,
  ),
  DateTime? publishedAt,
}) =>
    Devotional(
      id: id,
      title: title,
      body: body,
      reference: reference,
      publishedAt: publishedAt ?? DateTime(2026, 11, 20),
      authorId: author == null ? null : 'maya',
      author: author,
    );

/// A featured verse of [passageId] (default: John 3:16-17), featured through
/// March 2026.
FeaturedVerse buildFeaturedVerse({
  String id = 'f1',
  String passageId = 'JHN.3.16-JHN.3.17',
  String reference = 'John 3:16-17',
  String note = 'God so loved the world.',
}) =>
    FeaturedVerse(
      id: id,
      passageId: passageId,
      reference: reference,
      note: note,
      startDate: DateTime(2026, 3, 1),
      endDate: DateTime(2026, 3, 31),
    );

/// A pastor's encouragement on [passageId] (default: Matthew 11:28) by Pastor
/// Grace Lee, featured through March 2026.
PastorsEncouragement buildPastorsEncouragement({
  String id = 'p1',
  String passageId = 'MAT.11.28',
  String reference = 'Matthew 11:28',
  String title = 'Rest',
  String body = 'You do not have to carry every weight on your own today.',
  UserSnippet? author = const UserSnippet(
    firstName: 'Grace',
    lastName: 'Lee',
    thumbnailUrl: null,
    thumbnail: null,
  ),
}) =>
    PastorsEncouragement(
      id: id,
      passageId: passageId,
      reference: reference,
      title: title,
      body: body,
      authorId: author == null ? '' : 'pastor1',
      author: author,
      startDate: DateTime(2026, 3, 1),
      endDate: DateTime(2026, 3, 31),
    );

class FakeAchievementsRepository
    with FakeCalls
    implements IAchievementsRepository {
  final controller = StreamController<Achievements>.broadcast();
  Achievements achievements = const Achievements(seriesProgress: 0);

  @override
  Future<Achievements> getAchievements() async {
    record('getAchievements');
    return achievements;
  }

  @override
  Stream<Achievements> watchAchievements() {
    record('watchAchievements');
    return controller.stream;
  }

  /// Per-user streams of [watchUserAchievements], created on demand.
  final Map<String, StreamController<Achievements>> userControllers = {};

  StreamController<Achievements> userController(String userId) =>
      userControllers.putIfAbsent(
          userId, () => StreamController<Achievements>.broadcast());

  /// Users whose achievements stream is currently listened to.
  Set<String> get watchedUserIds => {
        for (final e in userControllers.entries)
          if (e.value.hasListener) e.key,
      };

  @override
  Stream<Achievements> watchUserAchievements(String userId) {
    record('watchUserAchievements');
    return userController(userId).stream;
  }
}

/// In-memory completions store of the signed-in user.
class FakeCompletionsRepository
    with FakeCalls
    implements ICompletionsRepository {
  /// Keyed by content id.
  final Map<String, CompletionDetails> completions = {};

  /// Keyed by completion id.
  final Map<String, Responses> responses = {};

  /// Upload returned by the next [uploadImage] call.
  FakeUploadHandle nextUpload = FakeUploadHandle();
  final List<String> deletedImages = [];
  final List<({String completionId, bool isResponsePossible})> incompleted = [];
  int _nextId = 1;

  CompletionDetails? completionById(String id) =>
      completions.values.where((c) => c.id == id).firstOrNull;

  @override
  Future<Map<String, CompletionDetails>> getAllCompletions(
      {required String bibleSeriesId}) async {
    record('getAllCompletions');
    return {
      for (final e in completions.entries)
        if (e.value.seriesId == bibleSeriesId) e.key: e.value,
    };
  }

  @override
  Future<CompletionDetails?> getCompletionOrNull(
      {required String seriesContentId}) async {
    record('getCompletionOrNull');
    return completions[seriesContentId];
  }

  @override
  Future<Responses> getResponses({required String completionId}) async {
    record('getResponses');
    return responses[completionId] ?? const Responses();
  }

  @override
  Future<String> putResponses({
    required String completionId,
    required Responses responses,
  }) async {
    record('putResponses');
    final id = responses.id ?? 'response-$completionId';
    this.responses[completionId] = responses.withId(id);
    return id;
  }

  @override
  Future<String> markAsComplete(
      {required CompletionDetails completionDetails}) async {
    record('markAsComplete');
    final id = 'completion-${_nextId++}';
    completions[completionDetails.contentId] = _withId(completionDetails, id);
    return id;
  }

  @override
  Future<void> markAsIncomplete({
    required String completionId,
    required bool isResponsePossible,
  }) async {
    incompleted.add((
      completionId: completionId,
      isResponsePossible: isResponsePossible,
    ));
    record('markAsIncomplete');
    completions.removeWhere((_, c) => c.id == completionId);
    if (isResponsePossible) responses.remove(completionId);
  }

  @override
  Future<String> updateComplete({
    required CompletionDetails completionDetails,
    required String completionId,
  }) async {
    record('updateComplete');
    completions[completionDetails.contentId] =
        _withId(completionDetails, completionId);
    return completionId;
  }

  @override
  UploadHandle uploadImage({required ImageData image}) {
    record('uploadImage');
    return nextUpload;
  }

  @override
  Future<void> deleteImage({required String gsUrl}) async {
    deletedImages.add(gsUrl);
    record('deleteImage');
  }

  @override
  Future<String> getDownloadUrl({required String gsUrl}) async {
    record('getDownloadUrl');
    return 'https://download/$gsUrl';
  }

  static CompletionDetails _withId(CompletionDetails d, String id) =>
      CompletionDetails(
        id: id,
        seriesId: d.seriesId,
        contentId: d.contentId,
        isOnTime: d.isOnTime,
        isDraft: d.isDraft,
        completionDate: d.completionDate,
      );
}

// ---------------------------------------------------------------------------
// Prayer requests & testimonies
// ---------------------------------------------------------------------------

/// Offset-based cursor used by the fake paginated repositories.
class FakeCursor extends PageCursor {
  const FakeCursor(this.offset);
  final int offset;
}

PageResult<T> _page<T>(List<T> all, int limit, PageCursor? after) {
  final start = after is FakeCursor ? after.offset : 0;
  final end = (start + limit).clamp(0, all.length);
  final items = all.sublist(start.clamp(0, all.length), end);
  return PageResult(
    items: items,
    nextCursor: end < all.length ? FakeCursor(end) : null,
  );
}

class FakePrayerRequestsRepository
    with FakeCalls
    implements IPrayerRequestsRepository {
  /// Approved open posts served page by page by [getPrayerRequests].
  List<PrayerRequest> all = [];
  List<PrayerRequest> mine = [];
  List<PrayerRequest> answered = [];
  bool canAdd = true;

  /// Cursors received by [getPrayerRequests], in order.
  final List<PageCursor?> requestedCursors = [];
  final List<String> deletedIds = [];
  final List<String> reportedIds = [];
  final List<String> prayedIds = [];
  final List<String> closedIds = [];
  ({String request, bool isAnonymous})? lastCreated;

  @override
  Future<PageResult<PrayerRequest>> getPrayerRequests(
      {required int limit, PageCursor? after}) async {
    requestedCursors.add(after);
    record('getPrayerRequests');
    return _page(all, limit, after);
  }

  @override
  Future<List<PrayerRequest>> getMyPrayerRequests() async {
    record('getMyPrayerRequests');
    return mine;
  }

  @override
  Future<List<PrayerRequest>> getMyAnsweredPrayerRequests() async {
    record('getMyAnsweredPrayerRequests');
    return answered;
  }

  @override
  Future<bool> canAddPrayerRequest() async {
    record('canAddPrayerRequest');
    return canAdd;
  }

  @override
  Future<void> deletePrayerRequest({required String id}) async {
    record('deletePrayerRequest');
    deletedIds.add(id);
  }

  @override
  Future<PrayerRequest> closePrayerRequest({required String id}) async {
    record('closePrayerRequest');
    closedIds.add(id);
    return buildPrayerRequest(id, isMine: true, isAnswered: true);
  }

  @override
  Future<void> reportPrayerRequest({required String id}) async {
    record('reportPrayerRequest');
    reportedIds.add(id);
  }

  @override
  Future<void> prayForPrayerRequest({required String id}) async {
    record('prayForPrayerRequest');
    prayedIds.add(id);
  }

  @override
  Future<PrayerRequest> createPrayerRequest(
      {required String request, required bool isAnonymous}) async {
    record('createPrayerRequest');
    lastCreated = (request: request, isAnonymous: isAnonymous);
    return buildPrayerRequest(
      'new-prayer',
      request: request,
      isMine: true,
      isApproved: false,
      isAnonymous: isAnonymous,
    );
  }
}

class FakeTestimoniesRepository
    with FakeCalls
    implements ITestimoniesRepository {
  List<Testimony> all = [];
  List<Testimony> mine = [];
  List<Testimony> archived = [];
  bool canAdd = true;

  final List<PageCursor?> requestedCursors = [];
  final List<String> deletedIds = [];
  final List<String> reportedIds = [];
  final List<String> praisedIds = [];
  final List<String> closedIds = [];
  ({String request, bool isAnonymous})? lastCreated;

  @override
  Future<PageResult<Testimony>> getTestimonies(
      {required int limit, PageCursor? after}) async {
    requestedCursors.add(after);
    record('getTestimonies');
    return _page(all, limit, after);
  }

  @override
  Future<List<Testimony>> getMyTestimonies() async {
    record('getMyTestimonies');
    return mine;
  }

  @override
  Future<List<Testimony>> getMyArchivedTestimonies() async {
    record('getMyArchivedTestimonies');
    return archived;
  }

  @override
  Future<bool> canAddTestimony() async {
    record('canAddTestimony');
    return canAdd;
  }

  @override
  Future<void> deleteTestimony({required String id}) async {
    record('deleteTestimony');
    deletedIds.add(id);
  }

  @override
  Future<Testimony> closeTestimony({required String id}) async {
    record('closeTestimony');
    closedIds.add(id);
    return buildTestimony(id, isMine: true, isArchived: true);
  }

  @override
  Future<void> reportTestimony({required String id}) async {
    record('reportTestimony');
    reportedIds.add(id);
  }

  @override
  Future<void> praiseTestimony({required String id}) async {
    record('praiseTestimony');
    praisedIds.add(id);
  }

  @override
  Future<Testimony> createTestimony(
      {required String request, required bool isAnonymous}) async {
    record('createTestimony');
    lastCreated = (request: request, isAnonymous: isAnonymous);
    return buildTestimony(
      'new-testimony',
      request: request,
      isMine: true,
      isApproved: false,
      isAnonymous: isAnonymous,
    );
  }
}

// ---------------------------------------------------------------------------
// Forum & notification settings
// ---------------------------------------------------------------------------

/// Forum fake whose streams are pushed by the test through the controllers.
class FakeForumRepository with FakeCalls implements IForumRepository {
  final forum = StreamController<Forum>.broadcast();
  final threads = StreamController<List<ForumThread>>.broadcast();
  final thread = StreamController<ForumThread?>.broadcast();
  final comments = StreamController<List<Comment>>.broadcast();

  String createdThreadId = 'thread-new';
  final List<NewThread> createdThreads = [];
  final List<NewComment> addedComments = [];
  final List<({String id, String body})> updatedComments = [];
  final List<String> likedIds = [];
  final List<String> unlikedIds = [];
  final List<String> deletedCommentIds = [];
  final List<String> reportedCommentIds = [];
  final List<bool> hiddenValues = [];
  final List<bool> frozenValues = [];
  final List<String> updatedTitles = [];
  bool? lastWatchThreadsIsAdmin;

  @override
  Stream<Forum> watchForum(String forumId) {
    record('watchForum');
    return forum.stream;
  }

  @override
  Stream<List<ForumThread>> watchThreads(String forumId,
      {bool isAdmin = false}) {
    lastWatchThreadsIsAdmin = isAdmin;
    record('watchThreads');
    return threads.stream;
  }

  @override
  Stream<ForumThread?> watchThread(String threadId, String forumId) {
    record('watchThread');
    return thread.stream;
  }

  @override
  Future<String> createThread(NewThread thread) async {
    record('createThread');
    createdThreads.add(thread);
    return createdThreadId;
  }

  @override
  Future<void> freezeThread(
      String threadId, String forumId, bool isFrozen) async {
    record('freezeThread');
    frozenValues.add(isFrozen);
  }

  @override
  Future<void> hideThread(
      String threadId, String forumId, bool isHidden) async {
    record('hideThread');
    hiddenValues.add(isHidden);
  }

  @override
  Future<void> updateThread(
      String threadId, String forumId, String newTitle) async {
    record('updateThread');
    updatedTitles.add(newTitle);
  }

  @override
  Stream<List<Comment>> watchComments(String threadId, String forumId) {
    record('watchComments');
    return comments.stream;
  }

  @override
  Future<void> addComment(NewComment comment, String forumId) async {
    record('addComment');
    addedComments.add(comment);
  }

  @override
  Future<void> deleteComment(
      String commentId, String threadId, String forumId) async {
    record('deleteComment');
    deletedCommentIds.add(commentId);
  }

  @override
  Future<void> reportComment(
    String commentId,
    String threadId,
    String forumId,
    String reason,
  ) async {
    record('reportComment');
    reportedCommentIds.add(commentId);
  }

  @override
  Future<void> likeComment(
    String commentId,
    String threadId,
    String forumId,
    String userId,
  ) async {
    record('likeComment');
    likedIds.add(commentId);
  }

  @override
  Future<void> unlikeComment(
    String commentId,
    String threadId,
    String forumId,
    String userId,
  ) async {
    record('unlikeComment');
    unlikedIds.add(commentId);
  }

  @override
  Future<void> updateComment(
    String commentId,
    String threadId,
    String forumId,
    String newBody,
  ) async {
    record('updateComment');
    updatedComments.add((id: commentId, body: newBody));
  }

  Future<void> dispose() async {
    await forum.close();
    await threads.close();
    await thread.close();
    await comments.close();
  }
}

/// Device time zone the test controls ([zone]; null = unknown).
class FakeDeviceTimeZone with FakeCalls implements IDeviceTimeZone {
  FakeDeviceTimeZone([this.zone = 'America/Toronto']);

  String? zone;

  @override
  Future<String?> current() async {
    record('current');
    return zone;
  }
}

class FakeNotificationSettingsService
    with FakeCalls
    implements INotificationSettingsService {
  FakeNotificationSettingsService([NotificationSettingsEntity? settings])
      : settings = settings ?? buildNotificationSettings();

  NotificationSettingsEntity settings;
  final List<({NotificationSetting setting, bool enabled})> setCalls = [];
  final List<String> followed = [];
  final List<String> unfollowed = [];

  @override
  Future<NotificationSettingsEntity> getNotificationSettings() async {
    record('getNotificationSettings');
    return settings;
  }

  @override
  Future<void> setSetting(NotificationSetting setting, bool enabled) async {
    setCalls.add((setting: setting, enabled: enabled));
    record('setSetting');
    settings = settings.withSetting(setting, enabled);
  }

  @override
  Future<void> setDailyReminderTime(ReminderTime time) async {
    record('setDailyReminderTime');
    settings = settings.copyWith(dailyReminderTime: time);
  }

  /// Zones passed to [syncTimeZone], in order.
  final List<String> syncedTimeZones = [];

  @override
  Future<void> syncTimeZone(String timeZone) async {
    record('syncTimeZone');
    syncedTimeZones.add(timeZone);
    settings = settings.copyWith(timeZone: timeZone);
  }

  @override
  Future<void> followThread(String threadId) async {
    record('followThread');
    followed.add(threadId);
  }

  @override
  Future<void> unfollowThread(String threadId) async {
    record('unfollowThread');
    unfollowed.add(threadId);
  }
}

// ---------------------------------------------------------------------------
// Admin, profile, links
// ---------------------------------------------------------------------------

class FakeAdminService with FakeCalls implements IAdminService {
  List<LocalUser> unverifiedUsers = [];
  List<PrayerRequest> unapprovedPrayerRequests = [];
  List<Testimony> unapprovedTestimonies = [];

  /// `method:id` for every mutating call.
  final List<String> actions = [];

  Future<void> _act(String method, String id) async {
    actions.add('$method:$id');
    record(method);
  }

  @override
  Future<void> verifyUser({required String userId}) =>
      _act('verifyUser', userId);

  @override
  Future<List<LocalUser>> getUnverifiedUsers() async {
    record('getUnverifiedUsers');
    return unverifiedUsers;
  }

  @override
  Future<void> deleteUnverifiedUsers({required String userId}) =>
      _act('deleteUnverifiedUsers', userId);

  @override
  Future<void> approvePrayerRequest({required String prayerRequestId}) =>
      _act('approvePrayerRequest', prayerRequestId);

  @override
  Future<void> rejectPrayerRequest({required String prayerRequestId}) =>
      _act('rejectPrayerRequest', prayerRequestId);

  @override
  Future<List<PrayerRequest>> getUnapprovedPrayerRequest() async {
    record('getUnapprovedPrayerRequest');
    return unapprovedPrayerRequests;
  }

  @override
  Future<void> approveTestimony({required String testimonyId}) =>
      _act('approveTestimony', testimonyId);

  @override
  Future<void> rejectTestimony({required String testimonyId}) =>
      _act('rejectTestimony', testimonyId);

  @override
  Future<List<Testimony>> getUnapprovedTestimonies() async {
    record('getUnapprovedTestimonies');
    return unapprovedTestimonies;
  }
}

class FakeUserProfileRepository
    with FakeCalls
    implements IUserProfileRepository {
  FakeUserProfileRepository(this.session);

  final FakeSession session;
  FakeUploadHandle nextUpload = FakeUploadHandle();
  ({String profilePhoto, String thumbnail})? lastSetPhoto;

  @override
  Future<LocalUser> refreshCurrentUser() async {
    record('refreshCurrentUser');
    final current = session.requireUser();
    final photo = lastSetPhoto;
    final refreshed = photo == null
        ? current
        : buildUser(
            id: current.id,
            firstName: current.firstName,
            lastName: current.lastName,
            isAdmin: current.isAdmin,
            profilePhoto: photo.profilePhoto,
            profilePhotoUrl: 'https://download/${photo.profilePhoto}',
          );
    session.user = refreshed;
    return refreshed;
  }

  @override
  UploadHandle uploadProfilePhoto(ImageData image) {
    record('uploadProfilePhoto');
    return nextUpload;
  }

  @override
  Future<void> setProfilePhoto({
    required String profilePhoto,
    required String thumbnail,
  }) async {
    record('setProfilePhoto');
    lastSetPhoto = (profilePhoto: profilePhoto, thumbnail: thumbnail);
  }

  /// User ids passed to [updateLastActive], in order.
  final List<String> lastActiveUpdates = [];

  @override
  Future<void> updateLastActive(String userId) async {
    record('updateLastActive');
    lastActiveUpdates.add(userId);
  }

  /// Full-size URL per thumbnail, for [fullSizePhotoUrl] (`null` otherwise).
  final Map<String, String> fullSizePhotos = {};

  @override
  Future<String?> fullSizePhotoUrl(String thumbnail) async {
    record('fullSizePhotoUrl');
    return fullSizePhotos[thumbnail];
  }
}

/// Flags that turn [features] on for every signed-in user.
Map<String, FeatureFlag> flagsOn(Iterable<Feature> features) => {
      for (final f in features)
        f.key: FeatureFlag(key: f.key, enabled: true, rolloutPercentage: 100),
    };

/// In-memory [IFeatureFlagsRepository]: each listener gets [flags], then
/// every value [emit]ted (and every [emitError]). With
/// `failOn('watchFlags')`, new listeners get an error instead.
class FakeFeatureFlagsRepository
    with FakeCalls
    implements IFeatureFlagsRepository {
  FakeFeatureFlagsRepository([Map<String, FeatureFlag>? flags])
      : flags = flags ?? const {};

  Map<String, FeatureFlag> flags;
  final _controller = StreamController<Map<String, FeatureFlag>>.broadcast();

  void emit(Map<String, FeatureFlag> value) {
    flags = value;
    _controller.add(value);
  }

  /// Sends [error] to every current listener (a listener failure).
  void emitError([Object error = kFakeError]) => _controller.addError(error);

  @override
  Stream<Map<String, FeatureFlag>> watchFlags() {
    try {
      record('watchFlags');
    } catch (e) {
      return Stream.error(e);
    }
    return Stream.multi((controller) {
      controller.add(flags);
      final sub = _controller.stream
          .listen(controller.add, onError: controller.addError);
      controller.onCancel = sub.cancel;
    });
  }
}

class FakeLinksRepository with FakeCalls implements ILinksRepository {
  AppLinks links = const AppLinks();

  @override
  Future<AppLinks> getLinks() async {
    record('getLinks');
    return links;
  }
}

// ---------------------------------------------------------------------------
// Challenge groups
// ---------------------------------------------------------------------------

GroupMember buildMember(
  String userId, {
  String? firstName,
  String lastName = 'Member',
  DateTime? joinedAt,
}) =>
    GroupMember(
      userId: userId,
      firstName: firstName ?? userId,
      lastName: lastName,
      joinedAt: joinedAt ?? DateTime(2024, 1, 1),
    );

GroupInvite buildInvite(
  String userId, {
  String invitedBy = 'user-1',
  String invitedByName = 'Jane Doe',
  DateTime? invitedAt,
}) =>
    GroupInvite(
      userId: userId,
      firstName: userId,
      lastName: 'Invitee',
      invitedBy: invitedBy,
      invitedByName: invitedByName,
      invitedAt: invitedAt ?? DateTime(2024, 1, 2),
    );

ChallengeGroup buildGroup({
  String id = 'ABC234',
  String name = 'Morning Readers',
  String description = '',
  bool isPublic = false,
  String? createdBy,
  List<String>? ownerIds,
  List<String> memberIds = const ['user-1'],
  List<String> invitedIds = const [],
}) =>
    ChallengeGroup(
      id: id,
      name: name,
      description: description,
      isPublic: isPublic,
      createdBy: createdBy ?? (memberIds.isEmpty ? 'user-1' : memberIds.first),
      // The creator owns the group unless told otherwise.
      ownerIds: ownerIds ??
          [createdBy ?? (memberIds.isEmpty ? 'user-1' : memberIds.first)],
      createdAt: DateTime(2024, 1, 1),
      members: [for (final m in memberIds) buildMember(m)],
      invites: [for (final i in invitedIds) buildInvite(i)],
    );

DirectoryUser buildDirectoryUser(String id, {String? firstName}) =>
    DirectoryUser(id: id, firstName: firstName ?? id, lastName: 'Person');

class FakeChallengeGroupsRepository
    with FakeCalls
    implements IChallengeGroupsRepository {
  final myGroups = StreamController<List<ChallengeGroup>>.broadcast();
  final myInvites = StreamController<List<ChallengeGroup>>.broadcast();
  final group = StreamController<ChallengeGroup?>.broadcast();

  /// Returned by [getGroup].
  ChallengeGroup? storedGroup;
  String createdGroupId = 'NEW234';
  final List<String> createdNames = [];
  final List<({String name, String description, bool isPublic})> created = [];
  final List<({String id, String name, String description, bool isPublic})>
      updated = [];
  final List<String> deleted = [];

  /// Public groups returned by [findPublicGroups], by query ('' = browse).
  final Map<String, List<ChallengeGroup>> publicGroups = {};
  final List<String> publicQueries = [];
  final List<(String, List<DirectoryUser>)> invited = [];
  final List<String> accepted = [];
  final List<String> declined = [];
  final List<String> joinedCodes = [];
  final List<String> left = [];
  final List<String?> leftNewOwners = [];
  final List<String> removedMembers = [];
  final List<String> madeOwners = [];
  final List<(String, String)> nudged = [];

  /// Completes [nudgeMember] when set (to observe the in-flight state).
  Completer<void>? nudgeGate;

  @override
  Stream<List<ChallengeGroup>> watchMyGroups() {
    record('watchMyGroups');
    return myGroups.stream;
  }

  @override
  Stream<List<ChallengeGroup>> watchMyInvites() {
    record('watchMyInvites');
    return myInvites.stream;
  }

  @override
  Stream<ChallengeGroup?> watchGroup(String groupId) {
    record('watchGroup');
    return group.stream;
  }

  @override
  Future<ChallengeGroup?> getGroup(String groupId) async {
    record('getGroup');
    return storedGroup;
  }

  @override
  Future<List<ChallengeGroup>> findPublicGroups({
    String query = '',
    int limit = 30,
  }) async {
    record('findPublicGroups');
    publicQueries.add(query);
    return publicGroups[query] ?? const [];
  }

  @override
  Future<String> createGroup({
    required String name,
    String description = '',
    bool isPublic = false,
  }) async {
    record('createGroup');
    createdNames.add(name);
    created.add((name: name, description: description, isPublic: isPublic));
    return createdGroupId;
  }

  @override
  Future<void> updateGroup(
    String groupId, {
    required String name,
    required String description,
    required bool isPublic,
  }) async {
    record('updateGroup');
    updated.add((
      id: groupId,
      name: name,
      description: description,
      isPublic: isPublic,
    ));
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    record('deleteGroup');
    deleted.add(groupId);
  }

  @override
  Future<void> inviteMembers(String groupId, List<DirectoryUser> users) async {
    record('inviteMembers');
    invited.add((groupId, users));
  }

  @override
  Future<void> acceptInvite(String groupId) async {
    record('acceptInvite');
    accepted.add(groupId);
  }

  @override
  Future<void> declineInvite(String groupId) async {
    record('declineInvite');
    declined.add(groupId);
  }

  @override
  Future<String> joinWithCode(String code) async {
    record('joinWithCode');
    joinedCodes.add(code);
    return code;
  }

  @override
  Future<void> leaveGroup(String groupId, {String? newOwnerId}) async {
    record('leaveGroup');
    left.add(groupId);
    leftNewOwners.add(newOwnerId);
  }

  @override
  Future<void> removeMember(String groupId, String memberId) async {
    record('removeMember');
    removedMembers.add(memberId);
  }

  @override
  Future<void> makeOwner(String groupId, String memberId) async {
    record('makeOwner');
    madeOwners.add(memberId);
  }

  @override
  Future<void> nudgeMember({
    required String groupId,
    required String memberId,
  }) async {
    await nudgeGate?.future;
    record('nudgeMember');
    nudged.add((groupId, memberId));
  }
}

class FakeUserDirectoryRepository
    with FakeCalls
    implements IUserDirectoryRepository {
  /// Search results by query.
  final Map<String, List<DirectoryUser>> results = {};
  final List<String> queries = [];

  @override
  Future<List<DirectoryUser>> search(String query, {int limit = 20}) async {
    record('search');
    queries.add(query);
    return results[query] ?? const [];
  }
}

// ---------------------------------------------------------------------------
// Audio
// ---------------------------------------------------------------------------

class FakeAudioPlayer with FakeCalls implements IAudioPlayer {
  FakeAudioPlayer({this.trackDuration = const Duration(minutes: 3)});

  /// Duration reported for every loaded track.
  Duration trackDuration;

  final _playback = StreamController<AudioPlayback>.broadcast(sync: true);
  final _position = StreamController<Duration>.broadcast(sync: true);

  @override
  AudioPlayback playback = const AudioPlayback();

  @override
  Duration position = Duration.zero;

  final List<AudioTrack> loaded = [];
  final List<Duration> seeks = [];

  @override
  Stream<AudioPlayback> get playbackStream => _playback.stream;

  @override
  Stream<Duration> get positionStream => _position.stream;

  /// Emits a new snapshot (as the real player does on every change).
  void emit(AudioPlayback next) {
    playback = next;
    _playback.add(next);
  }

  void emitPosition(Duration next) {
    position = next;
    _position.add(next);
  }

  AudioPlayback _with({
    AudioTrack? track,
    AudioProcessing? processing,
    bool? playing,
    double? speed,
    String? errorMessage,
  }) =>
      AudioPlayback(
        track: track ?? playback.track,
        processing: processing ?? playback.processing,
        playing: playing ?? playback.playing,
        duration: playback.duration,
        bufferedPosition: playback.bufferedPosition,
        speed: speed ?? playback.speed,
        errorMessage: errorMessage,
      );

  /// Like the real player: the track becomes current at once; a failure
  /// (see [failOn]) marks it failed and throws.
  @override
  Future<void> load(AudioTrack track) async {
    loaded.add(track);
    emitPosition(Duration.zero);
    emit(AudioPlayback(
      track: track,
      processing: AudioProcessing.loading,
      speed: playback.speed,
    ));
    try {
      record('load');
    } catch (_) {
      emit(AudioPlayback(
        track: track,
        speed: playback.speed,
        errorMessage: kAudioPlaybackErrorMessage,
      ));
      rethrow;
    }
    emit(AudioPlayback(
      track: track,
      processing: AudioProcessing.ready,
      duration: trackDuration,
      speed: playback.speed,
    ));
  }

  @override
  Future<void> play() async {
    record('play');
    emit(_with(playing: true));
  }

  @override
  Future<void> pause() async {
    record('pause');
    emit(_with(playing: false));
  }

  @override
  Future<void> seek(Duration position) async {
    record('seek');
    seeks.add(position);
    emitPosition(position);
  }

  @override
  Future<void> skipBackward() async => record('skipBackward');

  @override
  Future<void> skipForward() async => record('skipForward');

  @override
  Future<void> setSpeed(double speed) async {
    record('setSpeed');
    emit(_with(speed: speed));
  }

  @override
  Future<void> stop() async {
    record('stop');
    emitPosition(Duration.zero);
    emit(const AudioPlayback());
  }
}

// ---------------------------------------------------------------------------
// Bug reports
// ---------------------------------------------------------------------------

/// Diagnostics like the real collector's, cut down.
const kFakeDiagnostics = Diagnostics(
  summary: 'Version 3.0.1 (12) · iPhone 16 Pro · iOS 18.1',
  sections: {
    'app': {'version': '3.0.1', 'build_number': '12'},
    'device': {
      'platform': 'ios',
      'model': 'iPhone 16 Pro',
      'os': 'iOS',
      'os_version': '18.1',
      'is_physical_device': true,
    },
    'session': {
      'recent_screens': [
        {'location': '/profile/report-problem'},
        {'location': '/engage'},
      ],
    },
  },
);

class FakeBugReportRepository with FakeCalls implements IBugReportRepository {
  /// Reports sent, with their diagnostics.
  final sent = <(BugReport, Diagnostics)>[];

  /// When set, [submit] waits for it (e.g. to stay offline).
  Completer<void>? pending;

  @override
  Future<void> submit(BugReport report, Diagnostics diagnostics) async {
    record('submit');
    await pending?.future;
    sent.add((report, diagnostics));
  }
}

class FakeDiagnosticsCollector with FakeCalls implements IDiagnosticsCollector {
  Diagnostics diagnostics = kFakeDiagnostics;

  /// When set, [collect] waits for it.
  Completer<void>? pending;

  @override
  Future<Diagnostics> collect() async {
    record('collect');
    await pending?.future;
    return diagnostics;
  }
}
