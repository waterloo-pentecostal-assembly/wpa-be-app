import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/authentication/session.dart';
import '../../domain/challenge_groups/entities.dart';
import '../../domain/challenge_groups/interfaces.dart';
import '../../domain/common/analytics.dart';
import '../../domain/common/exceptions.dart';
import '../common/app_events.dart';
import '../common/load_status.dart';

/// A public group as seen by the user in "Find a group".
enum PublicGroupStatus { joinable, joining, joined, full }

class FindGroupsState extends Equatable {
  const FindGroupsState({
    this.userId = '',
    this.isAdmin = false,
    this.query = '',
    this.status = LoadStatus.initial,
    this.groups = const [],
    this.errorMessage,
    this.joiningIds = const {},
    this.message,
    this.messageIsError = false,
    this.messageId = 0,
    this.openGroupId,
    this.openGroupEffectId = 0,
  });

  /// The signed-in user.
  final String userId;

  /// Admins can open public groups they aren't in, to moderate them (delete
  /// is on the group page).
  final bool isAdmin;

  /// The search text (empty: the newest public groups).
  final String query;
  final LoadStatus status;

  /// Public groups: the newest first, or those matching [query] by name.
  final List<ChallengeGroup> groups;
  final String? errorMessage;

  /// Groups being joined.
  final Set<String> joiningIds;

  /// One-shot toast.
  final String? message;
  final bool messageIsError;
  final int messageId;

  /// One-shot navigation to a group (after joining it).
  final String? openGroupId;
  final int openGroupEffectId;

  bool get isSearching => query.trim().isNotEmpty;

  /// How the user relates to a public [group].
  PublicGroupStatus statusOf(ChallengeGroup group) {
    if (group.isMember(userId)) return PublicGroupStatus.joined;
    if (joiningIds.contains(group.id)) return PublicGroupStatus.joining;
    if (!group.canJoin(userId)) return PublicGroupStatus.full;
    return PublicGroupStatus.joinable;
  }

  FindGroupsState copyWith({
    String? query,
    LoadStatus? status,
    List<ChallengeGroup>? groups,
    String? errorMessage,
    Set<String>? joiningIds,
    String? message,
    bool? messageIsError,
    int? messageId,
    String? openGroupId,
    int? openGroupEffectId,
  }) {
    return FindGroupsState(
      userId: userId,
      isAdmin: isAdmin,
      query: query ?? this.query,
      status: status ?? this.status,
      groups: groups ?? this.groups,
      errorMessage: errorMessage ?? this.errorMessage,
      joiningIds: joiningIds ?? this.joiningIds,
      message: message ?? this.message,
      messageIsError: messageIsError ?? this.messageIsError,
      messageId: messageId ?? this.messageId,
      openGroupId: openGroupId ?? this.openGroupId,
      openGroupEffectId: openGroupEffectId ?? this.openGroupEffectId,
    );
  }

  @override
  List<Object?> get props => [
        userId,
        isAdmin,
        query,
        status,
        groups,
        errorMessage,
        joiningIds,
        message,
        messageIsError,
        messageId,
        openGroupId,
        openGroupEffectId,
      ];
}

/// "Find a group" page: public groups anyone can join, searchable by name or
/// description. Join a group (then it opens). Loaded each time the page
/// opens, and refreshable; a group deleted elsewhere (its page) leaves the
/// list ([ChallengeGroupDeleted]).
class FindGroupsCubit extends Cubit<FindGroupsState> {
  FindGroupsCubit({
    required IChallengeGroupsRepository challengeGroupsRepository,
    required IAnalytics analytics,
    required ISession session,
    AppEventBus? events,
    this.searchDebounce = const Duration(milliseconds: 300),
  })  : _groups = challengeGroupsRepository,
        _analytics = analytics,
        super(FindGroupsState(
          userId: session.currentUser?.id ?? '',
          isAdmin: session.currentUser?.isAdmin ?? false,
        )) {
    _deletedSub = events?.on<ChallengeGroupDeleted>().listen((e) => _safeEmit(
        state.copyWith(
            groups: state.groups.where((g) => g.id != e.groupId).toList())));
  }

  StreamSubscription<ChallengeGroupDeleted>? _deletedSub;

  final IChallengeGroupsRepository _groups;
  final IAnalytics _analytics;

  /// Pause after the last keystroke before searching.
  final Duration searchDebounce;
  Timer? _searchTimer;

  /// Each search's number: only the latest one's result is shown.
  int _searchToken = 0;

  void _safeEmit(FindGroupsState s) {
    if (!isClosed) emit(s);
  }

  void _message(String text, {bool isError = false}) =>
      _safeEmit(state.copyWith(
          message: text, messageIsError: isError, messageId: nextEffectId()));

  /// Loads (or reloads) the groups for the current search text.
  Future<void> load() {
    _searchTimer?.cancel();
    return _find(state.query, ++_searchToken);
  }

  /// The search text changed: searches after [searchDebounce].
  void queryChanged(String query) {
    if (query == state.query) return;
    _searchTimer?.cancel();
    final token = ++_searchToken;
    _safeEmit(state.copyWith(query: query, status: LoadStatus.loading));
    _searchTimer = Timer(searchDebounce, () => _find(query, token));
  }

  Future<void> _find(String query, int token) async {
    _safeEmit(state.copyWith(status: LoadStatus.loading));
    try {
      final groups = await _groups.findPublicGroups(query: query);
      if (token != _searchToken) return; // A newer search is in flight.
      _safeEmit(state.copyWith(status: LoadStatus.success, groups: groups));
    } catch (e, stackTrace) {
      if (token != _searchToken) return;
      _safeEmit(state.copyWith(
        status: LoadStatus.failure,
        errorMessage: userMessageFor(e,
            stackTrace: stackTrace, fallback: 'Unable to load groups'),
      ));
    }
  }

  /// Joins a public group and opens it.
  Future<void> join(ChallengeGroup group) async {
    if (state.statusOf(group) != PublicGroupStatus.joinable) return;
    _safeEmit(state.copyWith(joiningIds: {...state.joiningIds, group.id}));
    try {
      await _groups.joinWithCode(group.id);
      unawaited(_analytics.log(AnalyticsEvents.challengeGroupJoinedPublic));
      _message('You joined ${group.name}');
      _safeEmit(state.copyWith(
        openGroupId: group.id,
        openGroupEffectId: nextEffectId(),
      ));
      // Shows Open (and the new member count) when the user comes back.
      unawaited(load());
    } catch (e, stackTrace) {
      _message(
        userMessageFor(e,
            stackTrace: stackTrace, fallback: 'Unable to join group'),
        isError: true,
      );
    } finally {
      _safeEmit(
          state.copyWith(joiningIds: {...state.joiningIds}..remove(group.id)));
    }
  }

  @override
  Future<void> close() async {
    _searchTimer?.cancel();
    await _deletedSub?.cancel();
    return super.close();
  }
}
