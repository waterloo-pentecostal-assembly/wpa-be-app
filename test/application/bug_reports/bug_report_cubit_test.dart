import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wpa_app/application/authentication/form_status.dart';
import 'package:wpa_app/application/bug_reports/bug_report_cubit.dart';
import 'package:wpa_app/application/common/load_status.dart';
import 'package:wpa_app/domain/bug_reports/entities.dart';
import 'package:wpa_app/domain/bug_reports/rules.dart';
import 'package:wpa_app/domain/common/error_reporting.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeBugReportRepository repository;
  late FakeDiagnosticsCollector diagnostics;
  late BugReportCubit cubit;

  BugReportCubit build({Duration sendTimeout = const Duration(seconds: 15)}) =>
      BugReportCubit(
        repository: repository,
        diagnostics: diagnostics,
        sendTimeout: sendTimeout,
      );

  setUp(() {
    repository = FakeBugReportRepository();
    diagnostics = FakeDiagnosticsCollector();
    cubit = build();
  });

  tearDown(() => cubit.close());

  test('load collects the diagnostics shown on the form', () async {
    final loading = cubit.load();
    expect(cubit.state.diagnosticsStatus, LoadStatus.loading);
    await loading;
    expect(cubit.state.diagnosticsStatus, LoadStatus.success);
    expect(cubit.state.diagnostics, kFakeDiagnostics);
  });

  test('starts on "not working", ready once something is written', () {
    expect(cubit.state.category, BugReportCategory.notWorking);
    expect(cubit.state.canSubmit, isFalse);

    cubit.descriptionChanged('   ');
    expect(cubit.state.canSubmit, isFalse);
    expect(cubit.state.descriptionError, '');

    cubit
      ..descriptionChanged('  The audio stops  ')
      ..categoryChanged(BugReportCategory.crash);
    expect(cubit.state.description, 'The audio stops');
    expect(cubit.state.category, BugReportCategory.crash);
    expect(cubit.state.canSubmit, isTrue);
  });

  test('a description over the limit is an error', () {
    cubit.descriptionChanged('x' * (kMaxBugReportDescription + 1));
    expect(cubit.state.descriptionError, contains('limit'));
    expect(cubit.state.canSubmit, isFalse);

    cubit.descriptionChanged('x' * kMaxBugReportDescription);
    expect(cubit.state.descriptionError, '');
    expect(cubit.state.canSubmit, isTrue);
  });

  test('submit sends the report with the collected diagnostics', () async {
    await cubit.load();
    cubit
      ..categoryChanged(BugReportCategory.looksWrong)
      ..descriptionChanged(' Buttons overlap ');

    final sending = cubit.submit();
    expect(cubit.state.status, FormStatus.submitting);
    await sending;

    expect(cubit.state.status, FormStatus.success);
    expect(cubit.state.queued, isFalse);
    expect(cubit.state.canSubmit, isFalse);
    expect(repository.sent, [
      (
        const BugReport(
          category: BugReportCategory.looksWrong,
          description: 'Buttons overlap',
        ),
        kFakeDiagnostics,
      ),
    ]);
    // Collected once, when the form opened.
    expect(diagnostics.callCount('collect'), 1);
  });

  test('a report sent before collection finishes waits for it', () async {
    diagnostics.pending = Completer();
    unawaited(cubit.load());
    cubit.descriptionChanged('Crashes on open');
    final sending = cubit.submit();
    await pumpEventQueue();
    expect(repository.sent, isEmpty);

    diagnostics.pending!.complete();
    await sending;
    expect(repository.sent.single.$2, kFakeDiagnostics);
    expect(diagnostics.callCount('collect'), 1);
  });

  test('sends without diagnostics if collecting fails', () async {
    final recorded = <Object>[];
    ErrorHooks.install(record: (e, _) => recorded.add(e));
    addTearDown(ErrorHooks.reset);
    diagnostics.failOn('collect', StateError('no plugin'));

    await cubit.load();
    cubit.descriptionChanged('Crashes on open');
    await cubit.submit();

    expect(repository.sent.single.$2, Diagnostics.empty);
    expect(recorded.single, isA<StateError>());
  });

  test('a failure keeps the text and shows a message once', () async {
    repository.failOn('submit');
    await cubit.load();
    cubit.descriptionChanged('Crashes on open');

    await cubit.submit();
    expect(cubit.state.status, FormStatus.failure);
    expect(cubit.state.errorMessage, 'Fake failure');
    expect(cubit.state.errorId, 1);
    expect(cubit.state.description, 'Crashes on open');
    expect(cubit.state.canSubmit, isTrue);

    repository.succeedOn('submit');
    await cubit.submit();
    expect(cubit.state.status, FormStatus.success);
    expect(repository.sent, hasLength(1));
  });

  test('an unrecognised failure gets the generic message', () async {
    repository.failOn('submit', StateError('boom'));
    cubit.descriptionChanged('Crashes on open');
    await cubit.submit();
    expect(cubit.state.errorMessage, kBugReportSendError);
  });

  test('offline, the report counts as sent once the timeout passes', () async {
    await cubit.close();
    cubit = build(sendTimeout: const Duration(milliseconds: 10));
    repository.pending = Completer();
    await cubit.load();
    cubit.descriptionChanged('No signal');

    await cubit.submit();
    expect(cubit.state.status, FormStatus.success);
    expect(cubit.state.queued, isTrue);

    // Firestore delivers it later.
    repository.pending!.complete();
    await pumpEventQueue();
    expect(repository.sent, hasLength(1));
  });

  test('ignores a second submit while sending', () async {
    repository.pending = Completer();
    cubit.descriptionChanged('Twice');
    final first = cubit.submit();
    await cubit.submit();
    repository.pending!.complete();
    await first;
    expect(repository.callCount('submit'), 1);
  });
}
