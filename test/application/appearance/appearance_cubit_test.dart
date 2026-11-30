import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/appearance/appearance_cubit.dart';
import 'package:wpa_app/domain/appearance/entities.dart';
import 'package:wpa_app/domain/appearance/interfaces.dart';
import 'package:wpa_app/infrastructure/appearance/appearance_settings_store.dart';

class _FailingSettings implements IAppearanceSettings {
  @override
  AppearanceMode get mode => AppearanceMode.light;

  @override
  Future<void> setMode(AppearanceMode mode) async => throw Exception('disk');
}

void main() {
  test('starts with the saved mode', () {
    final cubit =
        AppearanceCubit(InMemoryAppearanceSettings(AppearanceMode.dark));
    expect(cubit.state.mode, AppearanceMode.dark);
    cubit.close();
  });

  test('defaults to following the device', () {
    final cubit = AppearanceCubit(InMemoryAppearanceSettings());
    expect(cubit.state.mode, AppearanceMode.system);
    cubit.close();
  });

  final settings = InMemoryAppearanceSettings();
  blocTest<AppearanceCubit, AppearanceState>(
    'setMode applies and saves the mode',
    setUp: () => settings.mode = AppearanceMode.system,
    build: () => AppearanceCubit(settings),
    act: (c) => c.setMode(AppearanceMode.dark),
    expect: () => [const AppearanceState(mode: AppearanceMode.dark)],
    verify: (_) => expect(settings.mode, AppearanceMode.dark),
  );

  blocTest<AppearanceCubit, AppearanceState>(
    'setMode with the current mode does nothing',
    build: () =>
        AppearanceCubit(InMemoryAppearanceSettings(AppearanceMode.light)),
    act: (c) => c.setMode(AppearanceMode.light),
    expect: () => <AppearanceState>[],
  );

  blocTest<AppearanceCubit, AppearanceState>(
    'keeps the choice for the session when saving fails',
    build: () => AppearanceCubit(_FailingSettings()),
    act: (c) => c.setMode(AppearanceMode.dark),
    expect: () => [const AppearanceState(mode: AppearanceMode.dark)],
  );
}
