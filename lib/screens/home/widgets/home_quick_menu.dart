import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../models/vehicle_model.dart';
import '../../../services/api_service.dart';
import '../../../services/background_alert_service.dart';
import 'shake_sensitivity_sheet.dart';

class HomeQuickMenu extends StatelessWidget {
  final VehicleModel? vehicle;
  final VoidCallback onTrack;
  final VoidCallback? onRefresh;

  const HomeQuickMenu({
    super.key,
    required this.vehicle,
    required this.onTrack,
    this.onRefresh,
  });

  void _showFeatureDialog(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color iconBg,
    required Widget content,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(AppRadius.xl),
              topRight: Radius.circular(AppRadius.xl),
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.xxl),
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
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Icon(icon, color: color, size: 26),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: AppTypography.displaySm),
                        Text(subtitle, style: AppTypography.caption),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.lg),
              content,
              const SizedBox(height: AppSpacing.xl),
              UberButton.primary(
                label: 'Tutup',
                expanded: true,
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAlarmControlSheet(BuildContext context) {
    final v = vehicle;
    bool alarmOn = (v?.buzzerOn ?? false) || (v?.moved40mAlert ?? false);
    bool antiMove40m = v?.parkingMode ?? false;
    bool sendingCmd = false;
    final double distM = v?.parkingDistM ?? 0.0;
    final bool movedAlert = v?.moved40mAlert ?? false;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final double distProgress = (distM / 40.0).clamp(0.0, 1.0);
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.xl),
                  topRight: Radius.circular(AppRadius.xl),
                ),
              ),
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: SingleChildScrollView(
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
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.errorSoft,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                          child: Icon(
                            alarmOn
                                ? Icons.notifications_active_rounded
                                : Icons.crisis_alert_rounded,
                            color: AppColors.error,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Alarm GPS & Anti-Geser',
                                style: AppTypography.displaySm,
                              ),
                              Text(
                                'Tombol langsung ke alarm GPS & proteksi geser 40 meter',
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.lg),

                    // Kartu Tombol Utama Alarm GPS
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: alarmOn
                            ? AppColors.errorSoft
                            : AppColors.canvasSoft,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        border: Border.all(
                          color: alarmOn
                              ? AppColors.error
                              : AppColors.surfacePressed,
                          width: alarmOn ? 1.5 : 1.0,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  v?.name ?? 'Armada GPS',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmStrong,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xxs,
                                ),
                                decoration: BoxDecoration(
                                  color: alarmOn
                                      ? AppColors.error.withValues(alpha: 0.14)
                                      : AppColors.successSoft,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                ),
                                child: Text(
                                  alarmOn ? 'ALARM BERBUNYI' : 'SIAGA (MATI)',
                                  style: AppTypography.caption.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: alarmOn
                                        ? AppColors.error
                                        : AppColors.success,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: (v?.id == null || sendingCmd)
                                  ? null
                                  : () async {
                                      final targetOn = !alarmOn;
                                      setSheetState(() => sendingCmd = true);
                                      final ok = targetOn
                                          ? await ApiService.testBuzzer(v!.id!)
                                          : await ApiService.turnOffBuzzer(
                                              v!.id!,
                                            );
                                      if (sheetCtx.mounted) {
                                        setSheetState(() {
                                          sendingCmd = false;
                                          if (ok) {
                                            alarmOn = targetOn;
                                            if (!targetOn) antiMove40m = false;
                                          }
                                        });
                                      }
                                      onRefresh?.call();
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              ok
                                                  ? (targetOn
                                                      ? 'Perintah NYALAKAN ALARM berhasil dikirim ke GPS!'
                                                      : 'Perintah MATIKAN ALARM berhasil dikirim ke GPS!')
                                                  : 'Gagal menghubungi server alarm GPS.',
                                            ),
                                            backgroundColor: ok
                                                ? (targetOn
                                                    ? AppColors.error
                                                    : AppColors.primary)
                                                : AppColors.error,
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: alarmOn
                                    ? AppColors.primary
                                    : AppColors.error,
                                foregroundColor: AppColors.onDark,
                                textStyle: AppTypography.buttonMd,
                                shape: const StadiumBorder(),
                                elevation: 0,
                              ),
                              icon: Icon(
                                alarmOn
                                    ? Icons.volume_off_rounded
                                    : Icons.campaign_rounded,
                                size: 22,
                              ),
                              label: Text(
                                sendingCmd
                                    ? 'MENGHUBUNGKAN KE GPS...'
                                    : (alarmOn
                                        ? 'MATIKAN ALARM GPS'
                                        : 'BUNYIKAN ALARM GPS'),
                              ),
                            ),
                          ),
                          if (!alarmOn && v?.id != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            SizedBox(
                              width: double.infinity,
                              child: TextButton.icon(
                                onPressed: sendingCmd
                                    ? null
                                    : () async {
                                        setSheetState(() => sendingCmd = true);
                                        final ok =
                                            await ApiService.turnOffBuzzer(
                                          v!.id!,
                                        );
                                        if (sheetCtx.mounted) {
                                          setSheetState(
                                            () => sendingCmd = false,
                                          );
                                        }
                                        onRefresh?.call();
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                ok
                                                    ? 'Sinyal reset/matikan alarm dikirim ke GPS.'
                                                    : 'Gagal mengirim sinyal ke GPS.',
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      },
                                icon: const Icon(
                                  Icons.notifications_off_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  'Paksa Matikan / Hentikan Sirene GPS',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // Proteksi Motor Digeser Sejauh 40 Meter
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: movedAlert
                            ? AppColors.errorSoft
                            : AppColors.canvasSoft,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        border: Border.all(
                          color: movedAlert
                              ? AppColors.error
                              : AppColors.surfacePressed,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Alarm Anti-Geser 40 Meter',
                                      style: AppTypography.bodySmStrong,
                                    ),
                                    const SizedBox(height: AppSpacing.xxs),
                                    Text(
                                      'Alarm GPS bunyi & kirim notifikasi saat motor digeser ≥ 40m',
                                      style: AppTypography.caption,
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: antiMove40m,
                                activeTrackColor: AppColors.error,
                                onChanged: v?.id == null
                                    ? null
                                    : (val) async {
                                        setSheetState(() => antiMove40m = val);
                                        final ok =
                                            await ApiService.setParkingMode(
                                          v!.id!,
                                          val,
                                        );
                                        if (!ok && sheetCtx.mounted) {
                                          setSheetState(
                                            () => antiMove40m = !val,
                                          );
                                        }
                                        onRefresh?.call();
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                ok
                                                    ? (val
                                                        ? 'Proteksi Alarm Geser 40 Meter DIAKTIFKAN!'
                                                        : 'Proteksi Alarm Geser 40 Meter DIMATIKAN.')
                                                    : 'Gagal mengubah mode proteksi 40m.',
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      },
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  movedAlert
                                      ? 'PERINGATAN: MOTOR BERGESER!'
                                      : 'Jarak Pergeseran dari Titik Parkir',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: movedAlert
                                        ? AppColors.error
                                        : AppColors.body,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                '${distM.toStringAsFixed(1)} / 40 m',
                                style: AppTypography.caption.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: movedAlert
                                      ? AppColors.error
                                      : AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            child: LinearProgressIndicator(
                              value: distProgress,
                              minHeight: 7,
                              backgroundColor: AppColors.surfacePressed,
                              color: movedAlert
                                  ? AppColors.error
                                  : (distProgress >= 0.6
                                      ? AppColors.warning
                                      : AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await BackgroundAlertService.simulateMoveOutsideApp(
                            delaySeconds: 5,
                            vehicleName: v?.name ?? 'Honda Vario 160',
                            vehiclePlate: v?.plate ?? 'AB 1234 XY',
                            distanceM: 42.0,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Keluar aplikasi / Kunci Layar sekarang! Notifikasi motor digeser 40m akan muncul dalam 5 detik.',
                                ),
                                backgroundColor: AppColors.error,
                                duration: Duration(seconds: 4),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                        icon: const Icon(
                          Icons.notifications_active_outlined,
                          size: 18,
                        ),
                        label: const Text(
                          'Tes Notifikasi Motor Digeser 40m (5 Detik)',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          textStyle: AppTypography.bodySmStrong,
                          side: const BorderSide(color: AppColors.error),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                            horizontal: AppSpacing.lg,
                          ),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.md),
                    UberButton.primary(
                      label: 'Tutup',
                      expanded: true,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showShakeNotificationSheet(BuildContext context) {
    showShakeSensitivitySheet(context, vehicle: vehicle, onUpdated: onRefresh);
  }

  void _showBuzzerControl(BuildContext context) {
    final v = vehicle;
    final bool isOnline = v?.isGpsOnline ?? false;
    final bool buzzerOn = v?.buzzerOn ?? false;
    final double oilKm = v?.oilKm ?? 0.0;
    final double oilLimit = v?.oilLimitKm ?? 2000.0;

    _showFeatureDialog(
      context,
      title: 'Kontrol Buzzer Servis',
      subtitle: 'Alarm pengingat ganti oli kendaraan',
      icon: Icons.notifications_active_rounded,
      color: buzzerOn ? AppColors.error : AppColors.ink,
      iconBg: buzzerOn ? AppColors.errorSoft : AppColors.canvasSoft,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow(
            'Status Koneksi Perangkat',
            v?.statusLabel ?? 'Offline',
            isBadge: true,
            badgeColor: v?.isGpsFix == true
                ? AppColors.success
                : (isOnline ? AppColors.warning : AppColors.error),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow('Kendaraan', v?.name ?? 'Belum dipilih'),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Status Buzzer',
            buzzerOn ? 'SEDANG BERBUNYI' : 'MATI (STANDBY)',
            isBadge: true,
            badgeColor: buzzerOn ? AppColors.error : AppColors.success,
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Jarak Tempuh Oli',
            '${oilKm.toStringAsFixed(1)} / ${oilLimit.toStringAsFixed(0)} km',
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Batas Kecepatan',
            '${(v?.speedLimitKmh ?? 110.0).toStringAsFixed(0)} km/jam',
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Kunci Parkir',
            v?.parkingMode == true ? 'AKTIF (40m)' : 'Nonaktif',
            isBadge: true,
            badgeColor: v?.parkingMode == true
                ? AppColors.warning
                : AppColors.body,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (v?.id != null) ...[
            UberButton.secondary(
              label: 'Cari Motor (Bunyi 3x)',
              icon: Icons.campaign_rounded,
              expanded: true,
              onPressed: () async {
                final ok = await ApiService.findBike(v!.id!);
                onRefresh?.call();
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Perintah Cari Motor (3x bunyi) terkirim ke perangkat.'
                            : 'Gagal mengirim perintah Cari Motor.',
                      ),
                      backgroundColor:
                          ok ? AppColors.primary : AppColors.error,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final ok = await ApiService.turnOffBuzzer(v!.id!);
                  onRefresh?.call();
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Perintah matikan buzzer terkirim ke perangkat.'
                              : 'Gagal mengirim perintah matikan buzzer.',
                        ),
                        backgroundColor:
                            ok ? AppColors.primary : AppColors.error,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.volume_off_rounded, size: 18),
                label: const Text('Matikan Buzzer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: AppColors.onDark,
                  textStyle: AppTypography.buttonMd,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  shape: const StadiumBorder(),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showServiceReminder(BuildContext context) {
    final v = vehicle;
    final double odoKm = v?.odometerKm ?? 0.0;
    final double oilKm = v?.oilKm ?? 0.0;
    final double oilLimit = v?.oilLimitKm ?? 2000.0;
    final double remainingKm = v?.oilRemainingKm ?? 2000.0;
    final bool oilAlert = v?.oilAlert ?? false;
    final bool nearService = (v?.oilProgress ?? 0.0) >= 0.8;

    final String statusText = oilAlert
        ? 'WAKTUNYA GANTI OLI'
        : (nearService ? 'MENDEKATI SERVIS' : 'AMAN');
    final Color statusColor = oilAlert
        ? AppColors.error
        : (nearService ? AppColors.warning : AppColors.success);

    _showFeatureDialog(
      context,
      title: 'Servis & Pengingat Oli',
      subtitle:
          'Data odometer kendaraan (interval ${oilLimit.toStringAsFixed(0)} km)',
      icon: Icons.build_circle_rounded,
      color: AppColors.ink,
      iconBg: AppColors.canvasSoft,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow(
            'Status Oli',
            statusText,
            isBadge: true,
            badgeColor: statusColor,
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow('Armada', v?.name ?? '-'),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow('Total Odometer', '${odoKm.toStringAsFixed(1)} km'),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Jarak Tempuh Oli',
            '${oilKm.toStringAsFixed(1)} / ${oilLimit.toStringAsFixed(0)} km',
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Sisa Jarak Servis',
            '${remainingKm.toStringAsFixed(1)} km',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (v?.id != null)
            UberButton.primary(
              label: 'Reset Oli & Odo ke 0 km',
              icon: Icons.restart_alt_rounded,
              expanded: true,
              onPressed: () async {
                final ok = await ApiService.resetOdometer(v!.id!);
                onRefresh?.call();
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Reset Oli & Odo berhasil dikirim ke perangkat (0.0 km).'
                            : 'Gagal mengirim perintah Reset Oli & Odo.',
                      ),
                      backgroundColor:
                          ok ? AppColors.primary : AppColors.error,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
        ],
      ),
    );
  }

  void _showTripLog(BuildContext context) {
    final v = vehicle;
    final double speedKmh = v?.speedKmh ?? 0.0;
    final double maxSpeed = v?.maxSpeedKmh ?? 0.0;
    final double avgSpeed = v?.avgSpeedKmh ?? 0.0;
    final double tripKm = (v?.tripDistanceM ?? 0.0) / 1000.0;
    final double odoKm = v?.odometerKm ?? 0.0;
    final int sats = v?.satellites ?? 0;
    final double hdop = v?.hdop ?? 0.0;

    _showFeatureDialog(
      context,
      title: 'Laporan & Statistik Trip',
      subtitle: 'Data telemetri aktual perangkat GPS',
      icon: Icons.bar_chart_rounded,
      color: AppColors.ink,
      iconBg: AppColors.canvasSoft,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow(
            'Status GPS',
            v?.statusLabel ?? 'Offline',
            isBadge: true,
            badgeColor: v?.isGpsFix == true
                ? AppColors.success
                : (v?.isGpsOnline == true
                    ? AppColors.warning
                    : AppColors.error),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Kecepatan Saat Ini',
            '${speedKmh.toStringAsFixed(1)} km/jam',
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Kecepatan Maksimum',
            '${maxSpeed.toStringAsFixed(1)} km/jam',
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Kecepatan Rata-rata',
            '${avgSpeed.toStringAsFixed(1)} km/jam',
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow('Jarak Trip', '${tripKm.toStringAsFixed(2)} km'),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow('Total Odometer', '${odoKm.toStringAsFixed(1)} km'),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Satelit & HDOP',
            '$sats sat • HDOP ${hdop > 0 ? hdop.toStringAsFixed(1) : '-'}',
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            'Koordinat Terakhir',
            v?.lastPosition != null
                ? '${(v!.lastPosition!['lat'] as num).toStringAsFixed(5)}, ${(v.lastPosition!['lng'] as num).toStringAsFixed(5)}'
                : 'Belum ada koordinat GPS',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    bool isBadge = false,
    Color badgeColor = AppColors.body,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySm,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        if (isBadge)
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xxs,
              ),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w500,
                  color: badgeColor,
                  height: 1.2,
                ),
              ),
            ),
          )
        else
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmStrong,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool alarmRinging =
        vehicle?.buzzerOn == true || vehicle?.moved40mAlert == true;
    final bool shakeDetected = vehicle?.shakeAlert == true;

    final List<Map<String, dynamic>> menuItems = [
      {
        'title': 'Live Lacak',
        'subtitle': 'Realtime GPS',
        'icon': Icons.near_me_rounded,
        'color': AppColors.onPrimary,
        'bg': AppColors.primary,
        'onTap': onTrack,
      },
      {
        'title': 'Riwayat Rute',
        'subtitle': 'Playback jalur',
        'icon': Icons.route_rounded,
        'color': AppColors.primaryDark,
        'bg': AppColors.primaryLight,
        'onTap': onTrack,
      },
      {
        'title': 'Alarm',
        'subtitle': alarmRinging ? 'BERBUNYI!' : 'Alarm GPS 40m',
        'icon': Icons.crisis_alert_rounded,
        'color': alarmRinging ? AppColors.error : AppColors.primaryDark,
        'bg': alarmRinging ? AppColors.errorSoft : AppColors.primaryLight,
        'onTap': () => _showAlarmControlSheet(context),
      },
      {
        'title': 'Guncangan',
        'subtitle': shakeDetected ? 'Terdeteksi!' : 'Notif Kunci',
        'icon': Icons.vibration_rounded,
        'color': shakeDetected ? AppColors.warning : AppColors.primaryDark,
        'bg': shakeDetected ? AppColors.warningSoft : AppColors.primaryLight,
        'onTap': () => _showShakeNotificationSheet(context),
      },
      {
        'title': 'Buzzer',
        'subtitle': vehicle?.buzzerOn == true ? 'Alarm Aktif!' : 'Alarm & Cari',
        'icon': Icons.notifications_active_rounded,
        'color': vehicle?.buzzerOn == true
            ? AppColors.error
            : AppColors.primaryDark,
        'bg': vehicle?.buzzerOn == true
            ? AppColors.errorSoft
            : AppColors.primaryLight,
        'onTap': () => _showBuzzerControl(context),
      },
      {
        'title': 'Servis Rutin',
        'subtitle': 'Oli 2000 km',
        'icon': Icons.build_circle_rounded,
        'color': AppColors.primaryDark,
        'bg': AppColors.primaryLight,
        'onTap': () => _showServiceReminder(context),
      },
      {
        'title': 'Laporan Trip',
        'subtitle': 'Statistik GPS',
        'icon': Icons.bar_chart_rounded,
        'color': AppColors.primaryDark,
        'bg': AppColors.primaryLight,
        'onTap': () => _showTripLog(context),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Menu & Kontrol Armada', style: AppTypography.displaySm),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Fitur telemetri dan kendali operasional GPS',
              style: AppTypography.caption,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: menuItems.map((item) {
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: SizedBox(
                  width: 96,
                  child: _buildMenuTile(
                    title: item['title'] as String,
                    icon: item['icon'] as IconData,
                    color: item['color'] as Color,
                    bg: item['bg'] as Color,
                    onTap: item['onTap'] as VoidCallback,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuTile({
    required String title,
    required IconData icon,
    required Color color,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.canvas,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.surfacePressed),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
