import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/appearance/interfaces.dart';
import '../domain/authentication/session.dart';
import '../domain/common/error_reporting.dart';
import '../infrastructure/appearance/appearance_settings_store.dart';
import '../infrastructure/bug_reports/diagnostics_log.dart';
import '../services/audio/audio_setup.dart';
import '../services/firebase_messaging_service.dart';
import 'app.dart';
import 'app_config.dart';
import 'error_handling.dart';
import 'injection.dart';

/// Shared start-up for every flavour: Firebase, crash reporting, App Check,
/// the background audio service, dependencies, push notifications, then the
/// app.
Future<void> bootstrap(AppConfig config) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Recent screens and errors, sent with bug reports.
  final diagnosticsLog = DiagnosticsLog();
  installErrorHandling(log: diagnosticsLog);
  await Firebase.initializeApp();
  await enableCrashReporting(config);
  await FirebaseAppCheck.instance.activate(
    providerAndroid: config.isProduction
        ? const AndroidPlayIntegrityProvider()
        : const AndroidDebugProvider(),
    providerApple: config.isProduction
        ? const AppleAppAttestWithDeviceCheckFallbackProvider()
        : const AppleDebugProvider(),
  );
  final audioPlayer = await initAudioPlayer();
  configureDependencies(
    config,
    audioPlayer: audioPlayer,
    diagnosticsLog: diagnosticsLog,
    appearance: await _openAppearanceSettings(),
  );
  // Crash reports say who was signed in. The session lives as long as the app.
  final session = getIt<ISession>();
  setCrashReportingUser(session.currentUser?.id);
  session.changes
      .map((user) => user?.id)
      .distinct()
      .listen(setCrashReportingUser);
  try {
    await getIt<FirebaseMessagingService>().initialize();
  } catch (e, stackTrace) {
    // Push notifications are optional (e.g. permission APIs unavailable).
    reportError(e, stackTrace);
  }
  runApp(App(config: config));
}

/// Read before the first frame, so the app starts in the saved theme.
Future<IAppearanceSettings> _openAppearanceSettings() async {
  try {
    return await AppearanceSettingsStore.open();
  } catch (e, stackTrace) {
    reportError(e, stackTrace);
    return InMemoryAppearanceSettings();
  }
}
