import 'package:flutter/material.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onAddPressed;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80.h,
      decoration: BoxDecoration(color: AppColors.darkSurface),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(
            iconPath: 'assets/images/home2.png',
            label: 'Home',
            index: 0,
          ),
          _navItem(
            iconPath: 'assets/images/messages1.png',
            label: 'Chat',
            index: 1,
          ),
          // Center add button
          GestureDetector(
            onTap: onAddPressed,
            child: Container(
              width: 50.w,
              height: 50.h,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.zero,
              ),
              child: Center(
                child: Image.asset(
                  'assets/images/addsquare.png',
                  width: 24.sp,
                  color: AppColors.background,
                ),
              ),
            ),
          ),
          _navItem(
            iconPath: 'assets/images/calendar.png',
            label: 'Calendar',
            index: 2,
          ),
          _navItem(
            iconPath: 'assets/images/notification1.png',
            label: 'Notification',
            index: 3,
          ),
        ],
      ),
    );
  }

  Widget _navItem({
    required String iconPath,
    required String label,
    required int index,
  }) {
    final isActive = currentIndex == index;
    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64.w,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Image.asset(
                iconPath,
                key: ValueKey('$index-$isActive'),
                color: isActive ? AppColors.accent : AppColors.navInactive,
                width: 24.sp,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w400,
                color: isActive ? AppColors.accent : AppColors.navInactive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
