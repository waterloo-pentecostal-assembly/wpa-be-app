import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/challenge_groups/community_cubit.dart';
import 'package:wpa_app/application/common/load_status.dart';
import 'package:wpa_app/domain/challenge_groups/exceptions.dart';
import 'package:wpa_app/domain/common/analytics.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeChallengeGroupsRepository repository;
  late FakeAnalytics analytics;

  setUp(() {
    repository = FakeChallengeGroupsRepository();
    analytics = FakeAnalytics();
  });

  CommunityCubit build() {
    final cubit = CommunityCubit(
      challengeGroupsRepository: repository,
      analytics: analytics,
      session: FakeSession(buildUser(id: 'user-1')),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('load', () {
    test('streams my groups and invites', () async {
      final cubit = build();
      unawaited(cubit.load());
      expect(cubit.state.status, LoadStatus.loading);
      await settle();

      final group = buildGroup();
      final invited =
          buildGroup(id: 'INV234', memberIds: ['u2'], invitedIds: ['user-1']);
      repository.myGroups.add([group]);
      repository.myInvites.add([invited]);
      await settle();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.groups, [group]);
      expect(cubit.state.invites, [invited]);
      expect(cubit.state.inviteFor(invited)?.invitedByName, 'Jane Doe');
    });

    test('stays loading until both lists are in', () async {
      final cubit = build();
      unawaited(cubit.load());
      await settle();

      repository.myGroups.add([buildGroup()]);
      await settle();
      expect(cubit.state.status, LoadStatus.loading);

      repository.myInvites.add([]);
      await settle();
      expect(cubit.state.status, LoadStatus.success);
    });

    test('an invites error does not hold the groups back', () async {
      final cubit = build();
      unawaited(cubit.load());
      await settle();
      repository.myGroups.add([buildGroup()]);
      repository.myInvites.addError(kFakeError);
      await settle();
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.groups, hasLength(1));
    });

    test('a groups error fails the screen; an invites error does not',
        () async {
      final cubit = build();
      unawaited(cubit.load());
      await settle();
      repository.myInvites.addError(kFakeError);
      await settle();
      expect(cubit.state.status, LoadStatus.loading);

      repository.myGroups.addError(kFakeError);
      await settle();
      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.errorMessage, 'Fake failure');
    });
  });

  group('createGroup', () {
    test('creates the group and opens it', () async {
      final cubit = build();
      final error = await cubit.createGroup(name: '  Readers ');

      expect(error, isNull);
      expect(repository.createdNames, ['Readers']);
      expect(cubit.state.openGroupId, 'NEW234');
      expect(cubit.state.openGroupEffectId, isNot(0));
      expect(cubit.state.message, 'Group created');
      expect(analytics.names, [AnalyticsEvents.challengeGroupCreated]);
      expect(repository.created.single,
          (name: 'Readers', description: '', isPublic: false));
    });

    test('creates a public group with a trimmed description', () async {
      final cubit = build();
      expect(
        await cubit.createGroup(
          name: 'Readers',
          description: ' Early birds ',
          isPublic: true,
        ),
        isNull,
      );
      await settle();
      expect(repository.created.single,
          (name: 'Readers', description: 'Early birds', isPublic: true));
      expect(analytics.events.single.params, {'is_public': 1});
      // Public groups are listed on the Find a group page, not here.
      expect(repository.callCount('findPublicGroups'), 0);
    });

    test('validates the name and description first', () async {
      final cubit = build();
      expect(await cubit.createGroup(name: '  '), 'Enter a group name');
      expect(
        await cubit.createGroup(name: 'Readers', description: 'x' * 201),
        'Use at most 200 characters',
      );
      expect(repository.calls, isEmpty);
    });

    test('returns the failure for the form', () async {
      repository.failOn('createGroup');
      final cubit = build();
      expect(await cubit.createGroup(name: 'Readers'), 'Fake failure');
      expect(cubit.state.openGroupId, isNull);
    });
  });

  group('joinWithCode', () {
    test('normalizes the code, joins and opens the group', () async {
      final cubit = build();
      expect(await cubit.joinWithCode(' abc-234 '), isNull);
      expect(repository.joinedCodes, ['ABC234']);
      expect(cubit.state.openGroupId, 'ABC234');
      expect(analytics.names, [AnalyticsEvents.challengeGroupJoinedWithCode]);
    });

    test('rejects malformed codes without a call', () async {
      final cubit = build();
      expect(await cubit.joinWithCode('abc'),
          'Group codes are 6 letters and numbers');
      expect(repository.calls, isEmpty);
    });

    test('shows the repository message for unknown codes', () async {
      repository.failOn('joinWithCode', ChallengeGroupException.codeNotFound);
      final cubit = build();
      expect(await cubit.joinWithCode('ZZZ222'),
          ChallengeGroupException.codeNotFound.message);
    });
  });

  group('code validation helpers', () {
    test('incomplete codes are not errors yet', () {
      expect(CommunityCubit.codeError('AB'), '');
      expect(CommunityCubit.isCompleteCode('AB'), isFalse);
    });

    test('complete codes are checked against the alphabet', () {
      expect(CommunityCubit.codeError('ABC230'), isNotEmpty);
      expect(CommunityCubit.codeError('abc 234'), '');
      expect(CommunityCubit.isCompleteCode('abc 234'), isTrue);
    });
  });

  group('invites', () {
    final invited =
        buildGroup(id: 'INV234', memberIds: ['u2'], invitedIds: ['user-1']);

    test('accepting joins the group and drops the invite', () async {
      final cubit = build();
      unawaited(cubit.load());
      await settle();
      repository.myInvites.add([invited]);
      await settle();

      final pending = cubit.acceptInvite(invited);
      expect(cubit.state.pendingInviteIds, {'INV234'});
      await pending;

      expect(repository.accepted, ['INV234']);
      expect(cubit.state.invites, isEmpty);
      expect(cubit.state.pendingInviteIds, isEmpty);
      expect(cubit.state.message, 'You joined Morning Readers');
      expect(cubit.state.messageKind, CommunityMessageKind.info);
      expect(analytics.names, [AnalyticsEvents.challengeGroupInviteAccepted]);
    });

    test('declining removes the invite', () async {
      final cubit = build();
      unawaited(cubit.load());
      await settle();
      repository.myInvites.add([invited]);
      await settle();

      await cubit.declineInvite(invited);

      expect(repository.declined, ['INV234']);
      expect(cubit.state.invites, isEmpty);
      expect(cubit.state.message, 'Invite declined');
      expect(analytics.names, [AnalyticsEvents.challengeGroupInviteDeclined]);
    });

    test('a failure keeps the invite and shows an error', () async {
      repository.failOn('acceptInvite', ChallengeGroupException.groupFull);
      final cubit = build();
      unawaited(cubit.load());
      await settle();
      repository.myInvites.add([invited]);
      await settle();

      await cubit.acceptInvite(invited);

      expect(cubit.state.invites, [invited]);
      expect(cubit.state.pendingInviteIds, isEmpty);
      expect(cubit.state.message, 'This group is full');
      expect(cubit.state.messageKind, CommunityMessageKind.error);
      expect(analytics.names, isEmpty);
    });

    test('a second tap while pending is ignored', () async {
      final cubit = build();
      final first = cubit.acceptInvite(invited);
      await cubit.acceptInvite(invited);
      await first;
      expect(repository.callCount('acceptInvite'), 1);
    });
  });
}
