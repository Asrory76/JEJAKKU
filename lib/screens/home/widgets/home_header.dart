import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../models/vehicle_model.dart';
import '../../../services/api_service.dart';

class HomeHeader extends StatelessWidget {
  final int selectedIndex;
  final bool isLoading;
  final VoidCallback onRefresh;
  final VoidCallback onProfileTap;
  final VehicleModel? vehicle;

  const HomeHeader({
    super.key,
    required this.selectedIndex,
    required this.isLoading,
    required this.onRefresh,
    required this.onProfileTap,
    this.vehicle,
  });

  String get _subtitleText {
    switch (selectedIndex) {
      case 1:
        return 'Pencarian Armada';
      case 2:
        return 'Profil & Pengaturan Akun';
      case 0:
      default:
        final v = vehicle;
        if (v == null) return 'Belum Ada Armada';
        if (v.crashAlert) return 'DARURAT • KECELAKAAN TERDETEKSI!';
        if (v.isGpsFix) return 'GPS Aktif • ${v.satellites} Satelit';
        if (v.isGpsOnline) return 'ESP32 Online • Cari Satelit';
        return 'ESP32 Offline';
    }
  }

  Color get _statusDotColor {
    if (selectedIndex != 0) return AppColors.success;
    final v = vehicle;
    if (v == null) return Colors.white54;
    if (v.crashAlert) return AppColors.danger;
    if (v.isGpsFix) return AppColors.success;
    if (v.isGpsOnline) return AppColors.warning;
    return AppColors.danger;
  }

  void _showNotificationSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pemberitahuan Sistem',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Status telemetri & jaringan GPS',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(height: 1),
              const SizedBox(height: 14),
              if (vehicle?.crashAlert == true) ...[
                _buildNotificationItem(
                  icon: Icons.warning_amber_rounded,
                  iconColor: AppColors.danger,
                  title: 'KECELAKAAN TERDETEKSI!',
                  description:
                      '${vehicle!.name}: G-Force ${vehicle!.impactG.toStringAsFixed(2)} G • Sudut Miring ${vehicle!.tiltDeg.toStringAsFixed(1)}°',
                  time: 'DARURAT',
                ),
                const SizedBox(height: 12),
              ],
              _buildNotificationItem(
                icon: ApiService.useLocalDatabase
                    ? Icons.phone_android_rounded
                    : Icons.cloud_done_rounded,
                iconColor: AppColors.success,
                title: ApiService.useLocalDatabase
                    ? 'Database Lokal HP Aktif'
                    : 'Backend API Tersambung',
                description: ApiService.useLocalDatabase
                    ? 'Mode mandiri di HP (Offline Prototype Siap Presentasi)'
                    : 'Aplikasi terhubung ke server: ${ApiService.baseUrl}',
                time: 'Aktif',
              ),
              const SizedBox(height: 12),
              _buildNotificationItem(
                icon: Icons.storage_rounded,
                iconColor: AppColors.primary,
                title: ApiService.useLocalDatabase
                    ? 'Penyimpanan In-App Siap'
                    : 'Basis Data PostgreSQL (Cloud) Siap',
                description: ApiService.useLocalDatabase
                    ? 'Data armada dan riwayat GPS tersimpan langsung di HP.'
                    : 'Data armada, telemetri ESP32, dan riwayat GPS tersimpan di cloud database.',
                time: 'Aktif',
              ),
              const SizedBox(height: 12),
              _buildNotificationItem(
                icon: Icons.account_circle_rounded,
                iconColor: AppColors.primaryDark,
                title: 'Sesi Pengguna',
                description:
                    'Masuk sebagai: ${ApiService.currentUser?['name'] ?? ApiService.currentUser?['username'] ?? 'Pengguna'}',
                time: 'Sesi Aktif',
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Tutup Pemberitahuan',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotificationItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required String time,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiService.currentUser;
    final String initial =
        (user?['name'] != null && user!['name'].toString().isNotEmpty)
        ? user['name'].toString().substring(0, 1).toUpperCase()
        : (user?['username'] != null && user!['username'].toString().isNotEmpty)
        ? user['username'].toString().substring(0, 1).toUpperCase()
        : 'U';

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.headerDark,
            AppColors.primaryDark,
            AppColors.primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(AppRadii.xl),
          bottomRight: Radius.circular(AppRadii.xl),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'JEJAKKU',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _statusDotColor,
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _subtitleText,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildGlassIconButton(
                      icon: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.sync_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                      tooltip: 'Sinkronisasi Server',
                      onTap: isLoading ? null : onRefresh,
                    ),
                    const SizedBox(width: 8),
                    Stack(
                      children: [
                        _buildGlassIconButton(
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          tooltip: 'Pemberitahuan Sistem',
                          onTap: () => _showNotificationSheet(context),
                        ),
                        Positioned(
                          right: 4,
                          top: 4,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: (vehicle?.crashAlert == true ||
                                      vehicle?.theftAlert == true)
                                  ? AppColors.danger
                                  : AppColors.warning,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onProfileTap,
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.85),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassIconButton({
    required Widget icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}
