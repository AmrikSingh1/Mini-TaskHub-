import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/screens/main_shell.dart';
import 'package:mini_taskhub/screens/login_screen.dart';
import 'package:mini_taskhub/screens/splash_screen.dart';
import 'package:mini_taskhub/screens/reset_password_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shown every time the app opens.
/// Displays the logo + "Mini TaskHub" for ~1.5 s then routes to the right screen.
class BootSplashScreen extends StatefulWidget {
  const BootSplashScreen({super.key});

  @override
  State<BootSplashScreen> createState() => _BootSplashScreenState();
}

class _BootSplashScreenState extends State<BootSplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  StreamSubscription<AuthState>? _authSub;
  Timer? _navTimer;
  bool _handledDeepLink = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();

    // Intercept deep link during boot
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.passwordRecovery) {
        _handledDeepLink = true;
        _navTimer?.cancel();
        _go(const ResetPasswordScreen());
      }
    });

    _navTimer = Timer(const Duration(milliseconds: 1600), _navigate);
  }

  Future<void> _navigate() async {
    if (!mounted || _handledDeepLink) return;

    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) {
      _go(const MainShell());
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final isFirstTime = prefs.getBool('isFirstTime') ?? true;
    if (isFirstTime) {
      _go(const SplashScreen());
    } else {
      _go(const LoginScreen());
    }
  }

  void _go(Widget screen) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => screen,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _navTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: FadeTransition(
        opacity: _fade,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/logo.png',
                width: 90.w,
                fit: BoxFit.contain,
              ),
              SizedBox(height: 16.h),
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontFamily: 'PilatExtended',
                    fontWeight: FontWeight.w600,
                    fontSize: 22.sp,
                    letterSpacing: 0.5,
                  ),
                  children: [
                    TextSpan(text: 'Mini ', style: TextStyle(color: AppColors.white)),
                    TextSpan(text: 'TaskHub', style: TextStyle(color: AppColors.accent)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
