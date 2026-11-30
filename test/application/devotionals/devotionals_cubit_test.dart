import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/common/load_status.dart';
import 'package:wpa_app/application/devotionals/devotional_detail_cubit.dart';
import 'package:wpa_app/application/devotionals/devotionals_cubit.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeDevotionalsRepository repository;

  setUp(() {
    repository = FakeDevotionalsRepository()
      ..all = [for (var i = 1; i <= 5; i++) buildDevotional('d$i')];
  });

  group('DevotionalsCubit', () {
    test('loads the first page, then the next ones', () async {
      final cubit =
          DevotionalsCubit(devotionalsRepository: repository, pageSize: 2);
      addTearDown(cubit.close);

      await cubit.load();
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.items.map((d) => d.id), ['d1', 'd2']);
      expect(cubit.state.isEndOfList, isFalse);

      await cubit.loadMore();
      await cubit.loadMore();
      expect(
          cubit.state.items.map((d) => d.id), ['d1', 'd2', 'd3', 'd4', 'd5']);
      expect(cubit.state.isEndOfList, isTrue);

      await cubit.loadMore();
      expect(repository.callCount('getDevotionals'), 3);
    });

    test('a failed first load shows an error; a failed reload keeps the list',
        () async {
      final cubit = DevotionalsCubit(devotionalsRepository: repository);
      addTearDown(cubit.close);
      repository.failOn('getDevotionals');

      await cubit.load();
      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.errorMessage, 'Fake failure');

      repository.succeedOn('getDevotionals');
      await cubit.load();
      expect(cubit.state.items, hasLength(5));

      repository.failOn('getDevotionals');
      await cubit.load();
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.items, hasLength(5));
    });

    test('a failed next page keeps what is shown', () async {
      final cubit =
          DevotionalsCubit(devotionalsRepository: repository, pageSize: 2);
      addTearDown(cubit.close);
      await cubit.load();
      repository.failOn('getDevotionals');

      await cubit.loadMore();

      expect(cubit.state.items, hasLength(2));
      expect(cubit.state.isLoadingMore, isFalse);
      expect(cubit.state.status, LoadStatus.success);
    });
  });

  group('DevotionalDetailCubit', () {
    test('loads the devotional', () async {
      final cubit = DevotionalDetailCubit(
        devotionalId: 'd3',
        devotionalsRepository: repository,
      );
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.devotional!.id, 'd3');
    });

    test('a missing devotional is an error', () async {
      final cubit = DevotionalDetailCubit(
        devotionalId: 'gone',
        devotionalsRepository: repository,
      );
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.failure);
      expect(
          cubit.state.errorMessage, 'This devotional is no longer available');
    });
  });
}
