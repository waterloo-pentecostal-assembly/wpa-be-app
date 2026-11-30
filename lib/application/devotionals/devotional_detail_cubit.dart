import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/common/exceptions.dart';
import '../../domain/devotionals/entities.dart';
import '../../domain/devotionals/interfaces.dart';
import '../common/load_status.dart';

class DevotionalDetailState extends Equatable {
  const DevotionalDetailState({
    this.status = LoadStatus.initial,
    this.devotional,
    this.errorMessage,
  });

  final LoadStatus status;
  final Devotional? devotional;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, devotional, errorMessage];
}

/// One devotional, opened from the Community tab or the home screen.
class DevotionalDetailCubit extends Cubit<DevotionalDetailState> {
  DevotionalDetailCubit({
    required this.devotionalId,
    required IDevotionalsRepository devotionalsRepository,
  })  : _repository = devotionalsRepository,
        super(const DevotionalDetailState());

  final String devotionalId;
  final IDevotionalsRepository _repository;

  Future<void> load() async {
    if (!isClosed) {
      emit(const DevotionalDetailState(status: LoadStatus.loading));
    }
    try {
      final devotional = await _repository.getDevotional(devotionalId);
      if (!isClosed) {
        emit(DevotionalDetailState(
          status: LoadStatus.success,
          devotional: devotional,
        ));
      }
    } catch (e, stackTrace) {
      if (!isClosed) {
        emit(DevotionalDetailState(
          status: LoadStatus.failure,
          errorMessage: userMessageFor(
            e,
            stackTrace: stackTrace,
            fallback: 'Unable to load this devotional',
          ),
        ));
      }
    }
  }
}
