import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/providers/auth_provider.dart';
import 'package:mini_taskhub/screens/main_shell.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mini_taskhub/widgets/app_button.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Shown when the user arrives via a password-recovery deep link.
/// The session is already active (Supabase exchanges the token automatically).
/// We just need them to type and confirm a new password.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;
  bool _done = false;
  String? _error;

  late AnimationController _animCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      // Use AuthProvider to update the password
      final success =
          await context.read<AuthProvider>().updatePassword(_passCtrl.text.trim());
      if (mounted) {
        if (success) {
          setState(() {
            _isSaving = false;
            _done = true;
          });
        } else {
          setState(() {
            _isSaving = false;
            _error = 'Failed to update password. Please try again.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 26.w),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(height: 28.h),

                  // Logo + branding
                  Image.asset(
                    'assets/images/logo.png',
                    width: 90.w,
                    fit: BoxFit.contain,
                  ),
                  SizedBox(height: 10.h),
                  RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontFamily: 'PilatExtended',
                        fontWeight: FontWeight.w600,
                        fontSize: 16.sp,
                        letterSpacing: 0.5,
                      ),
                      children: [
                        TextSpan(
                            text: 'Mini ',
                            style: TextStyle(color: AppColors.white)),
                        const TextSpan(
                            text: 'TaskHub',
                            style: TextStyle(color: Color(0xFFFED36A))),
                      ],
                    ),
                  ),
                  SizedBox(height: 40.h),

                  if (!_done) ...[
                    // ── Set new password ──────────────────────
                    Text(
                      'Set New Password',
                      style: AppTextStyles.headingMedium
                          .copyWith(fontSize: 24.sp),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      'Create a strong new password for your Mini TaskHub account.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                        height: 1.6,
                      ),
                    ),
                    SizedBox(height: 40.h),

                    // New password
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('New Password',
                          style: AppTextStyles.labelSmall
                              .copyWith(color: AppColors.textMuted)),
                    ),
                    SizedBox(height: 8.h),
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: _obscurePass,
                      textInputAction: TextInputAction.next,
                      style: AppTextStyles.bodySmall,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Password cannot be empty';
                        }
                        if (v.trim().length < 6) {
                          return 'Password must be at least 6 characters';
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        hintText: '••••••••',
                        prefixIcon: Padding(
                          padding: EdgeInsets.all(12.w),
                          child: Image.asset('assets/images/lock1.png',
                              width: 20.w, color: AppColors.white),
                        ),
                        suffixIcon: GestureDetector(
                          onTap: () =>
                              setState(() => _obscurePass = !_obscurePass),
                          child: Padding(
                            padding: EdgeInsets.all(12.w),
                            child: Icon(
                              _obscurePass
                                  ? Iconsax.eye_slash_copy
                                  : Iconsax.eye_copy,
                              color: AppColors.white,
                              size: 20.sp,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 20.h),

                    // Confirm password
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Confirm Password',
                          style: AppTextStyles.labelSmall
                              .copyWith(color: AppColors.textMuted)),
                    ),
                    SizedBox(height: 8.h),
                    TextFormField(
                      controller: _confirmCtrl,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _save(),
                      style: AppTextStyles.bodySmall,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Please confirm your password';
                        }
                        if (v.trim() != _passCtrl.text.trim()) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        hintText: '••••••••',
                        prefixIcon: Padding(
                          padding: EdgeInsets.all(12.w),
                          child: Image.asset('assets/images/lock1.png',
                              width: 20.w, color: AppColors.white),
                        ),
                        suffixIcon: GestureDetector(
                          onTap: () => setState(
                              () => _obscureConfirm = !_obscureConfirm),
                          child: Padding(
                            padding: EdgeInsets.all(12.w),
                            child: Icon(
                              _obscureConfirm
                                  ? Iconsax.eye_slash_copy
                                  : Iconsax.eye_copy,
                              color: AppColors.white,
                              size: 20.sp,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Error
                    if (_error != null) ...[
                      SizedBox(height: 16.h),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: Colors.redAccent),
                      ),
                    ],
                    SizedBox(height: 32.h),

                    // Save button
                    AppButton(
                      height: 58.h,
                      onPressed: _isSaving ? null : _save,
                      child: _isSaving
                          ? SizedBox(
                              width: 24.w,
                              height: 24.h,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.black,
                              ),
                            )
                          : Text(
                              'Update Password',
                              style: AppTextStyles.bodyLarge
                                  .copyWith(height: 1.0),
                            ),
                    ),
                  ] else ...[
                    // ── Success state ─────────────────────────
                    SizedBox(height: 10.h),
                    Container(
                      width: 90.w,
                      height: 90.w,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        color: AppColors.accent,
                        size: 46.sp,
                      ),
                    ),
                    SizedBox(height: 28.h),
                    Text(
                      'Password Updated!',
                      style: AppTextStyles.headingMedium
                          .copyWith(fontSize: 24.sp),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      'Your password has been updated successfully.\nYou can now continue using Mini TaskHub.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                        height: 1.7,
                      ),
                    ),
                    SizedBox(height: 40.h),
                    AppButton(
                      height: 58.h,
                      onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const MainShell()),
                        (route) => false,
                      ),
                      child: Text(
                        'Continue to App',
                        style: AppTextStyles.bodyLarge.copyWith(height: 1.0),
                      ),
                    ),
                  ],
                  SizedBox(height: 40.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
