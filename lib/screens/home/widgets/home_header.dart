import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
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
        if (v.isGpsOnline) return 'Perangkat Online • Cari Satelit';
        return 'Perangkat Offline';
    }
  }

  Color get _statusDotColor {
    if (selectedIndex != 0) return AppColors.primaryBright;
    final v = vehicle;
    if (v == null) return AppColors.mute;
    if (v.crashAlert) return AppColors.error;
    if (v.isGpsFix) return AppColors.primaryBright;
    if (v.isGpsOnline) return AppColors.warning;
    return AppColors.error;
  }

  void _showNotificationSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(AppRadius.xl),
              topRight: Radius.circular(AppRadius.xl),
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.surfacePressed,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.canvasSoft,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppColors.ink,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pemberitahuan Sistem',
                          style: AppTypography.displaySm,
                        ),
                        Text(
                          'Status telemetri & jaringan GPS',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.md),
              if (vehicle?.crashAlert == true) ...[
                _buildNotificationItem(
                  icon: Icons.warning_amber_rounded,
                  iconColor: AppColors.error,
                  iconBgColor: AppColors.errorSoft,
                  title: 'KECELAKAAN TERDETEKSI!',
                  description:
                      '${vehicle!.name}: G-Force ${vehicle!.impactG.toStringAsFixed(2)} G • Sudut Miring ${vehicle!.tiltDeg.toStringAsFixed(1)}°',
                  time: 'DARURAT',
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              _buildNotificationItem(
                icon: ApiService.useLocalDatabase
                    ? Icons.phone_android_rounded
                    : Icons.cloud_done_rounded,
                iconColor: AppColors.primaryDark,
                iconBgColor: AppColors.primaryLight,
                title: ApiService.useLocalDatabase
                    ? 'Database Lokal HP Aktif'
                    : 'Backend API Tersambung',
                description: ApiService.useLocalDatabase
                    ? 'Mode mandiri di HP (Offline Prototype Siap Presentasi)'
                    : 'Aplikasi terhubung ke server: ${ApiService.baseUrl}',
                time: 'Aktif',
              ),
              const SizedBox(height: AppSpacing.md),
              _buildNotificationItem(
                icon: Icons.storage_rounded,
                iconColor: AppColors.ink,
                iconBgColor: AppColors.canvasSoft,
                title: ApiService.useLocalDatabase
                    ? 'Penyimpanan In-App Siap'
                    : 'Basis Data Cloud Siap',
                description: ApiService.useLocalDatabase
                    ? 'Data armada dan riwayat GPS tersimpan langsung di HP.'
                    : 'Data armada, telemetri, dan riwayat lokasi tersimpan di server cloud.',
                time: 'Aktif',
              ),
              const SizedBox(height: AppSpacing.md),
              _buildNotificationItem(
                icon: Icons.account_circle_rounded,
                iconColor: AppColors.ink,
                iconBgColor: AppColors.canvasSoft,
                title: 'Sesi Pengguna',
                description:
                    'Masuk sebagai: ${ApiService.currentUser?['name'] ?? ApiService.currentUser?['username'] ?? 'Pengguna'}',
                time: 'Sesi Aktif',
              ),
              const SizedBox(height: AppSpacing.xl),
              UberButton.subtle(
                label: 'Tutup Pemberitahuan',
                expanded: true,
                onPressed: () => Navigator.pop(ctx),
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
    required Color iconBgColor,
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
            color: iconBgColor,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmStrong,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    time,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.mute,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(description, style: AppTypography.caption),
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
            : (user?['username'] != null &&
                    user!['username'].toString().isNotEmpty)
                ? user['username'].toString().substring(0, 1).toUpperCase()
                : 'U';

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(AppRadius.xl),
          bottomRight: Radius.circular(AppRadius.xl),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'JEJAKKU',
                        style: AppTypography.displaySm.copyWith(
                          color: AppColors.onDark,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _statusDotColor,
                              border: Border.all(
                                color: AppColors.onDark,
                                width: 1.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              _subtitleText,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.onDark,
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
                    _buildHeaderIconButton(
                      icon: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: AppColors.onDark,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.sync_rounded,
                              color: AppColors.onDark,
                              size: 20,
                            ),
                      tooltip: 'Sinkronisasi Server',
                      onTap: isLoading ? null : onRefresh,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Stack(
                      children: [
                        _buildHeaderIconButton(
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            color: AppColors.onDark,
                            size: 20,
                          ),
                          tooltip: 'Pemberitahuan Sistem',
                          onTap: () => _showNotificationSheet(context),
                        ),
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: (vehicle?.crashAlert == true ||
                                      vehicle?.theftAlert == true)
                                  ? AppColors.error
                                  : AppColors.warning,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.onDark,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    InkWell(
                      onTap: onProfileTap,
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.canvas,
                        ),
                        child: Center(
                          child: Text(
                            initial,
                            style: AppTypography.bodyMdStrong.copyWith(
                              color: AppColors.ink,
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

  Widget _buildHeaderIconButton({
    required Widget icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.primaryDark,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}
