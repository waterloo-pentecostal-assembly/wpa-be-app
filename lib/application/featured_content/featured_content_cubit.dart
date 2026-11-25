import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/common/exceptions.dart';
import '../../domain/featured_content/entities.dart';
import '../../domain/featured_content/interfaces.dart';
import '../bible/scripture_cubit.dart';
import '../common/load_status.dart';

class FeaturedContentState extends Equatable {
  const FeaturedContentState({
    this.status = LoadStatus.initial,
    this.items = const [],
    this.errorMessage,
  });

  final LoadStatus status;

  /// Everything featured now, the most recently started first. Kept when a
  /// refresh fails.
  final List<FeaturedContent> items;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, items, errorMessage];
}

/// The home screen's featured content (everything featured now), each item
/// with the [ScriptureCubit] that reads its passage (which gives the reader's
/// version, saving and notes).
class FeaturedContentCubit extends Cubit<FeaturedContentState> {
  FeaturedContentCubit({
    required IFeaturedContentRepository featuredContentRepository,
    required ScriptureCubit Function(FeaturedContent item) scriptureFor,
  })  : _featured = featuredContentRepository,
        _newScripture = scriptureFor,
        super(const FeaturedContentState());

  final IFeaturedContentRepository _featured;
  final ScriptureCubit Function(FeaturedContent item) _newScripture;

  /// By item id.
  final _scriptures = <String, ScriptureCubit>{};

  /// Reads [item]'s passage: set for every item of [FeaturedContentState.items]
  /// and replaced when its passage changes. Closed with this cubit.
  ScriptureCubit? scriptureFor(FeaturedContent item) => _scriptures[item.id];

  /// Loads what is featured now (again, on refresh). Loaded items stay shown
  /// while they reload.
  Future<void> load() async {
    if (!state.status.isSuccess) {
      emit(
          FeaturedContentState(status: LoadStatus.loading, items: state.items));
    }
    try {
      final items = await _featured.getCurrentContent();
      if (isClosed) return;
      _readPassagesOf(items);
      emit(FeaturedContentState(status: LoadStatus.success, items: items));
    } catch (e, stackTrace) {
      if (isClosed) return;
      emit(FeaturedContentState(
        status: LoadStatus.failure,
        items: state.items,
        errorMessage: userMessageFor(e,
            stackTrace: stackTrace,
            fallback: 'Unable to load featured content'),
      ));
    }
  }

  /// Keeps the reader of an item whose passage is unchanged, so a refresh
  /// doesn't reload it; closes the others.
  void _readPassagesOf(List<FeaturedContent> items) {
    final before = {for (final i in state.items) i.id: i.passageId};
    final kept = <String, ScriptureCubit>{};
    for (final item in items) {
      final existing = _scriptures.remove(item.id);
      if (existing != null && before[item.id] == item.passageId) {
        kept[item.id] = existing;
      } else {
        existing?.close();
        kept[item.id] = _newScripture(item)..load([item.passageId]);
      }
    }
    for (final stale in _scriptures.values) {
      stale.close();
    }
    _scriptures
      ..clear()
      ..addAll(kept);
  }

  @override
  Future<void> close() async {
    await Future.wait(_scriptures.values.map((s) => s.close()));
    return super.close();
  }
}
