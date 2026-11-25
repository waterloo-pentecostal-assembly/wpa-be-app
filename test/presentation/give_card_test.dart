import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/application/links/links_cubit.dart';
import 'package:wpa_app/domain/links/entities.dart';
import 'package:wpa_app/presentation/design_system/theme.dart';
import 'package:wpa_app/presentation/features/engage/widgets/give_card.dart';

import '../helpers/fakes.dart';

/// url_launcher's default (method channel) implementation, used in tests.
const _launcher = MethodChannel('plugins.flutter.io/url_launcher');

void main() {
  late List<String> launched;
  late bool canLaunch;

  setUp(() {
    launched = [];
    canLaunch = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_launcher, (call) async {
      final url = (call.arguments as Map)['url'] as String;
      switch (call.method) {
        case 'canLaunch':
          return canLaunch;
        case 'launch':
          launched.add(url);
          return true;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_launcher, null);
  });

  Future<void> pumpCard(WidgetTester tester, AppLinks links) async {
    final repository = FakeLinksRepository()..links = links;
    await tester.pumpWidget(
      BlocProvider(
        // Eager, like the app-scope cubit, so the links have loaded by the tap.
        lazy: false,
        create: (_) => LinksCubit(repository)..load(),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: GiveCard(fallbackUrl: 'https://fallback.example/give'),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('opens the configured give link', (tester) async {
    await pumpCard(
        tester, const AppLinks(giveLink: 'https://church.example/give'));
    expect(find.text('Give'), findsOneWidget);

    await tester.tap(find.byType(GiveCard));
    await tester.pumpAndSettle();
    expect(launched, ['https://church.example/give']);
  });

  testWidgets('falls back when no give link is configured', (tester) async {
    await pumpCard(tester, const AppLinks());

    await tester.tap(find.byType(GiveCard));
    await tester.pumpAndSettle();
    expect(launched, ['https://fallback.example/give']);
  });

  testWidgets('shows an error toast when the page cannot be opened',
      (tester) async {
    canLaunch = false;
    await pumpCard(tester, const AppLinks());

    await tester.tap(find.byType(GiveCard));
    await tester.pump();
    expect(launched, isEmpty);
    expect(find.text('Error opening page'), findsOneWidget);
    // Let the toast's dismiss timer finish.
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
