import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

enum UberButtonVariant { primary, secondary, subtle, floating }

/// Tombol berbentuk pill (`StadiumBorder`) sesuai docs/DESIGN-uber.md.
class UberButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final UberButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;
  final bool large;
  final EdgeInsetsGeometry? padding;

  const UberButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = UberButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
    this.large = false,
    this.padding,
  });

  const UberButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
    this.large = false,
    this.padding,
  }) : variant = UberButtonVariant.primary;

  const UberButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
    this.large = false,
    this.padding,
  }) : variant = UberButtonVariant.secondary;

  const UberButton.subtle({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
    this.large = false,
    this.padding,
  }) : variant = UberButtonVariant.subtle;

  const UberButton.floating({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
    this.large = false,
    this.padding,
  }) : variant = UberButtonVariant.floating;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onPressed != null && !isLoading;

    final Color bg;
    final Color fg;
    final Color overlay;
    final BorderSide side;

    switch (variant) {
      case UberButtonVariant.primary:
        bg = AppColors.primary;
        fg = AppColors.onPrimary;
        overlay = AppColors.primaryDark;
        side = BorderSide.none;
      case UberButtonVariant.secondary:
        bg = AppColors.canvas;
        fg = AppColors.ink;
        overlay = AppColors.surfacePressed;
        side = const BorderSide(color: AppColors.surfacePressed, width: 1.5);
      case UberButtonVariant.subtle:
        bg = AppColors.canvasSoft;
        fg = AppColors.ink;
        overlay = AppColors.surfacePressed;
        side = BorderSide.none;
      case UberButtonVariant.floating:
        bg = AppColors.canvas;
        fg = AppColors.ink;
        overlay = AppColors.surfacePressed;
        side = BorderSide.none;
    }

    final TextStyle textStyle =
        large ? AppTypography.buttonLarge : AppTypography.buttonMd;
    final double minHeight = large ? 52 : 48;
    final EdgeInsetsGeometry resolvedPadding = padding ??
        EdgeInsets.symmetric(
          horizontal: large ? AppSpacing.xl : AppSpacing.lg,
          vertical: large ? AppSpacing.lg : AppSpacing.md,
        );

    final Widget content = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: isEnabled ? fg : AppColors.mute,
            ),
          )
        : Row(
            mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: large ? 20 : 18),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    Widget button = ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.surfacePressed;
          }
          return bg;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.mute;
          }
          return fg;
        }),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed) ||
              states.contains(WidgetState.hovered)) {
            return overlay.withValues(alpha: 0.2);
          }
          return null;
        }),
        textStyle: WidgetStatePropertyAll<TextStyle>(textStyle),
        elevation: const WidgetStatePropertyAll<double>(0),
        minimumSize: WidgetStatePropertyAll<Size>(
          Size(expanded ? double.infinity : 44, minHeight),
        ),
        padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(resolvedPadding),
        shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
        side: WidgetStatePropertyAll<BorderSide>(side),
      ),
      child: content,
    );

    if (variant == UberButtonVariant.floating) {
      button = DecoratedBox(
        decoration: const ShapeDecoration(
          shape: StadiumBorder(),
          shadows: AppShadows.level3,
        ),
        child: button,
      );
    }

    if (expanded) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}
