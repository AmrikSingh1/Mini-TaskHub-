import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/providers/auth_provider.dart';
import 'package:mini_taskhub/providers/task_provider.dart';
import 'package:mini_taskhub/screens/login_screen.dart';
import 'package:mini_taskhub/screens/all_tasks_screen.dart';
import 'package:mini_taskhub/services/supabase_service.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mini_taskhub/widgets/app_button.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditing = false;   // ← pencil-mode toggle
  bool _isUploading = false;
  bool _isSaving = false;

  late TextEditingController _nameCtrl;
  late TextEditingController _userCtrl;
  String? _newAvatarUrl;

  String _origName = '';
  String _origUser = '';

  // Focus nodes so fields can be enabled/ disabled
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _userFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _origName = auth.displayName;
    _origUser = auth.profile?.username ?? '';
    _nameCtrl = TextEditingController(text: _origName);
    _userCtrl = TextEditingController(text: _origUser);

    _nameCtrl.addListener(() => setState(() {}));
    _userCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _userCtrl.dispose();
    _nameFocus.dispose();
    _userFocus.dispose();
    super.dispose();
  }

  bool get _hasChanges {
    return _nameCtrl.text.trim() != _origName ||
        _userCtrl.text.trim() != _origUser ||
        _newAvatarUrl != null;
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    final auth = context.read<AuthProvider>();

    final newName = _nameCtrl.text.trim() != _origName
        ? _nameCtrl.text.trim()
        : null;
    final newUser = _userCtrl.text.trim() != _origUser
        ? _userCtrl.text.trim()
        : null;

    final success = await auth.updateProfileData(
      fullName: newName,
      username: newUser,
      avatarUrl: _newAvatarUrl,
    );

    if (mounted) {
      setState(() {
        _isSaving = false;
        if (success) {
          _origName = _nameCtrl.text.trim();
          _origUser = _userCtrl.text.trim();
          _newAvatarUrl = null;
          _isEditing = false; // exit edit mode on save
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? 'Profile saved successfully!'
              : 'Failed to save profile changes.'),
        ),
      );
    }
  }

  Future<void> _pickAvatar() async {
    if (!_isEditing) return; // only when editing
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      if (!mounted) return;
      setState(() => _isUploading = true);
      try {
        final file = File(pickedFile.path);
        final url = await SupabaseService.instance.uploadAvatar(file);
        if (url != null && mounted) {
          setState(() => _newAvatarUrl = url);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to upload avatar')),
          );
        }
      } finally {
        if (mounted) setState(() => _isUploading = false);
      }
    }
  }

  void _enterEditMode() {
    setState(() => _isEditing = true);
    // Auto-focus name field
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _nameFocus.requestFocus();
    });
  }

  void _cancelEditing() {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    setState(() {
      _isEditing = false;
      _nameCtrl.text = _origName;
      _userCtrl.text = _origUser;
      _newAvatarUrl = null;
    });
    // Restore original values
    _origName = auth.displayName;
    _origUser = auth.profile?.username ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final taskProv = context.watch<TaskProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── App Bar ────────────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 16.h),
              child: Row(
                children: [
                  // Back button
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Image.asset(
                      'assets/images/arrowleft.png',
                      color: AppColors.white,
                      width: 24.sp,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        'Profile',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  // Right action: pencil (view), save/cancel (edit)
                  if (!_isEditing)
                    GestureDetector(
                      onTap: _enterEditMode,
                      child: Container(
                        width: 40.w,
                        height: 40.h,
                        alignment: Alignment.center,
                        child: Icon(
                          Iconsax.edit_2_copy,
                          color: AppColors.white,
                          size: 22.sp,
                        ),
                      ),
                    )
                  else if (_isSaving)
                    SizedBox(
                      width: 22.sp,
                      height: 22.sp,
                      child: CircularProgressIndicator(
                          color: AppColors.accent, strokeWidth: 2),
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Cancel (X)
                        GestureDetector(
                          onTap: _cancelEditing,
                          child: Icon(Icons.close_rounded,
                              color: AppColors.textMuted, size: 22.sp),
                        ),
                        SizedBox(width: 12.w),
                        // Save
                        if (_hasChanges)
                          TextButton(
                            onPressed: _saveProfile,
                            style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap),
                            child: Text(
                              'Save',
                              style: AppTextStyles.labelMedium.copyWith(
                                color: AppColors.accent,
                                fontSize: 16.sp,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),

            // ── Scrollable Body ────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 22.w),
                child: Column(
                  children: [
                    SizedBox(height: 14.h),

                    // ── Avatar ───────────────────────────────
                    GestureDetector(
                      onTap: _pickAvatar,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          CircleAvatar(
                            radius: 50.r,
                            backgroundColor: AppColors.accent,
                            backgroundImage: _newAvatarUrl != null
                                ? NetworkImage(_newAvatarUrl!)
                                : auth.profile?.avatarUrl != null
                                    ? NetworkImage(auth.profile!.avatarUrl!)
                                    : null,
                            child: (_newAvatarUrl == null &&
                                    auth.profile?.avatarUrl == null)
                                ? Text(
                                    auth.displayName.isNotEmpty
                                        ? auth.displayName[0].toUpperCase()
                                        : 'U',
                                    style: TextStyle(
                                      fontSize: 40.sp,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.black,
                                    ),
                                  )
                                : null,
                          ),
                          if (_isUploading)
                            CircularProgressIndicator(
                                strokeWidth: 3, color: AppColors.white),
                          if (_isEditing)
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: EdgeInsets.all(4.sp),
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: AppColors.background, width: 2),
                                ),
                                child: Icon(Icons.add,
                                    color: AppColors.black, size: 16.sp),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16.h),

                    // Name & username label
                    Text(
                      _nameCtrl.text.isNotEmpty
                          ? _nameCtrl.text
                          : auth.displayName,
                      style: AppTextStyles.headingSmall,
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      _userCtrl.text.isNotEmpty ? '@${_userCtrl.text}' : '',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.textMuted),
                    ),
                    SizedBox(height: 30.h),

                    // ── Stat Cards (tappable) ─────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _statCard(
                          label: 'Tasks Done',
                          value: '${taskProv.completedTasks.length}',
                          color: AppColors.accent,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AllTasksScreen(
                                title: 'Completed Tasks',
                                isCompleted: true,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 20.w),
                        _statCard(
                          label: 'Ongoing',
                          value: '${taskProv.pendingTasks.length}',
                          color: AppColors.white,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AllTasksScreen(
                                title: 'Ongoing Tasks',
                                isCompleted: false,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 40.h),

                    // ── Edit Cards ───────────────────────────
                    _editCard(
                      icon: Iconsax.user_copy,
                      label: 'Full Name',
                      controller: _nameCtrl,
                      focusNode: _nameFocus,
                      enabled: _isEditing,
                      nextFocus: _userFocus,
                    ),
                    _editCard(
                      icon: Iconsax.hashtag_copy,
                      label: 'Username',
                      controller: _userCtrl,
                      focusNode: _userFocus,
                      enabled: _isEditing,
                    ),

                    // ── Theme Toggle (always works) ────────────
                    _editingHint(),
                    Container(
                      margin: EdgeInsets.only(bottom: 12.h),
                      padding: EdgeInsets.symmetric(
                          horizontal: 16.w, vertical: 8.h),
                      decoration: BoxDecoration(color: AppColors.surface),
                      child: Row(
                        children: [
                          Icon(Iconsax.sun_copy,
                              color: AppColors.accent, size: 22.sp),
                          SizedBox(width: 16.w),
                          Text('Light Mode', style: AppTextStyles.bodyMedium),
                          const Spacer(),
                          ValueListenableBuilder<bool>(
                            valueListenable: AppColors.isLightMode,
                            builder: (_, isLight, __) => Switch(
                              value: isLight,
                              activeColor: AppColors.accent,
                              onChanged: (_) => AppColors.toggleTheme(),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 30.h),

                    // ── Logout (always works) ──────────────────
                    AppButton(
                      height: 67.h,
                      isOutlined: true,
                      backgroundColor: Colors.redAccent.withOpacity(0.15),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: AppColors.surface,
                            shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.zero),
                            title: Text(
                              'Log Out',
                              style: AppTextStyles.titleSmall
                                  .copyWith(color: AppColors.white),
                            ),
                            content: Text(
                              'Are you sure you want to log out?',
                              style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textHint, height: 1.5),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text('Cancel',
                                    style: AppTextStyles.bodySmall
                                        .copyWith(color: AppColors.textMuted)),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text('Log Out',
                                    style: AppTextStyles.bodySmall
                                        .copyWith(color: Colors.redAccent)),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true) return;
                        await auth.signOut();
                        if (context.mounted) {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Iconsax.logout_copy,
                              color: AppColors.white, size: 24.sp),
                          SizedBox(width: 12.w),
                          Text(
                            'Log Out',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.white,
                              height: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 40.h),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Small hint shown above theme toggle only when NOT in edit mode
  Widget _editingHint() {
    if (_isEditing) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        children: [
          Icon(Iconsax.edit_2_copy, color: AppColors.textMuted, size: 13.sp),
          SizedBox(width: 6.w),
          Text(
            'Tap   to edit your profile',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textMuted,
              fontSize: 11.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140.w,
        padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 16.w),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.zero,
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 32.sp,
                fontWeight: FontWeight.w700,
                color: color,
                fontFamily: 'PilatExtended',
              ),
            ),
            SizedBox(height: 4.h),
            Text(label,
                style: AppTextStyles.labelSmall.copyWith(fontSize: 12.sp)),
            SizedBox(height: 6.h),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 12.sp, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _editCard({
    required IconData icon,
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool enabled,
    FocusNode? nextFocus,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: enabled
            ? Border.all(color: AppColors.accent.withOpacity(0.5), width: 1.5)
            : null,
      ),
      child: Row(
        children: [
          Icon(icon,
              color: enabled ? AppColors.accent : AppColors.textMuted,
              size: 22.sp),
          SizedBox(width: 16.w),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: enabled,
              style: AppTextStyles.bodyMedium,
              textInputAction:
                  nextFocus != null ? TextInputAction.next : TextInputAction.done,
              onSubmitted: (_) {
                if (nextFocus != null) {
                  FocusScope.of(context).requestFocus(nextFocus);
                } else {
                  FocusScope.of(context).unfocus();
                }
              },
              decoration: InputDecoration(
                labelText: label,
                labelStyle: AppTextStyles.caption,
                border: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
