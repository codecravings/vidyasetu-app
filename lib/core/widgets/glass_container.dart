import 'dart:ui';

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Reusable glassmorphism container with backdrop blur, gradient overlay,
/// and a thin luminous border.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.blur = 10,
    this.borderRadius = 16,
    this.borderColor,
    this.borderWidth = 0.8,
    this.padding,
    this.margin,
    this.onTap,
    this.width,
    this.height,
  });

  final Widget child;

  /// Backdrop blur sigma.
  final double blur;

  /// Corner radius.
  final double borderRadius;

  /// Border color. Defaults to [AppTheme.glassBorder] (~white12).
  final Color? borderColor;

  /// Border stroke width.
  final double borderWidth;

  /// Inner padding.
  final EdgeInsetsGeometry? padding;

  /// Outer margin.
  final EdgeInsetsGeometry? margin;

  /// If non-null the entire glass card becomes tappable.
  final VoidCallback? onTap;

  /// Fixed width (optional).
  final double? width;

  /// Fixed height (optional).
  final double? height;

  @override
  Widget build(BuildContext context) {
    final effectiveBorder = borderColor ?? AppTheme.glassBorder;

    Widget glass = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          width: width,
          height: height,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: effectiveBorder, width: borderWidth),
            gradient: LinearGradient(
              colors: [
                Colors.white.withAlpha(26), // ~10 %
                Colors.white.withAlpha(13), // ~5 %
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: child,
        ),
      ),
    );

    if (margin != null) {
      glass = Padding(padding: margin!, child: glass);
    }

    if (onTap != null) {
      glass = GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: glass,
      );
    }

    return glass;
  }
}
