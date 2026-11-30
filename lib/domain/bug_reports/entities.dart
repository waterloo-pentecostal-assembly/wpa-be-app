import 'package:equatable/equatable.dart';

/// What kind of problem a [BugReport] is about.
enum BugReportCategory { notWorking, looksWrong, crash, other }

/// A problem the user reports from Profile → Report a Problem.
class BugReport extends Equatable {
  const BugReport({required this.category, required this.description});

  final BugReportCategory category;

  /// What happened, in the user's words (trimmed).
  final String description;

  @override
  List<Object?> get props => [category, description];
}

/// Details about the app and device, collected automatically and sent with
/// a [BugReport].
///
/// [sections] maps a section name (`app`, `device`, …) to its fields. Values
/// are plain data: strings, numbers, booleans, `null`, [DateTime]s, and
/// lists or maps of those.
class Diagnostics extends Equatable {
  const Diagnostics({this.summary = '', this.sections = const {}});

  static const empty = Diagnostics();

  /// One line naming the app version, device and OS
  /// ("WPA 3.0.1 (12) · iPhone 16 Pro · iOS 18.1").
  final String summary;

  final Map<String, Map<String, Object?>> sections;

  @override
  List<Object?> get props => [summary, sections];
}
