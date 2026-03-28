import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mini_taskhub/app/theme.dart';

class AppButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final double? height;
  final double? width;
  final Color? backgroundColor;
  final bool isOutlined;
  final double? borderRadius;
  final List<BoxShadow>? boxShadow;
  final Gradient? gradient;

  const AppButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.height,
    this.width,
    this.backgroundColor,
    this.isOutlined = false,
    this.borderRadius,
    this.boxShadow,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? 0.r; // Default from your theme.dart
    
    return Container(
      width: width ?? double.infinity,
      height: height ?? 67.h,
      decoration: BoxDecoration(
        color: isOutlined ? Colors.transparent : (gradient == null ? (backgroundColor ?? AppColors.accent) : null),
        gradient: isOutlined ? null : gradient,
        border: isOutlined ? Border.all(color: AppColors.white, width: 2.w) : null,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: boxShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(radius),
          child: Center(
            child: child,
          ),
        ),
      ),
    );
  }
}
