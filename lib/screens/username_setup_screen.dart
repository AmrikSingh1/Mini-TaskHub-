import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/providers/auth_provider.dart';
import 'package:mini_taskhub/screens/main_shell.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mini_taskhub/widgets/app_button.dart';
import 'package:google_fonts/google_fonts.dart';

class UsernameSetupScreen extends StatefulWidget {
  const UsernameSetupScreen({super.key});

  @override
  State<UsernameSetupScreen> createState() => _UsernameSetupScreenState();
}

class _UsernameSetupScreenState extends State<UsernameSetupScreen>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  late AnimationController _animController;
  bool _isChecking = false;
  bool _isSubmitting = false;
  String? _error;
  bool? _available;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _checkAvailability(String value) async {
    if (value.trim().length < 3) {
      setState(() {
        _available = null;
        _error = value.trim().isEmpty ? null : 'At least 3 characters';
      });
      return;
    }
    setState(() => _isChecking = true);
    final available = await context.read<AuthProvider>().isUsernameAvailable(
      value.trim(),
    );
    setState(() {
      _isChecking = false;
      _available = available;
      _error = available ? null : 'Username already taken';
    });
  }

  Future<void> _submit() async {
    final username = _controller.text.trim();
    if (username.length < 3) {
      setState(() => _error = 'At least 3 characters required');
      return;
    }
    if (_available != true) {
      setState(() => _error = 'Please choose an available username');
      return;
    }
    setState(() => _isSubmitting = true);
    final success = await context.read<AuthProvider>().updateUsername(username);
    setState(() => _isSubmitting = false);
    if (success && mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    } else if (mounted) {
      setState(() => _error = 'Failed to save username. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: _animController,
            curve: Curves.easeIn,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 26.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(height: 60.h),
                Image.asset(
                  'assets/images/logo.png',
                  width: 120.w,
                  fit: BoxFit.contain,
                ),
                SizedBox(height: 50.h),
                Text(
                  'Choose your username',
                  style: AppTextStyles.headingMedium.copyWith(fontSize: 24.sp),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 12.h),
                Text(
                  'Your username is used for searching you in team chats. It must be unique.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 40.h),
                TextField(
                  controller: _controller,
                  style: AppTextStyles.bodyMedium,
                  onChanged: (val) {
                    setState(() {
                      _available = null;
                      _error = null;
                    });
                    if (val.trim().length >= 3) {
                      Future.delayed(
                        const Duration(milliseconds: 700),
                        () => _checkAvailability(val),
                      );
                    }
                  },
                  decoration: InputDecoration(
                    hintText: '@username',
                    hintStyle: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                    suffixIcon: _isChecking
                        ? Padding(
                            padding: EdgeInsets.all(14.w),
                            child: SizedBox(
                              width: 20.w,
                              height: 20.h,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.accent,
                              ),
                            ),
                          )
                        : _available == true
                        ? Icon(
                            Icons.check_circle,
                            color: Colors.greenAccent,
                            size: 22.sp,
                          )
                        : _available == false
                        ? Icon(
                            Icons.cancel,
                            color: Colors.redAccent,
                            size: 22.sp,
                          )
                        : null,
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: EdgeInsets.only(top: 10.h),
                    child: Text(
                      _error!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: Colors.redAccent,
                      ),
                    ),
                  ),
                SizedBox(height: 40.h),
                AppButton(
                  height: 58.h,
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? SizedBox(
                          width: 24.w,
                          height: 24.h,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.black,
                          ),
                        )
                      : Text(
                          'Continue',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 18.sp,
                            color: AppColors.black,
                            height: 1.0,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
