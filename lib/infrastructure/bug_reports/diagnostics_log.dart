import 'dart:collection';

/// The screens visited and unexpected errors recorded since the app started
/// (the most recent [maxScreens] / [maxErrors]), kept in memory so a bug
/// report can say what led up to it.
///
/// Created at start-up (`bootstrap`): the error handler records errors
/// (`installErrorHandling`) and the root widget records every location the
/// router shows.
class DiagnosticsLog {
  DiagnosticsLog({
    DateTime Function()? clock,
    this.maxScreens = 20,
    this.maxErrors = 10,
  })  : _clock = clock ?? DateTime.now,
        startedAt = (clock ?? DateTime.now)();

  final DateTime Function() _clock;

  /// When the app started.
  final DateTime startedAt;
  final int maxScreens;
  final int maxErrors;

  /// Most characters of an error's message, and of its stack trace, kept.
  static const maxMessageLength = 500;
  static const maxStackLength = 1500;

  /// Stack frames kept from the top of an error's stack trace.
  static const maxStackFrames = 12;

  final _screens = ListQueue<LoggedScreen>();
  final _errors = ListQueue<LoggedError>();

  /// Oldest first.
  List<LoggedScreen> get screens => List.unmodifiable(_screens);

  /// Oldest first.
  List<LoggedError> get errors => List.unmodifiable(_errors);

  /// Records a router location (path and query). Showing the same one again
  /// (e.g. a rebuild) is not a new visit.
  void recordScreen(String location) {
    if (location.isEmpty) return;
    if (_screens.isNotEmpty && _screens.last.location == location) return;
    _add(_screens, LoggedScreen(location: location, at: _clock()), maxScreens);
  }

  void recordError(Object error, StackTrace? stackTrace) {
    String message;
    try {
      message = '$error';
    } catch (_) {
      message = 'Instance of ${error.runtimeType}';
    }
    final frames = (stackTrace?.toString() ?? '')
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .take(maxStackFrames)
        .join('\n');
    _add(
      _errors,
      LoggedError(
        type: '${error.runtimeType}',
        message: _truncate(message, maxMessageLength),
        stack: _truncate(frames, maxStackLength),
        at: _clock(),
      ),
      maxErrors,
    );
  }

  static void _add<T>(ListQueue<T> queue, T item, int max) {
    queue.addLast(item);
    while (queue.length > max) {
      queue.removeFirst();
    }
  }

  static String _truncate(String text, int max) =>
      text.length <= max ? text : '${text.substring(0, max - 1)}…';
}

/// A router location shown at [at].
class LoggedScreen {
  const LoggedScreen({required this.location, required this.at});

  final String location;
  final DateTime at;
}

/// An unexpected error recorded at [at]: its type, message and the top of
/// its stack trace (`''` when there was none).
class LoggedError {
  const LoggedError({
    required this.type,
    required this.message,
    required this.stack,
    required this.at,
  });

  final String type;
  final String message;
  final String stack;
  final DateTime at;
}
