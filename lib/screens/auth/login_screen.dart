import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/widgets.dart';
import '../../services/api_service.dart';
import '../home/home_screen.dart';
import 'register_screen.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController usernameController = TextEditingController(
    text: 'aryacahyo',
  );

  final TextEditingController passwordController = TextEditingController(
    text: 'password123',
  );

  bool showPassword = false;
  bool isLoading = false;

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final username = usernameController.text.trim();
    final password = passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan username dan password.')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final res = await ApiService.login(
        username: username,
        password: password,
      );

      if (mounted) {
        final userName = res['user']?['name'] ?? username;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Login berhasil! Selamat datang, $userName.'),
            backgroundColor: AppColors.primary,
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(builder: (context) => const HomePage()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _showServerConfigDialog() {
    final TextEditingController urlController = TextEditingController(
      text: ApiService.baseUrl,
    );
    bool isLocal = ApiService.useLocalDatabase;

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.canvas,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              title: Row(
                children: [
                  const Icon(Icons.storage_rounded, color: AppColors.ink),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      'Sumber Database & API',
                      style: AppTypography.displaySm,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.canvasSoft,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: isLocal
                              ? AppColors.primary
                              : AppColors.surfacePressed,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Mode Database HP (Offline)',
                                  style: AppTypography.bodySmStrong,
                                ),
                              ),
                              Switch(
                                value: isLocal,
                                activeTrackColor: AppColors.primary,
                                onChanged: (val) {
                                  setDialogState(() => isLocal = val);
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            isLocal
                                ? 'Database tersimpan langsung di perangkat untuk pengujian mandiri tanpa server.'
                                : 'Menggunakan server cloud untuk menerima data lokasi dan telemetri langsung dari perangkat GPS.',
                            style: AppTypography.caption.copyWith(
                              color: isLocal ? AppColors.ink : AppColors.body,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isLocal) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'URL Backend Eksternal:',
                        style: AppTypography.bodySmStrong,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      UberTextField(
                        controller: urlController,
                        labelText: 'Base URL Backend',
                        hintText: 'https://jejakku-9c4a04a28a76.herokuapp.com',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Pilihan Cepat (Preset):',
                        style: AppTypography.caption.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _buildPresetTile(
                        title: 'Server Cloud (Rekomendasi)',
                        subtitle:
                            'https://jejakku-9c4a04a28a76.herokuapp.com (Online 24/7)',
                        url: 'https://jejakku-9c4a04a28a76.herokuapp.com',
                        onSelect: (val) {
                          setDialogState(() => urlController.text = val);
                        },
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      _buildPresetTile(
                        title: 'HP Fisik via USB (adb reverse)',
                        subtitle:
                            'http://localhost:3000 (Pastikan adb reverse aktif)',
                        url: 'http://localhost:3000',
                        onSelect: (val) {
                          setDialogState(() => urlController.text = val);
                        },
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      _buildPresetTile(
                        title: 'HP Fisik via Wi-Fi Laptop',
                        subtitle:
                            'http://192.168.100.162:3000 (Satu jaringan Wi-Fi)',
                        url: 'http://192.168.100.162:3000',
                        onSelect: (val) {
                          setDialogState(() => urlController.text = val);
                        },
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      _buildPresetTile(
                        title: 'Android Emulator (AVD)',
                        subtitle:
                            'http://10.0.2.2:3000 (Hanya untuk emulator PC)',
                        url: 'http://10.0.2.2:3000',
                        onSelect: (val) {
                          setDialogState(() => urlController.text = val);
                        },
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                UberButton.primary(
                  label: 'Simpan',
                  onPressed: () {
                    final newUrl = urlController.text.trim();
                    setState(() {
                      ApiService.useLocalDatabase = isLocal;
                      if (newUrl.isNotEmpty) {
                        ApiService.baseUrl = newUrl;
                      }
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isLocal
                              ? 'Mode Database Lokal HP Aktif (Siap Presentasi)'
                              : 'URL backend diubah ke: $newUrl',
                        ),
                        backgroundColor: AppColors.primary,
                      ),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showPasswordHelpDialog() {
    final resetUserCtrl =
        TextEditingController(text: usernameController.text.trim());
    final newPassCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        title: Text(
          'Pemulihan Akses Akun',
          style: AppTypography.displaySm,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ApiService.useLocalDatabase
                  ? 'Atur ulang password akun pada penyimpanan lokal perangkat ini:'
                  : 'Untuk akun demo server, gunakan kredensial bawaan atau isi ulang otomatis ke formulir masuk.',
              style: AppTypography.bodySm,
            ),
            if (ApiService.useLocalDatabase) ...[
              const SizedBox(height: AppSpacing.md),
              UberTextField(
                controller: resetUserCtrl,
                labelText: 'Username',
                prefixIcon: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.body,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              UberTextField(
                controller: newPassCtrl,
                obscureText: true,
                labelText: 'Password Baru (min. 6 karakter)',
                prefixIcon: const Icon(
                  Icons.lock_reset_rounded,
                  color: AppColors.body,
                ),
              ),
            ] else ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.canvasSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(
                  'Akun bawaan: aryacahyo\nPassword bawaan: password123',
                  style: AppTypography.bodySmStrong.copyWith(
                    color: AppColors.ink,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          UberButton.primary(
            label: ApiService.useLocalDatabase
                ? 'Simpan Password'
                : 'Isi Akun Demo',
            onPressed: () {
              if (ApiService.useLocalDatabase) {
                if (newPassCtrl.text.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Password baru minimal 6 karakter.'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }
                final updated = ApiService.resetLocalPassword(
                  username: resetUserCtrl.text,
                  newPassword: newPassCtrl.text,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      updated
                          ? 'Password lokal berhasil diperbarui. Silakan masuk.'
                          : 'Username tidak ditemukan di database lokal.',
                    ),
                    backgroundColor:
                        updated ? AppColors.primary : AppColors.error,
                  ),
                );
                if (updated) {
                  setState(() {
                    usernameController.text = resetUserCtrl.text.trim();
                    passwordController.text = newPassCtrl.text;
                  });
                }
              } else {
                setState(() {
                  usernameController.text = 'aryacahyo';
                  passwordController.text = 'password123';
                });
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Kredensial akun demo telah diisi.'),
                    backgroundColor: AppColors.primary,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPresetTile({
    required String title,
    required String subtitle,
    required String url,
    required ValueChanged<String> onSelect,
  }) {
    return InkWell(
      onTap: () => onSelect(url),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.surfacePressed),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTypography.bodySmStrong),
            const SizedBox(height: AppSpacing.xxs),
            Text(subtitle, style: AppTypography.caption),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: AppColors.ink),
            tooltip: 'Konfigurasi Server API',
            onPressed: _showServerConfigDialog,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      boxShadow: AppShadows.level1,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text('JEJAKKU', style: AppTypography.displayLg),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Pantau posisi dan keamanan kendaraan secara real-time',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySm,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  UberCard.softTinted(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Selamat Datang', style: AppTypography.displaySm),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Masuk untuk memantau armada Anda',
                          style: AppTypography.bodySm,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          'Username',
                          style: AppTypography.bodySmStrong.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        UberTextField(
                          controller: usernameController,
                          hintText: 'Masukkan username',
                          onSoftSurface: true,
                          prefixIcon: const Icon(
                            Icons.person_outline_rounded,
                            color: AppColors.body,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Password',
                          style: AppTypography.bodySmStrong.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        UberTextField(
                          controller: passwordController,
                          hintText: 'Masukkan password',
                          obscureText: !showPassword,
                          onSoftSurface: true,
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            color: AppColors.body,
                          ),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                showPassword = !showPassword;
                              });
                            },
                            tooltip: showPassword
                                ? 'Sembunyikan password'
                                : 'Tampilkan password',
                            icon: Icon(
                              showPassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.body,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _showPasswordHelpDialog,
                            child: Text(
                              'Lupa password?',
                              style: AppTypography.bodySmStrong.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        UberButton.primary(
                          label: 'Masuk ke Aplikasi',
                          expanded: true,
                          isLoading: isLoading,
                          onPressed: _handleLogin,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.xxs,
                            children: [
                              Text(
                                'Belum punya akun?',
                                style: AppTypography.bodySm,
                              ),
                              TextButton(
                                onPressed: () async {
                                  final registeredUser =
                                      await Navigator.push<String>(
                                    context,
                                    MaterialPageRoute<String>(
                                      builder: (_) => const RegisterPage(),
                                    ),
                                  );

                                  if (registeredUser != null &&
                                      registeredUser.isNotEmpty) {
                                    usernameController.text = registeredUser;
                                    passwordController.clear();
                                  }
                                },
                                child: Text(
                                  'Daftar Akun',
                                  style: AppTypography.bodySmStrong.copyWith(
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    'JEJAKKU • Pelacakan & Keamanan Kendaraan',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.mute,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
