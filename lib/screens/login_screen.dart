import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/providers/auth_provider.dart';
import 'package:mini_taskhub/screens/signup_screen.dart';
import 'package:mini_taskhub/screens/main_shell.dart';
import 'package:mini_taskhub/screens/username_setup_screen.dart';
import 'package:mini_taskhub/screens/forgot_password_screen.dart';
import 'package:mini_taskhub/utils/validators.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mini_taskhub/widgets/app_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _animController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    auth.clearError();
    final success = await auth.signIn(
      _emailController.text,
      _passwordController.text,
    );
    if (success && mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 26.w),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(height: 38.h),
                  // Logo
                  Image.asset(
                    'assets/images/logo.png',
                    width: 120.w,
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
                  SizedBox(height: 36.h),
                  // Welcome text
                  Text(
                    'Welcome Back!',
                    style: AppTextStyles.headingMedium.copyWith(
                      fontSize: 26.sp,
                    ),
                  ),
                  SizedBox(height: 40.h),
                  // Email field
                  _buildLabel('Email Address'),
                  SizedBox(height: 8.h),
                  TextFormField(
                    controller: _emailController,
                    onChanged: (val) =>
                        context.read<AuthProvider>().clearError(),
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                    style: AppTextStyles.bodySmall,
                    decoration: InputDecoration(
                      hintText: 'fazzzil72@gmail.com',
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
                  SizedBox(height: 20.h),
                  // Password field
                  _buildLabel('Password'),
                  SizedBox(height: 8.h),
                  TextFormField(
                    controller: _passwordController,
                    onChanged: (val) =>
                        context.read<AuthProvider>().clearError(),
                    obscureText: _obscurePassword,
                    validator: Validators.password,
                    style: AppTextStyles.bodySmall,
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      prefixIcon: Padding(
                        padding: EdgeInsets.all(12.w),
                        child: Image.asset(
                          'assets/images/lock1.png',
                          width: 20.w,
                          color: AppColors.white,
                        ),
                      ),
                      suffixIcon: GestureDetector(
                        onTap: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        child: _obscurePassword
                            ? Padding(
                                padding: EdgeInsets.all(12.w),
                                child: Image.asset(
                                  'assets/images/eyeslash.png',
                                  width: 20.w,
                                  color: AppColors.white,
                                ),
                              )
                            : Padding(
                                padding: EdgeInsets.all(12.w),
                                child: Icon(
                                  Iconsax.eye_copy,
                                  color: AppColors.white,
                                  size: 20.w,
                                ),
                              ),
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  // Forgot password
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        PageRouteBuilder(
                          pageBuilder: (_, __, ___) =>
                              const ForgotPasswordScreen(),
                          transitionsBuilder: (_, anim, __, child) =>
                              SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(1, 0),
                                  end: Offset.zero,
                                ).animate(CurvedAnimation(
                                  parent: anim,
                                  curve: Curves.easeOutCubic,
                                )),
                                child: child,
                              ),
                          transitionDuration:
                              const Duration(milliseconds: 350),
                        ),
                      ),
                      child: Text(
                        'Forgot Password?',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 30.h),
                  // Error message
                  Consumer<AuthProvider>(
                    builder: (_, auth, __) {
                      if (auth.error == null) return SizedBox.shrink();
                      return Padding(
                        padding: EdgeInsets.only(bottom: 16.h),
                        child: Text(
                          auth.error!,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.redAccent,
                          ),
                        ),
                      );
                    },
                  ),
                  // Login button
                  Consumer<AuthProvider>(
                    builder: (_, auth, __) {
                      return AppButton(
                        height: 58.h,
                        onPressed: auth.isEmailLoading ? null : _login,
                        child: auth.isEmailLoading
                            ? SizedBox(
                                width: 24.w,
                                height: 24.h,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.black,
                                ),
                              )
                            : Text('Log In', style: AppTextStyles.bodyLarge.copyWith(height: 1.0)),
                      );
                    },
                  ),
                  SizedBox(height: 30.h),
                  // Divider
                  Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.textMuted)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: Text(
                          'Or continue with',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: AppColors.textMuted)),
                    ],
                  ),
                  SizedBox(height: 24.h),
                  // Google button
                  Consumer<AuthProvider>(
                    builder: (_, auth, __) {
                      return AppButton(
                        height: 58.h,
                        isOutlined: true,
                        onPressed: auth.isGoogleLoading
                            ? null
                            : () async {
                                final success = await context
                                    .read<AuthProvider>()
                                    .signInWithGoogle();
                                if (success && context.mounted) {
                                  final auth = context.read<AuthProvider>();
                                  // Check if user needs to set a username (Google new users)
                                  final profile = auth.profile;
                                  final user = auth.user;
                                  bool isNewUser = false;
                                  if (user != null &&
                                      user.lastSignInAt != null) {
                                    try {
                                      final created = DateTime.parse(
                                        user.createdAt,
                                      );
                                      final lastSignIn = DateTime.parse(
                                        user.lastSignInAt!,
                                      );
                                      isNewUser =
                                          lastSignIn
                                              .difference(created)
                                              .inSeconds
                                              .abs() <
                                          10;
                                    } catch (_) {}
                                  }
                                  final needsUsername =
                                      profile == null ||
                                      profile.username.isEmpty ||
                                      isNewUser;

                                  if (needsUsername) {
                                    Navigator.of(context).pushAndRemoveUntil(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const UsernameSetupScreen(),
                                      ),
                                      (route) => false,
                                    );
                                  } else {
                                    Navigator.of(context).pushAndRemoveUntil(
                                      MaterialPageRoute(
                                        builder: (_) => const MainShell(),
                                      ),
                                      (route) => false,
                                    );
                                  }
                                }
                              },
                        child: auth.isGoogleLoading
                            ? SizedBox(
                                width: 24.sp,
                                height: 24.sp,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/images/google.png',
                                    width: 24.sp,
                                    height: 24.sp,
                                    fit: BoxFit.contain,
                                    color: AppColors.white,
                                  ),
                                  SizedBox(width: 12.w),
                                  Text(
                                    'Google',
                                    style: AppTextStyles.titleSmall.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.white,
                                      height: 1.0,
                                    ),
                                  ),
                                ],
                              ),
                      );
                    },
                  ),
                  SizedBox(height: 30.h),
                  // Sign up link
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      PageRouteBuilder(
                        pageBuilder: (_, __, ___) => const SignupScreen(),
                        transitionsBuilder: (_, anim, __, child) =>
                            SlideTransition(
                              position:
                                  Tween<Offset>(
                                    begin: const Offset(1, 0),
                                    end: Offset.zero,
                                  ).animate(
                                    CurvedAnimation(
                                      parent: anim,
                                      curve: Curves.easeOutCubic,
                                    ),
                                  ),
                              child: child,
                            ),
                        transitionDuration: const Duration(milliseconds: 400),
                      ),
                    ),
                    child: RichText(
                      text: TextSpan(
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 15.sp,
                        ),
                        children: [
                          const TextSpan(text: "Don't have an account? "),
                          TextSpan(
                            text: 'Sign Up',
                            style: TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 30.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: AppTextStyles.labelSmall.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}
