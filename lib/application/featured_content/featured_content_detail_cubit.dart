import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/common/exceptions.dart';
import '../../domain/featured_content/entities.dart';
import '../../domain/featured_content/interfaces.dart';
import '../bible/scripture_cubit.dart';
import '../common/load_status.dart';

class FeaturedContentDetailState extends Equatable {
  const FeaturedContentDetailState({
    this.status = LoadStatus.initial,
    this.content,
    this.errorMessage,
  });

  final LoadStatus status;
  final FeaturedContent? content;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, content, errorMessage];
}

/// One featured item (current or not, e.g. opened from a saved verse) and
/// the [ScriptureCubit] that reads its passage, for the featured content
/// screen.
class FeaturedContentDetailCubit extends Cubit<FeaturedContentDetailState> {
  FeaturedContentDetailCubit({
    required this.featuredId,
    required IFeaturedContentRepository featuredContentRepository,
    required ScriptureCubit Function(FeaturedContent content) scriptureFor,
  })  : _featured = featuredContentRepository,
        _newScripture = scriptureFor,
        super(const FeaturedContentDetailState());

  final String featuredId;
  final IFeaturedContentRepository _featured;
  final ScriptureCubit Function(FeaturedContent content) _newScripture;

  ScriptureCubit? _scripture;

  /// Reads the content's passage; set with
  /// [FeaturedContentDetailState.content] and replaced when its passage
  /// changes. Closed with this cubit.
  ScriptureCubit? get scripture => _scripture;

  /// Loads the content (again, on retry).
  Future<void> load() async {
    if (!state.status.isSuccess) {
      emit(const FeaturedContentDetailState(status: LoadStatus.loading));
    }
    try {
      final content = await _featured.getContent(featuredId);
      if (isClosed) return;
      _readPassageOf(content);
      emit(FeaturedContentDetailState(
        status: LoadStatus.success,
        content: content,
      ));
    } catch (e, stackTrace) {
      if (isClosed) return;
      emit(FeaturedContentDetailState(
        status: LoadStatus.failure,
        errorMessage: userMessageFor(e,
            stackTrace: stackTrace, fallback: 'Unable to load this content'),
      ));
    }
  }

  /// Keeps the reader while the passage is unchanged.
  void _readPassageOf(FeaturedContent content) {
    if (_scripture != null && state.content?.passageId == content.passageId) {
      return;
    }
    _scripture?.close();
    _scripture = _newScripture(content)..load([content.passageId]);
  }

  @override
  Future<void> close() async {
    await _scripture?.close();
    return super.close();
  }
}
