import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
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
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cari', style: AppTypography.displayMd),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Cari kendaraan atau lokasi yang ingin kamu pantau.',
            style: AppTypography.bodySm,
          ),
          const SizedBox(height: AppSpacing.xl),
          UberTextField(
            controller: _searchController,
            hintText: 'Cari nama kendaraan atau nomor pelat...',
            onChanged: (value) {
              setState(() {
                _query = value;
              });
            },
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.primaryDark,
            ),
            suffixIcon: IconButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _query = '';
                });
              },
              tooltip: 'Bersihkan pencarian',
              icon: const Icon(Icons.clear_rounded, color: AppColors.body),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                UberChip(
                  icon: Icons.grid_view_rounded,
                  label: 'Semua',
                  selected: _selectedFilter == 'Semua',
                  onTap: () => setState(() => _selectedFilter = 'Semua'),
                ),
                const SizedBox(width: AppSpacing.sm),
                UberChip(
                  icon: Icons.two_wheeler_rounded,
                  label: 'Motor',
                  selected: _selectedFilter == 'Motor',
                  onTap: () => setState(() => _selectedFilter = 'Motor'),
                ),
                const SizedBox(width: AppSpacing.sm),
                UberChip(
                  icon: Icons.directions_car_rounded,
                  label: 'Mobil',
                  selected: _selectedFilter == 'Mobil',
                  onTap: () => setState(() => _selectedFilter = 'Mobil'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text('Kendaraan Saya', style: AppTypography.displaySm),
          const SizedBox(height: AppSpacing.md),
          if (_filteredVehicles.isEmpty)
            UberCard.softTinted(
              width: double.infinity,
              child: Column(
                children: [
                  const Icon(
                    Icons.search_off_rounded,
                    size: 40,
                    color: AppColors.mute,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Kendaraan tidak ditemukan',
                    style: AppTypography.bodySmStrong.copyWith(
                      color: AppColors.body,
                    ),
                  ),
                ],
              ),
            ),
          ..._filteredVehicles.map(
            (vehicle) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _vehicleCard(
                icon: vehicle.isMotor
                    ? Icons.two_wheeler_rounded
                    : Icons.directions_car_rounded,
                name: vehicle.name,
                plate: vehicle.plate,
                status: vehicle.statusLabel,
                statusColor: vehicle.isGpsFix
                    ? AppColors.primaryBright
                    : (vehicle.isGpsOnline
                        ? AppColors.warning
                        : AppColors.error),
                satellites: vehicle.satellites,
                odometerKm: vehicle.odometerKm,
                isSelected: vehicle.id != null &&
                    vehicle.id == widget.selectedVehicleId,
                onTap: () => widget.onVehicleTap(vehicle),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text('Titik Lokasi Cepat', style: AppTypography.displaySm),
          const SizedBox(height: AppSpacing.md),
          UberCard.softTinted(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                _favoriteLocation(
                  icon: Icons.home_rounded,
                  title: 'Pusat Kota Yogyakarta',
                  location:
                      'Tugu Yogyakarta (-7.7829, 110.3671) • Buka di Peta',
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
          const SizedBox(height: AppSpacing.xxxl),
        ],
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
    return UberCard.flat(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      border: Border.all(
        color: isSelected ? AppColors.primary : AppColors.surfacePressed,
        width: isSelected ? 1.5 : 1,
      ),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : AppColors.primaryLight,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(
              icon,
              color: isSelected ? AppColors.onPrimary : AppColors.primaryDark,
              size: 26,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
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
                        style: AppTypography.bodyMdStrong,
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          'Aktif',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w500,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(plate, style: AppTypography.caption),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  children: [
                    Icon(Icons.circle, size: 8, color: statusColor),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      status,
                      style: AppTypography.caption.copyWith(color: statusColor),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      Icons.satellite_alt_rounded,
                      size: 12,
                      color: statusColor,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Flexible(
                      child: Text(
                        '$satellites SAT • ${odometerKm.toStringAsFixed(1)} km',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.mute),
        ],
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
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.sm,
          horizontal: AppSpacing.xxs,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Icon(icon, color: AppColors.primaryDark),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.bodySmStrong),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(location, style: AppTypography.caption),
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
