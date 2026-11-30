import 'entities.dart';

/// Problem reports, stored in `bug_reports/{id}` (see
/// `docs/firestore/bug_reports.md`).
abstract class IBugReportRepository {
  /// Saves [report] with [diagnostics] for the signed-in user. Completes
  /// once the server has it (offline, Firestore keeps it and sends it later).
  Future<void> submit(BugReport report, Diagnostics diagnostics);
}

/// Gathers the [Diagnostics] sent with a bug report.
abstract class IDiagnosticsCollector {
  /// Never throws: a section that can't be read records its error instead.
  Future<Diagnostics> collect();
}
