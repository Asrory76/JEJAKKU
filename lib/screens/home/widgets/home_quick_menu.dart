import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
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
    required Widget content,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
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
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(height: 1),
              const SizedBox(height: 16),
              content,
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text(
                    'Tutup',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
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
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Center(
                    child: Container(
                      width: 42,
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
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          alarmOn
                              ? Icons.notifications_active_rounded
                              : Icons.crisis_alert_rounded,
                          color: AppColors.danger,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Alarm GPS & Anti-Geser',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Tombol langsung ke alarm GPS & proteksi geser 40 meter',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  // Kartu Tombol Utama Alarm GPS
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: alarmOn
                          ? const Color(0xFFFDECEC)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: alarmOn
                            ? AppColors.danger
                            : AppColors.primary.withValues(alpha: 0.18),
                        width: alarmOn ? 1.6 : 1.0,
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
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: (alarmOn
                                        ? AppColors.danger
                                        : AppColors.success)
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                alarmOn ? 'ALARM BERBUNYI' : 'SIAGA (MATI)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: alarmOn
                                      ? AppColors.danger
                                      : AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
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
                                            v!.id!);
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
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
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
                                                  ? AppColors.danger
                                                  : AppColors.primary)
                                              : AppColors.danger,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: alarmOn
                                  ? AppColors.textPrimary
                                  : AppColors.danger,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 2,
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
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                        if (!alarmOn && v?.id != null) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton.icon(
                              onPressed: sendingCmd
                                  ? null
                                  : () async {
                                      setSheetState(() => sendingCmd = true);
                                      final ok = await ApiService.turnOffBuzzer(
                                          v!.id!);
                                      if (sheetCtx.mounted) {
                                        setSheetState(() => sendingCmd = false);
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
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      }
                                    },
                              icon: const Icon(
                                Icons.notifications_off_outlined,
                                size: 16,
                              ),
                              label: const Text(
                                'Paksa Matikan / Hentikan Sirene GPS',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Proteksi Motor Digeser Sejauh 40 Meter
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: movedAlert
                          ? const Color(0xFFFDECEC)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: movedAlert
                            ? AppColors.danger
                            : AppColors.primary.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Alarm Anti-Geser 40 Meter',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Alarm GPS bunyi & kirim notifikasi saat motor digeser ≥ 40m',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: antiMove40m,
                              activeTrackColor: AppColors.danger,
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
                                        setSheetState(() => antiMove40m = !val);
                                      }
                                      onRefresh?.call();
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              ok
                                                  ? (val
                                                      ? 'Proteksi Alarm Geser 40 Meter DIAKTIFKAN!'
                                                      : 'Proteksi Alarm Geser 40 Meter DIMATIKAN.')
                                                  : 'Gagal mengubah mode proteksi 40m.',
                                            ),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      }
                                    },
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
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
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: movedAlert
                                      ? AppColors.danger
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${distM.toStringAsFixed(1)} / 40 m',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: movedAlert
                                    ? AppColors.danger
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: distProgress,
                            minHeight: 7,
                            backgroundColor: Colors.grey.shade200,
                            color: movedAlert
                                ? AppColors.danger
                                : (distProgress >= 0.6
                                    ? AppColors.warning
                                    : AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await BackgroundAlertService.simulateMoveOutsideApp(
                          delaySeconds: 5,
                          vehicleName: v?.name ?? 'Honda Vario 160 (ESP32)',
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
                              backgroundColor: AppColors.danger,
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
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const Text(
                        'Tutup',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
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
    showShakeSensitivitySheet(
      context,
      vehicle: vehicle,
      onUpdated: onRefresh,
    );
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
      subtitle: 'Alarm pengingat ganti oli ESP32 (GPIO 22)',
      icon: Icons.notifications_active_rounded,
      color: AppColors.primaryDark,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow(
            'Status Koneksi ESP32',
            v?.statusLabel ?? 'Offline',
            isBadge: true,
            badgeColor: v?.isGpsFix == true
                ? AppColors.success
                : (isOnline ? AppColors.warning : AppColors.danger),
          ),
          const SizedBox(height: 10),
          _buildInfoRow('Kendaraan', v?.name ?? 'Belum dipilih'),
          const SizedBox(height: 10),
          _buildInfoRow(
            'Status Buzzer',
            buzzerOn ? 'SEDANG BERBUNYI' : 'MATI (STANDBY)',
            isBadge: true,
            badgeColor: buzzerOn ? AppColors.danger : AppColors.success,
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            'Jarak Tempuh Oli',
            '${oilKm.toStringAsFixed(1)} / ${oilLimit.toStringAsFixed(0)} km',
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            'Batas Kecepatan',
            '${(v?.speedLimitKmh ?? 110.0).toStringAsFixed(0)} km/jam',
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            'Kunci Parkir',
            v?.parkingMode == true ? 'AKTIF (40m)' : 'Nonaktif',
            isBadge: true,
            badgeColor:
                v?.parkingMode == true ? AppColors.warning : AppColors.textMuted,
          ),
          const SizedBox(height: 14),
          if (v?.id != null) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final ok = await ApiService.findBike(v!.id!);
                  onRefresh?.call();
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Perintah Cari Motor (3x beep) terkirim ke ESP32.'
                              : 'Gagal mengirim perintah Cari Motor.',
                        ),
                        backgroundColor:
                            ok ? AppColors.primary : AppColors.danger,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.campaign_rounded, size: 18),
                label: const Text(
                  'Cari Motor (Bunyi 3x)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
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
                              ? 'Perintah matikan buzzer terkirim ke ESP32.'
                              : 'Gagal mengirim perintah matikan buzzer.',
                        ),
                        backgroundColor:
                            ok ? AppColors.primary : AppColors.danger,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.volume_off_rounded, size: 18),
                label: const Text(
                  'Matikan Buzzer',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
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
        ? AppColors.danger
        : (nearService ? AppColors.warning : AppColors.success);

    _showFeatureDialog(
      context,
      title: 'Servis & Pengingat Oli',
      subtitle: 'Data odometer riil dari ESP32 (interval ${oilLimit.toStringAsFixed(0)} km)',
      icon: Icons.build_circle_rounded,
      color: AppColors.primaryDark,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow(
            'Status Oli',
            statusText,
            isBadge: true,
            badgeColor: statusColor,
          ),
          const SizedBox(height: 10),
          _buildInfoRow('Armada', v?.name ?? '-'),
          const SizedBox(height: 10),
          _buildInfoRow('Total Odometer', '${odoKm.toStringAsFixed(1)} km'),
          const SizedBox(height: 10),
          _buildInfoRow(
            'Jarak Tempuh Oli',
            '${oilKm.toStringAsFixed(1)} / ${oilLimit.toStringAsFixed(0)} km',
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            'Sisa Jarak Servis',
            '${remainingKm.toStringAsFixed(1)} km',
          ),
          const SizedBox(height: 14),
          if (v?.id != null)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final ok = await ApiService.resetOdometer(v!.id!);
                  onRefresh?.call();
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Reset Oli & Odo berhasil dikirim ke ESP32 (0.0 km).'
                              : 'Gagal mengirim perintah Reset Oli & Odo.',
                        ),
                        backgroundColor:
                            ok ? AppColors.primary : AppColors.danger,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text(
                  'Reset Oli & Odo ke 0 km',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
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
      subtitle: 'Data telemetri aktual modul ESP32 + NEO-6M',
      icon: Icons.bar_chart_rounded,
      color: AppColors.primaryDark,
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
                    : AppColors.danger),
          ),
          const SizedBox(height: 10),
          _buildInfoRow('Kecepatan Saat Ini', '${speedKmh.toStringAsFixed(1)} km/jam'),
          const SizedBox(height: 10),
          _buildInfoRow('Kecepatan Maksimum', '${maxSpeed.toStringAsFixed(1)} km/jam'),
          const SizedBox(height: 10),
          _buildInfoRow('Kecepatan Rata-rata', '${avgSpeed.toStringAsFixed(1)} km/jam'),
          const SizedBox(height: 10),
          _buildInfoRow('Jarak Trip', '${tripKm.toStringAsFixed(2)} km'),
          const SizedBox(height: 10),
          _buildInfoRow('Total Odometer', '${odoKm.toStringAsFixed(1)} km'),
          const SizedBox(height: 10),
          _buildInfoRow(
            'Satelit & HDOP',
            '$sats sat • HDOP ${hdop > 0 ? hdop.toStringAsFixed(1) : '-'}',
          ),
          const SizedBox(height: 10),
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
    Color badgeColor = AppColors.textMuted,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 12),
        if (isBadge)
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: badgeColor,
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
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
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
        'color': AppColors.primaryDark,
        'bg': AppColors.primaryLight,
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
        'color': AppColors.danger,
        'bg': AppColors.dangerLight,
        'onTap': () => _showAlarmControlSheet(context),
      },
      {
        'title': 'Guncangan',
        'subtitle': shakeDetected ? 'Terdeteksi!' : 'Notif Kunci',
        'icon': Icons.vibration_rounded,
        'color': shakeDetected ? AppColors.warning : AppColors.primaryDark,
        'bg': shakeDetected ? AppColors.warningLight : AppColors.primaryLight,
        'onTap': () => _showShakeNotificationSheet(context),
      },
      {
        'title': 'Buzzer',
        'subtitle': vehicle?.buzzerOn == true ? 'Alarm Aktif!' : 'Alarm & Cari',
        'icon': Icons.notifications_active_rounded,
        'color': AppColors.primaryDark,
        'bg': AppColors.primaryLight,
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
        // Section Header
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Menu & Kontrol Armada',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Fitur telemetri dan kendali operasional GPS',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Responsive scrollable quick menu with comfortable tap targets (>= 44x44px)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: menuItems.map((item) {
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: SizedBox(
                  width: 78,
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
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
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
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 7),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
