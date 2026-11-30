import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/common/exceptions.dart';
import '../../domain/common/paging.dart';
import '../../domain/devotionals/entities.dart';
import '../../domain/devotionals/interfaces.dart';
import '../common/load_status.dart';

class DevotionalsState extends Equatable {
  const DevotionalsState({
    this.status = LoadStatus.initial,
    this.items = const [],
    this.isEndOfList = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  final LoadStatus status;
  final List<Devotional> items;
  final bool isEndOfList;
  final bool isLoadingMore;

  /// Shown instead of the list when loading failed.
  final String? errorMessage;

  DevotionalsState copyWith({
    LoadStatus? status,
    List<Devotional>? items,
    bool? isEndOfList,
    bool? isLoadingMore,
    String? errorMessage,
  }) =>
      DevotionalsState(
        status: status ?? this.status,
        items: items ?? this.items,
        isEndOfList: isEndOfList ?? this.isEndOfList,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        errorMessage: errorMessage ?? this.errorMessage,
      );

  @override
  List<Object?> get props =>
      [status, items, isEndOfList, isLoadingMore, errorMessage];
}

/// Published devotionals, newest first, [pageSize] at a time (the Community
/// tab pages through them; the home screen shows the first two).
class DevotionalsCubit extends Cubit<DevotionalsState> {
  DevotionalsCubit({
    required IDevotionalsRepository devotionalsRepository,
    this.pageSize = defaultPageSize,
  })  : _repository = devotionalsRepository,
        super(const DevotionalsState());

  static const defaultPageSize = 10;

  final IDevotionalsRepository _repository;
  final int pageSize;
  PageCursor? _cursor;

  void _safeEmit(DevotionalsState s) {
    if (!isClosed) emit(s);
  }

  /// Loads (or reloads) the first page. A reload keeps the shown items until
  /// it succeeds.
  Future<void> load() async {
    if (state.items.isEmpty) {
      _safeEmit(state.copyWith(status: LoadStatus.loading));
    }
    try {
      final page = await _repository.getDevotionals(limit: pageSize);
      _cursor = page.nextCursor;
      _safeEmit(DevotionalsState(
        status: LoadStatus.success,
        items: page.items,
        isEndOfList: page.isEnd,
      ));
    } catch (e, stackTrace) {
      _safeEmit(state.copyWith(
        status: state.items.isEmpty ? LoadStatus.failure : state.status,
        errorMessage: userMessageFor(
          e,
          stackTrace: stackTrace,
          fallback: 'Unable to load devotionals',
        ),
      ));
    }
  }

  /// Loads the next page (no-op at the end or while loading). A failure
  /// keeps what is shown; scrolling again retries.
  Future<void> loadMore() async {
    if (state.isEndOfList || state.isLoadingMore || _cursor == null) return;
    _safeEmit(state.copyWith(isLoadingMore: true));
    try {
      final page =
          await _repository.getDevotionals(limit: pageSize, after: _cursor);
      _cursor = page.nextCursor;
      _safeEmit(state.copyWith(
        items: [...state.items, ...page.items],
        isEndOfList: page.isEnd,
        isLoadingMore: false,
      ));
    } catch (e, stackTrace) {
      reportError(e, stackTrace);
      _safeEmit(state.copyWith(isLoadingMore: false));
    }
  }
}
