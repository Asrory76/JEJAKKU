import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/constants/app_colors.dart';
import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';

class TrackingPage extends StatefulWidget {
  final VehicleModel vehicle;

  const TrackingPage({super.key, required this.vehicle});

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  static const LatLng jogjaDefault = LatLng(-7.743462, 110.354662);
  late final MapController _mapController;
  Timer? _pollTimer;

  List<LatLng> _route = [];
  bool _isLoading = false;
  bool _hasCenteredOnce = false;
  bool _isFindingBike = false;
  Timer? _findBikeTimer;
  bool? _optimisticParkingMode;
  Timer? _parkingSyncTimer;
  bool _crashDialogShown = false;
  String _currentAddress = 'Menunggu sinyal GPS ESP32...';
  Map<String, dynamic> _telemetry = {};

  @override
  void initState() {
    super.initState();
    _mapController = MapController();

    if (widget.vehicle.telemetry != null) {
      _telemetry = Map<String, dynamic>.from(widget.vehicle.telemetry!);
    }

    if (widget.vehicle.lastPosition != null) {
      final lat = (widget.vehicle.lastPosition!['lat'] as num?)?.toDouble();
      final lng = (widget.vehicle.lastPosition!['lng'] as num?)?.toDouble();
      if (lat != null && lng != null && (lat != 0 || lng != 0)) {
        _route = [LatLng(lat, lng)];
        if (widget.vehicle.lastPosition!['address'] != null) {
          _currentAddress = widget.vehicle.lastPosition!['address'].toString();
        }
      }
    }

    _fetchLiveTracking(showSpinner: true);
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      _fetchLiveTracking(showSpinner: false);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _findBikeTimer?.cancel();
    _parkingSyncTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchLiveTracking({bool showSpinner = false}) async {
    if (widget.vehicle.id == null) return;
    if (showSpinner && mounted) setState(() => _isLoading = true);

    try {
      final bundle = await ApiService.getTrackingBundle(widget.vehicle.id!);
      if (!mounted || bundle == null) return;

      final history = (bundle['history'] as List<Map<String, dynamic>>?) ?? [];
      final telemetry =
          (bundle['telemetry'] as Map<String, dynamic>?) ?? <String, dynamic>{};

      final List<LatLng> fetchedPoints = history.map((p) {
        final lat = (p['lat'] as num).toDouble();
        final lng = (p['lng'] as num).toDouble();
        return LatLng(lat, lng);
      }).toList();

      setState(() {
        _telemetry = telemetry;
        if (fetchedPoints.isNotEmpty) {
          _route = fetchedPoints;
          final last = history.last;
          if (last['address'] != null &&
              last['address'].toString().isNotEmpty) {
            _currentAddress = last['address'].toString();
          }
        }
      });

      if (_route.isNotEmpty && (!_hasCenteredOnce || showSpinner)) {
        _hasCenteredOnce = true;
        _mapController.move(_route.last, 15.5);
      }

      final bool isCrash = telemetry['crashAlert'] == true;
      if (isCrash && !_crashDialogShown && mounted) {
        _crashDialogShown = true;
        final double gVal = (telemetry['impactG'] as num?)?.toDouble() ?? 0.0;
        final double tiltVal = (telemetry['tiltDeg'] as num?)?.toDouble() ?? 0.0;
        _showCrashAlertDialog(gVal, tiltVal);
      } else if (!isCrash) {
        _crashDialogShown = false;
      }
    } catch (e) {
      debugPrint('Error fetching tracking data: $e');
    } finally {
      if (showSpinner && mounted) setState(() => _isLoading = false);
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
            Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 28),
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
              'Sensor GY-521 MPU6050 pada ${widget.vehicle.name} (${widget.vehicle.plate}) mendeteksi benturan keras atau kendaraan jatuh.',
              style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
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
                  Container(width: 1, height: 32, color: const Color(0xFFF5B7B1)),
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
              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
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
                'Alarm kecelakaan & buzzer dimatikan pada ESP32',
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
    final controller =
        TextEditingController(text: currentLimit.toStringAsFixed(0));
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
    final LatLng latestPoint = _route.isNotEmpty ? _route.last : jogjaDefault;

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
    final bool mpuOk = _telemetry['mpuOk'] == true;
    final bool crashAlert = _telemetry['crashAlert'] == true;
    final double impactG = (_telemetry['impactG'] as num?)?.toDouble() ?? 0.0;
    final double tiltDeg = (_telemetry['tiltDeg'] as num?)?.toDouble() ?? 0.0;
    final bool buzzerOn = _telemetry['buzzerOn'] == true;
    final double oilProgress = (oilKm / oilLimitKm).clamp(0.0, 1.0);
    final double remainKm = oilLimitKm - oilKm;
    final bool hasAnyAlert =
        crashAlert || theftAlert || overspeed || oilAlert || buzzerOn;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          'JEJAKKU (DEMO) • ${widget.vehicle.name}',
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
                : const Icon(Icons.my_location_rounded),
            tooltip: 'Pusatkan ke Posisi GPS',
            onPressed: _isLoading
                ? null
                : () => _fetchLiveTracking(showSpinner: true),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: latestPoint,
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.jejakku_demo',
              ),
              if (_route.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _route,
                      strokeWidth: 5,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (parkingMode && (parkLat != 0 || parkLng != 0))
                    Marker(
                      point: LatLng(parkLat, parkLng),
                      width: 36,
                      height: 36,
                      child: Container(
                        decoration: BoxDecoration(
                          color: theftAlert ? AppColors.danger : AppColors.warning,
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
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),

          // PANEL TELEMETRI + ODOMETER 2000 KM + KONTROL BUZZER
          Positioned(
            left: 12,
            right: 12,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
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
                      child: crashAlert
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
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'DARURAT: KECELAKAAN TERDETEKSI!',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      Text(
                                        'G-Force: ${impactG.toStringAsFixed(2)} G • Sudut Miring: ${tiltDeg.toStringAsFixed(1)}°',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              theftAlert
                                  ? 'ANTI-MALING AKTIF! Motor bergeser ${parkingDistM.toStringAsFixed(0)} m dari titik parkir!'
                                  : (overspeed
                                      ? 'OVERSPEED! ${speedKmh.toStringAsFixed(1)} km/j melebihi batas ${speedLimitKmh.toStringAsFixed(0)} km/j!'
                                      : (oilAlert
                                          ? (buzzerOn
                                              ? 'BUZZER AKTIF! Sudah 2.000 km — Waktunya ganti oli!'
                                              : 'Pengingat: Sudah mencapai 2.000 km (Ganti Oli)')
                                          : 'TES BUZZER AKTIF — Tekan Matikan Buzzer untuk berhenti')),
                              style: const TextStyle(
                                color: AppColors.danger,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                    ),

                  // Baris Kecepatan, Trip, Total Odometer, Satelit
                  Row(
                    children: [
                      Expanded(
                        child: _metricBox(
                          'Kecepatan',
                          '${speedKmh.toStringAsFixed(1)} km/j',
                          AppColors.primary,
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
                          AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Status Sensor Kecelakaan (GY-521 MPU6050: G-Force & Sudut Miring)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: crashAlert
                          ? const Color(0xFFFDECEC)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: crashAlert
                            ? AppColors.danger
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          crashAlert
                              ? Icons.warning_amber_rounded
                              : Icons.sensors_rounded,
                          size: 16,
                          color: crashAlert
                              ? AppColors.danger
                              : (mpuOk
                                  ? AppColors.primary
                                  : AppColors.textMuted),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'MPU6050 • ${impactG.toStringAsFixed(2)} G • Miring ${tiltDeg.toStringAsFixed(1)}°',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: crashAlert
                                  ? AppColors.danger
                                  : AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (crashAlert
                                    ? AppColors.danger
                                    : (mpuOk
                                        ? AppColors.success
                                        : AppColors.textMuted))
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            crashAlert
                                ? 'KECELAKAAN'
                                : (mpuOk ? 'Aktif' : 'Offline'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: crashAlert
                                  ? AppColors.danger
                                  : (mpuOk
                                      ? AppColors.success
                                      : AppColors.textMuted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Progress Servis Oli 2000 km
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: oilProgress,
                      minHeight: 8,
                      backgroundColor: AppColors.primaryLight,
                      color: oilAlert
                          ? AppColors.danger
                          : (oilProgress >= 0.8
                              ? AppColors.warning
                              : AppColors.primary),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Baris Kontrol Cepat: Kunci Parkir, Cari Motor, Atur Speed Limit
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: parkingMode
                                ? (theftAlert
                                    ? AppColors.danger
                                    : AppColors.warning)
                                : const Color(0xFFE8F4F6),
                            foregroundColor: parkingMode
                                ? Colors.white
                                : AppColors.primary,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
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
                          onPressed: () async {
                            final targetMode = !parkingMode;
                            _parkingSyncTimer?.cancel();
                            setState(() {
                              _optimisticParkingMode = targetMode;
                              _telemetry['parkingMode'] = targetMode;
                              if (!targetMode) {
                                _telemetry['theftAlert'] = false;
                              }
                            });
                            final id = widget.vehicle.id;
                            if (id == null) return;
                            final ok =
                                await ApiService.setParkingMode(id, targetMode);
                            if (!mounted) return;
                            if (!ok) {
                              setState(() {
                                _optimisticParkingMode = null;
                                _telemetry['parkingMode'] = !targetMode;
                              });
                            } else {
                              _parkingSyncTimer =
                                  Timer(const Duration(seconds: 5), () {
                                if (mounted) {
                                  setState(() => _optimisticParkingMode = null);
                                }
                              });
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? (targetMode
                                          ? 'Kunci Parkir (Anti-Maling) DIAKTIFKAN!'
                                          : 'Kunci Parkir DIMATIKAN')
                                      : 'Gagal mengirim perintah ke server',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isFindingBike
                                ? AppColors.warning
                                : const Color(0xFFE8F4F6),
                            foregroundColor: _isFindingBike
                                ? Colors.white
                                : AppColors.primary,
                            disabledBackgroundColor: AppColors.warning,
                            disabledForegroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.campaign_rounded, size: 15),
                          label: Text(
                            _isFindingBike ? 'Bunyi...' : 'Cari Motor',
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
                                  if (id == null) return;
                                  _findBikeTimer?.cancel();
                                  setState(() => _isFindingBike = true);
                                  final ok = await ApiService.findBike(id);
                                  if (!mounted) return;
                                  if (ok) {
                                    // Warna tetap aktif sesuai durasi ESP32 menerima + 3x bunyi buzzer (~2,4 detik)
                                    _findBikeTimer = Timer(
                                      const Duration(milliseconds: 2400),
                                      () {
                                        if (mounted) {
                                          setState(
                                            () => _isFindingBike = false,
                                          );
                                        }
                                      },
                                    );
                                  } else {
                                    setState(() => _isFindingBike = false);
                                  }
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ok
                                            ? 'Cari Motor: buzzer berbunyi 3x!'
                                            : 'Gagal mengirim perintah ke server',
                                      ),
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: overspeed
                                ? AppColors.danger
                                : const Color(0xFFE8F4F6),
                            foregroundColor: overspeed
                                ? Colors.white
                                : AppColors.primary,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.speed_rounded, size: 15),
                          label: Text(
                            '${speedLimitKmh.toStringAsFixed(0)} km/j',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () => _showSpeedLimitDialog(speedLimitKmh),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Tombol Utama: Matikan Buzzer & Reset Oli & Odo
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.danger,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.volume_off_rounded, size: 18),
                          label: const Text(
                            'Matikan Buzzer',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () => _sendAction(
                            ApiService.turnOffBuzzer,
                            'Perintah MATIKAN BUZZER dikirim ke ESP32',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.build_circle_outlined, size: 18),
                          label: const Text(
                            'Reset Oli & Odo',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Reset Oli & Odometer?'),
                                content: const Text(
                                  'Penghitung servis oli (2.000 km) dan Total Odometer akan dikembalikan ke 0 km.',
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
                                    child: const Text('Ya, Reset'),
                                  ),
                                ],
                              ),
                            );
                            if (ok == true) {
                              await _sendAction(
                                ApiService.resetOdometer,
                                'Oli & Total Odometer di-reset ke 0 km',
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // [TOMBOL TES SEMENTARA — HAPUS ROW INI SAAT PRODUKSI 100%]
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            side: const BorderSide(color: AppColors.primary),
                          ),
                          onPressed: () => _sendAction(
                            (id) => ApiService.simulateOil2000Km(id, km: 2000),
                            'Simulasi 2.000 km dikirim ke ESP32',
                          ),
                          child: const Text(
                            'Simulasi 2000km',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            side: const BorderSide(color: AppColors.primary),
                          ),
                          onPressed: () => _sendAction(
                            ApiService.testBuzzer,
                            'Perintah TES BUZZER dikirim ke ESP32',
                          ),
                          child: const Text(
                            'Tes Buzzer',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 9,
                        color: gpsFix
                            ? AppColors.success
                            : (isOnline ? AppColors.warning : AppColors.danger),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          gpsFix
                              ? 'GPS Aktif • $_currentAddress'
                              : (isOnline
                                  ? 'ESP32 Online (Mencari satelit...) • $_currentAddress'
                                  : 'ESP32 Offline (Belum ada data baru)'),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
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
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
