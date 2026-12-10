import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/appearance/appearance_cubit.dart';
import 'package:wpa_app/domain/appearance/entities.dart';
import 'package:wpa_app/domain/appearance/interfaces.dart';
import 'package:wpa_app/domain/appearance/rules.dart';
import 'package:wpa_app/infrastructure/appearance/appearance_settings_store.dart';

class _FailingSettings implements IAppearanceSettings {
  @override
  AppearanceMode get mode => AppearanceMode.light;

  @override
  Future<void> setMode(AppearanceMode mode) async => throw Exception('disk');

  @override
  double get readingTextScale => 1.0;

  @override
  Future<void> setReadingTextScale(double scale) async =>
      throw Exception('disk');

  @override
  ReadingLineSpacing get readingLineSpacing => ReadingLineSpacing.standard;

  @override
  Future<void> setReadingLineSpacing(ReadingLineSpacing spacing) async =>
      throw Exception('disk');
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

  group('reading settings', () {
    test('start from the saved values', () {
      final cubit = AppearanceCubit(InMemoryAppearanceSettings(
        AppearanceMode.system,
        1.3,
        ReadingLineSpacing.relaxed,
      ));
      expect(cubit.state.readingTextScale, 1.3);
      expect(cubit.state.readingLineSpacing, ReadingLineSpacing.relaxed);
      expect(cubit.state.isDefaultReading, isFalse);
      cubit.close();
    });

    test('an unknown saved size starts at the default', () {
      final cubit = AppearanceCubit(
        InMemoryAppearanceSettings(AppearanceMode.system, 1.23),
      );
      expect(cubit.state.readingTextScale, kDefaultReadingTextScale);
      cubit.close();
    });

    final reading = InMemoryAppearanceSettings();
    blocTest<AppearanceCubit, AppearanceState>(
      'A+ / A- step through the sizes and save them',
      setUp: () => reading
        ..readingTextScale = 1.0
        ..readingLineSpacing = ReadingLineSpacing.standard,
      build: () => AppearanceCubit(reading),
      act: (c) async {
        await c.enlargeReadingText();
        await c.enlargeReadingText();
        await c.shrinkReadingText();
      },
      expect: () => const [
        AppearanceState(readingTextScale: 1.15),
        AppearanceState(readingTextScale: 1.3),
        AppearanceState(readingTextScale: 1.15),
      ],
      verify: (_) => expect(reading.readingTextScale, 1.15),
    );

    blocTest<AppearanceCubit, AppearanceState>(
      'stops at the largest and smallest sizes',
      build: () => AppearanceCubit(
        InMemoryAppearanceSettings(AppearanceMode.system, 1.75),
      ),
      act: (c) async {
        expect(c.state.canEnlargeReadingText, isFalse);
        await c.enlargeReadingText();
        await c.setReadingTextScale(0.85);
        expect(c.state.canShrinkReadingText, isFalse);
        await c.shrinkReadingText();
      },
      expect: () => const [AppearanceState(readingTextScale: 0.85)],
    );

    blocTest<AppearanceCubit, AppearanceState>(
      'sets and saves the line spacing',
      setUp: () => reading
        ..readingTextScale = 1.0
        ..readingLineSpacing = ReadingLineSpacing.standard,
      build: () => AppearanceCubit(reading),
      act: (c) => c.setReadingLineSpacing(ReadingLineSpacing.compact),
      expect: () => const [
        AppearanceState(readingLineSpacing: ReadingLineSpacing.compact),
      ],
      verify: (_) =>
          expect(reading.readingLineSpacing, ReadingLineSpacing.compact),
    );

    blocTest<AppearanceCubit, AppearanceState>(
      'reset goes back to the default size and spacing',
      build: () => AppearanceCubit(InMemoryAppearanceSettings(
        AppearanceMode.dark,
        1.5,
        ReadingLineSpacing.relaxed,
      )),
      act: (c) => c.resetReading(),
      expect: () => const [
        AppearanceState(
          mode: AppearanceMode.dark,
          readingLineSpacing: ReadingLineSpacing.relaxed,
        ),
        AppearanceState(mode: AppearanceMode.dark),
      ],
    );

    blocTest<AppearanceCubit, AppearanceState>(
      'keeps reading changes for the session when saving fails',
      build: () => AppearanceCubit(_FailingSettings()),
      act: (c) async {
        await c.enlargeReadingText();
        await c.setReadingLineSpacing(ReadingLineSpacing.relaxed);
      },
      expect: () => const [
        AppearanceState(mode: AppearanceMode.light, readingTextScale: 1.15),
        AppearanceState(
          mode: AppearanceMode.light,
          readingTextScale: 1.15,
          readingLineSpacing: ReadingLineSpacing.relaxed,
        ),
      ],
    );
  });
}
