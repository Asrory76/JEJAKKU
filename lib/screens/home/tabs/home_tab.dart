import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../models/vehicle_model.dart';
import '../../../services/api_service.dart';
import '../../../services/background_alert_service.dart';
import '../../../services/google_maps_launcher.dart';
import '../widgets/home_quick_menu.dart';

class HomeContent extends StatelessWidget {
  final VehicleModel? vehicle;
  final List<VehicleModel> vehicles;
  final ValueChanged<VehicleModel>? onSelectVehicle;
  final bool isInitialLoading;
  final String? errorMessage;
  final VoidCallback onTrack;
  final VoidCallback onAddVehicle;
  final VoidCallback? onRefresh;
  final VoidCallback? onSwitchLocalMode;

  const HomeContent({
    super.key,
    required this.vehicle,
    this.vehicles = const [],
    this.onSelectVehicle,
    this.isInitialLoading = false,
    this.errorMessage,
    required this.onTrack,
    required this.onAddVehicle,
    this.onRefresh,
    this.onSwitchLocalMode,
  });

  String _formatLastTime(VehicleModel v) {
    final raw = v.lastTelemetryAt ??
        (v.lastPosition?['timestamp'] as String?) ??
        (v.lastPosition?['updated_at'] as String?);
    if (raw != null && raw.isNotEmpty) {
      final dt = DateTime.tryParse(raw)?.toLocal();
      if (dt != null) {
        final hh = dt.hour.toString().padLeft(2, '0');
        final mm = dt.minute.toString().padLeft(2, '0');
        return '$hh:$mm WIB';
      }
    }
    return v.statusLabel;
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiService.currentUser;
    final String userName =
        (user?['name'] as String?) ?? (user?['username'] as String?) ?? '';

    final hour = DateTime.now().hour;
    String timeGreeting = 'Selamat Datang';
    if (hour >= 4 && hour < 11) {
      timeGreeting = 'Selamat Pagi';
    } else if (hour >= 11 && hour < 15) {
      timeGreeting = 'Selamat Siang';
    } else if (hour >= 15 && hour < 18) {
      timeGreeting = 'Selamat Sore';
    } else {
      timeGreeting = 'Selamat Malam';
    }

    final now = DateTime.now();
    const days = [
      'Minggu',
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final String dateString =
        '${days[now.weekday % 7]}, ${now.day} ${months[now.month - 1]} ${now.year}';

    if (vehicle == null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildGreetingCard(
              timeGreeting: timeGreeting,
              userName: userName,
              dateString: dateString,
              hasVehicle: false,
            ),
            if (isInitialLoading)
              UberCard.softTinted(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.xxxl),
                child: Column(
                  children: [
                    const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 3,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Memuat Data Armada...',
                      style: AppTypography.bodyMdStrong,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Menyambungkan aplikasi ke server telemetri GPS.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySm,
                    ),
                  ],
                ),
              )
            else if (errorMessage != null && errorMessage!.isNotEmpty)
              UberCard.flat(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.xxl),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.4),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(
                        color: AppColors.errorSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.cloud_off_rounded,
                        color: AppColors.error,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Gagal Memuat Data Armada',
                      style: AppTypography.displaySm,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySm,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: UberButton.primary(
                            label: 'Coba Lagi',
                            icon: Icons.refresh_rounded,
                            onPressed: onRefresh,
                          ),
                        ),
                        if (onSwitchLocalMode != null) ...[
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: UberButton.secondary(
                              label: 'Mode Lokal',
                              icon: Icons.phone_android_rounded,
                              onPressed: onSwitchLocalMode,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              )
            else
              UberCard.softTinted(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.two_wheeler_rounded,
                        color: AppColors.primaryDark,
                        size: 38,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Belum Ada Armada Terdaftar',
                      style: AppTypography.displaySm,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Akun Anda belum memiliki kendaraan yang dipantau. Tambahkan armada pertama Anda untuk mulai melacak posisi GPS.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySm,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    UberButton.primary(
                      label: 'Tambah Armada Pertama',
                      icon: Icons.add_rounded,
                      expanded: true,
                      onPressed: onAddVehicle,
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    final currentVehicle = vehicle!;
    final Color gpsStatusColor = currentVehicle.isGpsFix
        ? AppColors.primaryBright
        : (currentVehicle.isGpsOnline ? AppColors.warning : AppColors.error);
    final Color oilStatusColor = currentVehicle.oilAlert
        ? AppColors.error
        : (currentVehicle.oilProgress >= 0.8
            ? AppColors.warning
            : AppColors.success);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildGreetingCard(
            timeGreeting: timeGreeting,
            userName: userName,
            dateString: dateString,
            hasVehicle: true,
          ),

          // Banner Darurat Kecelakaan
          if (currentVehicle.crashAlert) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.onDark,
                        size: 24,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'DARURAT: KECELAKAAN TERDETEKSI!',
                          style: AppTypography.bodySmStrong.copyWith(
                            color: AppColors.onDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${currentVehicle.name} • G-Force: ${currentVehicle.impactG.toStringAsFixed(2)} G • Sudut Miring: ${currentVehicle.tiltDeg.toStringAsFixed(1)}°',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.onDark,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.canvas,
                            foregroundColor: AppColors.error,
                            elevation: 0,
                            minimumSize: const Size(44, 44),
                            shape: const StadiumBorder(),
                          ),
                          icon: const Icon(Icons.location_on_rounded, size: 16),
                          label: const Text(
                            'Lihat Lokasi',
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: onTrack,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.onDark,
                            side: const BorderSide(color: AppColors.onDark),
                            minimumSize: const Size(44, 44),
                            shape: const StadiumBorder(),
                          ),
                          icon: const Icon(Icons.volume_off_rounded, size: 16),
                          label: const Text(
                            'Matikan Sirene',
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () async {
                            final id = currentVehicle.id;
                            if (id == null) return;
                            final ok = await ApiService.turnOffBuzzer(id);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Alarm kecelakaan & buzzer dimatikan'
                                      : 'Gagal mengirim perintah ke server',
                                ),
                              ),
                            );
                            onRefresh?.call();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else if (currentVehicle.moved40mAlert) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_rounded,
                        color: AppColors.onDark,
                        size: 24,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'ALARM AKTIF: MOTOR DIGESER!',
                          style: AppTypography.bodySmStrong.copyWith(
                            color: AppColors.onDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${currentVehicle.name} bergeser ${(currentVehicle.parkingDistM >= 40 ? currentVehicle.parkingDistM : 40).toStringAsFixed(0)} meter dari titik parkir (melewati batas 40m) • Alarm GPS berbunyi!',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.onDark,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.canvas,
                            foregroundColor: AppColors.error,
                            elevation: 0,
                            minimumSize: const Size(44, 44),
                            shape: const StadiumBorder(),
                          ),
                          icon: const Icon(Icons.location_on_rounded, size: 16),
                          label: const Text(
                            'Lacak Motor',
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: onTrack,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.onDark,
                            side: const BorderSide(color: AppColors.onDark),
                            minimumSize: const Size(44, 44),
                            shape: const StadiumBorder(),
                          ),
                          icon: const Icon(Icons.volume_off_rounded, size: 16),
                          label: const Text(
                            'Matikan Alarm',
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () async {
                            final id = currentVehicle.id;
                            if (id == null) return;
                            final ok = await ApiService.turnOffBuzzer(id);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Alarm GPS dimatikan'
                                      : 'Gagal mengirim perintah ke server',
                                ),
                              ),
                            );
                            onRefresh?.call();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else if (currentVehicle.shakeAlert) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.warning,
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.vibration_rounded,
                    color: AppColors.onDark,
                    size: 26,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PERINGATAN: GUNCANGAN GPS TERDETEKSI!',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.onDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          '${currentVehicle.name} • ${BackgroundAlertService.describeTrigger(impactG: currentVehicle.impactG, tiltDeg: currentVehicle.tiltDeg, speedKmh: currentVehicle.speedKmh)}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.onDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.canvas,
                      foregroundColor: AppColors.warning,
                      elevation: 0,
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: onTrack,
                    child: const Text('Lacak'),
                  ),
                ],
              ),
            ),
          ],

          // Pemilih armada aktif bila kendaraan lebih dari satu
          if (vehicles.length > 1) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Pilih Armada (${vehicles.length})',
                  style: AppTypography.bodySmStrong.copyWith(
                    color: AppColors.body,
                  ),
                ),
                TextButton.icon(
                  onPressed: onAddVehicle,
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    shape: const StadiumBorder(),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    'Tambah',
                    style: AppTypography.bodySmStrong.copyWith(
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 48,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(vehicles.length, (index) {
                    final v = vehicles[index];
                    final bool isSelected =
                        v.id != null && v.id == currentVehicle.id;
                    return Padding(
                      padding: EdgeInsets.only(
                        right: index == vehicles.length - 1 ? 0 : AppSpacing.sm,
                      ),
                      child: Material(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.canvas,
                        shape: StadiumBorder(
                          side: isSelected
                              ? BorderSide.none
                              : const BorderSide(
                                  color: AppColors.surfacePressed,
                                ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () => onSelectVehicle?.call(v),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  v.isMotor
                                      ? Icons.two_wheeler_rounded
                                      : Icons.directions_car_rounded,
                                  size: 18,
                                  color: isSelected
                                      ? AppColors.onPrimary
                                      : AppColors.primaryDark,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  v.name,
                                  style: AppTypography.bodySmStrong.copyWith(
                                    color: isSelected
                                        ? AppColors.onPrimary
                                        : AppColors.ink,
                                  ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: AppSpacing.xs),
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 15,
                                    color: AppColors.onPrimary,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Hero Card kendaraan aktif (Emerald Green brand gradient)
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark,
                ],
              ),
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTrack,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: Icon(
                          currentVehicle.isMotor
                              ? Icons.two_wheeler_rounded
                              : Icons.directions_car_rounded,
                          color: AppColors.primaryDark,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentVehicle.name,
                              style: AppTypography.displaySm.copyWith(
                                color: AppColors.onDark,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryDark,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.pill),
                                  ),
                                  child: Text(
                                    currentVehicle.plate.isNotEmpty
                                        ? currentVehicle.plate
                                        : 'GPS AKTIF',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.onPrimary,
                                      fontWeight: FontWeight.w500,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: gpsStatusColor,
                                    border: Border.all(
                                      color: AppColors.onDark,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Flexible(
                                  child: Text(
                                    currentVehicle.isGpsFix
                                        ? 'GPS Aktif'
                                        : (currentVehicle.isGpsOnline
                                            ? 'Cari Satelit'
                                            : 'Tidak Terhubung'),
                                    maxLines: 1,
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
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryDark,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: AppColors.onPrimary,
                          size: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Menu fitur dan kontrol armada
          HomeQuickMenu(
            vehicle: currentVehicle,
            onTrack: onTrack,
            onRefresh: onRefresh,
          ),

          const SizedBox(height: AppSpacing.xxl),

          // Informasi telemetri dan status sensor
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Status Sensor & Telemetri',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.displaySm,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryBright,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Real-time',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          Row(
            children: [
              Expanded(
                child: UberCard.flat(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  border: Border.all(color: AppColors.surfacePressed),
                  onTap: onTrack,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Icon(
                            Icons.gps_fixed_rounded,
                            color: AppColors.primaryDark,
                            size: 26,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Peta',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w500,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 9,
                                  color: AppColors.primaryDark,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        currentVehicle.lastPosition != null
                            ? '${(currentVehicle.lastPosition!['lat'] as num).toStringAsFixed(5)}, ${(currentVehicle.lastPosition!['lng'] as num).toStringAsFixed(5)}'
                            : 'Standby',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMdStrong,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text('Koordinat GPS', style: AppTypography.caption),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: UberCard.flat(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  border: Border.all(color: AppColors.surfacePressed),
                  onTap: () => _showGpsBatterySheet(context, currentVehicle),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            Icons.sensors_rounded,
                            color: currentVehicle.isGpsOnline
                                ? AppColors.primaryDark
                                : AppColors.error,
                            size: 26,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: gpsStatusColor.withValues(alpha: 0.14),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.satellite_alt_rounded,
                                  size: 12,
                                  color: gpsStatusColor,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${currentVehicle.satellites} SAT',
                                  style: AppTypography.caption.copyWith(
                                    color: gpsStatusColor,
                                    fontWeight: FontWeight.w500,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        currentVehicle.isGpsFix
                            ? 'GPS Aktif'
                            : (currentVehicle.isGpsOnline
                                ? 'Cari Satelit'
                                : 'GPS Offline'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMdStrong.copyWith(
                          color: currentVehicle.isGpsFix
                              ? AppColors.ink
                              : (currentVehicle.isGpsOnline
                                  ? AppColors.warning
                                  : AppColors.error),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        currentVehicle.isGpsOnline
                            ? '${currentVehicle.satellites} Satelit • ${currentVehicle.speedKmh.toStringAsFixed(0)} km/jam'
                            : 'Perangkat GPS belum terhubung',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xl),

          // Lokasi terakhir kendaraan
          UberCard.flat(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            border: Border.all(color: AppColors.surfacePressed),
            onTap: onTrack,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: AppColors.primaryDark,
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
                              'Lokasi Terakhir',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMdStrong,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Icon(
                            currentVehicle.isGpsFix
                                ? Icons.check_circle_rounded
                                : (currentVehicle.isGpsOnline
                                    ? Icons.schedule_rounded
                                    : Icons.wifi_off_rounded),
                            color: gpsStatusColor,
                            size: 14,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        (currentVehicle.lastPosition?['address'] as String?) ??
                            'Belum ada koordinat GPS',
                        style: AppTypography.bodySm,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Ketuk untuk membuka pelacakan langsung',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: const Icon(
                        Icons.near_me_rounded,
                        color: AppColors.primaryDark,
                        size: 20,
                      ),
                    ),
                    if (currentVehicle.lastPosition != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      SizedBox(
                        height: 44,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.primaryLight,
                            foregroundColor: AppColors.primaryDark,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () {
                            final lat =
                                (currentVehicle.lastPosition!['lat'] as num)
                                    .toDouble();
                            final lng =
                                (currentVehicle.lastPosition!['lng'] as num)
                                    .toDouble();
                            GoogleMapsLauncher.openLocation(
                              lat: lat,
                              lng: lng,
                              label:
                                  '${currentVehicle.name} (${currentVehicle.plate})',
                            );
                          },
                          icon: const Icon(Icons.open_in_new_rounded, size: 14),
                          label: Text(
                            'GMaps',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Pengingat servis
          Text('Pengingat Servis', style: AppTypography.displaySm),
          const SizedBox(height: AppSpacing.md),
          UberCard.flat(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            border: Border.all(color: AppColors.surfacePressed),
            onTap: () => _showServiceScheduleSheet(context, currentVehicle),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: (currentVehicle.oilAlert ||
                            currentVehicle.oilProgress >= 0.8)
                        ? oilStatusColor.withValues(alpha: 0.14)
                        : AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Icon(
                    Icons.build_rounded,
                    color: (currentVehicle.oilAlert ||
                            currentVehicle.oilProgress >= 0.8)
                        ? oilStatusColor
                        : AppColors.primaryDark,
                    size: 24,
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
                              'Jadwal Servis Oli',
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMdStrong,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: oilStatusColor.withValues(alpha: 0.14),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Text(
                              currentVehicle.oilAlert
                                  ? 'Ganti Oli!'
                                  : (currentVehicle.oilProgress >= 0.8
                                      ? 'Segera Servis'
                                      : 'Aman'),
                              style: AppTypography.caption.copyWith(
                                color: oilStatusColor,
                                fontWeight: FontWeight.w500,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Oli: ${currentVehicle.oilKm.toStringAsFixed(1)} / ${currentVehicle.oilLimitKm.toStringAsFixed(0)} km • Sisa ${currentVehicle.oilRemainingKm.toStringAsFixed(1)} km',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.mute,
                  size: 14,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Aktivitas terakhir
          Text('Aktivitas Terakhir', style: AppTypography.displaySm),
          const SizedBox(height: AppSpacing.md),
          UberCard.flat(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            border: Border.all(color: AppColors.surfacePressed),
            onTap: onTrack,
            child: currentVehicle.lastPosition != null
                ? Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: AppColors.primaryDark,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Posisi Terkini GPS',
                              style: AppTypography.bodySmStrong,
                            ),
                          ),
                          Text(
                            _formatLastTime(currentVehicle),
                            style: AppTypography.caption,
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 12,
                            color: AppColors.mute,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              (currentVehicle.lastPosition?['address']
                                      as String?) ??
                                  'Koordinat tersimpan',
                              style: AppTypography.bodySm,
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        color: AppColors.mute,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Belum ada riwayat aktivitas pergerakan baru.',
                          style: AppTypography.bodySm,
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

  Widget _buildGreetingCard({
    required String timeGreeting,
    required String userName,
    required String dateString,
    required bool hasVehicle,
  }) {
    return UberCard.flat(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.lg),
      border: Border.all(color: AppColors.surfacePressed),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 13,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(dateString, style: AppTypography.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            userName.isNotEmpty ? '$timeGreeting, $userName' : timeGreeting,
            style: AppTypography.displayMd,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Pantau pergerakan & status armada Anda secara real-time.',
            style: AppTypography.bodySm,
          ),
        ],
      ),
    );
  }

  void _showServiceScheduleSheet(BuildContext context, VehicleModel vehicle) {
    final double currentOdo = vehicle.odometerKm;
    final double oilKm = vehicle.oilKm;
    final double oilLimit = vehicle.oilLimitKm;
    final double remainingKm = vehicle.oilRemainingKm;
    final double progress = vehicle.oilProgress;
    final bool oilAlert = vehicle.oilAlert;
    final bool nearService = progress >= 0.8;
    final Color statusColor = oilAlert
        ? AppColors.error
        : (nearService ? AppColors.warning : AppColors.success);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          decoration: const BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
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
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Icon(
                      Icons.build_circle_rounded,
                      color: statusColor,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Jadwal Servis Oli',
                          style: AppTypography.displaySm,
                        ),
                        Text(
                          '${vehicle.name} • ${vehicle.plate}',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.body),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UberCard.softTinted(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Total Odometer',
                                        style: AppTypography.caption,
                                      ),
                                      Text(
                                        '${currentOdo.toStringAsFixed(1)} KM',
                                        style: AppTypography.displayMd,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.pill),
                                  ),
                                  child: Text(
                                    oilAlert
                                        ? 'Waktunya Ganti Oli!'
                                        : 'Sisa ${remainingKm.toStringAsFixed(1)} KM',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.onDark,
                                      fontWeight: FontWeight.w500,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                                backgroundColor: AppColors.surfacePressed,
                                color: statusColor,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Jarak Oli: ${oilKm.toStringAsFixed(1)} / ${oilLimit.toStringAsFixed(0)} KM',
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption,
                                  ),
                                ),
                                Text(
                                  '${(progress * 100).toStringAsFixed(0)}% Batas',
                                  style: AppTypography.caption.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'Status Sistem Pengingat Oli:',
                        style: AppTypography.bodySmStrong,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _buildServiceItem(
                        icon: Icons.oil_barrel_rounded,
                        title: 'Odometer Ganti Oli',
                        recommendation:
                            'Interval otomatis setiap ${oilLimit.toStringAsFixed(0)} km (tersimpan di memori perangkat)',
                        status: oilAlert
                            ? 'Ganti Oli!'
                            : (nearService ? 'Mendekati' : 'Aman'),
                        statusColor: statusColor,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildServiceItem(
                        icon: Icons.notifications_active_rounded,
                        title: 'Alarm Buzzer',
                        recommendation: vehicle.buzzerOn
                            ? 'Buzzer sedang berbunyi! Matikan setelah dibaca atau reset setelah ganti oli.'
                            : 'Otomatis berbunyi saat jarak oli mencapai ${oilLimit.toStringAsFixed(0)} km.',
                        status: vehicle.buzzerOn ? 'Berbunyi' : 'Standby',
                        statusColor: vehicle.buzzerOn
                            ? AppColors.error
                            : AppColors.success,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildServiceItem(
                        icon: Icons.sensors_rounded,
                        title: 'Koneksi Perangkat GPS',
                        recommendation: vehicle.isGpsOnline
                            ? '${vehicle.satellites} satelit terkoneksi • Kecepatan ${vehicle.speedKmh.toStringAsFixed(1)} km/j'
                            : 'Perangkat GPS sedang offline (menunggu koneksi jaringan)',
                        status: vehicle.statusLabel,
                        statusColor: vehicle.isGpsFix
                            ? AppColors.success
                            : (vehicle.isGpsOnline
                                ? AppColors.warning
                                : AppColors.error),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (vehicle.buzzerOn && vehicle.id != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final ok = await ApiService.turnOffBuzzer(vehicle.id!);
                      onRefresh?.call();
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Perintah matikan buzzer terkirim ke perangkat.'
                                  : 'Gagal mematikan buzzer.',
                            ),
                            backgroundColor:
                                ok ? AppColors.primary : AppColors.error,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.volume_off_rounded, size: 18),
                    label: const Text('Matikan Buzzer Sekarang'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: AppColors.onDark,
                      textStyle: AppTypography.buttonMd,
                      padding:
                          const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      shape: const StadiumBorder(),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Row(
                children: [
                  Expanded(
                    child: UberButton.secondary(
                      label: 'Tutup',
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    flex: 2,
                    child: UberButton.primary(
                      label: 'Reset Oli & Odo',
                      icon: Icons.restart_alt_rounded,
                      onPressed: vehicle.id == null
                          ? null
                          : () async {
                              final ok =
                                  await ApiService.resetOdometer(vehicle.id!);
                              onRefresh?.call();
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'Reset Oli & Odo berhasil dikirim ke perangkat (0.0 km)!'
                                          : 'Gagal mengirim perintah Reset Oli & Odo.',
                                    ),
                                    backgroundColor: ok
                                        ? AppColors.primary
                                        : AppColors.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildServiceItem({
    required IconData icon,
    required String title,
    required String recommendation,
    required String status,
    required Color statusColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.canvasSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(icon, color: statusColor, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.bodySmStrong),
                const SizedBox(height: 2),
                Text(recommendation, style: AppTypography.caption),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              status,
              style: AppTypography.caption.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showGpsBatterySheet(BuildContext context, VehicleModel vehicle) {
    final Color statusColor = vehicle.isGpsFix
        ? AppColors.primaryBright
        : (vehicle.isGpsOnline ? AppColors.warning : AppColors.error);
    final double satProgress = (vehicle.satellites / 12.0).clamp(0.0, 1.0);
    final double tripKm = vehicle.tripDistanceM / 1000.0;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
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
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Icon(
                      Icons.sensors_rounded,
                      color: statusColor,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status Perangkat & GPS',
                          style: AppTypography.displaySm,
                        ),
                        Text(
                          '${vehicle.name} • ${vehicle.statusLabel}',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.body),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UberCard.softTinted(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.satellite_alt_rounded,
                                        color: statusColor,
                                        size: 24,
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Flexible(
                                        child: Text(
                                          '${vehicle.satellites} Satelit',
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.displayMd,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.pill),
                                  ),
                                  child: Text(
                                    vehicle.statusLabel,
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.onDark,
                                      fontWeight: FontWeight.w500,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              child: LinearProgressIndicator(
                                value: satProgress,
                                minHeight: 8,
                                backgroundColor: AppColors.surfacePressed,
                                color: statusColor,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'HDOP: ${vehicle.hdop > 0 ? vehicle.hdop.toStringAsFixed(2) : '-'}',
                                  style: AppTypography.caption,
                                ),
                                Text(
                                  'Kecepatan: ${vehicle.speedKmh.toStringAsFixed(1)} km/jam',
                                  style: AppTypography.caption.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'Telemetri Kendaraan:',
                        style: AppTypography.bodySmStrong,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _buildServiceItem(
                        icon: Icons.speed_rounded,
                        title: 'Kecepatan & Pergerakan',
                        recommendation:
                            'Maks: ${vehicle.maxSpeedKmh.toStringAsFixed(1)} km/j • Rata-rata: ${vehicle.avgSpeedKmh.toStringAsFixed(1)} km/j',
                        status: vehicle.moving ? 'Bergerak' : 'Diam',
                        statusColor: vehicle.moving
                            ? AppColors.success
                            : AppColors.body,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildServiceItem(
                        icon: Icons.route_rounded,
                        title: 'Odometer & Jarak Trip',
                        recommendation:
                            'Total: ${vehicle.odometerKm.toStringAsFixed(1)} km • Trip: ${tripKm.toStringAsFixed(2)} km',
                        status: '${vehicle.odometerKm.toStringAsFixed(0)} km',
                        statusColor: AppColors.ink,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildServiceItem(
                        icon: Icons.terrain_rounded,
                        title: 'Elevasi (Altitude GPS)',
                        recommendation: 'Tinggi dari permukaan laut',
                        status: '${vehicle.altitudeM.toStringAsFixed(1)} m',
                        statusColor: AppColors.ink,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildServiceItem(
                        icon: Icons.notifications_active_rounded,
                        title: 'Buzzer Alarm Oli',
                        recommendation:
                            'Oli: ${vehicle.oilKm.toStringAsFixed(1)} / ${vehicle.oilLimitKm.toStringAsFixed(0)} km',
                        status: vehicle.buzzerOn ? 'Berbunyi' : 'Standby',
                        statusColor: vehicle.buzzerOn
                            ? AppColors.error
                            : AppColors.success,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildServiceItem(
                        icon: Icons.warning_amber_rounded,
                        title: 'Sensor Kecelakaan',
                        recommendation:
                            'G-Force: ${vehicle.impactG.toStringAsFixed(2)} G • Sudut Miring: ${vehicle.tiltDeg.toStringAsFixed(1)}°',
                        status: vehicle.crashAlert
                            ? 'KECELAKAAN!'
                            : (vehicle.mpuOk ? 'Aktif' : 'Offline'),
                        statusColor: vehicle.crashAlert
                            ? AppColors.error
                            : (vehicle.mpuOk
                                ? AppColors.success
                                : AppColors.error),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _buildServiceItem(
                        icon: Icons.cloud_done_rounded,
                        title: 'Server Backend',
                        recommendation: ApiService.baseUrl,
                        status: ApiService.useLocalDatabase ? 'Lokal' : 'Cloud',
                        statusColor: AppColors.ink,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: UberButton.secondary(
                      label: 'Tutup',
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    flex: 2,
                    child: UberButton.primary(
                      label: 'Refresh Telemetri',
                      icon: Icons.sync_rounded,
                      onPressed: () {
                        onRefresh?.call();
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Memperbarui data telemetri ${vehicle.name}...',
                            ),
                            backgroundColor: AppColors.primary,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
