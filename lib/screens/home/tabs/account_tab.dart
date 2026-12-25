import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _showEditProfileSheet(context),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 65,
                          height: 65,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.edit_rounded,
                              color: Colors.white,
                              size: 12,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(width: 15),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  displayName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Edit',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            displayEmail,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                      tooltip: 'Edit Profil',
                      onPressed: () => _showEditProfileSheet(context),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 25),
          const Text(
            'Armada Saya',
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
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                if (widget.vehicles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Column(
                      children: [
                        Icon(
                          Icons.directions_car_outlined,
                          size: 38,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Belum ada armada terdaftar.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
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

                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: entry.key == widget.vehicles.length - 1 ? 0 : 10,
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
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryLight
                                      .withValues(alpha: 0.55)
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.md),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.transparent,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    vehicle.isMotor
                                        ? Icons.two_wheeler_rounded
                                        : Icons.directions_car_rounded,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.primary,
                                    size: 28,
                                  ),
                                ),

                                const SizedBox(width: 13),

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
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                          if (isSelected) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                  AppRadii.sm,
                                                ),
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
                                        vehicle.plate,
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.circle,
                                            size: 8,
                                            color: vehicle.isGpsFix
                                                ? AppColors.success
                                                : (vehicle.isGpsOnline
                                                    ? AppColors.warning
                                                    : AppColors.danger),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            vehicle.statusLabel,
                                            style: TextStyle(
                                              color: vehicle.isGpsFix
                                                  ? AppColors.success
                                                  : (vehicle.isGpsOnline
                                                      ? AppColors.warning
                                                      : AppColors.danger),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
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
                                      icon: const Icon(
                                        Icons.more_vert_rounded,
                                        color: AppColors.textSecondary,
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
                                          const PopupMenuItem<String>(
                                            value: 'edit',
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.edit_outlined,
                                                  size: 18,
                                                  color: AppColors.primaryDark,
                                                ),
                                                SizedBox(width: 8),
                                                Text('Edit Armada'),
                                              ],
                                            ),
                                          ),
                                        if (widget.onDeleteVehicle != null)
                                          const PopupMenuItem<String>(
                                            value: 'delete',
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 18,
                                                  color: AppColors.danger,
                                                ),
                                                SizedBox(width: 8),
                                                Text(
                                                  'Hapus Armada',
                                                  style: TextStyle(
                                                    color: AppColors.danger,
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

                const SizedBox(height: 15),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      if (widget.onOpenAddVehicle != null) {
                        widget.onOpenAddVehicle!();
                      } else {
                        _showAddVehicleDialog(context);
                      }
                    },
                    icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                    label: const Text(
                      'Tambah Armada',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),
          const Text(
            'Pengaturan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _accountMenu(
                  icon: Icons.person_outline_rounded,
                  title: 'Edit Profil',
                  subtitle: 'Ubah nama lengkap, email, dan telepon',
                  onTap: () => _showEditProfileSheet(context),
                ),
                const Divider(height: 1, indent: 70),
                _accountMenu(
                  icon: Icons.notifications_none_rounded,
                  title: 'Notifikasi',
                  subtitle: 'Atur peringatan dan status armada',
                  onTap: () => _showNotificationSettings(context),
                ),
                const Divider(height: 1, indent: 70),
                _accountMenu(
                  icon: Icons.security_rounded,
                  title: 'Keamanan Akun',
                  subtitle: 'Kata sandi dan autentikasi',
                  onTap: () => _showSecurityDialog(context),
                ),
                const Divider(height: 1, indent: 70),
                _accountMenu(
                  icon: Icons.help_outline_rounded,
                  title: 'Bantuan & Dukungan',
                  subtitle: 'Panduan penggunaan & FAQ aplikasi',
                  onTap: () => _showHelpDialog(context),
                ),
                const Divider(height: 1, indent: 70),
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
                        borderRadius: BorderRadius.circular(12),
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

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () {
                _showLogoutConfirmDialog(context);
              },
              icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
              label: const Text(
                'Keluar dari Akun',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.danger),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
              ),
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  void _showLogoutConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Konfirmasi Keluar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text('Apakah Anda yakin ingin keluar dari akun?'),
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
              ApiService.token = null;
              ApiService.currentUser = null;

              // Kembali ke LoginPage dan bersihkan stack navigasi
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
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
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
            ),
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
              title: const Text(
                'Tambah Armada',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Masukkan informasi kendaraan yang ingin dipantau.',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 13),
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
                  onPressed: () {
                    Navigator.pop(context);
                  },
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

                    final VehicleModel newVehicle = VehicleModel(
                      name: nameController.text.trim(),
                      plate: plateController.text.trim().toUpperCase(),
                      isMotor: isMotor,
                    );

                    Navigator.pop(context);
                    widget.onAddVehicle(newVehicle);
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
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadii.xl),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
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
                  const SizedBox(height: 16),
                  const Text(
                    'Pengaturan Notifikasi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Kelola pemberitahuan guncangan GPS luar aplikasi dan servis berkala.',
                    style:
                        TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Notifikasi Guncangan & Pergerakan GPS'),
                    subtitle: const Text(
                      'Muncul di layar kunci & layar utama saat di luar aplikasi',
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
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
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
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: Text(
                        'Atur Sensitivitas Guncangan (${BackgroundAlertService.currentThresholdG.toStringAsFixed(2)} G • ${BackgroundAlertService.currentTiltDeg.toStringAsFixed(0)}°)',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pengingat Servis Oli 2.000 km'),
                    subtitle: const Text(
                      'Pemberitahuan saat odometer mencapai batas penggantian oli',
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
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Keamanan & Sesi Akun', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Username: ${user?['username'] ?? '-'}'),
              const SizedBox(height: 6),
              Text('Email: ${user?['email'] ?? '-'}'),
              const SizedBox(height: 6),
              Text('Status Token: ${ApiService.token != null ? 'Aktif (Tervalidasi)' : 'Offline'}'),
              const SizedBox(height: 12),
              const Text(
                'Kata sandi Anda dilindungi enkripsi backend server.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  void _showHelpDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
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
              const SizedBox(height: 16),
              const Text(
                'Bantuan & Panduan Cepat',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                '1. Cara Memantau Armada:\nBuka tab Beranda atau Radar GPS, lalu ketuk kendaraan untuk melihat peta rute real-time.\n\n'
                '2. Menambah Kendaraan Baru:\nGunakan tombol "Tambah Armada" di menu akun atau beranda dengan memasukkan nama dan nomor plat.\n\n'
                '3. Sinkronisasi Data:\nTekan ikon segarkan di sudut kanan atas untuk memperbarui koordinat terbaru dari server.',
                style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Tutup Panduan'),
                ),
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

    showModalBottomSheet(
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
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Header
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.manage_accounts_rounded,
                            color: AppColors.primary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Edit Profil Pengguna',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'Perbarui identitas profil akun Anda',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 16),

                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (username.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4F7F8),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.alternate_email_rounded,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Username: $username',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade200,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Permanen',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Nama Lengkap
                            const Text(
                              'Nama Lengkap',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: nameController,
                              decoration: InputDecoration(
                                hintText: 'Masukkan nama lengkap',
                                prefixIcon: const Icon(
                                  Icons.badge_outlined,
                                  color: AppColors.primary,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFB),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Email
                            const Text(
                              'Alamat Email',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                hintText: 'nama@email.com',
                                prefixIcon: const Icon(
                                  Icons.mail_outline_rounded,
                                  color: AppColors.primary,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFB),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Nomor Telepon
                            const Text(
                              'Nomor Telepon / WhatsApp',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                hintText: 'Contoh: 081234567890',
                                prefixIcon: const Icon(
                                  Icons.phone_outlined,
                                  color: AppColors.primary,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFB),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSaving ? null : () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Batal'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    final newName = nameController.text.trim();
                                    final newEmail = emailController.text.trim();
                                    final newPhone = phoneController.text.trim();

                                    if (newName.isEmpty) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Nama lengkap tidak boleh kosong.'),
                                          backgroundColor: AppColors.danger,
                                        ),
                                      );
                                      return;
                                    }

                                    if (newEmail.isEmpty || !newEmail.contains('@')) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Masukkan alamat email yang valid.'),
                                          backgroundColor: AppColors.danger,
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
                                            content: Text('Profil berhasil diperbarui.'),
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
                                            content: Text('Gagal memperbarui profil: $e'),
                                            backgroundColor: AppColors.danger,
                                          ),
                                        );
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Simpan Perubahan',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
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
