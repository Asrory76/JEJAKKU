import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../models/vehicle_model.dart';
import '../../../services/api_service.dart';
import '../../../services/background_alert_service.dart';
import '../../auth/login_screen.dart';
import '../../tracking/tracking_screen.dart';
import '../widgets/shake_sensitivity_sheet.dart';

class AccountContent extends StatefulWidget {
  final List<VehicleModel> vehicles;
  final int? selectedVehicleId;
  final ValueChanged<VehicleModel>? onSelectVehicle;
  final ValueChanged<VehicleModel>? onTrackVehicle;
  final ValueChanged<VehicleModel> onAddVehicle;
  final VoidCallback? onOpenAddVehicle;
  final ValueChanged<VehicleModel>? onEditVehicle;
  final ValueChanged<VehicleModel>? onDeleteVehicle;

  const AccountContent({
    super.key,
    required this.vehicles,
    this.selectedVehicleId,
    this.onSelectVehicle,
    this.onTrackVehicle,
    required this.onAddVehicle,
    this.onOpenAddVehicle,
    this.onEditVehicle,
    this.onDeleteVehicle,
  });

  @override
  State<AccountContent> createState() => _AccountContentState();
}

class _AccountContentState extends State<AccountContent> {
  bool _serviceReminderEnabled = true;

  @override
  Widget build(BuildContext context) {
    final user = ApiService.currentUser;
    final String displayName = (user?['name'] as String?) ??
        (user?['username'] as String?) ??
        'Pengguna JEJAKKU';
    final String displayEmail =
        (user?['email'] as String?) ?? 'Akun GPS Tracker Aktif';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UberCard.softTinted(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.xl),
            onTap: () => _showEditProfileSheet(context),
            child: Row(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          displayName.isNotEmpty
                              ? displayName[0].toUpperCase()
                              : 'U',
                          style: AppTypography.displayMd.copyWith(
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.xxs),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.surfacePressed),
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          color: AppColors.primaryDark,
                          size: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              displayName,
                              style: AppTypography.displaySm,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Text(
                              'Edit',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w500,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        displayEmail,
                        style: AppTypography.bodySm,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primaryDark,
                  ),
                  tooltip: 'Edit Profil',
                  onPressed: () => _showEditProfileSheet(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xxl),
          Text('Armada Saya', style: AppTypography.displaySm),
          const SizedBox(height: AppSpacing.md),

          UberCard.flat(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            border: Border.all(color: AppColors.surfacePressed),
            child: Column(
              children: [
                if (widget.vehicles.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xl,
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.directions_car_outlined,
                          size: 38,
                          color: AppColors.mute,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Belum ada armada terdaftar.',
                          style: AppTypography.bodySmStrong.copyWith(
                            color: AppColors.body,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...widget.vehicles.asMap().entries.map((entry) {
                    final VehicleModel vehicle = entry.value;
                    final bool isSelected = vehicle.id != null &&
                        vehicle.id == widget.selectedVehicleId;
                    final Color statusColor = vehicle.isGpsFix
                        ? AppColors.primaryBright
                        : (vehicle.isGpsOnline
                            ? AppColors.warning
                            : AppColors.error);

                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: entry.key == widget.vehicles.length - 1
                            ? 0
                            : AppSpacing.sm,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            if (widget.onSelectVehicle != null) {
                              widget.onSelectVehicle!(vehicle);
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      TrackingPage(vehicle: vehicle),
                                ),
                              );
                            }
                          },
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryLight.withValues(alpha: 0.35)
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.xl),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.transparent,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.primaryLight,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.lg),
                                  ),
                                  child: Icon(
                                    vehicle.isMotor
                                        ? Icons.two_wheeler_rounded
                                        : Icons.directions_car_rounded,
                                    color: isSelected
                                        ? AppColors.onPrimary
                                        : AppColors.primaryDark,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              vehicle.name,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.bodyMdStrong,
                                            ),
                                          ),
                                          if (isSelected) ...[
                                            const SizedBox(
                                              width: AppSpacing.xs,
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: AppSpacing.sm,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.primaryLight,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                  AppRadius.pill,
                                                ),
                                              ),
                                              child: Text(
                                                'Aktif',
                                                style: AppTypography.caption
                                                    .copyWith(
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
                                      Text(
                                        vehicle.plate,
                                        style: AppTypography.caption,
                                      ),
                                      const SizedBox(height: AppSpacing.xxs),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.circle,
                                            size: 8,
                                            color: statusColor,
                                          ),
                                          const SizedBox(width: AppSpacing.xs),
                                          Text(
                                            vehicle.statusLabel,
                                            style:
                                                AppTypography.caption.copyWith(
                                              color: statusColor,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: IconButton(
                                    tooltip: 'Lacak di Peta',
                                    icon: const Icon(
                                      Icons.map_outlined,
                                      color: AppColors.primaryDark,
                                      size: 22,
                                    ),
                                    onPressed: () {
                                      if (widget.onTrackVehicle != null) {
                                        widget.onTrackVehicle!(vehicle);
                                      } else {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                TrackingPage(vehicle: vehicle),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                ),
                                if (widget.onEditVehicle != null ||
                                    widget.onDeleteVehicle != null)
                                  SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: PopupMenuButton<String>(
                                      tooltip: 'Kelola Armada',
                                      padding: EdgeInsets.zero,
                                      color: AppColors.canvas,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.xl,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.more_vert_rounded,
                                        color: AppColors.body,
                                        size: 20,
                                      ),
                                      onSelected: (action) {
                                        if (action == 'edit') {
                                          widget.onEditVehicle?.call(vehicle);
                                        } else if (action == 'delete') {
                                          widget.onDeleteVehicle?.call(vehicle);
                                        }
                                      },
                                      itemBuilder: (ctx) => [
                                        if (widget.onEditVehicle != null)
                                          PopupMenuItem<String>(
                                            value: 'edit',
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.edit_outlined,
                                                  size: 18,
                                                  color: AppColors.primaryDark,
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.sm,
                                                ),
                                                Text(
                                                  'Edit Armada',
                                                  style: AppTypography.bodySm
                                                      .copyWith(
                                                    color: AppColors.ink,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        if (widget.onDeleteVehicle != null)
                                          PopupMenuItem<String>(
                                            value: 'delete',
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 18,
                                                  color: AppColors.error,
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.sm,
                                                ),
                                                Text(
                                                  'Hapus Armada',
                                                  style: AppTypography.bodySm
                                                      .copyWith(
                                                    color: AppColors.error,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: AppSpacing.lg),
                UberButton.secondary(
                  label: 'Tambah Armada',
                  icon: Icons.add_rounded,
                  expanded: true,
                  onPressed: () {
                    if (widget.onOpenAddVehicle != null) {
                      widget.onOpenAddVehicle!();
                    } else {
                      _showAddVehicleDialog(context);
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xxl),
          Text('Pengaturan', style: AppTypography.displaySm),
          const SizedBox(height: AppSpacing.md),

          UberCard.flat(
            width: double.infinity,
            padding: EdgeInsets.zero,
            border: Border.all(color: AppColors.surfacePressed),
            child: Column(
              children: [
                _accountMenu(
                  icon: Icons.person_outline_rounded,
                  title: 'Edit Profil',
                  subtitle: 'Ubah nama lengkap, email, dan telepon',
                  onTap: () => _showEditProfileSheet(context),
                ),
                const Divider(height: 1, indent: 72),
                _accountMenu(
                  icon: Icons.notifications_none_rounded,
                  title: 'Notifikasi',
                  subtitle: 'Atur peringatan dan status armada',
                  onTap: () => _showNotificationSettings(context),
                ),
                const Divider(height: 1, indent: 72),
                _accountMenu(
                  icon: Icons.security_rounded,
                  title: 'Keamanan Akun',
                  subtitle: 'Kata sandi dan autentikasi',
                  onTap: () => _showSecurityDialog(context),
                ),
                const Divider(height: 1, indent: 72),
                _accountMenu(
                  icon: Icons.help_outline_rounded,
                  title: 'Bantuan & Dukungan',
                  subtitle: 'Panduan penggunaan & FAQ aplikasi',
                  onTap: () => _showHelpDialog(context),
                ),
                const Divider(height: 1, indent: 72),
                _accountMenu(
                  icon: Icons.info_outline_rounded,
                  title: 'Tentang Aplikasi',
                  subtitle: 'Informasi GPS Tracker JEJAKKU',
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'JEJAKKU GPS Tracker',
                      applicationVersion: '1.0.0',
                      applicationIcon: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        ),
                      ),
                      children: const [
                        Text(
                          'Aplikasi modern untuk memantau kendaraan '
                          'menggunakan GPS Tracker real-time.',
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () => _showLogoutConfirmDialog(context),
              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
              label: Text(
                'Keluar dari Akun',
                style: AppTypography.buttonMd.copyWith(color: AppColors.error),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.canvas,
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error, width: 1.5),
                shape: const StadiumBorder(),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.xxxl),
        ],
      ),
    );
  }

  void _showLogoutConfirmDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text('Konfirmasi Keluar', style: AppTypography.displaySm),
        content: Text(
          'Apakah Anda yakin ingin keluar dari akun?',
          style: AppTypography.bodySm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onDark,
              shape: const StadiumBorder(),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ApiService.token = null;
              ApiService.currentUser = null;

              // Kembali ke LoginPage dan bersihkan stack navigasi
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute<void>(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Widget _accountMenu({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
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
                  Text(subtitle, style: AppTypography.caption),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.mute),
          ],
        ),
      ),
    );
  }

  void _showAddVehicleDialog(BuildContext context) {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController plateController = TextEditingController();
    bool isMotor = true;

    showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.canvas,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              title: Text('Tambah Armada', style: AppTypography.displaySm),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Masukkan informasi kendaraan yang ingin dipantau.',
                    style: AppTypography.bodySm,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Center(
                          child: UberChip(
                            label: 'Motor',
                            icon: Icons.two_wheeler_rounded,
                            selected: isMotor,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            onTap: () => setDialogState(() => isMotor = true),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Center(
                          child: UberChip(
                            label: 'Mobil',
                            icon: Icons.directions_car_rounded,
                            selected: !isMotor,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            onTap: () => setDialogState(() => isMotor = false),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  UberTextField(
                    controller: nameController,
                    labelText: 'Nama Kendaraan',
                    hintText: isMotor
                        ? 'Contoh: Honda Vario 160'
                        : 'Contoh: Toyota Avanza',
                    prefixIcon: Icon(
                      isMotor
                          ? Icons.two_wheeler_rounded
                          : Icons.directions_car_rounded,
                      color: AppColors.body,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  UberTextField(
                    controller: plateController,
                    labelText: 'Nomor Kendaraan',
                    hintText: 'Contoh: AB 1234 XY',
                    prefixIcon: const Icon(
                      Icons.confirmation_number_outlined,
                      color: AppColors.body,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Batal'),
                ),
                UberButton.primary(
                  label: 'Tambah',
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

                    final VehicleModel newVehicle = VehicleModel(
                      name: nameController.text.trim(),
                      plate: plateController.text.trim().toUpperCase(),
                      isMotor: isMotor,
                    );

                    Navigator.pop(context);
                    widget.onAddVehicle(newVehicle);
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showNotificationSettings(BuildContext context) async {
    final settings = await BackgroundAlertService.getSettings();
    if (!context.mounted) return;
    bool shakeEnabled = settings['shakeEnabled'] != false;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.xl,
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
                  Text('Pengaturan Notifikasi', style: AppTypography.displaySm),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Kelola pemberitahuan guncangan GPS luar aplikasi dan servis berkala.',
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Notifikasi Guncangan & Pergerakan GPS',
                      style: AppTypography.bodySmStrong,
                    ),
                    subtitle: Text(
                      'Muncul di layar kunci & layar utama saat di luar aplikasi',
                      style: AppTypography.caption,
                    ),
                    value: shakeEnabled,
                    activeTrackColor: AppColors.primary,
                    onChanged: (val) async {
                      setSheetState(() => shakeEnabled = val);
                      await BackgroundAlertService.syncConfig(
                        baseUrl: ApiService.baseUrl,
                        token: ApiService.token,
                        shakeEnabled: val,
                      );
                      if (context.mounted) {
                        _showMessage(
                          context,
                          val
                              ? 'Notifikasi guncangan GPS latar belakang diaktifkan.'
                              : 'Notifikasi guncangan GPS latar belakang dinonaktifkan.',
                        );
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  UberButton.secondary(
                    expanded: true,
                    icon: Icons.tune_rounded,
                    label:
                        'Atur Sensitivitas Guncangan (${BackgroundAlertService.currentThresholdG.toStringAsFixed(2)} G • ${BackgroundAlertService.currentTiltDeg.toStringAsFixed(0)}°)',
                    onPressed: () {
                      Navigator.pop(ctx);
                      showShakeSensitivitySheet(
                        context,
                        vehicle: widget.vehicles.isNotEmpty
                            ? widget.vehicles.first
                            : null,
                        onUpdated: () {
                          if (mounted) setState(() {});
                        },
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Pengingat Servis Oli 2.000 km',
                      style: AppTypography.bodySmStrong,
                    ),
                    subtitle: Text(
                      'Pemberitahuan saat odometer mencapai batas penggantian oli',
                      style: AppTypography.caption,
                    ),
                    value: _serviceReminderEnabled,
                    activeTrackColor: AppColors.primary,
                    onChanged: (val) {
                      setState(() => _serviceReminderEnabled = val);
                      setSheetState(() {});
                      _showMessage(
                        context,
                        val
                            ? 'Pengingat servis oli diaktifkan.'
                            : 'Pengingat servis oli dinonaktifkan.',
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSecurityDialog(BuildContext context) {
    final user = ApiService.currentUser;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.canvas,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          title: Text('Keamanan & Sesi Akun', style: AppTypography.displaySm),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Username: ${user?['username'] ?? '-'}',
                style: AppTypography.bodySm,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Email: ${user?['email'] ?? '-'}',
                style: AppTypography.bodySm,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Status Token: ${ApiService.token != null ? 'Aktif (Tervalidasi)' : 'Offline'}',
                style: AppTypography.bodySm,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Kata sandi Anda dilindungi enkripsi backend server.',
                style: AppTypography.caption,
              ),
            ],
          ),
          actions: [
            UberButton.primary(
              label: 'Tutup',
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        );
      },
    );
  }

  void _showHelpDialog(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.xl,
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
              Text(
                'Bantuan & Panduan Cepat',
                style: AppTypography.displaySm,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                '1. Cara Memantau Armada:\nBuka tab Beranda atau Radar GPS, lalu ketuk kendaraan untuk melihat peta rute real-time.\n\n'
                '2. Menambah Kendaraan Baru:\nGunakan tombol "Tambah Armada" di menu akun atau beranda dengan memasukkan nama dan nomor plat.\n\n'
                '3. Sinkronisasi Data:\nTekan ikon segarkan di sudut kanan atas untuk memperbarui koordinat terbaru dari server.',
                style: AppTypography.bodySm,
              ),
              const SizedBox(height: AppSpacing.lg),
              UberButton.primary(
                label: 'Tutup Panduan',
                expanded: true,
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditProfileSheet(BuildContext context) {
    final user = ApiService.currentUser;
    final currentName = (user?['name'] as String?) ??
        (user?['username'] as String?) ??
        '';
    final currentEmail = (user?['email'] as String?) ?? '';
    final currentPhone = (user?['phone'] as String?) ?? '';
    final username = (user?['username'] as String?) ?? '';

    final nameController = TextEditingController(text: currentName);
    final emailController = TextEditingController(text: currentEmail);
    final phoneController = TextEditingController(text: currentPhone);
    bool isSaving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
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
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                          child: const Icon(
                            Icons.manage_accounts_rounded,
                            color: AppColors.primaryDark,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Edit Profil Pengguna',
                                style: AppTypography.displaySm,
                              ),
                              Text(
                                'Perbarui identitas profil akun Anda',
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.body,
                          ),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.lg),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (username.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.canvasSoft,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.alternate_email_rounded,
                                      size: 18,
                                      color: AppColors.primaryDark,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Flexible(
                                      child: Text(
                                        'Username: $username',
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.bodySmStrong,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.canvas,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.pill,
                                        ),
                                      ),
                                      child: Text(
                                        'Permanen',
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.body,
                                          fontWeight: FontWeight.w500,
                                          height: 1.2,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],
                            Text(
                              'Nama Lengkap',
                              style: AppTypography.bodySmStrong,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            UberTextField(
                              controller: nameController,
                              hintText: 'Masukkan nama lengkap',
                              prefixIcon: const Icon(
                                Icons.badge_outlined,
                                color: AppColors.body,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Alamat Email',
                              style: AppTypography.bodySmStrong,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            UberTextField(
                              controller: emailController,
                              hintText: 'nama@email.com',
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: const Icon(
                                Icons.mail_outline_rounded,
                                color: AppColors.body,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Nomor Telepon / WhatsApp',
                              style: AppTypography.bodySmStrong,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            UberTextField(
                              controller: phoneController,
                              hintText: 'Contoh: 081234567890',
                              keyboardType: TextInputType.phone,
                              prefixIcon: const Icon(
                                Icons.phone_outlined,
                                color: AppColors.body,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: UberButton.secondary(
                            label: 'Batal',
                            onPressed:
                                isSaving ? null : () => Navigator.pop(ctx),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 2,
                          child: UberButton.primary(
                            label: 'Simpan Perubahan',
                            isLoading: isSaving,
                            onPressed: () async {
                              final newName = nameController.text.trim();
                              final newEmail = emailController.text.trim();
                              final newPhone = phoneController.text.trim();

                              if (newName.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Nama lengkap tidak boleh kosong.',
                                    ),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                                return;
                              }

                              if (newEmail.isEmpty || !newEmail.contains('@')) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Masukkan alamat email yang valid.',
                                    ),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                                return;
                              }

                              setSheetState(() => isSaving = true);

                              try {
                                await ApiService.updateProfile(
                                  name: newName,
                                  email: newEmail,
                                  phone: newPhone.isNotEmpty ? newPhone : null,
                                );

                                if (context.mounted) {
                                  Navigator.pop(ctx);
                                  setState(() {});
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Profil berhasil diperbarui.',
                                      ),
                                      backgroundColor: AppColors.primary,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  setSheetState(() => isSaving = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Gagal memperbarui profil: $e',
                                      ),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                      ],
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
}
