import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AppColors {
  AppColors._();

  static final ValueNotifier<bool> isLightMode = ValueNotifier<bool>(false);

  static void toggleTheme() {
    isLightMode.value = !isLightMode.value;
  }

  static Color get background =>
      isLightMode.value ? const Color(0xFFF5F5F5) : const Color(0xFF212832);
  static Color get surface =>
      isLightMode.value ? const Color(0xFFFFFFFF) : const Color(0xFF455A64);
  static Color get darkSurface =>
      isLightMode.value ? const Color(0xFFFFFFFF) : const Color(0xFF263238);
  static Color get accent => const Color(0xFFFED36A);
  static Color get white =>
      isLightMode.value ? const Color(0xFF111111) : const Color(0xFFFFFFFF);
  static Color get textSecondary =>
      isLightMode.value ? const Color(0xFF5A7A8A) : const Color(0xFF8CAAB9);
  static Color get textMuted =>
      isLightMode.value ? const Color(0xFF8B9EAA) : const Color(0xFF6F8793);
  static Color get textHint =>
      isLightMode.value ? const Color(0xFF5A7A8A) : const Color(0xFFBCCFD8);
  static Color get black =>
      isLightMode.value ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
  static Color get inputFill =>
      isLightMode.value ? const Color(0xFFE8E8E8) : const Color(0xFF455A64);
  static Color get navInactive =>
      isLightMode.value ? const Color(0xFF90A4AE) : const Color(0xFF617D8A);
  static Color get chatBubbleReceiver =>
      isLightMode.value ? const Color(0xFFE8E8E8) : const Color(0xFF455A64);
  static Color get divider =>
      isLightMode.value ? const Color(0xFFD9D9D9) : const Color(0xFF2C4653);
  static Color get progressBg =>
      isLightMode.value ? const Color(0xFFD9D9D9) : const Color(0xFF2C4653);
}

class AppTextStyles {
  AppTextStyles._();

  // Heading styles using Pilat Extended (using Google Fonts fallback)
  static TextStyle get headingLarge => TextStyle(
    fontFamily: 'PilatExtended',
    fontWeight: FontWeight.w600,
    fontSize: 42.sp,
    height: 1.0.h,
    color: AppColors.white,
  );

  static TextStyle get headingMedium => TextStyle(
    fontFamily: 'PilatExtended',
    fontWeight: FontWeight.w600,
    fontSize: 22.sp,
    height: 1.23.h,
    color: AppColors.white,
  );

  static TextStyle get headingSmall => TextStyle(
    fontFamily: 'PilatExtended',
    fontWeight: FontWeight.w600,
    fontSize: 21.sp,
    height: 1.21.h,
    color: AppColors.white,
  );

  // Body styles using Inter
  static TextStyle get titleLarge => GoogleFonts.inter(
    fontWeight: FontWeight.w600,
    fontSize: 20.sp,
    height: 1.38.h,
    color: AppColors.white,
  );

  static TextStyle get titleMedium => GoogleFonts.inter(
    fontWeight: FontWeight.w500,
    fontSize: 20.sp,
    height: 1.38.h,
    color: AppColors.white,
  );

  static TextStyle get titleSmall => GoogleFonts.inter(
    fontWeight: FontWeight.w500,
    fontSize: 18.sp,
    height: 1.19.h,
    color: AppColors.white,
  );

  static TextStyle get bodyLarge => GoogleFonts.inter(
    fontWeight: FontWeight.w600,
    fontSize: 18.sp,
    height: 2.11.h,
    color: AppColors.black,
  );

  static TextStyle get bodyMedium => GoogleFonts.inter(
    fontWeight: FontWeight.w500,
    fontSize: 16.sp,
    height: 1.18.h,
    color: AppColors.white,
  );

  static TextStyle get bodySmall => GoogleFonts.inter(
    fontWeight: FontWeight.w400,
    fontSize: 14.sp,
    height: 1.39.h,
    color: AppColors.white,
  );

  static TextStyle get caption => GoogleFonts.inter(
    fontWeight: FontWeight.w400,
    fontSize: 12.sp,
    height: 1.54.h,
    color: AppColors.textHint,
  );

  static TextStyle get labelSmall => GoogleFonts.inter(
    fontWeight: FontWeight.w500,
    fontSize: 11.sp,
    height: 1.95.h,
    color: AppColors.textSecondary,
  );

  static TextStyle get labelMedium => GoogleFonts.inter(
    fontWeight: FontWeight.w600,
    fontSize: 14.sp,
    height: 1.39.h,
    color: AppColors.white,
  );

  static TextStyle get buttonText => GoogleFonts.inter(
    fontWeight: FontWeight.w600,
    fontSize: 18.sp,
    height: 2.11.h,
    color: AppColors.black,
  );

  static TextStyle get navLabel => GoogleFonts.inter(
    fontWeight: FontWeight.w400,
    fontSize: 10.sp,
    height: 1.65.h,
    color: AppColors.navInactive,
  );

  static TextStyle get welcomeSubtitle => GoogleFonts.inter(
    fontWeight: FontWeight.w500,
    fontSize: 12.sp,
    height: 1.6.h,
    color: AppColors.accent,
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    primaryColor: AppColors.accent,
    colorScheme: ColorScheme.dark(
      primary: AppColors.accent,
      secondary: AppColors.accent,
      surface: AppColors.surface,
      onPrimary: AppColors.black,
      onSecondary: AppColors.black,
      onSurface: AppColors.white,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: AppTextStyles.titleMedium,
      iconTheme: IconThemeData(color: AppColors.white),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.inputFill,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide.none,
      ),
      hintStyle: GoogleFonts.inter(fontSize: 14.sp, color: AppColors.textMuted),
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.h),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.black,
        minimumSize: Size(double.infinity, 67.h),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        textStyle: AppTextStyles.buttonText,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.white,
        minimumSize: Size(double.infinity, 67.h),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        side: BorderSide(color: AppColors.white, width: 2.w),
      ),
    ),
    textTheme: TextTheme(
      headlineLarge: AppTextStyles.headingLarge,
      headlineMedium: AppTextStyles.headingMedium,
      headlineSmall: AppTextStyles.headingSmall,
      titleLarge: AppTextStyles.titleLarge,
      titleMedium: AppTextStyles.titleMedium,
      bodyLarge: AppTextStyles.bodyMedium,
      bodyMedium: AppTextStyles.bodySmall,
      bodySmall: AppTextStyles.caption,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColors.darkSurface,
      selectedItemColor: AppColors.accent,
      unselectedItemColor: AppColors.navInactive,
      type: BottomNavigationBarType.fixed,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
