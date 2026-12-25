import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/vehicle_model.dart';

class SearchContent extends StatefulWidget {
  final List<VehicleModel> vehicles;
  final int? selectedVehicleId;
  final ValueChanged<VehicleModel>? onSelectVehicle;
  final ValueChanged<VehicleModel> onVehicleTap;

  const SearchContent({
    super.key,
    required this.vehicles,
    this.selectedVehicleId,
    this.onSelectVehicle,
    required this.onVehicleTap,
  });

  @override
  State<SearchContent> createState() => _SearchContentState();
}

class _SearchContentState extends State<SearchContent> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedFilter = 'Semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<VehicleModel> get _filteredVehicles {
    List<VehicleModel> list = widget.vehicles;

    if (_selectedFilter == 'Motor') {
      list = list.where((v) => v.isMotor).toList();
    } else if (_selectedFilter == 'Mobil') {
      list = list.where((v) => !v.isMotor).toList();
    }

    if (_query.trim().isEmpty) {
      return list;
    }

    final String q = _query.toLowerCase();

    return list.where((vehicle) {
      return vehicle.name.toLowerCase().contains(q) ||
          vehicle.plate.toLowerCase().contains(q);
    }).toList();
  }

  void _openFavoriteOnMap({
    required String label,
    required double lat,
    required double lng,
  }) {
    final baseVehicle = widget.vehicles.isNotEmpty
        ? widget.vehicles.first
        : const VehicleModel(
            name: 'Pratinjau Lokasi Favorit',
            plate: 'LOKASI',
            isMotor: true,
          );
    final preview = baseVehicle.copyWith(
      lastPosition: <String, dynamic>{
        'lat': lat,
        'lng': lng,
        'address': label,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
    widget.onVehicleTap(preview);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cari',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Cari kendaraan atau lokasi yang ingin kamu pantau.',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),

          const SizedBox(height: 20),

          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _query = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Cari nama kendaraan atau nomor pelat...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.primary,
              ),
              suffixIcon: IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _query = '';
                  });
                },
                tooltip: 'Bersihkan pencarian',
                icon: const Icon(Icons.clear_rounded, color: AppColors.primary),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.lg),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _filterButton(
                  icon: Icons.grid_view_rounded,
                  title: 'Semua',
                  active: _selectedFilter == 'Semua',
                  onTap: () => setState(() => _selectedFilter = 'Semua'),
                ),
                const SizedBox(width: 10),
                _filterButton(
                  icon: Icons.two_wheeler_rounded,
                  title: 'Motor',
                  active: _selectedFilter == 'Motor',
                  onTap: () => setState(() => _selectedFilter = 'Motor'),
                ),
                const SizedBox(width: 10),
                _filterButton(
                  icon: Icons.directions_car_rounded,
                  title: 'Mobil',
                  active: _selectedFilter == 'Mobil',
                  onTap: () => setState(() => _selectedFilter = 'Mobil'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Kendaraan Saya',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 12),

          if (_filteredVehicles.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 40,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Kendaraan tidak ditemukan',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

          ..._filteredVehicles.map(
            (vehicle) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _vehicleCard(
                icon: vehicle.isMotor
                    ? Icons.two_wheeler_rounded
                    : Icons.directions_car_rounded,
                name: vehicle.name,
                plate: vehicle.plate,
                status: vehicle.statusLabel,
                statusColor: vehicle.isGpsFix
                    ? AppColors.success
                    : (vehicle.isGpsOnline
                        ? AppColors.warning
                        : AppColors.danger),
                satellites: vehicle.satellites,
                odometerKm: vehicle.odometerKm,
                isSelected: vehicle.id != null &&
                    vehicle.id == widget.selectedVehicleId,
                onTap: () => widget.onVehicleTap(vehicle),
              ),
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Titik Lokasi Cepat',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Column(
              children: [
                _favoriteLocation(
                  icon: Icons.home_rounded,
                  title: 'Pusat Kota Yogyakarta',
                  location: 'Tugu Yogyakarta (-7.7829, 110.3671) • Buka di Peta',
                  onTap: () => _openFavoriteOnMap(
                    label: 'Tugu Yogyakarta',
                    lat: -7.782889,
                    lng: 110.367083,
                  ),
                ),
                const Divider(),
                _favoriteLocation(
                  icon: Icons.school_rounded,
                  title: 'Kampus UTY',
                  location:
                      'Universitas Teknologi Yogyakarta (-7.7473, 110.3554) • Buka di Peta',
                  onTap: () => _openFavoriteOnMap(
                    label: 'Kampus Universitas Teknologi Yogyakarta',
                    lat: -7.747333,
                    lng: 110.355389,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _filterButton({
    required IconData icon,
    required String title,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: active ? Colors.white : AppColors.primary,
              ),
              const SizedBox(width: 7),
              Text(
                title,
                style: TextStyle(
                  color: active ? Colors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _vehicleCard({
    required IconData icon,
    required String name,
    required String plate,
    required String status,
    required Color statusColor,
    required int satellites,
    required double odometerKm,
    bool isSelected = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: AppColors.primary, width: 1.5)
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : AppColors.primary,
                size: 29,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: const Text(
                            'Aktif',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    plate,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.circle, size: 8, color: statusColor),
                      const SizedBox(width: 5),
                      Text(
                        status,
                        style: TextStyle(fontSize: 11, color: statusColor),
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        Icons.satellite_alt_rounded,
                        size: 12,
                        color: statusColor,
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          '$satellites SAT • ${odometerKm.toStringAsFixed(1)} km',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _favoriteLocation({
    required IconData icon,
    required String title,
    required String location,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    location,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.near_me_rounded,
              color: AppColors.primaryDark,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
