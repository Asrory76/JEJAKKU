import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';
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
  bool _isLoading = false;
  bool _crashDialogShown = false;
  Timer? _autoRefreshTimer;

  final List<VehicleModel> _vehicles = [];

  @override
  void initState() {
    super.initState();
    _fetchVehicles();
    _autoRefreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _fetchVehicles(silent: true),
    );
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchVehicles({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final fetched = await ApiService.getVehicles();
      if (mounted) {
        setState(() {
          _vehicles.clear();
          _vehicles.addAll(fetched);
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
      }
    } catch (e) {
      debugPrint('Info: Server fetch failed: $e');
    } finally {
      if (!silent && mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _addVehicle(VehicleModel vehicle) async {
    try {
      final newVehicle = await ApiService.addVehicle(
        name: vehicle.name,
        plate: vehicle.plate,
        isMotor: vehicle.isMotor,
      );
      if (mounted) {
        setState(() {
          _vehicles.add(newVehicle);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Armada berhasil disimpan ke database!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _vehicles.add(vehicle);
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Tersimpan lokal: $e')));
      }
    }
  }

  void _showAddVehicleDialog() {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController plateController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text(
            'Tambah Armada',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Masukkan informasi kendaraan yang ingin dipantau.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Nama Kendaraan',
                  hintText: 'Contoh: Honda Vario 160',
                  prefixIcon: const Icon(Icons.two_wheeler_rounded),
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
                  prefixIcon: const Icon(Icons.confirmation_number_outlined),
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
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty ||
                    plateController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Nama dan nomor kendaraan wajib diisi.'),
                    ),
                  );
                  return;
                }

                final VehicleModel newVehicle = VehicleModel(
                  name: nameController.text.trim(),
                  plate: plateController.text.trim().toUpperCase(),
                  isMotor: true,
                );

                Navigator.pop(ctx);
                _addVehicle(newVehicle);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Tambah'),
            ),
          ],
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

  void _openTracking(VehicleModel vehicle) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TrackingPage(vehicle: vehicle)),
    ).then((_) => _fetchVehicles(silent: true));
  }

  @override
  Widget build(BuildContext context) {
    final activeVehicle = _vehicles.isNotEmpty ? _vehicles.first : null;
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 240, 243, 244),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            HomeHeader(
              selectedIndex: _selectedIndex,
              isLoading: _isLoading,
              vehicle: activeVehicle,
              onRefresh: _fetchVehicles,
              onProfileTap: () {
                setState(() => _selectedIndex = 2);
              },
            ),

            // Content tabs
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  HomeContent(
                    vehicle: activeVehicle,
                    onTrack: () {
                      if (activeVehicle != null) {
                        _openTracking(activeVehicle);
                      }
                    },
                    onAddVehicle: _showAddVehicleDialog,
                    onRefresh: _fetchVehicles,
                  ),
                  SearchContent(
                    vehicles: _vehicles,
                    onVehicleTap: _openTracking,
                  ),
                  AccountContent(
                    vehicles: _vehicles,
                    onAddVehicle: _addVehicle,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      // Bottom navigation bar
      bottomNavigationBar: HomeBottomNav(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}
