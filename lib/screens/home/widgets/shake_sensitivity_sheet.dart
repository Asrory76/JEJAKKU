import 'dart:async';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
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
            : 'Menunggu data sensor guncangan dari perangkat');

    final Color statusSurfaceColor = !_shakeEnabled
        ? AppColors.canvasSoft
        : (isLiveTriggered
            ? AppColors.warningSoft
            : (_hasLiveSensor ? AppColors.successSoft : AppColors.canvasSoft));
    final Color statusBorderColor = !_shakeEnabled
        ? AppColors.surfacePressed
        : (isLiveTriggered
            ? AppColors.warning
            : (_hasLiveSensor ? AppColors.success : AppColors.surfacePressed));
    final Color statusAccentColor = !_shakeEnabled
        ? AppColors.ink
        : (isLiveTriggered
            ? AppColors.warning
            : (_hasLiveSensor ? AppColors.success : AppColors.ink));

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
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
                  color: AppColors.surfacePressed,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isLiveTriggered
                        ? AppColors.errorSoft
                        : AppColors.canvasSoft,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Icon(
                    Icons.vibration_rounded,
                    color: isLiveTriggered ? AppColors.error : AppColors.ink,
                    size: 26,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sensitivitas Guncangan & Kemiringan',
                        style: AppTypography.displaySm,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Uji langsung ambang G-Force, sudut miring, dan buzzer GPS',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1, color: AppColors.surfacePressed),
            const SizedBox(height: AppSpacing.md),

            // Status Uji Sensor Live terhadap Ambang Aktif
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: statusSurfaceColor,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(
                  color: statusBorderColor,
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
                        color: statusAccentColor,
                      ),
                      const SizedBox(width: AppSpacing.sm),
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
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: statusAccentColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    triggerReason,
                    style: AppTypography.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Level: $levelName (${_thresholdG.toStringAsFixed(2)} G • ${_tiltDeg.toStringAsFixed(0)}°)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          _hasLiveSensor
                              ? 'Mentah: ${_liveImpactG.toStringAsFixed(2)} G • ${_liveTiltDeg.toStringAsFixed(1)}°'
                              : 'Mode Siaga',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w500,
                            color: AppColors.body,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Saklar Aktif/Nonaktif Notifikasi Luar APK
            UberCard.softTinted(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Siaga Notifikasi Luar APK',
                              style: AppTypography.bodySmStrong,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Tampil di Layar Kunci & Pop-up Layar Utama',
                              style: AppTypography.caption.copyWith(
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Switch(
                        value: _shakeEnabled,
                        activeTrackColor: AppColors.primary,
                        activeThumbColor: AppColors.onPrimary,
                        inactiveTrackColor: AppColors.surfacePressed,
                        inactiveThumbColor: AppColors.canvas,
                        trackOutlineColor:
                            const WidgetStatePropertyAll<Color>(
                          Colors.transparent,
                        ),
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
                  const Divider(
                    height: AppSpacing.sm,
                    color: AppColors.surfacePressed,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bunyikan Buzzer GPS Saat Guncangan',
                              style: AppTypography.bodySmStrong,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Bunyikan alarm 3x di kendaraan saat ambang terlewati',
                              style: AppTypography.caption.copyWith(
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Switch(
                        value: _shakeBuzzerEnabled,
                        activeTrackColor: AppColors.primary,
                        activeThumbColor: AppColors.onPrimary,
                        inactiveTrackColor: AppColors.surfacePressed,
                        inactiveThumbColor: AppColors.canvas,
                        trackOutlineColor:
                            const WidgetStatePropertyAll<Color>(
                          Colors.transparent,
                        ),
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
              const SizedBox(height: AppSpacing.md),
              UberButton.secondary(
                label: 'Izinkan Notifikasi Sistem Android',
                icon: Icons.notifications_active_outlined,
                expanded: true,
                onPressed: () async {
                  await BackgroundAlertService.requestNotificationPermission();
                  final refreshed = await BackgroundAlertService.getSettings();
                  if (mounted) {
                    setState(() {
                      _notifGranted = refreshed['notificationGranted'] != false;
                    });
                  }
                },
              ),
            ],

            const SizedBox(height: AppSpacing.lg),
            Text(
              'Pilihan Cepat Sensitivitas',
              style: AppTypography.bodySmStrong,
            ),
            const SizedBox(height: AppSpacing.sm),

            for (int row = 0; row < 2; row++) ...[
              if (row > 0) const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  for (int col = 0; col < 2; col++) ...[
                    if (col > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Builder(
                        builder: (_) {
                          final opt = _presets[row * 2 + col];
                          final double pG = opt['g'] as double;
                          final double pTilt = opt['tilt'] as double;
                          final bool isSelected =
                              (_thresholdG - pG).abs() < 0.025 &&
                                  (_tiltDeg - pTilt).abs() < 1.5;
                          return Material(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.canvasSoft,
                            shape: const StadiumBorder(),
                            child: InkWell(
                              customBorder: const StadiumBorder(),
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
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      opt['label'] as String,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.bodySmStrong.copyWith(
                                        fontSize: 13,
                                        height: 1.2,
                                        color: isSelected
                                            ? AppColors.onPrimary
                                            : AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      opt['sub'] as String,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption.copyWith(
                                        height: 1.2,
                                        fontWeight: FontWeight.w500,
                                        color: isSelected
                                            ? AppColors.onPrimary
                                            : AppColors.body,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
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

            const SizedBox(height: AppSpacing.lg),

            // Slider Kustom G-Force
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Ambang Guncangan (G-Force)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmStrong,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.canvasSoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '${_thresholdG.toStringAsFixed(2)} G',
                    style: AppTypography.bodySmStrong.copyWith(
                      color: AppColors.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Makin kecil angka G, makin peka terhadap ketukan atau getaran (diam normal sekitar 1.00 sampai 1.06 G).',
              style: AppTypography.caption.copyWith(height: 1.35),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: AppColors.canvasSoft,
                thumbColor: AppColors.primary,
                overlayColor: AppColors.primary.withValues(alpha: 0.12),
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
                Flexible(
                  child: Text(
                    'Ambang Perubahan Sudut Miring',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmStrong,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.canvasSoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '${_tiltDeg.toStringAsFixed(0)}°',
                    style: AppTypography.bodySmStrong.copyWith(
                      color: AppColors.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Memicu peringatan saat kemiringan berubah >= ${_tiltDeg.toStringAsFixed(0)}° dari titik nol parkir (${_zeroTiltDeg.toStringAsFixed(1)}°).',
              style: AppTypography.caption.copyWith(height: 1.35),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: AppColors.canvasSoft,
                thumbColor: AppColors.primary,
                overlayColor: AppColors.primary.withValues(alpha: 0.12),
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
                      backgroundColor: AppColors.canvas,
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.surfacePressed),
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      shape: const StadiumBorder(),
                      textStyle: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w600,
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
                    ),
                  ),
                ),
                if (_zeroTiltDeg >= 0.1) ...[
                  const SizedBox(width: AppSpacing.sm),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.canvas,
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.surfacePressed),
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      shape: const StadiumBorder(),
                      textStyle: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () async {
                      setState(() => _zeroTiltDeg = 0.0);
                      BackgroundAlertService.previewThresholds(
                        zeroTiltOffsetDeg: 0.0,
                      );
                      await _applyAndSync(newZeroTilt: 0.0);
                    },
                    child: const Text('Reset 0°'),
                  ),
                ],
              ],
            ),

            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await _applyAndSync();
                  await BackgroundAlertService.simulateShakeOutsideApp(
                    delaySeconds: 5,
                    vehicleName:
                        widget.vehicle?.name ?? 'Honda Vario 160',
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
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warning,
                  side: const BorderSide(color: AppColors.warning),
                  minimumSize: const Size(double.infinity, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  shape: const StadiumBorder(),
                  textStyle: AppTypography.buttonMd.copyWith(fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            UberButton.primary(
              label: 'Selesai',
              expanded: true,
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
            ),
          ],
        ),
      ),
    );
  }
}
