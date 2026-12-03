import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/application/feature_flags/feature_flags_cubit.dart';
import 'package:wpa_app/domain/feature_flags/entities.dart';
import 'package:wpa_app/presentation/foundation/feature_flags/feature_gate.dart';

import '../helpers/fakes.dart';
import '../helpers/feature_flags.dart';

void main() {
  const feature = Feature.devotionals;
  late FakeFeatureFlagsRepository repository;

  Future<void> pumpGate(WidgetTester tester, {Widget? loading}) async {
    repository = FakeFeatureFlagsRepository();
    final session = FakeSession(buildUser());
    addTearDown(session.dispose);
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => FeatureFlagsCubit(
          repository: repository,
          session: session,
          appVersion: kTestAppVersion,
        ),
        child: MaterialApp(
          home: FeatureGate(
            feature: feature,
            fallback: const Text('fallback'),
            loading: loading,
            child: const Text('feature'),
          ),
        ),
      ),
    );
  }

  testWidgets('shows the loading widget until the flags are read',
      (tester) async {
    await pumpGate(tester, loading: const Text('loading'));
    expect(find.text('loading'), findsOneWidget);

    await tester.pump();
    expect(find.text('fallback'), findsOneWidget);
  });

  testWidgets('without a loading widget, shows the fallback while loading',
      (tester) async {
    await pumpGate(tester);
    expect(find.text('fallback'), findsOneWidget);
  });

  testWidgets('follows the flag as admins change it', (tester) async {
    await pumpGate(tester);
    await tester.pump();
    expect(find.text('fallback'), findsOneWidget);

    repository.emit(flagsOn([feature]));
    await tester.pump();
    await tester.pump();
    expect(find.text('feature'), findsOneWidget);

    repository.emit({
      feature.key: const FeatureFlag(key: 'devotionals', enabled: false),
    });
    await tester.pump();
    await tester.pump();
    expect(find.text('fallback'), findsOneWidget);
  });
}
