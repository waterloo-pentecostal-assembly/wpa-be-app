import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/app/app.dart' show statusBarStyleFor, themeModeFor;
import 'package:wpa_app/application/appearance/appearance_cubit.dart';
import 'package:wpa_app/domain/appearance/entities.dart';
import 'package:wpa_app/infrastructure/appearance/appearance_settings_store.dart';
import 'package:wpa_app/presentation/design_system/theme.dart';
import 'package:wpa_app/presentation/features/profile/profile_page.dart';

void main() {
  test('themeModeFor maps each appearance mode', () {
    expect(themeModeFor(AppearanceMode.system), ThemeMode.system);
    expect(themeModeFor(AppearanceMode.light), ThemeMode.light);
    expect(themeModeFor(AppearanceMode.dark), ThemeMode.dark);
  });

  test('status bar icons contrast with the page', () {
    expect(
      statusBarStyleFor(Brightness.dark).statusBarIconBrightness,
      Brightness.light,
    );
    expect(
      statusBarStyleFor(Brightness.light).statusBarIconBrightness,
      Brightness.dark,
    );
  });

  testWidgets('AppearanceRow switches the app theme and saves the choice',
      (tester) async {
    final settings = InMemoryAppearanceSettings(AppearanceMode.light);
    late BuildContext pageContext;
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AppearanceCubit(settings),
        child: BlocBuilder<AppearanceCubit, AppearanceState>(
          builder: (context, state) => MaterialApp(
            theme: buildAppTheme(),
            darkTheme: buildAppTheme(AppPalette.dark),
            themeMode: themeModeFor(state.mode),
            home: Scaffold(
              body: Builder(builder: (context) {
                pageContext = context;
                return const AppearanceRow();
              }),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Appearance'), findsOneWidget);
    expect(Theme.of(pageContext).brightness, Brightness.light);
    expect(pageContext.colors, same(AppPalette.light));

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(Theme.of(pageContext).brightness, Brightness.dark);
    expect(pageContext.colors, same(AppPalette.dark));
    expect(settings.mode, AppearanceMode.dark);

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(settings.mode, AppearanceMode.system);
    // The test device is light.
    expect(Theme.of(pageContext).brightness, Brightness.light);
  });
}
