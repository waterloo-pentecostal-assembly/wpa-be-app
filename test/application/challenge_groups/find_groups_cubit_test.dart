import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/challenge_groups/find_groups_cubit.dart';
import 'package:wpa_app/application/common/app_events.dart';
import 'package:wpa_app/application/common/load_status.dart';
import 'package:wpa_app/domain/common/analytics.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeChallengeGroupsRepository repository;
  late FakeAnalytics analytics;

  setUp(() {
    repository = FakeChallengeGroupsRepository();
    analytics = FakeAnalytics();
  });

  FindGroupsCubit build({
    String userId = 'user-1',
    bool isAdmin = false,
    Duration searchDebounce = const Duration(milliseconds: 300),
  }) {
    final cubit = FindGroupsCubit(
      challengeGroupsRepository: repository,
      analytics: analytics,
      session: FakeSession(buildUser(id: userId, isAdmin: isAdmin)),
      searchDebounce: searchDebounce,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  final public = buildGroup(
    id: 'PUB234',
    name: 'Night Owls',
    isPublic: true,
    memberIds: ['u2'],
  );

  test('load lists public groups', () async {
    repository.publicGroups[''] = [public];
    final cubit = build();
    await cubit.load();
    expect(cubit.state.status, LoadStatus.success);
    expect(cubit.state.groups, [public]);
    expect(cubit.state.statusOf(public), PublicGroupStatus.joinable);
  });

  test('searching waits for typing to pause and keeps the last query',
      () async {
    repository.publicGroups['owl'] = [public];
    final cubit = build(searchDebounce: const Duration(milliseconds: 30));

    cubit.queryChanged('ow');
    cubit.queryChanged('owl');
    expect(cubit.state.status, LoadStatus.loading);
    expect(cubit.state.isSearching, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(repository.publicQueries, ['owl']);
    expect(cubit.state.groups, [public]);
  });

  test('a failure shows an error, and loading again recovers', () async {
    repository.failOn('findPublicGroups');
    final cubit = build();
    await cubit.load();
    expect(cubit.state.status, LoadStatus.failure);
    expect(cubit.state.errorMessage, 'Fake failure');

    repository
      ..succeedOn('findPublicGroups')
      ..publicGroups[''] = [public];
    await cubit.load();
    expect(cubit.state.status, LoadStatus.success);
    expect(cubit.state.groups, [public]);
  });

  test('joining opens the group and reloads the list', () async {
    repository.publicGroups[''] = [public];
    final cubit = build();
    await cubit.load();

    final pending = cubit.join(public);
    expect(cubit.state.statusOf(public), PublicGroupStatus.joining);
    await pending;
    await settle();

    expect(repository.joinedCodes, ['PUB234']);
    expect(cubit.state.openGroupId, 'PUB234');
    expect(cubit.state.message, 'You joined Night Owls');
    expect(cubit.state.messageIsError, isFalse);
    expect(analytics.names, [AnalyticsEvents.challengeGroupJoinedPublic]);
    expect(repository.callCount('findPublicGroups'), 2);
    expect(cubit.state.joiningIds, isEmpty);
  });

  test('a failed join shows an error and keeps the group joinable', () async {
    repository.failOn('joinWithCode');
    final cubit = build();
    await cubit.join(public);
    expect(cubit.state.message, 'Fake failure');
    expect(cubit.state.messageIsError, isTrue);
    expect(cubit.state.openGroupId, isNull);
    expect(cubit.state.statusOf(public), PublicGroupStatus.joinable);
  });

  test('joined and full groups cannot be joined', () async {
    final cubit = build();
    final mine = buildGroup(isPublic: true, memberIds: ['user-1']);
    final full = buildGroup(
      id: 'FUL234',
      isPublic: true,
      memberIds: [for (var i = 0; i < 20; i++) 'm$i'],
    );
    expect(cubit.state.statusOf(mine), PublicGroupStatus.joined);
    expect(cubit.state.statusOf(full), PublicGroupStatus.full);
    await cubit.join(mine);
    await cubit.join(full);
    expect(repository.joinedCodes, isEmpty);
  });

  test('a group deleted on its page leaves the list', () async {
    final events = AppEventBus();
    addTearDown(events.dispose);
    final other = buildGroup(id: 'OTH234', name: 'Other', isPublic: true);
    repository.publicGroups[''] = [public, other];
    final cubit = FindGroupsCubit(
      challengeGroupsRepository: repository,
      analytics: analytics,
      session: FakeSession(buildUser(id: 'admin', isAdmin: true)),
      events: events,
    );
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.isAdmin, isTrue);

    events.emit(const ChallengeGroupDeleted('PUB234'));
    expect(cubit.state.groups, [other]);
  });
}
