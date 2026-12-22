import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BackgroundAlertService {
  static const MethodChannel _channel =
      MethodChannel('com.example.jejakku_demo/alert_monitor');
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _keyEnabled = 'jejakku_shake_enabled';
  static const String _keyThresholdG = 'jejakku_shake_threshold_g';
  static const String _keyTiltDeg = 'jejakku_shake_tilt_deg';
  static const String _keyZeroTiltDeg = 'jejakku_shake_zero_tilt_deg';
  static const String _keyShakeBuzzer = 'jejakku_shake_buzzer_enabled';

  static bool currentShakeEnabled = true;
  static double currentThresholdG = 1.28;
  static double currentTiltDeg = 18.0;
  static double currentZeroTiltDeg = 0.0;
  static bool currentShakeBuzzerEnabled = true;
  static bool _loadedFromDisk = false;

  static double _baselineG = 1.05;
  static DateTime? _lastBaselineSampleAt;
  static DateTime? _latchedUntil;
  static DateTime? _lastBeepAt;

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static bool get _isAndroidNative =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static String sensitivityLabel(double g, [double? tilt]) {
    final double t = tilt ?? currentTiltDeg;
    if (g <= 1.15 || t <= 9.0) return 'Sangat Sensitif';
    if (g <= 1.23 || t <= 14.0) return 'Sensitif';
    if (g <= 1.42 && t <= 23.0) return 'Normal';
    return 'Tahan Getar';
  }

  static double effectiveTiltDeg(double rawTiltDeg, [double? zeroOffset]) {
    final double offset = zeroOffset ?? currentZeroTiltDeg;
    return (rawTiltDeg - offset).abs();
  }

  static void clearShakeLatch() {
    _latchedUntil = null;
  }

  static bool evaluateShake({
    required bool isOnline,
    required bool crashAlert,
    required double impactG,
    required double tiltDeg,
    required double speedKmh,
    bool mpuOk = true,
    bool serverShakeFlag = false,
    bool useLatch = true,
  }) {
    if (!currentShakeEnabled || crashAlert) return false;

    final bool hasLiveSensor =
        isOnline && (mpuOk || impactG >= 0.05 || tiltDeg > 0.0);
    if (!hasLiveSensor) {
      return serverShakeFlag;
    }

    final DateTime now = DateTime.now();
    final double effectiveTilt = effectiveTiltDeg(tiltDeg);
    final double reqDeltaG =
        (currentThresholdG - _baselineG).clamp(0.06, 1.50);

    bool rawTriggered;
    if (speedKmh < 8.0) {
      final bool gTriggered = impactG >= currentThresholdG ||
          (impactG >= 0.05 && (_baselineG - impactG) >= reqDeltaG);
      final bool tiltTriggered = effectiveTilt >= currentTiltDeg;
      rawTriggered = gTriggered || tiltTriggered;

      if (!rawTriggered &&
          useLatch &&
          impactG >= 0.88 &&
          impactG <= 1.14 &&
          (_lastBaselineSampleAt == null ||
              now.difference(_lastBaselineSampleAt!).inMilliseconds >= 900)) {
        _baselineG = (_baselineG * 0.85) + (impactG * 0.15);
        _lastBaselineSampleAt = now;
      }
    } else {
      final bool gTriggered = impactG >= (currentThresholdG + 0.40);
      final bool tiltTriggered = effectiveTilt >= (currentTiltDeg + 12.0);
      rawTriggered = gTriggered || tiltTriggered;
    }

    if (rawTriggered) {
      if (useLatch) {
        _latchedUntil = now.add(const Duration(seconds: 6));
      }
      return true;
    }

    if (useLatch && _latchedUntil != null && now.isBefore(_latchedUntil!)) {
      return true;
    }

    return false;
  }

  static String describeTrigger({
    required double impactG,
    required double tiltDeg,
    double speedKmh = 0.0,
  }) {
    final double effectiveTilt = effectiveTiltDeg(tiltDeg);
    final double gLimit =
        speedKmh < 8.0 ? currentThresholdG : (currentThresholdG + 0.40);
    final double tiltLimit =
        speedKmh < 8.0 ? currentTiltDeg : (currentTiltDeg + 12.0);
    final double reqDeltaG =
        (currentThresholdG - _baselineG).clamp(0.06, 1.50);

    final bool gHit = impactG >= gLimit ||
        (speedKmh < 8.0 &&
            impactG >= 0.05 &&
            (_baselineG - impactG) >= reqDeltaG);
    final bool tiltHit = effectiveTilt >= tiltLimit;

    if (gHit && tiltHit) {
      return 'G-Force ${impactG.toStringAsFixed(2)} G (>= ${gLimit.toStringAsFixed(2)} G) & Miring ${effectiveTilt.toStringAsFixed(1)}° (>= ${tiltLimit.toStringAsFixed(0)}°)';
    }
    if (gHit) {
      return 'G-Force ${impactG.toStringAsFixed(2)} G melewati ambang ${gLimit.toStringAsFixed(2)} G';
    }
    if (tiltHit) {
      return 'Sudut miring ${effectiveTilt.toStringAsFixed(1)}° melewati ambang ${tiltLimit.toStringAsFixed(0)}°';
    }
    return 'Guncangan baru saja terdeteksi (${impactG.toStringAsFixed(2)} G • Miring ${effectiveTilt.toStringAsFixed(1)}°)';
  }

  static Future<bool> maybeTriggerHardwareBeep({
    required int? vehicleId,
    required Future<bool> Function(int id) sendBeep,
  }) async {
    if (!currentShakeEnabled ||
        !currentShakeBuzzerEnabled ||
        vehicleId == null) {
      return false;
    }
    final DateTime now = DateTime.now();
    if (_lastBeepAt != null &&
        now.difference(_lastBeepAt!).inMilliseconds < 10000) {
      return false;
    }
    _lastBeepAt = now;
    try {
      return await sendBeep(vehicleId);
    } catch (_) {
      return false;
    }
  }

  static void previewThresholds({
    bool? shakeEnabled,
    double? shakeThresholdG,
    double? shakeTiltDeg,
    double? zeroTiltOffsetDeg,
    bool? shakeBuzzerEnabled,
  }) {
    bool changed = false;
    if (shakeEnabled != null && shakeEnabled != currentShakeEnabled) {
      currentShakeEnabled = shakeEnabled;
      changed = true;
    }
    if (shakeThresholdG != null) {
      final clampedG = shakeThresholdG.clamp(1.10, 2.50);
      if ((clampedG - currentThresholdG).abs() > 0.001) {
        currentThresholdG = clampedG;
        changed = true;
      }
    }
    if (shakeTiltDeg != null) {
      final clampedTilt = shakeTiltDeg.clamp(5.0, 45.0);
      if ((clampedTilt - currentTiltDeg).abs() > 0.05) {
        currentTiltDeg = clampedTilt;
        changed = true;
      }
    }
    if (zeroTiltOffsetDeg != null) {
      final clampedZero = zeroTiltOffsetDeg.clamp(0.0, 90.0);
      if ((clampedZero - currentZeroTiltDeg).abs() > 0.05) {
        currentZeroTiltDeg = clampedZero;
        changed = true;
      }
    }
    if (shakeBuzzerEnabled != null &&
        shakeBuzzerEnabled != currentShakeBuzzerEnabled) {
      currentShakeBuzzerEnabled = shakeBuzzerEnabled;
      changed = true;
    }
    if (changed) {
      _latchedUntil = null;
      revision.value++;
    }
  }

  static Future<void> loadSavedSettings() async {
    if (_loadedFromDisk) return;
    _loadedFromDisk = true;
    try {
      final enStr = await _storage
          .read(key: _keyEnabled)
          .timeout(const Duration(milliseconds: 600));
      final gStr = await _storage
          .read(key: _keyThresholdG)
          .timeout(const Duration(milliseconds: 600));
      final tiltStr = await _storage
          .read(key: _keyTiltDeg)
          .timeout(const Duration(milliseconds: 600));
      final zeroStr = await _storage
          .read(key: _keyZeroTiltDeg)
          .timeout(const Duration(milliseconds: 600));
      final buzStr = await _storage
          .read(key: _keyShakeBuzzer)
          .timeout(const Duration(milliseconds: 600));

      if (enStr != null) {
        currentShakeEnabled = enStr != 'false';
      }
      final parsedG = gStr != null ? double.tryParse(gStr) : null;
      if (parsedG != null) {
        currentThresholdG = parsedG.clamp(1.10, 2.50);
      }
      final parsedTilt = tiltStr != null ? double.tryParse(tiltStr) : null;
      if (parsedTilt != null) {
        currentTiltDeg = parsedTilt.clamp(5.0, 45.0);
      }
      final parsedZero = zeroStr != null ? double.tryParse(zeroStr) : null;
      if (parsedZero != null) {
        currentZeroTiltDeg = parsedZero.clamp(0.0, 90.0);
      }
      if (buzStr != null) {
        currentShakeBuzzerEnabled = buzStr != 'false';
      }
      revision.value++;
    } catch (_) {
      // Gunakan nilai memori saat penyimpanan platform tidak tersedia (misal unit test)
    }
  }

  static Future<void> _persistSettings() async {
    try {
      await _storage
          .write(
            key: _keyEnabled,
            value: currentShakeEnabled ? 'true' : 'false',
          )
          .timeout(const Duration(milliseconds: 600));
      await _storage
          .write(
            key: _keyThresholdG,
            value: currentThresholdG.toStringAsFixed(2),
          )
          .timeout(const Duration(milliseconds: 600));
      await _storage
          .write(
            key: _keyTiltDeg,
            value: currentTiltDeg.toStringAsFixed(1),
          )
          .timeout(const Duration(milliseconds: 600));
      await _storage
          .write(
            key: _keyZeroTiltDeg,
            value: currentZeroTiltDeg.toStringAsFixed(1),
          )
          .timeout(const Duration(milliseconds: 600));
      await _storage
          .write(
            key: _keyShakeBuzzer,
            value: currentShakeBuzzerEnabled ? 'true' : 'false',
          )
          .timeout(const Duration(milliseconds: 600));
    } catch (_) {}
  }

  static Future<void> syncConfig({
    String? baseUrl,
    String? token,
    bool? shakeEnabled,
    double? shakeThresholdG,
    double? shakeTiltDeg,
    double? zeroTiltOffsetDeg,
    bool? shakeBuzzerEnabled,
  }) async {
    await loadSavedSettings();

    bool changed = false;
    if (shakeEnabled != null && shakeEnabled != currentShakeEnabled) {
      currentShakeEnabled = shakeEnabled;
      changed = true;
    }
    if (shakeThresholdG != null) {
      final clampedG = shakeThresholdG.clamp(1.10, 2.50);
      if ((clampedG - currentThresholdG).abs() > 0.001) {
        currentThresholdG = clampedG;
        changed = true;
      }
    }
    if (shakeTiltDeg != null) {
      final clampedTilt = shakeTiltDeg.clamp(5.0, 45.0);
      if ((clampedTilt - currentTiltDeg).abs() > 0.05) {
        currentTiltDeg = clampedTilt;
        changed = true;
      }
    }
    if (zeroTiltOffsetDeg != null) {
      final clampedZero = zeroTiltOffsetDeg.clamp(0.0, 90.0);
      if ((clampedZero - currentZeroTiltDeg).abs() > 0.05) {
        currentZeroTiltDeg = clampedZero;
        changed = true;
      }
    }
    if (shakeBuzzerEnabled != null &&
        shakeBuzzerEnabled != currentShakeBuzzerEnabled) {
      currentShakeBuzzerEnabled = shakeBuzzerEnabled;
      changed = true;
    }

    if (changed) {
      _latchedUntil = null;
      revision.value++;
      await _persistSettings();
    }

    if (!_isAndroidNative) return;
    try {
      final args = <String, dynamic>{
        'token': token,
        'shakeEnabled': currentShakeEnabled,
        'shakeThresholdG': currentThresholdG,
        'shakeTiltDeg': currentTiltDeg,
        'zeroTiltOffsetDeg': currentZeroTiltDeg,
        'shakeBuzzerEnabled': currentShakeBuzzerEnabled,
      };
      if (baseUrl != null) args['baseUrl'] = baseUrl;
      await _channel
          .invokeMethod<bool>('syncConfig', args)
          .timeout(const Duration(milliseconds: 800));
    } catch (e) {
      debugPrint('BackgroundAlertService.syncConfig error: $e');
    }
  }

  static Future<Map<String, dynamic>> getSettings() async {
    await loadSavedSettings();
    bool notifGranted = true;

    if (_isAndroidNative) {
      try {
        final res = await _channel
            .invokeMapMethod<String, dynamic>('getSettings')
            .timeout(const Duration(milliseconds: 800));
        if (res != null) {
          notifGranted = res['notificationGranted'] != false;
          if (!_loadedFromDisk) {
            currentShakeEnabled = res['shakeEnabled'] != false;
            currentThresholdG =
                ((res['shakeThresholdG'] as num?)?.toDouble() ?? 1.28)
                    .clamp(1.10, 2.50);
            currentTiltDeg =
                ((res['shakeTiltDeg'] as num?)?.toDouble() ?? 18.0)
                    .clamp(5.0, 45.0);
            currentZeroTiltDeg =
                ((res['zeroTiltOffsetDeg'] as num?)?.toDouble() ?? 0.0)
                    .clamp(0.0, 90.0);
            currentShakeBuzzerEnabled = res['shakeBuzzerEnabled'] != false;
          }
        }
      } catch (e) {
        debugPrint('BackgroundAlertService.getSettings error: $e');
      }
    }

    return {
      'shakeEnabled': currentShakeEnabled,
      'shakeThresholdG': currentThresholdG,
      'shakeTiltDeg': currentTiltDeg,
      'zeroTiltOffsetDeg': currentZeroTiltDeg,
      'shakeBuzzerEnabled': currentShakeBuzzerEnabled,
      'notificationGranted': notifGranted,
    };
  }

  static Future<bool> simulateShakeOutsideApp({
    int delaySeconds = 5,
    String? vehicleName,
    String? vehiclePlate,
    double? impactG,
    double? tiltDeg,
  }) async {
    if (!_isAndroidNative) return false;
    try {
      final payload = <String, dynamic>{
        'delayMs': delaySeconds * 1000,
        'impactG': impactG ?? (currentThresholdG + 0.35).clamp(1.20, 2.80),
        'tiltDeg': tiltDeg ?? (currentTiltDeg + 6.0).clamp(10.0, 45.0),
      };
      if (vehicleName != null && vehicleName.isNotEmpty) {
        payload['vehicleName'] = vehicleName;
      }
      if (vehiclePlate != null) {
        payload['vehiclePlate'] = vehiclePlate;
      }
      final ok = await _channel.invokeMethod<bool>(
        'simulateShakeOutsideApp',
        payload,
      );
      return ok == true;
    } catch (e) {
      debugPrint('BackgroundAlertService.simulateShakeOutsideApp error: $e');
      return false;
    }
  }

  static Future<bool> simulateMoveOutsideApp({
    int delaySeconds = 5,
    String? vehicleName,
    String? vehiclePlate,
    double distanceM = 42.0,
  }) async {
    if (!_isAndroidNative) return false;
    try {
      final payload = <String, dynamic>{
        'delayMs': delaySeconds * 1000,
        'distanceM': distanceM,
      };
      if (vehicleName != null && vehicleName.isNotEmpty) {
        payload['vehicleName'] = vehicleName;
      }
      if (vehiclePlate != null) {
        payload['vehiclePlate'] = vehiclePlate;
      }
      final ok = await _channel.invokeMethod<bool>(
        'simulateMoveOutsideApp',
        payload,
      );
      return ok == true;
    } catch (e) {
      debugPrint('BackgroundAlertService.simulateMoveOutsideApp error: $e');
      return false;
    }
  }

  static Future<void> requestNotificationPermission() async {
    if (!_isAndroidNative) return;
    try {
      await _channel.invokeMethod<bool>('requestNotificationPermission');
    } catch (e) {
      debugPrint(
        'BackgroundAlertService.requestNotificationPermission error: $e',
      );
    }
  }
}
