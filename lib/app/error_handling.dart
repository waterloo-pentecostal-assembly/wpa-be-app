import 'dart:async';
import 'dart:developer' as developer;

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../domain/common/error_reporting.dart';
import '../infrastructure/bug_reports/diagnostics_log.dart';
import '../infrastructure/common/firebase_error_translator.dart';
import 'app_config.dart';

/// Installs the app's error handling. Call once at start-up, before
/// anything can fail.
///
/// - Firebase errors get their user-facing message via
///   [translateFirebaseError] (see `userMessageFor`).
/// - Unexpected errors caught by cubits/repositories (`userMessageFor`,
///   `reportError`) are recorded by [recordError] as non-fatal.
/// - Uncaught Flutter / platform errors are recorded as fatal.
///
/// All of them are kept in [log] for bug reports, and sent to Crashlytics
/// once [enableCrashReporting] has run.
void installErrorHandling({DiagnosticsLog? log}) {
  ErrorHooks.install(
    translate: translateFirebaseError,
    record: (error, stackTrace) {
      recordError(error, stackTrace);
      log?.recordError(error, stackTrace);
    },
  );

  final previousFlutterHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    _logError(details.exception, details.stack);
    _send((c) => c.recordFlutterFatalError(details));
    log?.recordError(details.exception, details.stack);
    previousFlutterHandler?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    recordError(error, stackTrace, fatal: true);
    log?.recordError(error, stackTrace);
    return false; // keep the engine's default reporting as well
  };
}

/// Crashlytics, once [enableCrashReporting] has run in a build that
/// reports crashes; `null` before that (Firebase is not initialised yet)
/// and in debug builds.
FirebaseCrashlytics? _crashlytics;

/// Starts sending errors to Crashlytics. Call right after
/// `Firebase.initializeApp()`.
///
/// Debug builds do not report (hot reload and work in progress would drown
/// out real crashes); their errors are only logged. Each flavour uses its
/// own Firebase project, so dev and prod crashes stay separate.
Future<void> enableCrashReporting(AppConfig config) async {
  final crashlytics = FirebaseCrashlytics.instance;
  const enabled = !kDebugMode;
  await crashlytics.setCrashlyticsCollectionEnabled(enabled);
  if (!enabled) return;
  await crashlytics.setCustomKey('environment', config.environment.name);
  _crashlytics = crashlytics;
}

/// Ties later crash reports to the signed-in user (their Firebase uid), or
/// clears it when [userId] is `null` (signed out).
void setCrashReportingUser(String? userId) {
  _send((c) => c.setUserIdentifier(userId ?? ''));
}

/// Adds a breadcrumb (e.g. a screen visit) to the next crash report.
void recordBreadcrumb(String message) {
  _send((c) => c.log(message));
}

/// Records an error with its stack trace: logs it (DevTools / IDE console,
/// plus the terminal in debug builds) and sends it to Crashlytics.
///
/// [fatal] marks errors nothing caught (they show up as crashes rather
/// than non-fatal issues).
void recordError(Object error, StackTrace? stackTrace, {bool fatal = false}) {
  _logError(error, stackTrace);
  _send((c) => c.recordError(error, stackTrace, fatal: fatal));
}

/// Calls Crashlytics if it is enabled. Its own failures are dropped: they
/// would otherwise come back here as uncaught errors, and loop.
void _send(Future<void> Function(FirebaseCrashlytics crashlytics) call) {
  final crashlytics = _crashlytics;
  if (crashlytics == null) return;
  try {
    unawaited(call(crashlytics).catchError((Object _) {}));
  } catch (_) {}
}

void _logError(Object error, StackTrace? stackTrace) {
  developer.log(
    'Unexpected error',
    name: 'wpa',
    level: 1000, // SEVERE
    error: error,
    stackTrace: stackTrace,
  );
  if (kDebugMode) {
    debugPrint('[wpa] Unexpected error: $error');
    if (stackTrace != null) debugPrintStack(stackTrace: stackTrace);
  }
}
