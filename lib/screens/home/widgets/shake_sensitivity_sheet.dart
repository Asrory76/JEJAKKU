import 'dart:async';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../models/vehicle_model.dart';
import '../../../services/api_service.dart';
import '../../../services/background_alert_service.dart';

Future<void> showShakeSensitivitySheet(
  BuildContext context, {
  VehicleModel? vehicle,
  VoidCallback? onUpdated,
}) async {
  final settings = await BackgroundAlertService.getSettings();
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: _ShakeSensitivitySheetContent(
            parentContext: context,
            initialSettings: settings,
            vehicle: vehicle,
            onUpdated: onUpdated,
          ),
        ),
      );
    },
  );
}

class _ShakeSensitivitySheetContent extends StatefulWidget {
  final BuildContext parentContext;
  final Map<String, dynamic> initialSettings;
  final VehicleModel? vehicle;
  final VoidCallback? onUpdated;

  const _ShakeSensitivitySheetContent({
    required this.parentContext,
    required this.initialSettings,
    required this.vehicle,
    required this.onUpdated,
  });

  @override
  State<_ShakeSensitivitySheetContent> createState() =>
      _ShakeSensitivitySheetContentState();
}

class _ShakeSensitivitySheetContentState
    extends State<_ShakeSensitivitySheetContent> {
  static const List<Map<String, dynamic>> _presets = <Map<String, dynamic>>[
    {'label': 'Sangat Sensitif', 'sub': '1.14 G • 8°', 'g': 1.14, 'tilt': 8.0},
    {'label': 'Sensitif', 'sub': '1.20 G • 12°', 'g': 1.20, 'tilt': 12.0},
    {'label': 'Normal', 'sub': '1.28 G • 18°', 'g': 1.28, 'tilt': 18.0},
    {'label': 'Tahan Getar', 'sub': '1.65 G • 30°', 'g': 1.65, 'tilt': 30.0},
  ];

  late bool _shakeEnabled;
  late double _thresholdG;
  late double _tiltDeg;
  late double _zeroTiltDeg;
  late bool _shakeBuzzerEnabled;
  late bool _notifGranted;

  late bool _liveIsOnline;
  late bool _liveMpuOk;
  late bool _liveCrashAlert;
  late double _liveImpactG;
  late double _liveTiltDeg;
  late double _liveSpeedKmh;
  bool _wasLiveTriggered = false;
  bool _isPollingTelemetry = false;
  Timer? _livePollTimer;

  @override
  void initState() {
    super.initState();
    final s = widget.initialSettings;
    _shakeEnabled = s['shakeEnabled'] != false;
    _thresholdG =
        ((s['shakeThresholdG'] as num?)?.toDouble() ?? 1.28).clamp(1.10, 2.50);
    _tiltDeg =
        ((s['shakeTiltDeg'] as num?)?.toDouble() ?? 18.0).clamp(5.0, 45.0);
    _zeroTiltDeg =
        ((s['zeroTiltOffsetDeg'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 90.0);
    _shakeBuzzerEnabled = s['shakeBuzzerEnabled'] != false;
    _notifGranted = s['notificationGranted'] != false;

    final v = widget.vehicle;
    _liveIsOnline =
        (v?.telemetry?['isOnline'] == true) || (v?.isGpsOnline == true);
    _liveMpuOk = v?.mpuOk == true;
    _liveCrashAlert = v?.crashAlert == true;
    _liveImpactG = v?.impactG ?? 0.0;
    _liveTiltDeg = v?.tiltDeg ?? 0.0;
    _liveSpeedKmh = v?.speedKmh ?? 0.0;
    _wasLiveTriggered = _evaluateLiveNow();

    if (!ApiService.useLocalDatabase && v?.id != null) {
      _pollLiveSensor();
      _livePollTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _pollLiveSensor(),
      );
    }
  }

  @override
  void dispose() {
    _livePollTimer?.cancel();
    super.dispose();
  }

  bool get _hasLiveSensor =>
      _liveIsOnline &&
      (_liveMpuOk || _liveImpactG >= 0.05 || _liveTiltDeg > 0.0);

  bool _evaluateLiveNow() {
    return BackgroundAlertService.evaluateShake(
      isOnline: _liveIsOnline,
      crashAlert: _liveCrashAlert,
      impactG: _liveImpactG,
      tiltDeg: _liveTiltDeg,
      speedKmh: _liveSpeedKmh,
      mpuOk: _liveMpuOk,
      useLatch: false,
    );
  }

  Future<void> _pollLiveSensor() async {
    final vid = widget.vehicle?.id;
    if (vid == null || _isPollingTelemetry || ApiService.useLocalDatabase) {
      return;
    }
    _isPollingTelemetry = true;
    try {
      final bundle = await ApiService.getTrackingBundle(vid, limit: 1);
      if (!mounted || bundle == null) return;
      final tel =
          (bundle['telemetry'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      if (tel.isEmpty) return;

      setState(() {
        _liveIsOnline = tel['isOnline'] == true;
        _liveMpuOk = tel['mpuOk'] == true;
        _liveCrashAlert = tel['crashAlert'] == true;
        _liveImpactG = (tel['impactG'] as num?)?.toDouble() ?? _liveImpactG;
        _liveTiltDeg = (tel['tiltDeg'] as num?)?.toDouble() ?? _liveTiltDeg;
        _liveSpeedKmh = (tel['speedKmh'] as num?)?.toDouble() ?? 0.0;
      });

      final bool nowTriggered = _evaluateLiveNow();
      if (nowTriggered && !_wasLiveTriggered && !_liveCrashAlert) {
        BackgroundAlertService.maybeTriggerHardwareBeep(
          vehicleId: vid,
          sendBeep: ApiService.findBike,
        );
      }
      _wasLiveTriggered = nowTriggered;
    } catch (_) {
    } finally {
      _isPollingTelemetry = false;
    }
  }

  Future<void> _applyAndSync({
    bool? enabled,
    double? newG,
    double? newTilt,
    double? newZeroTilt,
    bool? buzzerEnabled,
  }) async {
    final bool targetEnabled = enabled ?? _shakeEnabled;
    final double targetG = newG ?? _thresholdG;
    final double targetTilt = newTilt ?? _tiltDeg;
    final double targetZero = newZeroTilt ?? _zeroTiltDeg;
    final bool targetBuzzer = buzzerEnabled ?? _shakeBuzzerEnabled;

    await BackgroundAlertService.syncConfig(
      baseUrl: ApiService.baseUrl,
      token: ApiService.token,
      shakeEnabled: targetEnabled,
      shakeThresholdG: targetG,
      shakeTiltDeg: targetTilt,
      zeroTiltOffsetDeg: targetZero,
      shakeBuzzerEnabled: targetBuzzer,
    );

    final vid = widget.vehicle?.id;
    if (vid != null) {
      await ApiService.setShakeSensitivity(
        vid,
        thresholdG: targetG,
        tiltDeg: targetTilt,
        zeroTiltDeg: targetZero,
      );
    }

    final bool nowTriggered = _evaluateLiveNow();
    if (nowTriggered && !_wasLiveTriggered && !_liveCrashAlert) {
      BackgroundAlertService.maybeTriggerHardwareBeep(
        vehicleId: vid,
        sendBeep: ApiService.findBike,
      );
    }
    _wasLiveTriggered = nowTriggered;
    widget.onUpdated?.call();
  }

  @override
  Widget build(BuildContext context) {
    final String levelName =
        BackgroundAlertService.sensitivityLabel(_thresholdG, _tiltDeg);
    final double effectiveTilt =
        BackgroundAlertService.effectiveTiltDeg(_liveTiltDeg, _zeroTiltDeg);
    final bool isLiveTriggered = _hasLiveSensor && _evaluateLiveNow();
    final String triggerReason = isLiveTriggered
        ? BackgroundAlertService.describeTrigger(
            impactG: _liveImpactG,
            tiltDeg: _liveTiltDeg,
            speedKmh: _liveSpeedKmh,
          )
        : (_hasLiveSensor
            ? 'G-Force ${_liveImpactG.toStringAsFixed(2)} / ${_thresholdG.toStringAsFixed(2)} G • Miring ${effectiveTilt.toStringAsFixed(1)}° / ${_tiltDeg.toStringAsFixed(0)}°'
            : 'Menunggu paket telemetri sensor MPU6050 dari ESP32');

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppRadii.xl),
          topRight: Radius.circular(AppRadii.xl),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD2DCE2),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isLiveTriggered
                        ? AppColors.dangerLight
                        : AppColors.warningLight,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Icon(
                    Icons.vibration_rounded,
                    color:
                        isLiveTriggered ? AppColors.danger : AppColors.warning,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sensitivitas Guncangan & Kemiringan',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Uji langsung ambang G-Force, sudut miring, dan buzzer GPS',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Status Uji Sensor Live terhadap Ambang Aktif
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: !_shakeEnabled
                    ? AppColors.background
                    : (isLiveTriggered
                        ? AppColors.warningLight
                        : (_hasLiveSensor
                            ? AppColors.successLight
                            : AppColors.primaryLight)),
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(
                  color: !_shakeEnabled
                      ? const Color(0xFFD2DCE2)
                      : (isLiveTriggered
                          ? AppColors.warning
                          : (_hasLiveSensor
                              ? AppColors.success
                              : AppColors.primary.withValues(alpha: 0.25))),
                  width: isLiveTriggered ? 1.5 : 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        !_shakeEnabled
                            ? Icons.notifications_off_outlined
                            : (isLiveTriggered
                                ? Icons.warning_amber_rounded
                                : (_hasLiveSensor
                                    ? Icons.check_circle_rounded
                                    : Icons.sensors_rounded)),
                        size: 18,
                        color: !_shakeEnabled
                            ? AppColors.textSecondary
                            : (isLiveTriggered
                                ? AppColors.warning
                                : (_hasLiveSensor
                                    ? AppColors.success
                                    : AppColors.primaryDark)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          !_shakeEnabled
                              ? 'DETEKSI GUNCANGAN NONAKTIF'
                              : (isLiveTriggered
                                  ? 'STATUS SENSOR: TERPICU (MELEWATI AMBANG)'
                                  : (_hasLiveSensor
                                      ? 'STATUS SENSOR: AMAN (DI BAWAH AMBANG)'
                                      : 'STATUS SENSOR: SIAGA SERVER')),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: !_shakeEnabled
                                ? AppColors.textSecondary
                                : (isLiveTriggered
                                    ? AppColors.warning
                                    : (_hasLiveSensor
                                        ? AppColors.success
                                        : AppColors.primaryDark)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    triggerReason,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Level: $levelName (${_thresholdG.toStringAsFixed(2)} G • ${_tiltDeg.toStringAsFixed(0)}°)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _hasLiveSensor
                              ? 'Mentah: ${_liveImpactG.toStringAsFixed(2)} G • ${_liveTiltDeg.toStringAsFixed(1)}°'
                              : 'Mode Siaga',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Saklar Aktif/Nonaktif Notifikasi Luar APK
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.15),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Siaga Notifikasi Luar APK',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Tampil di Layar Kunci & Pop-up Layar Utama',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _shakeEnabled,
                        activeTrackColor: AppColors.primary,
                        onChanged: (val) async {
                          setState(() => _shakeEnabled = val);
                          BackgroundAlertService.previewThresholds(
                            shakeEnabled: val,
                          );
                          await _applyAndSync(enabled: val);
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bunyikan Buzzer GPS Saat Guncangan',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Kirim perintah 3x beep ke ESP32 saat ambang terlewati',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _shakeBuzzerEnabled,
                        activeTrackColor: AppColors.primary,
                        onChanged: (val) async {
                          setState(() => _shakeBuzzerEnabled = val);
                          BackgroundAlertService.previewThresholds(
                            shakeBuzzerEnabled: val,
                          );
                          await _applyAndSync(buzzerEnabled: val);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (!_notifGranted) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 44),
                  ),
                  onPressed: () async {
                    await BackgroundAlertService
                        .requestNotificationPermission();
                    final refreshed =
                        await BackgroundAlertService.getSettings();
                    if (mounted) {
                      setState(() {
                        _notifGranted =
                            refreshed['notificationGranted'] != false;
                      });
                    }
                  },
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                  ),
                  label: const Text('Izinkan Notifikasi Sistem Android'),
                ),
              ),
            ],

            const SizedBox(height: 14),
            const Text(
              'Pilihan Cepat Sensitivitas',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),

            for (int row = 0; row < 2; row++) ...[
              if (row > 0) const SizedBox(height: 8),
              Row(
                children: [
                  for (int col = 0; col < 2; col++) ...[
                    if (col > 0) const SizedBox(width: 8),
                    Expanded(
                      child: Builder(
                        builder: (_) {
                          final opt = _presets[row * 2 + col];
                          final double pG = opt['g'] as double;
                          final double pTilt = opt['tilt'] as double;
                          final bool isSelected =
                              (_thresholdG - pG).abs() < 0.025 &&
                                  (_tiltDeg - pTilt).abs() < 1.5;
                          return InkWell(
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            onTap: () async {
                              setState(() {
                                _thresholdG = pG;
                                _tiltDeg = pTilt;
                              });
                              BackgroundAlertService.previewThresholds(
                                shakeThresholdG: pG,
                                shakeTiltDeg: pTilt,
                              );
                              await _applyAndSync(
                                newG: pG,
                                newTilt: pTilt,
                              );
                            },
                            child: Container(
                              constraints: const BoxConstraints(
                                minHeight: 48,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.background,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.md),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : const Color(0xFFD2DCE2),
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    opt['label'] as String,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    opt['sub'] as String,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ],

            const SizedBox(height: 14),

            // Slider Kustom G-Force
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'Ambang Guncangan (G-Force)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${_thresholdG.toStringAsFixed(2)} G',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            const Text(
              'Makin kecil angka G, makin peka terhadap ketukan atau getaran (diam normal sekitar 1.00 sampai 1.06 G).',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primary,
                thumbColor: AppColors.primaryDark,
                overlayShape:
                    const RoundSliderOverlayShape(overlayRadius: 22),
              ),
              child: Slider(
                value: _thresholdG,
                min: 1.10,
                max: 2.50,
                divisions: 70,
                label: '${_thresholdG.toStringAsFixed(2)} G',
                onChanged: (val) {
                  final clean = double.parse(val.toStringAsFixed(2));
                  setState(() => _thresholdG = clean);
                  BackgroundAlertService.previewThresholds(
                    shakeThresholdG: clean,
                  );
                },
                onChangeEnd: (val) async {
                  final clean = double.parse(val.toStringAsFixed(2));
                  await _applyAndSync(newG: clean);
                },
              ),
            ),

            // Slider Kustom Perubahan Sudut Kemiringan
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'Ambang Perubahan Sudut Miring',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${_tiltDeg.toStringAsFixed(0)}°',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              'Memicu peringatan saat kemiringan berubah >= ${_tiltDeg.toStringAsFixed(0)}° dari titik nol parkir (${_zeroTiltDeg.toStringAsFixed(1)}°).',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primary,
                thumbColor: AppColors.primaryDark,
                overlayShape:
                    const RoundSliderOverlayShape(overlayRadius: 22),
              ),
              child: Slider(
                value: _tiltDeg,
                min: 5.0,
                max: 45.0,
                divisions: 40,
                label: '${_tiltDeg.toStringAsFixed(0)}°',
                onChanged: (val) {
                  final clean = val.roundToDouble();
                  setState(() => _tiltDeg = clean);
                  BackgroundAlertService.previewThresholds(
                    shakeTiltDeg: clean,
                  );
                },
                onChangeEnd: (val) async {
                  final clean = val.roundToDouble();
                  await _applyAndSync(newTilt: clean);
                },
              ),
            ),

            // Baris Kalibrasi Titik Nol Sudut Diam (agar parkir standar samping tetap akurat)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      side: const BorderSide(color: AppColors.primary),
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                    ),
                    onPressed: () async {
                      final double targetZero = _hasLiveSensor
                          ? double.parse(_liveTiltDeg.toStringAsFixed(1))
                          : 0.0;
                      setState(() => _zeroTiltDeg = targetZero);
                      BackgroundAlertService.previewThresholds(
                        zeroTiltOffsetDeg: targetZero,
                      );
                      await _applyAndSync(newZeroTilt: targetZero);
                      if (widget.parentContext.mounted) {
                        ScaffoldMessenger.of(widget.parentContext)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                'Sudut diam dikalibrasi ke ${targetZero.toStringAsFixed(1)}° sebagai titik 0°.',
                              ),
                              backgroundColor: AppColors.primary,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                      }
                    },
                    icon: const Icon(Icons.compass_calibration_rounded, size: 17),
                    label: Text(
                      _hasLiveSensor
                          ? 'Kalibrasi Sudut Diam (${_liveTiltDeg.toStringAsFixed(1)}°)'
                          : 'Kalibrasi Sudut Diam (0°)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                if (_zeroTiltDeg >= 0.1) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: Color(0xFFD2DCE2)),
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                    ),
                    onPressed: () async {
                      setState(() => _zeroTiltDeg = 0.0);
                      BackgroundAlertService.previewThresholds(
                        zeroTiltOffsetDeg: 0.0,
                      );
                      await _applyAndSync(newZeroTilt: 0.0);
                    },
                    child: const Text(
                      'Reset 0°',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await _applyAndSync();
                  await BackgroundAlertService.simulateShakeOutsideApp(
                    delaySeconds: 5,
                    vehicleName:
                        widget.vehicle?.name ?? 'Honda Vario 160 (ESP32)',
                    vehiclePlate: widget.vehicle?.plate ?? 'AB 1234 XY',
                  );
                  if (context.mounted) Navigator.pop(context);
                  if (widget.parentContext.mounted) {
                    ScaffoldMessenger.of(widget.parentContext)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Keluar ke Layar Utama atau Kunci Layar HP sekarang! Notifikasi guncangan GPS akan muncul dalam 5 detik.',
                          ),
                          backgroundColor: AppColors.warning,
                          duration: Duration(seconds: 4),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  }
                },
                icon: const Icon(
                  Icons.screen_lock_portrait_rounded,
                  size: 18,
                ),
                label: const Text(
                  'Tes Notif Layar Kunci & Utama (5 Detik)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warning,
                  side: const BorderSide(color: AppColors.warning),
                  minimumSize: const Size(44, 46),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(44, 46),
                ),
                onPressed: () async {
                  await _applyAndSync();
                  if (context.mounted) Navigator.pop(context);
                  if (widget.parentContext.mounted) {
                    ScaffoldMessenger.of(widget.parentContext)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Sensitivitas guncangan disimpan: $levelName (${_thresholdG.toStringAsFixed(2)} G • ${_tiltDeg.toStringAsFixed(0)}°)',
                          ),
                          backgroundColor: AppColors.primary,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  }
                },
                child: const Text(
                  'Selesai',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
