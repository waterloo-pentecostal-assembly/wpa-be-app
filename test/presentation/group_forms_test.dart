import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wpa_app/presentation/design_system/theme.dart';
import 'package:wpa_app/presentation/features/community/group_forms.dart';

void main() {
  testWidgets('the Public switch stays on while the group is being created',
      (tester) async {
    final submitted = Completer<String?>();
    GroupDetails? details;
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: GroupDetailsFormSheet(
            title: 'Create a challenge group',
            submitLabel: 'Create',
            onSubmit: (d) {
              details = d;
              return submitted.future;
            },
          ),
        ),
      ),
    ));

    bool switchValue() => tester.widget<Switch>(find.byType(Switch)).value;

    await tester.enterText(find.byKey(const Key('group-name')), 'Night Owls');
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(switchValue(), isTrue);

    await tester.tap(find.text('Create'));
    await tester.pump();

    // Saving: the form is disabled, but the switch still shows Public.
    expect(details?.isPublic, isTrue);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    expect(switchValue(), isTrue);

    submitted.complete('Something went wrong');
    await tester.pump();
    expect(switchValue(), isTrue);
  });
}
