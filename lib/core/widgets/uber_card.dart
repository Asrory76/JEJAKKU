import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';

enum UberCardVariant { flat, elevated, softTinted, dark }

/// Card standar (radius 16px, padding 24px) sesuai docs/DESIGN-uber.md.
class UberCard extends StatelessWidget {
  final Widget child;
  final UberCardVariant variant;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final BoxBorder? border;
  final double? width;
  final VoidCallback? onTap;

  const UberCard({
    super.key,
    required this.child,
    this.variant = UberCardVariant.flat,
    this.padding = const EdgeInsets.all(AppSpacing.xxl),
    this.margin,
    this.borderRadius = AppRadius.xl,
    this.border,
    this.width,
    this.onTap,
  });

  const UberCard.flat({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xxl),
    this.margin,
    this.borderRadius = AppRadius.xl,
    this.border,
    this.width,
    this.onTap,
  }) : variant = UberCardVariant.flat;

  const UberCard.elevated({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xxl),
    this.margin,
    this.borderRadius = AppRadius.xl,
    this.border,
    this.width,
    this.onTap,
  }) : variant = UberCardVariant.elevated;

  const UberCard.softTinted({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xxl),
    this.margin,
    this.borderRadius = AppRadius.xl,
    this.border,
    this.width,
    this.onTap,
  }) : variant = UberCardVariant.softTinted;

  const UberCard.dark({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xxl),
    this.margin,
    this.borderRadius = AppRadius.xl,
    this.border,
    this.width,
    this.onTap,
  }) : variant = UberCardVariant.dark;

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color foreground;
    final List<BoxShadow> shadows;

    switch (variant) {
      case UberCardVariant.flat:
        background = AppColors.canvas;
        foreground = AppColors.ink;
        shadows = AppShadows.level0;
      case UberCardVariant.elevated:
        background = AppColors.canvas;
        foreground = AppColors.ink;
        shadows = AppShadows.level1;
      case UberCardVariant.softTinted:
        background = AppColors.canvasSoft;
        foreground = AppColors.ink;
        shadows = AppShadows.level0;
      case UberCardVariant.dark:
        background = AppColors.primary;
        foreground = AppColors.onDark;
        shadows = AppShadows.level0;
    }

    final radius = BorderRadius.circular(borderRadius);

    Widget content = DefaultTextStyle.merge(
      style: TextStyle(color: foreground),
      child: IconTheme.merge(
        data: IconThemeData(color: foreground),
        child: Padding(padding: padding, child: child),
      ),
    );

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: content,
        ),
      );
    }

    return Container(
      width: width,
      margin: margin,
      decoration: BoxDecoration(
        color: background,
        borderRadius: radius,
        border: border,
        boxShadow: shadows,
      ),
      child: content,
    );
  }
}
