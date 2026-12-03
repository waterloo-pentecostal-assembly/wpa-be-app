import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/authentication/entities.dart';
import '../../domain/authentication/session.dart';
import '../../domain/bug_reports/entities.dart';
import '../../domain/bug_reports/interfaces.dart';
import '../common/user_snippet.dart';

/// `bug_reports.category` values.
const kBugReportCategoryValues = {
  BugReportCategory.notWorking: 'not_working',
  BugReportCategory.looksWrong: 'looks_wrong',
  BugReportCategory.crash: 'crash',
  BugReportCategory.other: 'other',
};

/// Writes problem reports to the top-level `bug_reports` collection.
class BugReportRepository implements IBugReportRepository {
  BugReportRepository(this._firestore, this._session);

  final FirebaseFirestore _firestore;
  final ISession _session;

  @override
  Future<void> submit(BugReport report, Diagnostics diagnostics) async {
    final user = _session.requireUser();
    await _firestore
        .collection('bug_reports')
        .doc()
        .set(bugReportDocument(report, diagnostics, user));
  }
}

/// A `bug_reports/{id}` document: who sent it (`user_id` and the standard
/// `user_snippet`; admins read the email from `users/{uid}`), what they
/// wrote, then each diagnostics section as a map field (`app`, `device`, …).
/// Admins work through reports by `status` (`new` when sent).
Map<String, dynamic> bugReportDocument(
  BugReport report,
  Diagnostics diagnostics,
  LocalUser user,
) =>
    {
      ...diagnostics.sections,
      'user_id': user.id,
      'user_snippet': userSnippetDocument(user),
      'category': kBugReportCategoryValues[report.category],
      'description': report.description,
      'summary': diagnostics.summary,
      'status': 'new',
      'created_at': FieldValue.serverTimestamp(),
    };
