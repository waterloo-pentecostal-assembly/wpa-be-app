import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/appearance/entities.dart';
import '../../domain/appearance/interfaces.dart';
import '../../domain/common/error_reporting.dart';

class AppearanceState extends Equatable {
  const AppearanceState({this.mode = AppearanceMode.system});

  final AppearanceMode mode;

  @override
  List<Object?> get props => [mode];
}

/// App-scope: the light / dark / system choice. The root widget maps it to
/// `MaterialApp.themeMode`; the profile page changes it.
class AppearanceCubit extends Cubit<AppearanceState> {
  AppearanceCubit(this._settings)
      : super(AppearanceState(mode: _settings.mode));

  final IAppearanceSettings _settings;

  /// Applies [mode] at once, then saves it. A failed save keeps the choice
  /// for this session.
  Future<void> setMode(AppearanceMode mode) async {
    if (mode == state.mode) return;
    emit(AppearanceState(mode: mode));
    try {
      await _settings.setMode(mode);
    } catch (e, stackTrace) {
      // Not saved: the next launch starts with the previous choice.
      reportError(e, stackTrace);
    }
  }
}
