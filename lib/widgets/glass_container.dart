import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GlassContainer extends StatelessWidget {
  final Widget child;
  final double? height;
  final double? width;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final bool isDense;

  const GlassContainer({
    super.key,
    required this.child,
    this.height,
    this.width,
    this.borderRadius = 20.0,
    this.padding = const EdgeInsets.all(16.0),
    this.margin = const EdgeInsets.all(0),
    this.isDense = false, // Controls background blur intensity
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      height: height,
      width: width,
      margin: margin,
      decoration: AppTheme.glassDecoration(
        color: theme.colorScheme.surface, // Use surface color from theme
        borderRadius: borderRadius,
        isDense: isDense,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppTheme.blurSigma,
            sigmaY: AppTheme.blurSigma,
          ),
          child: Container(
            padding: padding,
            color: theme.colorScheme.surface.withOpacity(AppTheme.containerOpacity), // Apply theme color with opacity
            child: child,
          ),
        ),
      ),
    );
  }
} 