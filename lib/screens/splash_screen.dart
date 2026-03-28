import 'package:flutter/material.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/screens/login_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mini_taskhub/widgets/app_button.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 26.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 20.h),
              // Logo
              Image.asset(
                'assets/images/logo.png',
                width: 100.w,
                fit: BoxFit.contain,
              ),
              SizedBox(height: 8.h),
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontFamily: 'PilatExtended',
                    fontWeight: FontWeight.w600,
                    fontSize: 18.sp,
                    letterSpacing: 0.5,
                  ),
                  children: [
                    TextSpan(text: 'Mini ', style: TextStyle(color: AppColors.white)),
                    const TextSpan(text: 'TaskHub', style: TextStyle(color: Color(0xFFFED36A))),
                  ],
                ),
              ),
              SizedBox(height: 30.h),
              // Illustration area
              Expanded(
                child: Container(
                  width: double.infinity,
                  color: Colors.white,
                  child: Image.asset(
                    'assets/images/splash-logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              SizedBox(height: 48.h),
              // Main heading
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontFamily: 'PilatExtended',
                    fontWeight: FontWeight.w600,
                    fontSize: 48.sp, // slightly reduced to fit the longer word
                    height: 1.1,
                    color: AppColors.white,
                  ),
                  children: [
                    const TextSpan(text: 'Manage \n'),
                    const TextSpan(text: 'your\n'),
                    const TextSpan(text: 'Task with\n'),
                    TextSpan(
                      text: 'Mini TaskHub',
                      style: TextStyle(color: AppColors.accent),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 40.h),
              // Let's Start button
              AppButton(
                height: 67.h,
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('isFirstTime', false);
                  if (context.mounted) {
                    Navigator.of(context).pushReplacement(
                      PageRouteBuilder(
                        pageBuilder: (_, __, ___) => const LoginScreen(),
                        transitionsBuilder: (_, anim, __, child) =>
                            FadeTransition(opacity: anim, child: child),
                        transitionDuration: const Duration(milliseconds: 400),
                      ),
                    );
                  }
                },
                child: Text(
                  'Let\'s Start',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 18.sp,
                    color: AppColors.black,
                    height: 1.0,
                  ),
                ),
              ),
              SizedBox(height: 40.h),
            ],
          ),
        ),
      ),
    );
  }
}
