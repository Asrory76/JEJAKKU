import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_colors.dart';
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: AppColors.danger,
              size: 28,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'KECELAKAAN TERDETEKSI!',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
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
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFDECEC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.danger),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text(
                        'G-Force',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${impactG.toStringAsFixed(2)} G',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: const Color(0xFFF5B7B1),
                  ),
                  Column(
                    children: [
                      const Text(
                        'Sudut Miring',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${tiltDeg.toStringAsFixed(1)}°',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Lokasi terakhir: $_currentAddress',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(
              Icons.notifications_active_rounded,
              color: AppColors.danger,
              size: 28,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'ALARM! MOTOR DIGESER!',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          '${widget.vehicle.name} (${widget.vehicle.plate}) bergeser sejauh ${distM.toStringAsFixed(0)} meter dari titik parkir (melewati batas 40 meter) dan alarm GPS menyala!\n\n'
          'Lokasi terkini: $_currentAddress',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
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
        title: const Text('Bersihkan Jejak Rute?'),
        content: const Text(
          'Garis rute perjalanan di peta akan dibersihkan. Total Odometer dan hitungan servis oli TIDAK ikut terhapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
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
          title: const Text('Atur Batas Kecepatan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Buzzer akan berbunyi cepat saat kecepatan mencapai batas ini dan otomatis berhenti saat turun di bawahnya.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [40, 60, 80, 100, 110].map((v) {
                  return ActionChip(
                    label: Text('$v km/j'),
                    onPressed: () {
                      controller.text = '$v';
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Batas Kecepatan (10–250 km/jam)',
                  suffixText: 'km/jam',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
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
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          'JEJAKKU • ${widget.vehicle.name}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: 'Bersihkan Jejak Rute',
            onPressed: _showClearRouteDialog,
          ),
          IconButton(
            icon: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Icon(
                    _followLive
                        ? Icons.gps_fixed_rounded
                        : Icons.gps_not_fixed_rounded,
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
                      color: (moved40m ? AppColors.danger : AppColors.warning)
                          .withValues(alpha: 0.16),
                      borderColor: moved40m
                          ? AppColors.danger
                          : AppColors.warning,
                      borderStrokeWidth: 2,
                    ),
                  CircleMarker(
                    point: latestPoint,
                    radius: 18,
                    color:
                        ((crashAlert || moved40m || buzzerOn)
                                ? AppColors.danger
                                : AppColors.primary)
                            .withValues(alpha: 0.18),
                    borderColor:
                        ((crashAlert || moved40m || buzzerOn)
                                ? AppColors.danger
                                : AppColors.primary)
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
                      color: AppColors.primary,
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
                              ? AppColors.danger
                              : AppColors.warning,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.lock_rounded,
                          color: Colors.white,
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
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: Text(
                            '${speedKmh.toStringAsFixed(1)} km/jam',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: (crashAlert || buzzerOn)
                                ? AppColors.danger
                                : AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                          ),
                          child: Icon(
                            crashAlert
                                ? Icons.warning_amber_rounded
                                : (widget.vehicle.isMotor
                                      ? Icons.two_wheeler_rounded
                                      : Icons.directions_car_rounded),
                            color: Colors.white,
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
            top: 10,
            left: 12,
            right: isWideScreen ? null : 12,
            width: isWideScreen ? 460 : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (ApiService.useLocalDatabase) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'MODE OFFLINE HP (Data Statis)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 44,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              minimumSize: const Size(44, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadii.md,
                                ),
                              ),
                            ),
                            onPressed: () {
                              setState(() {
                                ApiService.useLocalDatabase = false;
                                _followLive = true;
                              });
                              _fetchLiveTracking(showSpinner: true);
                            },
                            child: const Text(
                              'Hubungkan Live',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                if (!ApiService.useLocalDatabase && isOnline && !gpsFix) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warningLight.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: AppColors.warning),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.satellite_alt_rounded,
                          size: 16,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _route.isEmpty
                                ? 'Modul GPS belum mengunci satelit ($sats SAT). Titik di peta masih posisi default. Arahkan antena GPS ke langit terbuka hingga LED GPS berkedip.'
                                : 'Sinyal satelit GPS lemah ($sats SAT). Menampilkan titik terakhir hingga GPS kembali mengunci satelit.',
                            style: const TextStyle(
                              fontSize: 10.8,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF92400E),
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.96),
                          foregroundColor: AppColors.primaryDark,
                          minimumSize: const Size(44, 44),
                          elevation: 1,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.md),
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
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        onPressed: () {
                          setState(() => _isSatelliteMap = !_isSatelliteMap);
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.96),
                          foregroundColor: AppColors.primaryDark,
                          minimumSize: const Size(44, 44),
                          elevation: 1,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 15),
                        label: const Text(
                          'Google Maps',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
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
                              backgroundColor: AppColors.danger,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.96),
                          foregroundColor: AppColors.primaryDark,
                          minimumSize: const Size(44, 44),
                          elevation: 1,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                        ),
                        icon: const Icon(Icons.directions_rounded, size: 16),
                        label: const Text(
                          'Rute Motor',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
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
                              backgroundColor: AppColors.danger,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Positioned(
            left: 12,
            right: isWideScreen ? null : 12,
            width: isWideScreen ? 460 : null,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(
                  color: hasAnyAlert ? AppColors.danger : Colors.transparent,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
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
                                color: const Color(0xFFCBD5E1),
                                borderRadius: BorderRadius.circular(99),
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
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: crashAlert
                                        ? AppColors.danger
                                        : const Color(0xFFFDECEC),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.danger),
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
                                                  color: Colors.white,
                                                  size: 22,
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      const Text(
                                                        'DARURAT: KECELAKAAN TERDETEKSI!',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                        ),
                                                      ),
                                                      Text(
                                                        'G-Force: ${impactG.toStringAsFixed(2)} G • Sudut Miring: ${tiltDeg.toStringAsFixed(1)}°',
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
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
                                              style: const TextStyle(
                                                color: AppColors.danger,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                      if (buzzerOn ||
                                          crashAlert ||
                                          moved40m) ...[
                                        const SizedBox(height: 8),
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: crashAlert
                                                ? Colors.white
                                                : AppColors.danger,
                                            foregroundColor: crashAlert
                                                ? AppColors.danger
                                                : Colors.white,
                                            minimumSize: const Size(44, 44),
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadii.sm,
                                                  ),
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.volume_off_rounded,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'Matikan Buzzer',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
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
                                      AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _metricBox(
                                      'Total Odo',
                                      '${odoKm.toStringAsFixed(1)} km',
                                      AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _metricBox(
                                      'Trip / Sat',
                                      '${tripDistKm.toStringAsFixed(2)}km • $sats',
                                      const Color.fromARGB(255, 0, 0, 0),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 8),

                              // Baris Kontrol Cepat Utama: Parkir, Cari Motor
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: parkingMode
                                            ? (theftAlert
                                                  ? AppColors.danger
                                                  : AppColors.warning)
                                            : AppColors.primaryLight,
                                        foregroundColor: parkingMode
                                            ? Colors.white
                                            : AppColors.primaryDark,
                                        disabledBackgroundColor: parkingMode
                                            ? (theftAlert
                                                  ? AppColors.danger
                                                  : AppColors.warning)
                                            : AppColors.primaryLight,
                                        disabledForegroundColor: parkingMode
                                            ? Colors.white
                                            : AppColors.primaryDark,
                                        minimumSize: const Size(44, 44),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                          horizontal: 6,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.md,
                                          ),
                                        ),
                                      ),
                                      icon: Icon(
                                        parkingMode
                                            ? Icons.lock_rounded
                                            : Icons.lock_open_rounded,
                                        size: 15,
                                      ),
                                      label: Text(
                                        parkingMode ? 'Terkunci' : 'Parkir',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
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
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _isFindingBike
                                            ? AppColors.warning
                                            : AppColors.primaryLight,
                                        foregroundColor: _isFindingBike
                                            ? Colors.white
                                            : AppColors.primaryDark,
                                        disabledBackgroundColor:
                                            AppColors.warning,
                                        disabledForegroundColor: Colors.white,
                                        minimumSize: const Size(44, 44),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                          horizontal: 6,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.md,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.campaign_rounded,
                                        size: 15,
                                      ),
                                      label: Text(
                                        _isFindingBike
                                            ? 'Bunyi...'
                                            : 'Cari Motor',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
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
                                          const SizedBox(height: 10),
                                          const Divider(
                                            height: 1,
                                            color: Color(0xFFE2E8F0),
                                          ),
                                          const SizedBox(height: 10),

                                          // Baris Sensor MPU6050 (ketuk untuk mengatur sensitivitas guncangan)
                                          Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadii.md,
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
                                                      horizontal: 10,
                                                      vertical: 8,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: crashAlert
                                                      ? AppColors.dangerLight
                                                      : (shakeAlert
                                                            ? AppColors
                                                                  .warningLight
                                                            : AppColors
                                                                  .background),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppRadii.md,
                                                      ),
                                                  border: Border.all(
                                                    color: crashAlert
                                                        ? AppColors.danger
                                                        : (shakeAlert
                                                              ? AppColors
                                                                    .warning
                                                              : const Color(
                                                                  0xFFD2DCE2,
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
                                                          ? AppColors.danger
                                                          : (mpuOk
                                                                ? AppColors
                                                                      .primaryDark
                                                                : AppColors
                                                                      .textMuted),
                                                    ),
                                                    const SizedBox(width: 7),
                                                    Expanded(
                                                      child: Text(
                                                        'Sensor • ${impactG.toStringAsFixed(2)} G • ${BackgroundAlertService.effectiveTiltDeg(tiltDeg).toStringAsFixed(1)}°',
                                                        style: TextStyle(
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: crashAlert
                                                              ? AppColors.danger
                                                              : AppColors
                                                                    .textPrimary,
                                                          fontFeatures: const [
                                                            FontFeature.tabularFigures(),
                                                          ],
                                                        ),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 7,
                                                            vertical: 3,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color:
                                                            (crashAlert
                                                                    ? AppColors
                                                                          .danger
                                                                    : (shakeAlert
                                                                          ? AppColors.warning
                                                                          : (mpuOk
                                                                                ? AppColors.success
                                                                                : AppColors.textMuted)))
                                                                .withValues(
                                                                  alpha: 0.16,
                                                                ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              AppRadii.sm,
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
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: crashAlert
                                                              ? AppColors.danger
                                                              : (shakeAlert
                                                                    ? AppColors
                                                                          .warning
                                                                    : (mpuOk
                                                                          ? AppColors.success
                                                                          : AppColors.textMuted)),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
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

                                          const SizedBox(height: 10),

                                          // Progress Servis Oli 2000 km
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Servis Oli: ${oilKm.toStringAsFixed(1)} / ${oilLimitKm.toStringAsFixed(0)} km',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              Text(
                                                remainKm > 0
                                                    ? 'Sisa ${remainKm.toStringAsFixed(1)} km'
                                                    : 'LEWAT ${remainKm.abs().toStringAsFixed(1)} km',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: remainKm <= 0
                                                      ? AppColors.danger
                                                      : AppColors.primary,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 5),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              99,
                                            ),
                                            child: LinearProgressIndicator(
                                              value: oilProgress,
                                              minHeight: 8,
                                              backgroundColor:
                                                  AppColors.primaryLight,
                                              color: oilAlert
                                                  ? AppColors.danger
                                                  : (oilProgress >= 0.8
                                                        ? AppColors.warning
                                                        : AppColors.primary),
                                            ),
                                          ),

                                          const SizedBox(height: 10),

                                          // Baris A: Batas Kecepatan & Matikan Buzzer
                                          Row(
                                            children: [
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: overspeed
                                                        ? AppColors.danger
                                                        : AppColors
                                                              .primaryLight,
                                                    foregroundColor: overspeed
                                                        ? Colors.white
                                                        : AppColors.primaryDark,
                                                    minimumSize: const Size(
                                                      44,
                                                      44,
                                                    ),
                                                    elevation: 0,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 10,
                                                          horizontal: 6,
                                                        ),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            AppRadii.md,
                                                          ),
                                                    ),
                                                  ),
                                                  icon: const Icon(
                                                    Icons.speed_rounded,
                                                    size: 16,
                                                  ),
                                                  label: Text(
                                                    'Batas ${speedLimitKmh.toStringAsFixed(0)} km/j',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  onPressed: () =>
                                                      _showSpeedLimitDialog(
                                                        speedLimitKmh,
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        AppColors.danger,
                                                    foregroundColor:
                                                        Colors.white,
                                                    minimumSize: const Size(
                                                      44,
                                                      44,
                                                    ),
                                                    elevation: 0,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 10,
                                                          horizontal: 6,
                                                        ),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            AppRadii.md,
                                                          ),
                                                    ),
                                                  ),
                                                  icon: const Icon(
                                                    Icons.volume_off_rounded,
                                                    size: 16,
                                                  ),
                                                  label: const Text(
                                                    'Matikan Buzzer',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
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

                                          const SizedBox(height: 8),

                                          // Baris B: Reset Oli & Odo & Tes Buzzer
                                          Row(
                                            children: [
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        AppColors.primary,
                                                    foregroundColor:
                                                        Colors.white,
                                                    minimumSize: const Size(
                                                      44,
                                                      44,
                                                    ),
                                                    elevation: 0,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 10,
                                                          horizontal: 6,
                                                        ),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            AppRadii.md,
                                                          ),
                                                    ),
                                                  ),
                                                  icon: const Icon(
                                                    Icons.build_circle_outlined,
                                                    size: 16,
                                                  ),
                                                  label: const Text(
                                                    'Reset Oli & Odo',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  onPressed: () async {
                                                    final ok = await showDialog<bool>(
                                                      context: context,
                                                      builder: (ctx) => AlertDialog(
                                                        title: const Text(
                                                          'Reset Oli & Odometer?',
                                                        ),
                                                        content: const Text(
                                                          'Penghitung servis oli (2.000 km) dan Total Odometer akan dikembalikan ke 0 km.',
                                                        ),
                                                        actions: [
                                                          TextButton(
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
                                                                  Colors.white,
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
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: OutlinedButton(
                                                  style: OutlinedButton.styleFrom(
                                                    foregroundColor:
                                                        AppColors.primary,
                                                    minimumSize: const Size(
                                                      44,
                                                      44,
                                                    ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 10,
                                                          horizontal: 6,
                                                        ),
                                                    side: const BorderSide(
                                                      color: AppColors.primary,
                                                    ),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            AppRadii.md,
                                                          ),
                                                    ),
                                                  ),
                                                  onPressed: () => _sendAction(
                                                    ApiService.testBuzzer,
                                                    'Perintah TES BUZZER dikirim ke perangkat',
                                                  ),
                                                  child: const Text(
                                                    'Tes Buzzer',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),

                                          const SizedBox(height: 8),

                                          // Baris C: Simulasi Servis 2000 km
                                          SizedBox(
                                            width: double.infinity,
                                            child: OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    AppColors.primary,
                                                minimumSize: const Size(44, 44),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 10,
                                                      horizontal: 8,
                                                    ),
                                                side: const BorderSide(
                                                  color: AppColors.primary,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppRadii.md,
                                                      ),
                                                ),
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
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),

                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.place_outlined,
                                                size: 14,
                                                color: AppColors.textMuted,
                                              ),
                                              const SizedBox(width: 5),
                                              Expanded(
                                                child: Text(
                                                  _currentAddress,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color:
                                                        AppColors.textSecondary,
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

  Widget _metricBox(String label, String value, Color valColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: valColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
