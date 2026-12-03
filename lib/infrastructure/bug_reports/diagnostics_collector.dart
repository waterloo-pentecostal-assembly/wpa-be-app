import 'dart:async';
import 'dart:io' show Platform, ProcessInfo;
import 'dart:ui' as ui;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show FlutterVersion;
import 'package:package_info_plus/package_info_plus.dart';

import '../../domain/authentication/session.dart';
import '../../domain/bug_reports/entities.dart';
import '../../domain/bug_reports/interfaces.dart';
import '../../domain/common/exceptions.dart';
import 'diagnostics_log.dart';

/// Names of the [Diagnostics] sections, which are also fields of a
/// `bug_reports` document.
abstract final class DiagnosticsSection {
  static const app = 'app';
  static const device = 'device';
  static const display = 'display';
  static const accessibility = 'accessibility';
  static const locale = 'locale';
  static const notifications = 'notifications';
  static const account = 'account';
  static const session = 'session';
}

const _mb = 1024 * 1024;

/// Collects everything the app can tell about itself and the device for a
/// bug report (fields: `docs/firestore/bug_reports.md`):
///
/// - **app**: version and build, package, install source and dates,
///   environment, build mode, Flutter / Dart versions, Firebase project
/// - **device**: platform, OS and version, make and model, emulator or not,
///   RAM, free disk, CPU cores, the app's memory use
/// - **display**: size, pixel ratio, orientation, refresh rate, light / dark
/// - **accessibility**: text size, screen reader, bold text, high
///   contrast, reduced motion, inverted colours
/// - **locale**: languages, time zone, 24-hour clock, the device's time
/// - **notifications**: push permission and its iOS options, push token
/// - **account**: who is signed in, admin / verified, email verified,
///   account creation and last sign-in
/// - **session**: when the app started, and the recent screens and errors
///   from [DiagnosticsLog]
///
/// A detail that can't be read is left out and its error recorded in its
/// section (`<name>_error`), so collecting never fails.
class DiagnosticsCollector implements IDiagnosticsCollector {
  DiagnosticsCollector({
    required DiagnosticsLog log,
    required ISession session,
    required FirebaseAuth auth,
    required FirebaseMessaging messaging,
    required String appVersion,
    required String environment,
    String? firebaseProject,
    DeviceInfoPlugin? deviceInfo,
    Future<PackageInfo> Function()? packageInfo,
    ui.PlatformDispatcher? platformDispatcher,
    DateTime Function()? clock,
    this.timeout = const Duration(seconds: 3),
  })  : _log = log,
        _session = session,
        _auth = auth,
        _messaging = messaging,
        _appVersion = appVersion,
        _environment = environment,
        _firebaseProject = firebaseProject,
        _deviceInfo = deviceInfo ?? DeviceInfoPlugin(),
        _packageInfo = packageInfo ?? PackageInfo.fromPlatform,
        _dispatcher = platformDispatcher ?? ui.PlatformDispatcher.instance,
        _clock = clock ?? DateTime.now;

  final DiagnosticsLog _log;
  final ISession _session;
  final FirebaseAuth _auth;
  final FirebaseMessaging _messaging;
  final String _appVersion;
  final String _environment;
  final String? _firebaseProject;
  final DeviceInfoPlugin _deviceInfo;
  final Future<PackageInfo> Function() _packageInfo;
  final ui.PlatformDispatcher _dispatcher;
  final DateTime Function() _clock;

  /// Longest wait for one plugin or Firebase call.
  final Duration timeout;

  bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<Diagnostics> collect() async {
    final sections = Map.fromEntries(await Future.wait([
      _section(DiagnosticsSection.app, _app),
      _section(DiagnosticsSection.device, _device),
      _section(DiagnosticsSection.display, _display),
      _section(DiagnosticsSection.accessibility, _accessibility),
      _section(DiagnosticsSection.locale, _locale),
      _section(DiagnosticsSection.notifications, _notifications),
      _section(DiagnosticsSection.account, _account),
      _section(DiagnosticsSection.session, _sessionDetails),
    ]));
    return Diagnostics(summary: summarize(sections), sections: sections);
  }

  Future<MapEntry<String, Map<String, Object?>>> _section(
    String name,
    FutureOr<Map<String, Object?>> Function() read,
  ) async {
    try {
      return MapEntry(name, await read());
    } catch (e, stackTrace) {
      reportError(e, stackTrace);
      return MapEntry(name, {'error': '$e'});
    }
  }

  /// [read], or `null` (noting why in `into['<key>_error']`) if it fails or
  /// takes longer than [timeout].
  Future<T?> _try<T>(
    Map<String, Object?> into,
    String key,
    Future<T> Function() read,
  ) async {
    try {
      return await read().timeout(timeout);
    } catch (e) {
      into['${key}_error'] = '$e';
      return null;
    }
  }

  Future<Map<String, Object?>> _app() async {
    final details = <String, Object?>{
      'version': _appVersion,
      'environment': _environment,
      'build_mode': kReleaseMode
          ? 'release'
          : kProfileMode
              ? 'profile'
              : 'debug',
      'flutter_version': FlutterVersion.version,
      'dart_version': Platform.version.split(' ').first,
      'firebase_project': _firebaseProject,
    };
    final package = await _try(details, 'package_info', _packageInfo);
    if (package != null) {
      details.addAll({
        'build_number': package.buildNumber,
        'package_version': package.version,
        'package_name': package.packageName,
        'installer_store': package.installerStore,
        'installed_at': package.installTime,
        'updated_at': package.updateTime,
      });
    }
    return details;
  }

  Future<Map<String, Object?>> _device() async {
    final details = <String, Object?>{
      'platform': defaultTargetPlatform.name.toLowerCase(),
      'os_version_detail': Platform.operatingSystemVersion,
      'processors': Platform.numberOfProcessors,
      'app_memory_mb': ProcessInfo.currentRss ~/ _mb,
      'app_peak_memory_mb': ProcessInfo.maxRss ~/ _mb,
    };
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        final ios =
            await _try(details, 'device_info', () => _deviceInfo.iosInfo);
        if (ios != null) details.addAll(iosDeviceDetails(ios));
      case TargetPlatform.android:
        final android =
            await _try(details, 'device_info', () => _deviceInfo.androidInfo);
        if (android != null) details.addAll(androidDeviceDetails(android));
      default:
        break;
    }
    return details;
  }

  Map<String, Object?> _display() {
    final details = <String, Object?>{
      'brightness': _dispatcher.platformBrightness.name,
    };
    final view = _dispatcher.implicitView ?? _dispatcher.views.firstOrNull;
    if (view != null) {
      final ratio = view.devicePixelRatio;
      final size = view.physicalSize / ratio;
      details.addAll({
        'width': size.width.round(),
        'height': size.height.round(),
        'pixel_ratio': ratio,
        'orientation': size.width > size.height ? 'landscape' : 'portrait',
        'refresh_rate': view.display.refreshRate.round(),
      });
    }
    return details;
  }

  Map<String, Object?> _accessibility() {
    final features = _dispatcher.accessibilityFeatures;
    return {
      'text_scale': _dispatcher.textScaleFactor,
      'screen_reader': features.accessibleNavigation,
      'bold_text': features.boldText,
      'high_contrast': features.highContrast,
      'reduce_motion': features.disableAnimations || features.reduceMotion,
      'invert_colors': features.invertColors,
      'on_off_switch_labels': features.onOffSwitchLabels,
    };
  }

  Map<String, Object?> _locale() {
    final now = _clock();
    final offset = formatUtcOffset(now.timeZoneOffset);
    return {
      'locale': _dispatcher.locale.toLanguageTag(),
      'locales': [for (final l in _dispatcher.locales) l.toLanguageTag()],
      'time_zone': now.timeZoneName,
      'utc_offset': offset,
      'uses_24_hour_clock': _dispatcher.alwaysUse24HourFormat,
      // Local time as the device sees it (compare with `created_at`).
      'device_time': '${now.toIso8601String()}$offset',
    };
  }

  Future<Map<String, Object?>> _notifications() async {
    final details = <String, Object?>{};
    final settings =
        await _try(details, 'permission', _messaging.getNotificationSettings);
    if (settings != null) {
      details['permission'] = settings.authorizationStatus.name;
      if (_isIOS) {
        details.addAll({
          'alert': settings.alert.name,
          'badge': settings.badge.name,
          'sound': settings.sound.name,
          'lock_screen': settings.lockScreen.name,
          'notification_center': settings.notificationCenter.name,
        });
      }
    }
    final token = await _try(details, 'push_token', _messaging.getToken);
    details['push_token'] = token;
    return details;
  }

  Map<String, Object?> _account() {
    final user = _session.currentUser;
    final firebaseUser = _auth.currentUser;
    return {
      // Name and email aren't copied here: the report's user_snippet has
      // the name, and admins read the email from users/{uid}.
      'user_id': user?.id ?? firebaseUser?.uid,
      'is_admin': user?.isAdmin,
      'is_verified': user?.isVerified,
      'email_verified': firebaseUser?.emailVerified,
      'account_created': firebaseUser?.metadata.creationTime,
      'last_sign_in': firebaseUser?.metadata.lastSignInTime,
      'sign_in_providers': [
        for (final p in firebaseUser?.providerData ?? const <UserInfo>[])
          p.providerId,
      ],
    };
  }

  Map<String, Object?> _sessionDetails() {
    final now = _clock();
    return {
      'app_started_at': _log.startedAt,
      'minutes_since_start': now.difference(_log.startedAt).inMinutes,
      // Newest first.
      'recent_screens': [
        for (final s in _log.screens.reversed)
          {'location': s.location, 'at': s.at},
      ],
      'recent_errors': [
        for (final e in _log.errors.reversed)
          {
            'type': e.type,
            'message': e.message,
            'stack': e.stack,
            'at': e.at,
          },
      ],
    };
  }
}

/// iOS details: marketing model name ("iPhone 16 Pro") and its identifier
/// ("iPhone17,1"), OS, simulator or not, RAM and disk. Leaves out the
/// device's name and vendor identifier.
@visibleForTesting
Map<String, Object?> iosDeviceDetails(IosDeviceInfo info) => {
      'model': info.modelName,
      'model_id': info.utsname.machine,
      'os': info.systemName,
      'os_version': info.systemVersion,
      'is_physical_device': info.isPhysicalDevice,
      'is_ios_app_on_mac': info.isiOSAppOnMac,
      'ram_mb': info.physicalRamSize,
      'ram_available_mb': info.availableRamSize,
      'disk_free_mb': info.freeDiskSize ~/ _mb,
      'disk_total_mb': info.totalDiskSize ~/ _mb,
    };

/// Android details: make and model, OS version and API level, security
/// patch, build, CPU architectures, emulator or not, RAM and disk.
@visibleForTesting
Map<String, Object?> androidDeviceDetails(AndroidDeviceInfo info) => {
      'manufacturer': info.manufacturer,
      'brand': info.brand,
      'model': info.model,
      'device': info.device,
      'product': info.product,
      'hardware': info.hardware,
      'os': 'Android',
      'os_version': info.version.release,
      'sdk': info.version.sdkInt,
      'security_patch': info.version.securityPatch,
      'build': info.display,
      'abis': info.supportedAbis,
      'is_physical_device': info.isPhysicalDevice,
      'is_low_ram_device': info.isLowRamDevice,
      'ram_mb': info.physicalRamSize,
      'ram_available_mb': info.availableRamSize,
      'disk_free_mb': info.freeDiskSize ~/ _mb,
      'disk_total_mb': info.totalDiskSize ~/ _mb,
    };

/// "+05:30", "-04:00", "+00:00".
@visibleForTesting
String formatUtcOffset(Duration offset) {
  final sign = offset.isNegative ? '-' : '+';
  final minutes = offset.inMinutes.abs();
  String two(int n) => n.toString().padLeft(2, '0');
  return '$sign${two(minutes ~/ 60)}:${two(minutes % 60)}';
}

/// "Version 3.0.1 (12) · Google Pixel 8 · Android 15": what is known of
/// the app version, device model and OS.
@visibleForTesting
String summarize(Map<String, Map<String, Object?>> sections) {
  final app = sections[DiagnosticsSection.app] ?? const {};
  final device = sections[DiagnosticsSection.device] ?? const {};
  String? text(Map<String, Object?> map, String key) {
    final value = map[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  final version = text(app, 'version');
  final build = text(app, 'build_number');
  final maker = text(device, 'manufacturer');
  var model = text(device, 'model');
  if (maker != null &&
      model != null &&
      !model.toLowerCase().startsWith(maker.toLowerCase())) {
    model = '${maker[0].toUpperCase()}${maker.substring(1)} $model';
  }
  final os = text(device, 'os');
  final osVersion = text(device, 'os_version');
  return [
    if (version != null) 'Version $version${build == null ? '' : ' ($build)'}',
    if (model != null) model,
    if (os != null) osVersion == null ? os : '$os $osVersion',
  ].join(' · ');
}
