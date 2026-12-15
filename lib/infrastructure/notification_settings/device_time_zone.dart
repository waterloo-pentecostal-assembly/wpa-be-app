import 'package:flutter_timezone/flutter_timezone.dart';

import '../../domain/common/exceptions.dart';
import '../../domain/notification_settings/interfaces.dart';

/// The device's IANA time zone from the platform (`flutter_timezone`).
class DeviceTimeZone implements IDeviceTimeZone {
  const DeviceTimeZone();

  @override
  Future<String?> current() async {
    try {
      final id = (await FlutterTimezone.getLocalTimezone()).identifier;
      return id.isEmpty ? null : id;
    } catch (e, stackTrace) {
      reportError(e, stackTrace);
      return null;
    }
  }
}
