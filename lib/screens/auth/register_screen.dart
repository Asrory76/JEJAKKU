import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/widgets.dart';
import '../../services/api_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool showPassword = false;
  bool showConfirmPassword = false;
  bool isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    final name = nameController.text.trim();
    final username = usernameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    // Validasi form
    if (name.isEmpty || username.isEmpty || email.isEmpty || password.isEmpty) {
      _showToast('Semua kolom wajib diisi.', isError: true);
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      _showToast('Format email tidak valid.', isError: true);
      return;
    }

    if (password.length < 6) {
      _showToast('Password minimal 6 karakter.', isError: true);
      return;
    }

    if (password != confirmPassword) {
      _showToast('Konfirmasi password tidak cocok.', isError: true);
      return;
    }

    setState(() => isLoading = true);

    try {
      await ApiService.register(
        username: username,
        email: email,
        password: password,
        name: name,
      );

      if (mounted) {
        _showToast('Akun berhasil dibuat! Silakan login.', isError: false);
        // Kembali ke Login dan kirim username
        Navigator.pop(context, username);
      }
    } catch (e) {
      if (mounted) {
        _showToast(e.toString().replaceAll('Exception: ', ''), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _showToast(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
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
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.ink,
          ),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Kembali ke Login',
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      width: 88,
                      height: 88,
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
                    const SizedBox(height: AppSpacing.lg),
                    Text('Buat Akun Baru', style: AppTypography.displayMd),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Daftarkan akun untuk mulai memantau armada kendaraan',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySm,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    UberCard.softTinted(
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFieldLabel('Nama Lengkap'),
                          _buildTextField(
                            controller: nameController,
                            hintText: 'Masukkan nama lengkap Anda',
                            icon: Icons.badge_outlined,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildFieldLabel('Username'),
                          _buildTextField(
                            controller: usernameController,
                            hintText: 'Pilih username unik',
                            icon: Icons.person_outline_rounded,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildFieldLabel('Alamat Email'),
                          _buildTextField(
                            controller: emailController,
                            hintText: 'nama@example.com',
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildFieldLabel('Password'),
                          _buildPasswordField(
                            controller: passwordController,
                            hintText: 'Minimal 6 karakter',
                            showText: showPassword,
                            onToggle: () {
                              setState(() {
                                showPassword = !showPassword;
                              });
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _buildFieldLabel('Konfirmasi Password'),
                          _buildPasswordField(
                            controller: confirmPasswordController,
                            hintText: 'Ulangi password',
                            showText: showConfirmPassword,
                            onToggle: () {
                              setState(() {
                                showConfirmPassword = !showConfirmPassword;
                              });
                            },
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          UberButton.primary(
                            label: 'Daftar Sekarang',
                            expanded: true,
                            isLoading: isLoading,
                            onPressed: _handleRegister,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.xxs,
                        children: [
                          Text(
                            'Sudah punya akun?',
                            style: AppTypography.bodySm,
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              'Masuk di sini',
                              style: AppTypography.bodySmStrong.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        label,
        style: AppTypography.bodySmStrong.copyWith(color: AppColors.ink),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return UberTextField(
      controller: controller,
      hintText: hintText,
      keyboardType: keyboardType,
      onSoftSurface: true,
      prefixIcon: Icon(icon, color: AppColors.body),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hintText,
    required bool showText,
    required VoidCallback onToggle,
  }) {
    return UberTextField(
      controller: controller,
      hintText: hintText,
      obscureText: !showText,
      onSoftSurface: true,
      prefixIcon: const Icon(
        Icons.lock_outline_rounded,
        color: AppColors.body,
      ),
      suffixIcon: IconButton(
        onPressed: onToggle,
        icon: Icon(
          showText
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined,
          color: AppColors.body,
        ),
      ),
    );
  }
}
