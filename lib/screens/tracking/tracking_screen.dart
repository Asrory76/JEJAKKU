import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';
import '../../services/background_alert_service.dart';
import '../../services/google_maps_launcher.dart';
import '../home/widgets/shake_sensitivity_sheet.dart';

class TrackingPage extends StatefulWidget {
  final VehicleModel vehicle;

  const TrackingPage({super.key, required this.vehicle});

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage>
    with SingleTickerProviderStateMixin {
  static const LatLng jogjaDefault = LatLng(-7.743462, 110.354662);
  static const double _defaultLiveZoom = 17.5;
  static const Color _mapRouteColor = AppColors.primary;

  late final MapController _mapController;
  late final AnimationController _markerAnimController;
  final ScrollController _panelScrollController = ScrollController();
  Timer? _pollTimer;

  List<LatLng> _route = [];
  LatLng? _animatedPoint;
  LatLng? _animFromPoint;
  LatLng? _animToPoint;

  bool _isMapReady = false;
  bool _followLive = true;
  bool _isSatelliteMap = false;
  bool _isPanelExpanded = false;
  bool _isLoading = false;
  bool _isFetching = false;
  bool _hasCenteredOnce = false;
  bool _isFindingBike = false;
  Timer? _findBikeTimer;
  bool _isParkingBusy = false;
  bool? _optimisticParkingMode;
  Timer? _parkingSyncTimer;
  bool _crashDialogShown = false;
  bool _movedDialogShown = false;
  bool _wasShakeAlert = false;
  String _currentAddress = 'Menunggu sinyal GPS...';
  Map<String, dynamic> _telemetry = {};

  @override
  void initState() {
    super.initState();
    BackgroundAlertService.revision.addListener(_onShakeSettingsRevision);
    _mapController = MapController();
    _markerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..addListener(_onMarkerAnimTick);

    if (widget.vehicle.telemetry != null) {
      _telemetry = Map<String, dynamic>.from(widget.vehicle.telemetry!);
    }

    if (widget.vehicle.lastPosition != null) {
      final lat = (widget.vehicle.lastPosition!['lat'] as num?)?.toDouble();
      final lng = (widget.vehicle.lastPosition!['lng'] as num?)?.toDouble();
      if (lat != null && lng != null && (lat != 0 || lng != 0)) {
        final initPt = LatLng(lat, lng);
        _route = [initPt];
        _animatedPoint = initPt;
        if (widget.vehicle.lastPosition!['address'] != null) {
          _currentAddress = widget.vehicle.lastPosition!['address'].toString();
        }
      }
    }

    _fetchLiveTracking(showSpinner: true);
  }

  void _onMarkerAnimTick() {
    final from = _animFromPoint;
    final to = _animToPoint;
    if (from == null || to == null || !mounted) return;
    final t = Curves.easeOut.transform(_markerAnimController.value);
    final lat = from.latitude + (to.latitude - from.latitude) * t;
    final lng = from.longitude + (to.longitude - from.longitude) * t;
    final nextPt = LatLng(lat, lng);

    setState(() {
      _animatedPoint = nextPt;
    });

    if (_followLive && _isMapReady) {
      final zoom = _mapController.camera.zoom;
      _mapController.move(nextPt, zoom < 13.0 ? _defaultLiveZoom : zoom);
    }
  }

  void _animateMarkerAndCameraTo(LatLng target, {bool forceCenter = false}) {
    final prev = _animatedPoint;
    if (prev == null) {
      _animatedPoint = target;
      if (_isMapReady && (_followLive || forceCenter)) {
        _mapController.move(target, _defaultLiveZoom);
      }
      return;
    }

    final dLat = (target.latitude - prev.latitude).abs();
    final dLng = (target.longitude - prev.longitude).abs();
    final bool moved = dLat > 0.0000005 || dLng > 0.0000005;

    if (!moved) {
      if (forceCenter && _isMapReady) {
        final zoom = _mapController.camera.zoom;
        _mapController.move(target, zoom < 15.0 ? _defaultLiveZoom : zoom);
      }
      return;
    }

    // Jika lompatan sangat jauh (> ~5 km, misal baru dapat fix pertama), langsung pindahkan
    if (dLat > 0.05 || dLng > 0.05) {
      _markerAnimController.stop();
      setState(() => _animatedPoint = target);
      if (_isMapReady && (_followLive || forceCenter)) {
        _mapController.move(target, _defaultLiveZoom);
      }
      return;
    }

    _animFromPoint = prev;
    _animToPoint = target;
    _markerAnimController
      ..stop()
      ..reset()
      ..forward();
  }

  void _scheduleNextPoll() {
    _pollTimer?.cancel();
    if (!mounted) return;
    _pollTimer = Timer(const Duration(milliseconds: 1000), () {
      _fetchLiveTracking(showSpinner: false);
    });
  }

  void _setPanelExpanded(bool value) {
    if (_isPanelExpanded == value) return;
    setState(() => _isPanelExpanded = value);
    if (!value && _panelScrollController.hasClients) {
      _panelScrollController.jumpTo(0);
    }
  }

  void _onShakeSettingsRevision() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    BackgroundAlertService.revision.removeListener(_onShakeSettingsRevision);
    _pollTimer?.cancel();
    _findBikeTimer?.cancel();
    _parkingSyncTimer?.cancel();
    _panelScrollController.dispose();
    _markerAnimController.dispose();
    super.dispose();
  }

  Future<void> _fetchLiveTracking({bool showSpinner = false}) async {
    if (widget.vehicle.id == null) return;
    if (_isFetching) return;
    _isFetching = true;
    if (showSpinner && mounted) setState(() => _isLoading = true);

    try {
      final bundle = await ApiService.getTrackingBundle(widget.vehicle.id!);
      if (!mounted || bundle == null) return;

      final history = (bundle['history'] as List<Map<String, dynamic>>?) ?? [];
      final telemetry =
          (bundle['telemetry'] as Map<String, dynamic>?) ?? <String, dynamic>{};

      final List<LatLng> fetchedPoints = history
          .map((p) {
            final lat = (p['lat'] as num).toDouble();
            final lng = (p['lng'] as num).toDouble();
            return LatLng(lat, lng);
          })
          .where((pt) => pt.latitude != 0 || pt.longitude != 0)
          .toList();

      LatLng? newestTarget;
      setState(() {
        _telemetry = telemetry;
        if (_optimisticParkingMode != null &&
            telemetry.containsKey('parkingMode') &&
            telemetry['parkingMode'] == _optimisticParkingMode) {
          _optimisticParkingMode = null;
          _parkingSyncTimer?.cancel();
        }
        if (fetchedPoints.isNotEmpty) {
          _route = fetchedPoints;
          newestTarget = fetchedPoints.last;
          final last = history.last;
          if (last['address'] != null &&
              last['address'].toString().isNotEmpty) {
            _currentAddress = last['address'].toString();
          }
        }
      });

      if (newestTarget != null) {
        final bool firstCenter = !_hasCenteredOnce;
        _hasCenteredOnce = true;
        if (firstCenter && _isMapReady) {
          _animatedPoint = newestTarget;
          _mapController.move(newestTarget!, _defaultLiveZoom);
        } else {
          _animateMarkerAndCameraTo(
            newestTarget!,
            forceCenter: showSpinner || firstCenter,
          );
        }
      }

      final bool isCrash = telemetry['crashAlert'] == true;
      if (isCrash && !_crashDialogShown && mounted) {
        _crashDialogShown = true;
        final double gVal = (telemetry['impactG'] as num?)?.toDouble() ?? 0.0;
        final double tiltVal =
            (telemetry['tiltDeg'] as num?)?.toDouble() ?? 0.0;
        _showCrashAlertDialog(gVal, tiltVal);
      } else if (!isCrash) {
        _crashDialogShown = false;
      }

      final double pDistM =
          (telemetry['parkingDistM'] as num?)?.toDouble() ?? 0.0;
      final bool isMoved40m =
          !isCrash && (telemetry['theftAlert'] == true || pDistM >= 40.0);
      if (isMoved40m && !_movedDialogShown && mounted) {
        _movedDialogShown = true;
        _showMoved40mAlertDialog(pDistM >= 40.0 ? pDistM : 40.0);
      } else if (!isMoved40m) {
        _movedDialogShown = false;
      }

      final double gValNow = (telemetry['impactG'] as num?)?.toDouble() ?? 0.0;
      final double tiltValNow =
          (telemetry['tiltDeg'] as num?)?.toDouble() ?? 0.0;
      final double spdValNow =
          (telemetry['speedKmh'] as num?)?.toDouble() ?? 0.0;
      final bool isShakeNow = BackgroundAlertService.evaluateShake(
        isOnline: telemetry['isOnline'] == true,
        crashAlert: isCrash,
        impactG: gValNow,
        tiltDeg: tiltValNow,
        speedKmh: spdValNow,
        mpuOk: telemetry['mpuOk'] == true,
        serverShakeFlag: telemetry['shakeAlert'] == true,
      );
      if (isShakeNow && !_wasShakeAlert && !isCrash && !isMoved40m) {
        _wasShakeAlert = true;
        BackgroundAlertService.maybeTriggerHardwareBeep(
          vehicleId: widget.vehicle.id,
          sendBeep: ApiService.findBike,
        );
      } else if (!isShakeNow) {
        _wasShakeAlert = false;
      }
    } catch (e) {
      debugPrint('Error fetching tracking data: $e');
    } finally {
      _isFetching = false;
      if (showSpinner && mounted) setState(() => _isLoading = false);
      _scheduleNextPoll();
    }
  }

  Future<void> _sendAction(Future<bool> Function(int id) fn, String msg) async {
    final id = widget.vehicle.id;
    if (id == null) return;
    final ok = await fn(id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? msg : 'Gagal mengirim perintah ke server'),
        duration: const Duration(seconds: 2),
      ),
    );
    _fetchLiveTracking(showSpinner: false);
  }

  Future<void> _showCrashAlertDialog(double impactG, double tiltDeg) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.error,
              size: 26,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'KECELAKAAN TERDETEKSI!',
                style: AppTypography.bodyMdStrong.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sensor benturan pada ${widget.vehicle.name} (${widget.vehicle.plate}) mendeteksi benturan keras atau kendaraan jatuh.',
              style: AppTypography.bodySm.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.errorSoft,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.error),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        'G-Force',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.body,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${impactG.toStringAsFixed(2)} G',
                        style: AppTypography.bodyLg.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.error,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: AppColors.error.withValues(alpha: 0.3),
                  ),
                  Column(
                    children: [
                      Text(
                        'Sudut Miring',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.body,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${tiltDeg.toStringAsFixed(1)}°',
                        style: AppTypography.bodyLg.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.error,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Lokasi terakhir: $_currentAddress',
              style: AppTypography.caption.copyWith(color: AppColors.body),
            ),
          ],
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.ink,
              shape: const StadiumBorder(),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.volume_off_rounded, size: 16),
            label: const Text('Matikan Sirene'),
            onPressed: () {
              Navigator.pop(ctx);
              _sendAction(
                ApiService.turnOffBuzzer,
                'Alarm kecelakaan & buzzer dimatikan',
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showMoved40mAlertDialog(double distM) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.notifications_active_rounded,
              color: AppColors.error,
              size: 26,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'ALARM! MOTOR DIGESER!',
                style: AppTypography.bodyMdStrong.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          '${widget.vehicle.name} (${widget.vehicle.plate}) bergeser sejauh ${distM.toStringAsFixed(0)} meter dari titik parkir (melewati batas 40 meter) dan alarm GPS menyala!\n\n'
          'Lokasi terkini: $_currentAddress',
          style: AppTypography.bodySm.copyWith(
            color: AppColors.ink,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.ink,
              shape: const StadiumBorder(),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.volume_off_rounded, size: 16),
            label: const Text('Matikan Alarm'),
            onPressed: () {
              Navigator.pop(ctx);
              _sendAction(
                ApiService.turnOffBuzzer,
                'Alarm anti-geser & buzzer dimatikan',
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showClearRouteDialog() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          'Bersihkan Jejak Rute?',
          style: AppTypography.displaySm,
        ),
        content: Text(
          'Garis rute perjalanan di peta akan dibersihkan. Total Odometer dan hitungan servis oli TIDAK ikut terhapus.',
          style: AppTypography.bodySm.copyWith(color: AppColors.body),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.ink,
              shape: const StadiumBorder(),
            ),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Bersihkan'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final id = widget.vehicle.id;
      if (id == null) return;
      final success = await ApiService.clearPositionHistory(id);
      if (!mounted) return;
      if (success) {
        setState(() {
          if (_route.isNotEmpty) {
            _route = [_route.last];
          }
        });
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Jejak rute peta berhasil dibersihkan!'
                : 'Gagal membersihkan jejak rute.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _showSpeedLimitDialog(double currentLimit) async {
    final controller = TextEditingController(
      text: currentLimit.toStringAsFixed(0),
    );
    final chosen = await showDialog<double>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.canvas,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          title: Text(
            'Atur Batas Kecepatan',
            style: AppTypography.displaySm,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Buzzer akan berbunyi cepat saat kecepatan mencapai batas ini dan otomatis berhenti saat turun di bawahnya.',
                style: AppTypography.caption.copyWith(color: AppColors.body),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [40, 60, 80, 100, 110].map((v) {
                  return ActionChip(
                    backgroundColor: AppColors.canvasSoft,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    labelStyle: AppTypography.caption.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    label: Text('$v km/j'),
                    onPressed: () {
                      controller.text = '$v';
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  labelText: 'Batas Kecepatan (10–250 km/jam)',
                  labelStyle: AppTypography.bodySm.copyWith(
                    color: AppColors.body,
                  ),
                  suffixText: 'km/jam',
                  suffixStyle: AppTypography.bodySm.copyWith(
                    color: AppColors.body,
                  ),
                  filled: true,
                  fillColor: AppColors.canvasSoft,
                  contentPadding: const EdgeInsets.all(AppSpacing.lg),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.ink,
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              onPressed: () {
                final val = double.tryParse(controller.text.trim());
                if (val == null || val < 10 || val > 250) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Masukkan angka antara 10 sampai 250'),
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx, val);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
    if (chosen != null) {
      await _sendAction(
        (id) => ApiService.setSpeedLimit(id, chosen),
        'Speed Limit diubah ke ${chosen.toStringAsFixed(0)} km/jam',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isWideScreen = MediaQuery.sizeOf(context).width >= 720;
    final LatLng latestPoint =
        _animatedPoint ?? (_route.isNotEmpty ? _route.last : jogjaDefault);
    final List<LatLng> liveRoutePoints = _route.length > 1
        ? <LatLng>[..._route.sublist(0, _route.length - 1), latestPoint]
        : List<LatLng>.of(_route);

    final double speedKmh = (_telemetry['speedKmh'] as num?)?.toDouble() ?? 0.0;
    final double tripDistKm =
        ((_telemetry['tripDistanceM'] as num?)?.toDouble() ?? 0.0) / 1000.0;
    final double odoKm = (_telemetry['odometerKm'] as num?)?.toDouble() ?? 0.0;
    final double oilKm = (_telemetry['oilKm'] as num?)?.toDouble() ?? 0.0;
    final double oilLimitKm =
        (_telemetry['oilLimitKm'] as num?)?.toDouble() ?? 2000.0;
    final double speedLimitKmh =
        (_telemetry['speedLimitKmh'] as num?)?.toDouble() ?? 110.0;
    final int sats = (_telemetry['satellites'] as num?)?.toInt() ?? 0;
    final bool isOnline = _telemetry['isOnline'] == true;
    final bool gpsFix = _telemetry['gpsFix'] == true;
    final bool oilAlert = _telemetry['oilAlert'] == true || oilKm >= oilLimitKm;
    final bool overspeed = _telemetry['overspeed'] == true;
    final bool parkingMode =
        _optimisticParkingMode ?? (_telemetry['parkingMode'] == true);
    final bool theftAlert = _telemetry['theftAlert'] == true;
    final double parkLat = (_telemetry['parkLat'] as num?)?.toDouble() ?? 0.0;
    final double parkLng = (_telemetry['parkLng'] as num?)?.toDouble() ?? 0.0;
    final double parkingDistM =
        (_telemetry['parkingDistM'] as num?)?.toDouble() ?? 0.0;
    final bool moved40m = theftAlert || parkingDistM >= 40.0;
    final bool mpuOk = _telemetry['mpuOk'] == true;
    final bool crashAlert = _telemetry['crashAlert'] == true;
    final double impactG = (_telemetry['impactG'] as num?)?.toDouble() ?? 0.0;
    final double tiltDeg = (_telemetry['tiltDeg'] as num?)?.toDouble() ?? 0.0;
    final bool shakeAlert = BackgroundAlertService.evaluateShake(
      isOnline: isOnline,
      crashAlert: crashAlert,
      impactG: impactG,
      tiltDeg: tiltDeg,
      speedKmh: speedKmh,
      mpuOk: mpuOk,
      serverShakeFlag: _telemetry['shakeAlert'] == true,
    );
    final bool buzzerOn = _telemetry['buzzerOn'] == true;
    final double oilProgress = (oilKm / oilLimitKm).clamp(0.0, 1.0);
    final double remainKm = oilLimitKm - oilKm;
    final bool hasAnyAlert =
        crashAlert ||
        moved40m ||
        shakeAlert ||
        overspeed ||
        oilAlert ||
        buzzerOn;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: latestPoint,
              initialZoom: _defaultLiveZoom,
              maxZoom: 19.5,
              minZoom: 4.0,
              onMapReady: () {
                _isMapReady = true;
                if (_route.isNotEmpty || _animatedPoint != null) {
                  _mapController.move(latestPoint, _defaultLiveZoom);
                }
              },
              onPositionChanged: (camera, hasGesture) {
                if (hasGesture && _followLive && mounted) {
                  setState(() => _followLive = false);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: _isSatelliteMap
                    ? 'https://mt{s}.google.com/vt/lyrs=y&hl=id&x={x}&y={y}&z={z}'
                    : 'https://mt{s}.google.com/vt/lyrs=m&hl=id&x={x}&y={y}&z={z}',
                subdomains: const ['0', '1', '2', '3'],
                maxZoom: 20,
                userAgentPackageName: 'com.example.jejakku_demo',
              ),
              CircleLayer(
                circles: [
                  if (parkingMode && (parkLat != 0 || parkLng != 0))
                    CircleMarker(
                      point: LatLng(parkLat, parkLng),
                      radius: 40,
                      useRadiusInMeter: true,
                      color: (moved40m ? AppColors.error : AppColors.warning)
                          .withValues(alpha: 0.16),
                      borderColor: moved40m
                          ? AppColors.error
                          : AppColors.warning,
                      borderStrokeWidth: 2,
                    ),
                  CircleMarker(
                    point: latestPoint,
                    radius: 18,
                    color:
                        ((crashAlert || moved40m || buzzerOn)
                                ? AppColors.error
                                : _mapRouteColor)
                            .withValues(alpha: 0.18),
                    borderColor:
                        ((crashAlert || moved40m || buzzerOn)
                                ? AppColors.error
                                : _mapRouteColor)
                            .withValues(alpha: 0.45),
                    borderStrokeWidth: 1.5,
                  ),
                ],
              ),
              if (liveRoutePoints.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: liveRoutePoints,
                      strokeWidth: 5,
                      color: _mapRouteColor,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (parkingMode && (parkLat != 0 || parkLng != 0))
                    Marker(
                      key: ValueKey('park_${parkLat}_$parkLng'),
                      point: LatLng(parkLat, parkLng),
                      width: 36,
                      height: 36,
                      child: Container(
                        decoration: BoxDecoration(
                          color: moved40m
                              ? AppColors.error
                              : AppColors.warning,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.canvas, width: 2),
                        ),
                        child: const Icon(
                          Icons.lock_rounded,
                          color: AppColors.onPrimary,
                          size: 18,
                        ),
                      ),
                    ),
                  Marker(
                    key: ValueKey(
                      'veh_${latestPoint.latitude.toStringAsFixed(6)}_${latestPoint.longitude.toStringAsFixed(6)}',
                    ),
                    point: latestPoint,
                    width: 150,
                    height: 90,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            boxShadow: AppShadows.level1,
                          ),
                          child: Text(
                            '${speedKmh.toStringAsFixed(1)} km/jam',
                            style: AppTypography.caption.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                              height: 1.2,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: (crashAlert || buzzerOn)
                                ? AppColors.error
                                : _mapRouteColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.canvas,
                              width: 2.5,
                            ),
                          ),
                          child: Icon(
                            crashAlert
                                ? Icons.warning_amber_rounded
                                : (widget.vehicle.isMotor
                                      ? Icons.two_wheeler_rounded
                                      : Icons.directions_car_rounded),
                            color: AppColors.onPrimary,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('Data Peta © Google Maps'),
                ],
              ),
            ],
          ),

          Positioned(
            top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
            left: AppSpacing.md,
            right: isWideScreen ? null : AppSpacing.md,
            width: isWideScreen ? 460 : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Baris Header Mengambang (Back, Nama Kendaraan, Hapus Rute, Recenter GPS)
                Row(
                  children: [
                    _floatingCircleButton(
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        size: 20,
                      ),
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        alignment: Alignment.centerLeft,
                        decoration: const ShapeDecoration(
                          color: AppColors.canvasSoft,
                          shape: StadiumBorder(),
                          shadows: AppShadows.level3,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: isOnline
                                    ? AppColors.primaryBright
                                    : AppColors.error,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                'JEJAKKU • ${widget.vehicle.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySmStrong.copyWith(
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _floatingCircleButton(
                      icon: const Icon(
                        Icons.delete_sweep_rounded,
                        size: 20,
                      ),
                      tooltip: 'Bersihkan Jejak Rute',
                      onPressed: _showClearRouteDialog,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _floatingCircleButton(
                      icon: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: AppColors.ink,
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              _followLive
                                  ? Icons.gps_fixed_rounded
                                  : Icons.gps_not_fixed_rounded,
                              size: 20,
                            ),
                      tooltip: _followLive
                          ? 'Kamera Mengikuti Live GPS'
                          : 'Kunci Kamera ke Live GPS',
                      onPressed: () {
                        setState(() => _followLive = true);
                        if (_isMapReady) {
                          final zoom = _mapController.camera.zoom;
                          _mapController.move(
                            latestPoint,
                            zoom < 15.5 ? _defaultLiveZoom : zoom,
                          );
                        }
                        _fetchLiveTracking(showSpinner: true);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (ApiService.useLocalDatabase) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      boxShadow: AppShadows.level2,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'MODE OFFLINE HP (Data Statis)',
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.onPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            minimumSize: const Size(44, 44),
                            shape: const StadiumBorder(),
                            textStyle: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              ApiService.useLocalDatabase = false;
                              _followLive = true;
                            });
                            _fetchLiveTracking(showSpinner: true);
                          },
                          child: const Text('Hubungkan Live'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                if (!ApiService.useLocalDatabase && isOnline && !gpsFix) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warningSoft,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: AppColors.warning),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.satellite_alt_rounded,
                          size: 16,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            _route.isEmpty
                                ? 'Modul GPS belum mengunci satelit ($sats SAT). Titik di peta masih posisi default. Arahkan antena GPS ke langit terbuka hingga LED GPS berkedip.'
                                : 'Sinyal satelit GPS lemah ($sats SAT). Menampilkan titik terakhir hingga GPS kembali mengunci satelit.',
                            style: AppTypography.caption.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.warning,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Row(
                  children: [
                    Expanded(
                      child: DecoratedBox(
                        decoration: const ShapeDecoration(
                          shape: StadiumBorder(),
                          shadows: AppShadows.level3,
                        ),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isSatelliteMap
                                ? AppColors.primary
                                : AppColors.canvasSoft,
                            foregroundColor: _isSatelliteMap
                                ? AppColors.onPrimary
                                : AppColors.ink,
                            minimumSize: const Size(44, 44),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            shape: const StadiumBorder(),
                            textStyle: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: Icon(
                            _isSatelliteMap
                                ? Icons.map_outlined
                                : Icons.satellite_outlined,
                            size: 16,
                          ),
                          label: Text(
                            _isSatelliteMap ? 'Peta Jalan' : 'Satelit',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () {
                            setState(() => _isSatelliteMap = !_isSatelliteMap);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: DecoratedBox(
                        decoration: const ShapeDecoration(
                          shape: StadiumBorder(),
                          shadows: AppShadows.level3,
                        ),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.canvasSoft,
                            foregroundColor: AppColors.ink,
                            minimumSize: const Size(44, 44),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            shape: const StadiumBorder(),
                            textStyle: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(Icons.open_in_new_rounded, size: 15),
                          label: const Text(
                            'Google Maps',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () async {
                            final ok = await GoogleMapsLauncher.openLocation(
                              lat: latestPoint.latitude,
                              lng: latestPoint.longitude,
                              label:
                                  '${widget.vehicle.name} (${widget.vehicle.plate})',
                              navigate: false,
                            );
                            if (!context.mounted || ok) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Gagal membuka aplikasi Google Maps.',
                                ),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: DecoratedBox(
                        decoration: const ShapeDecoration(
                          shape: StadiumBorder(),
                          shadows: AppShadows.level3,
                        ),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.canvasSoft,
                            foregroundColor: AppColors.ink,
                            minimumSize: const Size(44, 44),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            shape: const StadiumBorder(),
                            textStyle: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(Icons.directions_rounded, size: 16),
                          label: const Text(
                            'Rute Motor',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () async {
                            final ok = await GoogleMapsLauncher.openLocation(
                              lat: latestPoint.latitude,
                              lng: latestPoint.longitude,
                              label:
                                  '${widget.vehicle.name} (${widget.vehicle.plate})',
                              navigate: true,
                            );
                            if (!context.mounted || ok) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Gagal membuka rute navigasi Google Maps.',
                                ),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Positioned(
            left: AppSpacing.md,
            right: isWideScreen ? null : AppSpacing.md,
            width: isWideScreen ? 460 : null,
            bottom: AppSpacing.md,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: hasAnyAlert
                    ? Border.all(color: AppColors.error, width: 2)
                    : null,
                boxShadow: AppShadows.level2,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.62,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _setPanelExpanded(!_isPanelExpanded),
                      onVerticalDragEnd: (d) {
                        final v = d.primaryVelocity ?? 0;
                        if (v > 200) _setPanelExpanded(false);
                        if (v < -200) _setPanelExpanded(true);
                      },
                      child: Semantics(
                        button: true,
                        label: _isPanelExpanded
                            ? 'Geser ke bawah untuk menutup'
                            : 'Geser ke atas untuk fitur lainnya',
                        child: SizedBox(
                          height: 28,
                          width: double.infinity,
                          child: Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.surfacePressed,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Flexible(
                      child: NotificationListener<OverscrollNotification>(
                        onNotification: (n) {
                          if (_isPanelExpanded &&
                              n.overscroll < -6 &&
                              n.dragDetails != null) {
                            _setPanelExpanded(false);
                          }
                          return false;
                        },
                        child: SingleChildScrollView(
                          controller: _panelScrollController,
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: ClampingScrollPhysics(),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (hasAnyAlert)
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.sm,
                                  ),
                                  decoration: BoxDecoration(
                                    color: crashAlert
                                        ? AppColors.error
                                        : AppColors.errorSoft,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.lg,
                                    ),
                                    border: Border.all(color: AppColors.error),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      crashAlert
                                          ? Row(
                                              children: [
                                                const Icon(
                                                  Icons.warning_amber_rounded,
                                                  color: AppColors.onPrimary,
                                                  size: 22,
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.sm,
                                                ),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'DARURAT: KECELAKAAN TERDETEKSI!',
                                                        style: AppTypography
                                                            .caption
                                                            .copyWith(
                                                              color: AppColors
                                                                  .onPrimary,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                      ),
                                                      Text(
                                                        'G-Force: ${impactG.toStringAsFixed(2)} G • Sudut Miring: ${tiltDeg.toStringAsFixed(1)}°',
                                                        style: AppTypography
                                                            .caption
                                                            .copyWith(
                                                              color: AppColors
                                                                  .onPrimary,
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                              fontFeatures: const [
                                                                FontFeature.tabularFigures(),
                                                              ],
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            )
                                          : Text(
                                              moved40m
                                                  ? 'ALARM AKTIF! Motor digeser ${(parkingDistM >= 40 ? parkingDistM : 40).toStringAsFixed(0)} m (batas 40m)!'
                                                  : (shakeAlert
                                                        ? 'GUNCANGAN TERDETEKSI! ${BackgroundAlertService.describeTrigger(impactG: impactG, tiltDeg: tiltDeg, speedKmh: speedKmh)}'
                                                        : (overspeed
                                                              ? 'OVERSPEED! ${speedKmh.toStringAsFixed(1)} km/j melebihi batas ${speedLimitKmh.toStringAsFixed(0)} km/j!'
                                                              : (oilAlert
                                                                    ? (buzzerOn
                                                                          ? 'BUZZER AKTIF! Sudah 2.000 km, waktunya ganti oli!'
                                                                          : 'Pengingat: Sudah mencapai 2.000 km (Ganti Oli)')
                                                                    : 'TES BUZZER AKTIF: Tekan Matikan Buzzer untuk berhenti'))),
                                              style: AppTypography.caption
                                                  .copyWith(
                                                    color: AppColors.error,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                              textAlign: TextAlign.center,
                                            ),
                                      if (buzzerOn ||
                                          crashAlert ||
                                          moved40m) ...[
                                        const SizedBox(height: AppSpacing.sm),
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: crashAlert
                                                ? AppColors.canvas
                                                : AppColors.error,
                                            foregroundColor: crashAlert
                                                ? AppColors.error
                                                : AppColors.onPrimary,
                                            minimumSize: const Size(44, 44),
                                            elevation: 0,
                                            shape: const StadiumBorder(),
                                            textStyle: AppTypography.caption
                                                .copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          icon: const Icon(
                                            Icons.volume_off_rounded,
                                            size: 16,
                                          ),
                                          label: const Text('Matikan Buzzer'),
                                          onPressed: () => _sendAction(
                                            ApiService.turnOffBuzzer,
                                            'Perintah MATIKAN BUZZER dikirim ke perangkat',
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                              // Baris Kecepatan, Trip, Total Odometer, Satelit
                              Row(
                                children: [
                                  Expanded(
                                    child: _metricBox(
                                      'Kecepatan',
                                      '${speedKmh.toStringAsFixed(1)} km/j',
                                      AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: _metricBox(
                                      'Total Odo',
                                      '${odoKm.toStringAsFixed(1)} km',
                                      AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: _metricBox(
                                      'Trip / Sat',
                                      '${tripDistKm.toStringAsFixed(2)}km • $sats',
                                      AppColors.ink,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: AppSpacing.sm),

                              // Baris Kontrol Cepat Utama: Parkir, Cari Motor
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: parkingMode
                                            ? (theftAlert
                                                  ? AppColors.error
                                                  : AppColors.primary)
                                            : AppColors.canvasSoft,
                                        foregroundColor: parkingMode
                                            ? AppColors.onPrimary
                                            : AppColors.ink,
                                        disabledBackgroundColor: parkingMode
                                            ? (theftAlert
                                                  ? AppColors.error
                                                  : AppColors.primary)
                                            : AppColors.canvasSoft,
                                        disabledForegroundColor: parkingMode
                                            ? AppColors.onPrimary
                                            : AppColors.ink,
                                        minimumSize: const Size(44, 44),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: AppSpacing.md,
                                          horizontal: AppSpacing.md,
                                        ),
                                        shape: const StadiumBorder(),
                                        textStyle: AppTypography.bodySmStrong
                                            .copyWith(fontSize: 12),
                                      ),
                                      icon: Icon(
                                        parkingMode
                                            ? Icons.lock_rounded
                                            : Icons.lock_open_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        parkingMode ? 'Terkunci' : 'Parkir',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      onPressed: _isParkingBusy
                                          ? null
                                          : () async {
                                              final id = widget.vehicle.id;
                                              final messenger =
                                                  ScaffoldMessenger.of(context);
                                              if (id == null) {
                                                messenger.showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'ID kendaraan tidak ditemukan',
                                                    ),
                                                  ),
                                                );
                                                return;
                                              }
                                              final targetMode = !parkingMode;
                                              _parkingSyncTimer?.cancel();
                                              setState(() {
                                                _isParkingBusy = true;
                                                _optimisticParkingMode =
                                                    targetMode;
                                                _telemetry['parkingMode'] =
                                                    targetMode;
                                                if (!targetMode) {
                                                  _telemetry['theftAlert'] =
                                                      false;
                                                }
                                              });
                                              final ok =
                                                  await ApiService.setParkingMode(
                                                    id,
                                                    targetMode,
                                                  );
                                              if (!mounted) return;
                                              setState(() {
                                                _isParkingBusy = false;
                                                if (!ok) {
                                                  _optimisticParkingMode = null;
                                                  _telemetry['parkingMode'] =
                                                      !targetMode;
                                                }
                                              });
                                              if (ok &&
                                                  !ApiService
                                                      .useLocalDatabase) {
                                                // fallback: drop optimistic value if the server never confirms
                                                _parkingSyncTimer = Timer(
                                                  const Duration(seconds: 15),
                                                  () {
                                                    if (mounted) {
                                                      setState(
                                                        () =>
                                                            _optimisticParkingMode =
                                                                null,
                                                      );
                                                    }
                                                  },
                                                );
                                              }
                                              messenger.showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    ok
                                                        ? (targetMode
                                                              ? 'Kunci Parkir (Anti-Maling) DIAKTIFKAN!'
                                                              : 'Kunci Parkir DIMATIKAN')
                                                        : 'Gagal mengirim perintah ke server',
                                                  ),
                                                  duration: const Duration(
                                                    seconds: 2,
                                                  ),
                                                ),
                                              );
                                            },
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _isFindingBike
                                            ? AppColors.primary
                                            : AppColors.canvasSoft,
                                        foregroundColor: _isFindingBike
                                            ? AppColors.onPrimary
                                            : AppColors.ink,
                                        disabledBackgroundColor:
                                            AppColors.primary,
                                        disabledForegroundColor:
                                            AppColors.onPrimary,
                                        minimumSize: const Size(44, 44),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: AppSpacing.md,
                                          horizontal: AppSpacing.md,
                                        ),
                                        shape: const StadiumBorder(),
                                        textStyle: AppTypography.bodySmStrong
                                            .copyWith(fontSize: 12),
                                      ),
                                      icon: const Icon(
                                        Icons.campaign_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        _isFindingBike
                                            ? 'Bunyi...'
                                            : 'Cari Motor',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      onPressed: _isFindingBike
                                          ? null
                                          : () async {
                                              final id = widget.vehicle.id;
                                              final messenger =
                                                  ScaffoldMessenger.of(context);
                                              if (id == null) {
                                                messenger.showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'ID kendaraan tidak ditemukan',
                                                    ),
                                                  ),
                                                );
                                                return;
                                              }
                                              _findBikeTimer?.cancel();
                                              setState(
                                                () => _isFindingBike = true,
                                              );
                                              final ok =
                                                  await ApiService.findBike(id);
                                              if (!mounted) return;
                                              if (ok) {
                                                // Warna tetap aktif sesuai durasi ESP32 menerima + 3x bunyi buzzer (~2,4 detik)
                                                _findBikeTimer = Timer(
                                                  const Duration(
                                                    milliseconds: 2400,
                                                  ),
                                                  () {
                                                    if (mounted) {
                                                      setState(
                                                        () => _isFindingBike =
                                                            false,
                                                      );
                                                    }
                                                  },
                                                );
                                              } else {
                                                setState(
                                                  () => _isFindingBike = false,
                                                );
                                              }
                                              messenger.showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    ok
                                                        ? 'Cari Motor: buzzer berbunyi 3x!'
                                                        : 'Gagal mengirim perintah ke server',
                                                  ),
                                                  duration: const Duration(
                                                    seconds: 2,
                                                  ),
                                                ),
                                              );
                                            },
                                    ),
                                  ),
                                ],
                              ),

                              AnimatedSize(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                                child: _isPanelExpanded
                                    ? Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const SizedBox(height: AppSpacing.md),
                                          const Divider(
                                            height: 1,
                                            color: AppColors.surfacePressed,
                                          ),
                                          const SizedBox(height: AppSpacing.md),

                                          // Baris Sensor MPU6050 (ketuk untuk mengatur sensitivitas guncangan)
                                          Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadius.lg,
                                                  ),
                                              onTap: () {
                                                final liveVehicle = widget
                                                    .vehicle
                                                    .copyWith(
                                                      status: isOnline
                                                          ? (gpsFix
                                                                ? 'connected'
                                                                : 'searching')
                                                          : widget
                                                                .vehicle
                                                                .status,
                                                      telemetry:
                                                          _telemetry.isNotEmpty
                                                          ? Map<
                                                              String,
                                                              dynamic
                                                            >.from(_telemetry)
                                                          : widget
                                                                .vehicle
                                                                .telemetry,
                                                    );
                                                showShakeSensitivitySheet(
                                                  context,
                                                  vehicle: liveVehicle,
                                                  onUpdated: () {
                                                    if (mounted)
                                                      setState(() {});
                                                  },
                                                );
                                              },
                                              child: Container(
                                                constraints:
                                                    const BoxConstraints(
                                                      minHeight: 44,
                                                    ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: AppSpacing.md,
                                                      vertical: AppSpacing.sm,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: crashAlert
                                                      ? AppColors.errorSoft
                                                      : (shakeAlert
                                                            ? AppColors
                                                                  .warningSoft
                                                            : AppColors
                                                                  .primaryLight
                                                                  .withValues(
                                                                    alpha: 0.45,
                                                                  )),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppRadius.lg,
                                                      ),
                                                  border: Border.all(
                                                    color: crashAlert
                                                        ? AppColors.error
                                                        : (shakeAlert
                                                              ? AppColors
                                                                    .warning
                                                              : AppColors
                                                                    .primary
                                                                    .withValues(
                                                                      alpha:
                                                                          0.3,
                                                                    )),
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      crashAlert
                                                          ? Icons
                                                                .warning_amber_rounded
                                                          : Icons
                                                                .sensors_rounded,
                                                      size: 16,
                                                      color: crashAlert
                                                          ? AppColors.error
                                                          : (mpuOk
                                                                ? AppColors
                                                                      .primaryDark
                                                                : AppColors
                                                                      .mute),
                                                    ),
                                                    const SizedBox(
                                                      width: AppSpacing.sm,
                                                    ),
                                                    Expanded(
                                                      child: Text(
                                                        'Sensor • ${impactG.toStringAsFixed(2)} G • ${BackgroundAlertService.effectiveTiltDeg(tiltDeg).toStringAsFixed(1)}°',
                                                        style: AppTypography
                                                            .caption
                                                            .copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color: crashAlert
                                                                  ? AppColors
                                                                        .error
                                                                  : AppColors
                                                                        .ink,
                                                              fontFeatures: const [
                                                                FontFeature.tabularFigures(),
                                                              ],
                                                            ),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    const SizedBox(
                                                      width: AppSpacing.xs,
                                                    ),
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal:
                                                                AppSpacing.sm,
                                                            vertical: 3,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: crashAlert
                                                            ? AppColors
                                                                  .errorSoft
                                                            : (shakeAlert
                                                                  ? AppColors
                                                                        .warningSoft
                                                                  : (mpuOk
                                                                        ? AppColors
                                                                              .successSoft
                                                                        : AppColors
                                                                              .surfacePressed)),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              AppRadius.pill,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        crashAlert
                                                            ? 'KECELAKAAN'
                                                            : (shakeAlert
                                                                  ? 'GUNCANGAN'
                                                                  : (mpuOk
                                                                        ? 'Aktif'
                                                                        : 'Siaga')),
                                                        style: AppTypography
                                                            .caption
                                                            .copyWith(
                                                              fontSize: 10,
                                                              height: 1.2,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              color: crashAlert
                                                                  ? AppColors
                                                                        .error
                                                                  : (shakeAlert
                                                                        ? AppColors
                                                                              .warning
                                                                        : (mpuOk
                                                                              ? AppColors.success
                                                                              : AppColors.body)),
                                                            ),
                                                      ),
                                                    ),
                                                    const SizedBox(
                                                      width: AppSpacing.xs,
                                                    ),
                                                    const Icon(
                                                      Icons.tune_rounded,
                                                      size: 16,
                                                      color:
                                                          AppColors.primaryDark,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),

                                          const SizedBox(height: AppSpacing.md),

                                          // Progress Servis Oli 2000 km
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  'Servis Oli: ${oilKm.toStringAsFixed(1)} / ${oilLimitKm.toStringAsFixed(0)} km',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTypography.caption
                                                      .copyWith(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: AppColors.ink,
                                                        fontFeatures: const [
                                                          FontFeature.tabularFigures(),
                                                        ],
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                              Text(
                                                remainKm > 0
                                                    ? 'Sisa ${remainKm.toStringAsFixed(1)} km'
                                                    : 'LEWAT ${remainKm.abs().toStringAsFixed(1)} km',
                                                style: AppTypography.caption
                                                    .copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: remainKm <= 0
                                                          ? AppColors.error
                                                          : AppColors.ink,
                                                      fontFeatures: const [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.pill,
                                            ),
                                            child: LinearProgressIndicator(
                                              value: oilProgress,
                                              minHeight: 8,
                                              backgroundColor:
                                                  AppColors.primaryLight,
                                              color: oilAlert
                                                  ? AppColors.error
                                                  : (oilProgress >= 0.8
                                                        ? AppColors.warning
                                                        : AppColors.primary),
                                            ),
                                          ),

                                          const SizedBox(height: AppSpacing.md),

                                          // Baris A: Batas Kecepatan & Matikan Buzzer
                                          Row(
                                            children: [
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: overspeed
                                                        ? AppColors.error
                                                        : AppColors
                                                              .primaryLight,
                                                    foregroundColor: overspeed
                                                        ? AppColors.onPrimary
                                                        : AppColors.primaryDark,
                                                    minimumSize: const Size(
                                                      44,
                                                      44,
                                                    ),
                                                    elevation: 0,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical:
                                                              AppSpacing.sm,
                                                          horizontal:
                                                              AppSpacing.sm,
                                                        ),
                                                    shape:
                                                        const StadiumBorder(),
                                                    textStyle: AppTypography
                                                        .caption
                                                        .copyWith(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                  icon: const Icon(
                                                    Icons.speed_rounded,
                                                    size: 16,
                                                  ),
                                                  label: Text(
                                                    'Batas ${speedLimitKmh.toStringAsFixed(0)} km/j',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  onPressed: () =>
                                                      _showSpeedLimitDialog(
                                                        speedLimitKmh,
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        AppColors.error,
                                                    foregroundColor:
                                                        AppColors.onPrimary,
                                                    minimumSize: const Size(
                                                      44,
                                                      44,
                                                    ),
                                                    elevation: 0,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical:
                                                              AppSpacing.sm,
                                                          horizontal:
                                                              AppSpacing.sm,
                                                        ),
                                                    shape:
                                                        const StadiumBorder(),
                                                    textStyle: AppTypography
                                                        .caption
                                                        .copyWith(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                  icon: const Icon(
                                                    Icons.volume_off_rounded,
                                                    size: 16,
                                                  ),
                                                  label: const Text(
                                                    'Matikan Buzzer',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  onPressed: () => _sendAction(
                                                    ApiService.turnOffBuzzer,
                                                    'Perintah MATIKAN BUZZER dikirim ke perangkat',
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),

                                          const SizedBox(height: AppSpacing.sm),

                                          // Baris B: Reset Oli & Odo & Tes Buzzer
                                          Row(
                                            children: [
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        AppColors.primary,
                                                    foregroundColor:
                                                        AppColors.onPrimary,
                                                    minimumSize: const Size(
                                                      44,
                                                      44,
                                                    ),
                                                    elevation: 0,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical:
                                                              AppSpacing.sm,
                                                          horizontal:
                                                              AppSpacing.sm,
                                                        ),
                                                    shape:
                                                        const StadiumBorder(),
                                                    textStyle: AppTypography
                                                        .caption
                                                        .copyWith(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                  icon: const Icon(
                                                    Icons.build_circle_outlined,
                                                    size: 16,
                                                  ),
                                                  label: const Text(
                                                    'Reset Oli & Odo',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  onPressed: () async {
                                                    final ok = await showDialog<bool>(
                                                      context: context,
                                                      builder: (ctx) => AlertDialog(
                                                        backgroundColor:
                                                            AppColors.canvas,
                                                        shape: RoundedRectangleBorder(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                AppRadius.xl,
                                                              ),
                                                        ),
                                                        title: Text(
                                                          'Reset Oli & Odometer?',
                                                          style: AppTypography
                                                              .displaySm,
                                                        ),
                                                        content: Text(
                                                          'Penghitung servis oli (2.000 km) dan Total Odometer akan dikembalikan ke 0 km.',
                                                          style: AppTypography
                                                              .bodySm
                                                              .copyWith(
                                                                color: AppColors
                                                                    .body,
                                                              ),
                                                        ),
                                                        actions: [
                                                          TextButton(
                                                            style: TextButton.styleFrom(
                                                              foregroundColor:
                                                                  AppColors.ink,
                                                              shape:
                                                                  const StadiumBorder(),
                                                            ),
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                  ctx,
                                                                  false,
                                                                ),
                                                            child: const Text(
                                                              'Batal',
                                                            ),
                                                          ),
                                                          ElevatedButton(
                                                            style: ElevatedButton.styleFrom(
                                                              backgroundColor:
                                                                  AppColors
                                                                      .primary,
                                                              foregroundColor:
                                                                  AppColors
                                                                      .onPrimary,
                                                              elevation: 0,
                                                              shape:
                                                                  const StadiumBorder(),
                                                            ),
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                  ctx,
                                                                  true,
                                                                ),
                                                            child: const Text(
                                                              'Ya, Reset',
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                    if (ok == true) {
                                                      await _sendAction(
                                                        ApiService
                                                            .resetOdometer,
                                                        'Oli & Total Odometer di-reset ke 0 km',
                                                      );
                                                    }
                                                  },
                                                ),
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                              Expanded(
                                                child: OutlinedButton(
                                                  style: OutlinedButton.styleFrom(
                                                    backgroundColor:
                                                        AppColors.canvas,
                                                    foregroundColor:
                                                        AppColors.primaryDark,
                                                    minimumSize: const Size(
                                                      44,
                                                      44,
                                                    ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical:
                                                              AppSpacing.sm,
                                                          horizontal:
                                                              AppSpacing.sm,
                                                        ),
                                                    side: const BorderSide(
                                                      color: AppColors.primary,
                                                    ),
                                                    shape:
                                                        const StadiumBorder(),
                                                    textStyle: AppTypography
                                                        .caption
                                                        .copyWith(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                  onPressed: () => _sendAction(
                                                    ApiService.testBuzzer,
                                                    'Perintah TES BUZZER dikirim ke perangkat',
                                                  ),
                                                  child: const Text(
                                                    'Tes Buzzer',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),

                                          const SizedBox(height: AppSpacing.sm),

                                          // Baris C: Simulasi Servis 2000 km
                                          SizedBox(
                                            width: double.infinity,
                                            child: ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppColors.primaryLight,
                                                foregroundColor:
                                                    AppColors.primaryDark,
                                                elevation: 0,
                                                minimumSize: const Size(
                                                  double.infinity,
                                                  48,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: AppSpacing.md,
                                                      horizontal: AppSpacing.lg,
                                                    ),
                                                shape: const StadiumBorder(),
                                                textStyle:
                                                    AppTypography.buttonMd,
                                              ),
                                              onPressed: () => _sendAction(
                                                (id) =>
                                                    ApiService.simulateOil2000Km(
                                                      id,
                                                      km: 2000,
                                                    ),
                                                'Simulasi 2.000 km dikirim ke perangkat',
                                              ),
                                              child: const Text(
                                                'Simulasi Servis 2000 km',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ),

                                          const SizedBox(height: AppSpacing.sm),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.place_outlined,
                                                size: 14,
                                                color: AppColors.mute,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.xs,
                                              ),
                                              Expanded(
                                                child: Text(
                                                  _currentAddress,
                                                  style: AppTypography.caption
                                                      .copyWith(
                                                        color: AppColors.body,
                                                      ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _floatingCircleButton({
    required Widget icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return DecoratedBox(
      decoration: const ShapeDecoration(
        shape: CircleBorder(),
        shadows: AppShadows.level3,
      ),
      child: IconButton(
        style: IconButton.styleFrom(
          backgroundColor: AppColors.canvasSoft,
          foregroundColor: AppColors.ink,
          minimumSize: const Size(44, 44),
          fixedSize: const Size(44, 44),
          padding: EdgeInsets.zero,
          shape: const CircleBorder(),
        ),
        icon: icon,
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }

  Widget _metricBox(String label, String value, Color valColor) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.canvasSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              fontSize: 10.5,
              height: 1.2,
              color: AppColors.body,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.bodySmStrong.copyWith(
              fontSize: 13,
              color: valColor,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
