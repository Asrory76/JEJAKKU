import 'dart:io' show Platform, Process;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class GoogleMapsLauncher {
  static const MethodChannel _channel =
      MethodChannel('com.example.jejakku_demo/alert_monitor');

  static String buildWebUrl({
    required double lat,
    required double lng,
    bool navigate = false,
  }) {
    if (navigate) {
      return 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving';
    }
    return 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
  }

  static Future<bool> openLocation({
    required double lat,
    required double lng,
    String label = 'Lokasi Kendaraan',
    bool navigate = false,
  }) async {
    if (kIsWeb) return false;

    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final ok = await _channel
            .invokeMethod<bool>(
              'openGoogleMaps',
              <String, dynamic>{
                'lat': lat,
                'lng': lng,
                'label': label,
                'navigate': navigate,
              },
            )
            .timeout(const Duration(seconds: 2));
        return ok == true;
      } catch (e) {
        debugPrint('GoogleMapsLauncher Android error: $e');
        return false;
      }
    }

    final url = buildWebUrl(lat: lat, lng: lng, navigate: navigate);
    try {
      if (Platform.isWindows) {
        await Process.run('rundll32', <String>['url.dll,FileProtocolHandler', url]);
        return true;
      } else if (Platform.isMacOS) {
        await Process.run('open', <String>[url]);
        return true;
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', <String>[url]);
        return true;
      }
    } catch (e) {
      debugPrint('GoogleMapsLauncher desktop error: $e');
    }
    return false;
  }
}
