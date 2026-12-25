import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';
import '../../services/background_alert_service.dart';
import '../tracking/tracking_screen.dart';
import 'tabs/account_tab.dart';
import 'tabs/home_tab.dart';
import 'tabs/search_tab.dart';
import 'widgets/home_bottom_nav.dart';
import 'widgets/home_header.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  int? _selectedVehicleId;
  bool _isLoading = false;
  bool _isInitialLoading = true;
  bool _isPollingVehicles = false;
  String? _loadError;
  bool _crashDialogShown = false;
  bool _movedDialogShown = false;
  bool _wasShakeAlert = false;
  Timer? _autoRefreshTimer;

  final List<VehicleModel> _vehicles = [];

  @override
  void initState() {
    super.initState();
    BackgroundAlertService.revision.addListener(_onShakeSettingsRevision);
    BackgroundAlertService.syncConfig(
      baseUrl: ApiService.baseUrl,
      token: ApiService.token,
    );
    _fetchVehicles();
    _autoRefreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _fetchVehicles(silent: true),
    );
  }

  void _onShakeSettingsRevision() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    BackgroundAlertService.revision.removeListener(_onShakeSettingsRevision);
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  VehicleModel? get _activeVehicle {
    if (_vehicles.isEmpty) return null;
    if (_selectedVehicleId != null) {
      for (final v in _vehicles) {
        if (v.id == _selectedVehicleId) return v;
      }
    }
    return _vehicles.first;
  }

  void _selectVehicle(VehicleModel vehicle, {bool goToHome = false}) {
    setState(() {
      _selectedVehicleId = vehicle.id;
      if (goToHome) _selectedIndex = 0;
    });
  }

  Future<void> _fetchVehicles({bool silent = false}) async {
    if (_isPollingVehicles && silent) return;
    _isPollingVehicles = true;
    if (!silent && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final fetched = await ApiService.getVehicles();
      if (mounted) {
        setState(() {
          _loadError = null;
          _isInitialLoading = false;
          _vehicles.clear();
          _vehicles.addAll(fetched);
          if (_selectedVehicleId == null && fetched.isNotEmpty) {
            _selectedVehicleId = fetched.first.id;
          }
        });
        VehicleModel? crashedVehicle;
        for (final v in fetched) {
          if (v.crashAlert) {
            crashedVehicle = v;
            break;
          }
        }
        if (crashedVehicle != null && !_crashDialogShown) {
          _crashDialogShown = true;
          _showHomeCrashDialog(crashedVehicle);
        } else if (crashedVehicle == null) {
          _crashDialogShown = false;
        }

        VehicleModel? movedVehicle;
        for (final v in fetched) {
          if (v.moved40mAlert && !v.crashAlert) {
            movedVehicle = v;
            break;
          }
        }
        if (movedVehicle != null && !_movedDialogShown) {
          _movedDialogShown = true;
          _showHomeMoved40mDialog(movedVehicle);
        } else if (movedVehicle == null) {
          _movedDialogShown = false;
        }

        VehicleModel? shakenVehicle;
        for (final v in fetched) {
          if (v.shakeAlert && !v.crashAlert && !v.moved40mAlert) {
            shakenVehicle = v;
            break;
          }
        }
        if (shakenVehicle != null && !_wasShakeAlert) {
          _wasShakeAlert = true;
          BackgroundAlertService.maybeTriggerHardwareBeep(
            vehicleId: shakenVehicle.id,
            sendBeep: ApiService.findBike,
          );
        } else if (shakenVehicle == null) {
          _wasShakeAlert = false;
        }
      }
    } catch (e) {
      debugPrint('Info: Server fetch failed: $e');
      if (mounted) {
        setState(() {
          _isInitialLoading = false;
          _loadError = e.toString().replaceAll('Exception: ', '');
        });
      }
    } finally {
      _isPollingVehicles = false;
      if (!silent && mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _addVehicle(VehicleModel vehicle) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final newVehicle = await ApiService.addVehicle(
        name: vehicle.name,
        plate: vehicle.plate,
        isMotor: vehicle.isMotor,
      );
      if (mounted) {
        setState(() {
          if (!_vehicles.any((v) => v.id == newVehicle.id)) {
            _vehicles.add(newVehicle);
          }
          _selectedVehicleId = newVehicle.id;
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              '${newVehicle.name} ditambahkan dan dipilih sebagai armada aktif.',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
        _fetchVehicles(silent: true);
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menambah armada: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _updateVehicle(VehicleModel vehicle) async {
    final id = vehicle.id;
    if (id == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final updated = await ApiService.updateVehicle(
        id: id,
        name: vehicle.name,
        plate: vehicle.plate,
        isMotor: vehicle.isMotor,
      );
      if (mounted) {
        setState(() {
          final idx = _vehicles.indexWhere((v) => v.id == id);
          if (idx != -1) {
            final old = _vehicles[idx];
            _vehicles[idx] = updated.copyWith(
              lastPosition: updated.lastPosition ?? old.lastPosition,
              telemetry: updated.telemetry ?? old.telemetry,
            );
          }
          if (_selectedVehicleId == id) {
            _selectedVehicleId = updated.id;
          }
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text('${updated.name} berhasil diperbarui.'),
            duration: const Duration(seconds: 2),
          ),
        );
        _fetchVehicles(silent: true);
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Gagal memperbarui armada: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _deleteVehicle(VehicleModel vehicle) async {
    final id = vehicle.id;
    if (id == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ok = await ApiService.deleteVehicle(id);
      if (!mounted) return;
      if (ok) {
        setState(() {
          _vehicles.removeWhere((v) => v.id == id);
          if (_selectedVehicleId == id) {
            _selectedVehicleId =
                _vehicles.isNotEmpty ? _vehicles.first.id : null;
          }
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text('${vehicle.name} berhasil dihapus.'),
            duration: const Duration(seconds: 2),
          ),
        );
        _fetchVehicles(silent: true);
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Gagal menghapus armada.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menghapus armada: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  void _confirmDeleteVehicle(VehicleModel vehicle) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Hapus Armada?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Hapus ${vehicle.name} (${vehicle.plate}) dari daftar armada? Riwayat rute kendaraan ini juga akan dihapus.',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _deleteVehicle(vehicle);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showAddVehicleDialog() => _showVehicleFormDialog();

  void _showVehicleFormDialog({VehicleModel? existing}) {
    final bool isEdit = existing != null;
    final TextEditingController nameController =
        TextEditingController(text: existing?.name ?? '');
    final TextEditingController plateController =
        TextEditingController(text: existing?.plate ?? '');
    bool isMotor = existing?.isMotor ?? true;

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              title: Text(
                isEdit ? 'Edit Armada' : 'Tambah Armada',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Masukkan informasi kendaraan yang ingin dipantau.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            onTap: () => setDialogState(() => isMotor = true),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isMotor
                                    ? AppColors.primary
                                    : AppColors.primaryLight,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.md),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.two_wheeler_rounded,
                                    size: 18,
                                    color: isMotor
                                        ? Colors.white
                                        : AppColors.primaryDark,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Motor',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: isMotor
                                          ? Colors.white
                                          : AppColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            onTap: () => setDialogState(() => isMotor = false),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: !isMotor
                                    ? AppColors.primary
                                    : AppColors.primaryLight,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.md),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.directions_car_rounded,
                                    size: 18,
                                    color: !isMotor
                                        ? Colors.white
                                        : AppColors.primaryDark,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Mobil',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: !isMotor
                                          ? Colors.white
                                          : AppColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Nama Kendaraan',
                      hintText: isMotor
                          ? 'Contoh: Honda Vario 160'
                          : 'Contoh: Toyota Avanza',
                      prefixIcon: Icon(
                        isMotor
                            ? Icons.two_wheeler_rounded
                            : Icons.directions_car_rounded,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: plateController,
                    decoration: InputDecoration(
                      labelText: 'Nomor Kendaraan',
                      hintText: 'Contoh: AB 1234 XY',
                      prefixIcon:
                          const Icon(Icons.confirmation_number_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (nameController.text.trim().isEmpty ||
                        plateController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Nama dan nomor kendaraan wajib diisi.'),
                        ),
                      );
                      return;
                    }

                    final cleanName = nameController.text.trim();
                    final cleanPlate =
                        plateController.text.trim().toUpperCase();

                    Navigator.pop(ctx);
                    if (isEdit) {
                      _updateVehicle(
                        existing.copyWith(
                          name: cleanName,
                          plate: cleanPlate,
                          isMotor: isMotor,
                        ),
                      );
                    } else {
                      _addVehicle(
                        VehicleModel(
                          name: cleanName,
                          plate: cleanPlate,
                          isMotor: isMotor,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(isEdit ? 'Simpan' : 'Tambah'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showHomeCrashDialog(VehicleModel vehicle) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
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
        content: Text(
          '${vehicle.name} (${vehicle.plate}) mengirim sinyal darurat kecelakaan!\n\n'
          '• G-Force: ${vehicle.impactG.toStringAsFixed(2)} G\n'
          '• Sudut Kemiringan: ${vehicle.tiltDeg.toStringAsFixed(1)}°\n\n'
          'Buka peta pelacakan untuk melihat posisi kendaraan atau matikan sirene jika ini alarm palsu.',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              if (vehicle.id != null) {
                await ApiService.turnOffBuzzer(vehicle.id!);
                _fetchVehicles(silent: true);
              }
            },
            child: const Text(
              'Matikan Sirene',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.location_on_rounded, size: 16),
            label: const Text('Lihat di Peta'),
            onPressed: () {
              Navigator.pop(ctx);
              _openTracking(vehicle);
            },
          ),
        ],
      ),
    );
  }

  void _showHomeMoved40mDialog(VehicleModel vehicle) {
    if (!mounted) return;
    final double shownDist =
        vehicle.parkingDistM >= 40.0 ? vehicle.parkingDistM : 40.0;
    showDialog<void>(
      context: context,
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
          '${vehicle.name} (${vehicle.plate}) terdeteksi bergeser sejauh ${shownDist.toStringAsFixed(0)} meter dari titik parkir (batas aman 40 meter) dan alarm GPS sedang berbunyi!\n\n'
          'Segera periksa lokasi motor di peta atau matikan alarm jika motor sedang Anda pindahkan.',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              if (vehicle.id != null) {
                await ApiService.turnOffBuzzer(vehicle.id!);
                _fetchVehicles(silent: true);
              }
            },
            child: const Text(
              'Matikan Alarm',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.location_on_rounded, size: 16),
            label: const Text('Lacak Motor'),
            onPressed: () {
              Navigator.pop(ctx);
              _openTracking(vehicle);
            },
          ),
        ],
      ),
    );
  }

  void _openTracking(VehicleModel vehicle) {
    if (vehicle.id != null) {
      setState(() => _selectedVehicleId = vehicle.id);
    }
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => TrackingPage(vehicle: vehicle)),
    ).then((_) => _fetchVehicles(silent: true));
  }

  @override
  Widget build(BuildContext context) {
    final activeVehicle = _activeVehicle;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            HomeHeader(
              selectedIndex: _selectedIndex,
              isLoading: _isLoading,
              vehicle: activeVehicle,
              onRefresh: _fetchVehicles,
              onProfileTap: () {
                setState(() => _selectedIndex = 2);
              },
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: [
                      HomeContent(
                        vehicle: activeVehicle,
                        vehicles: _vehicles,
                        onSelectVehicle: (v) => _selectVehicle(v),
                        isInitialLoading: _isInitialLoading,
                        errorMessage: _loadError,
                        onTrack: () {
                          if (activeVehicle != null) {
                            _openTracking(activeVehicle);
                          }
                        },
                        onAddVehicle: _showAddVehicleDialog,
                        onRefresh: _fetchVehicles,
                        onSwitchLocalMode: () {
                          setState(() {
                            ApiService.useLocalDatabase = true;
                            _loadError = null;
                          });
                          _fetchVehicles();
                        },
                      ),
                      SearchContent(
                        vehicles: _vehicles,
                        selectedVehicleId: activeVehicle?.id,
                        onSelectVehicle: (v) =>
                            _selectVehicle(v, goToHome: true),
                        onVehicleTap: _openTracking,
                      ),
                      AccountContent(
                        vehicles: _vehicles,
                        selectedVehicleId: activeVehicle?.id,
                        onSelectVehicle: (v) {
                          _selectVehicle(v, goToHome: true);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Armada aktif: ${v.name}'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        onTrackVehicle: _openTracking,
                        onAddVehicle: _addVehicle,
                        onOpenAddVehicle: _showAddVehicleDialog,
                        onEditVehicle: (v) =>
                            _showVehicleFormDialog(existing: v),
                        onDeleteVehicle: _confirmDeleteVehicle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: HomeBottomNav(
            currentIndex: _selectedIndex,
            onTap: (index) {
              setState(() {
                _selectedIndex = index;
              });
            },
          ),
        ),
      ),
    );
  }
}
