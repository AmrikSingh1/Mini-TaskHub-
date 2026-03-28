import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/providers/auth_provider.dart';
import 'package:mini_taskhub/utils/validators.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mini_taskhub/widgets/app_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  bool _sent = false; // true once email was sent successfully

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
    _emailCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthProvider>();
    auth.clearError();

    final success =
        await auth.sendPasswordReset(_emailCtrl.text.trim());

    if (mounted && success) {
      setState(() => _sent = true);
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

                  // ── Back button ─────────────────────────────
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: EdgeInsets.all(10.sp),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Image.asset(
                          'assets/images/arrowleft.png',
                          color: AppColors.white,
                          width: 20.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 36.h),

                  // ── Logo + branding ──────────────────────────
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

                  if (!_sent) ...[
                    // ── Pre-send state ───────────────────────
                    Text(
                      'Forgot Password?',
                      style: AppTextStyles.headingMedium
                          .copyWith(fontSize: 24.sp),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      'Enter your registered email address and we\'ll send you a link to reset your password.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                        height: 1.6,
                      ),
                    ),
                    SizedBox(height: 40.h),

                    // Email field
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Email Address',
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppColors.textMuted),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) =>
                          context.read<AuthProvider>().clearError(),
                      onFieldSubmitted: (_) => _submit(),
                      validator: Validators.email,
                      style: AppTextStyles.bodySmall,
                      decoration: InputDecoration(
                        hintText: 'your@email.com',
                        prefixIcon: Padding(
                          padding: EdgeInsets.all(12.w),
                          child: Image.asset(
                            'assets/images/usertag.png',
                            width: 20.w,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 16.h),

                    // Error message
                    Consumer<AuthProvider>(
                      builder: (_, auth, __) {
                        if (auth.error == null) return const SizedBox.shrink();
                        return Padding(
                          padding: EdgeInsets.only(bottom: 16.h),
                          child: Text(
                            auth.error!,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySmall
                                .copyWith(color: Colors.redAccent),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 14.h),

                    // Send button
                    Consumer<AuthProvider>(
                      builder: (_, auth, __) => AppButton(
                        height: 58.h,
                        onPressed: auth.isEmailLoading ? null : _submit,
                        child: auth.isEmailLoading
                            ? SizedBox(
                                width: 24.w,
                                height: 24.h,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.black,
                                ),
                              )
                            : Text(
                                'Send Reset Link',
                                style: AppTextStyles.bodyLarge
                                    .copyWith(height: 1.0),
                              ),
                      ),
                    ),
                  ] else ...[
                    // ── Post-send success state ──────────────
                    SizedBox(height: 10.h),

                    // Success icon
                    Container(
                      width: 90.w,
                      height: 90.w,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.mark_email_read_outlined,
                        color: AppColors.accent,
                        size: 44.sp,
                      ),
                    ),
                    SizedBox(height: 28.h),

                    Text(
                      'Check Your Email',
                      style: AppTextStyles.headingMedium
                          .copyWith(fontSize: 24.sp),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      'A password reset link has been sent to\n${_emailCtrl.text.trim()}\n\nPlease check your inbox (and spam folder) and click the link to set a new password.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                        height: 1.7,
                      ),
                    ),
                    SizedBox(height: 40.h),

                    // Back to Login button
                    AppButton(
                      height: 58.h,
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Back to Login',
                        style:
                            AppTextStyles.bodyLarge.copyWith(height: 1.0),
                      ),
                    ),
                    SizedBox(height: 20.h),

                    // Resend option
                    GestureDetector(
                      onTap: () => setState(() => _sent = false),
                      child: Text(
                        "Didn't receive it? Try again",
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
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
