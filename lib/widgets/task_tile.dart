import 'package:flutter/material.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/models/task_model.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class TaskTile extends StatelessWidget {
  final Task task;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onToggle;

  const TaskTile({
    super.key,
    required this.task,
    this.onTap,
    this.onDelete,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(task.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete?.call(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: 20.w),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.2),
          borderRadius: BorderRadius.zero,
        ),
        child: Image.asset(
          'assets/images/closesquare.png',
          color: Colors.redAccent,
          width: 24.sp,
        ),
      ),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: task.isCompleted
                ? AppColors.surface
                : const Color(0xFF455A64),
            borderRadius: BorderRadius.zero,
          ),
          child: Row(
            children: [
              // Task info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: AppTextStyles.titleSmall.copyWith(
                        fontFamily: 'PilatExtended',
                        color: AppColors.white,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (task.dueDate != null) ...[
                      SizedBox(height: 8.h),
                      Row(
                        children: [
                          Image.asset(
                            'assets/images/calendar.png',
                            width: 14.sp,
                            color: AppColors.white,
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            'Due on: ${DateFormat('dd MMM').format(task.dueDate!)}',
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 12.sp,
                              color: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                    SizedBox(height: 10.h),
                    Text(
                      'Team members',
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 11.sp,
                        color: AppColors.white,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        if (task.members.isEmpty)
                          Text(
                            'No members',
                            style: TextStyle(
                              fontSize: 10.sp,
                              color: AppColors.textSecondary,
                            ),
                          )
                        else
                          ...task.members.take(4).map((m) {
                            return Container(
                              width: 20.w,
                              height: 20.h,
                              margin: EdgeInsets.only(right: 4.w),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.accent,
                                border: Border.all(
                                  color: const Color(0xFF455A64),
                                  width: 1.w,
                                ),
                                image: m.avatarUrl != null
                                    ? DecorationImage(
                                        image: NetworkImage(m.avatarUrl!),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: m.avatarUrl == null
                                  ? Center(
                                      child: Text(
                                        m.fullName != null &&
                                                m.fullName!.isNotEmpty
                                            ? m.fullName![0].toUpperCase()
                                            : m.username[0].toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 10.sp,
                                          color: AppColors.black,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    )
                                  : null,
                            );
                          }),
                        if (task.members.length > 4)
                          Text(
                            '+${task.members.length - 4}',
                            style: TextStyle(
                              fontSize: 10.sp,
                              color: AppColors.white,
                            ),
                          ),
                        const Spacer(),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12.w),
              // Progress indicator
              _buildProgressCircle(task.completionPercentage),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCircle(int percent) {
    return SizedBox(
      width: 50.w,
      height: 50.h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: percent / 100,
            strokeWidth: 3,
            backgroundColor: AppColors.progressBg,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
          ),
          Text(
            '$percent%',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.white,
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal completed task card (for home screen)
class CompletedTaskCard extends StatelessWidget {
  final Task task;
  final bool isRecent;
  final VoidCallback? onTap;

  const CompletedTaskCard({
    super.key,
    required this.task,
    this.isRecent = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 180.w,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isRecent ? AppColors.accent : Colors.white,
          borderRadius: BorderRadius.zero,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              task.title,
              style: AppTextStyles.titleSmall.copyWith(
                color: isRecent ? AppColors.background : AppColors.background,
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
                fontFamily: 'PilatExtended',
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 12.h),
            Text(
              'Team members',
              style: AppTextStyles.labelSmall.copyWith(
                color: isRecent
                    ? AppColors.background.withValues(alpha: 0.7)
                    : AppColors.background.withValues(alpha: 0.7),
                fontSize: 10.sp,
              ),
            ),
            SizedBox(height: 6.h),
            // Mini avatar row
            Row(
              children: [
                if (task.members.isEmpty)
                  Text(
                    'No members',
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: isRecent
                          ? AppColors.background
                          : AppColors.textSecondary,
                    ),
                  )
                else
                  ...task.members.take(4).map((m) {
                    return Container(
                      width: 20.w,
                      height: 20.h,
                      margin: EdgeInsets.only(right: 4.w),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent,
                        border: Border.all(
                          color: isRecent ? AppColors.accent : Colors.white,
                          width: 1.5.w,
                        ),
                        image: m.avatarUrl != null
                            ? DecorationImage(
                                image: NetworkImage(m.avatarUrl!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: m.avatarUrl == null
                          ? Center(
                              child: Text(
                                m.fullName != null && m.fullName!.isNotEmpty
                                    ? m.fullName![0].toUpperCase()
                                    : m.username[0].toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  color: AppColors.black,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          : null,
                    );
                  }),
                if (task.members.length > 4)
                  Text(
                    '+${task.members.length - 4}',
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: isRecent
                          ? AppColors.background
                          : AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            // Completed label
            Text(
              'Completed',
              style: AppTextStyles.labelSmall.copyWith(
                color: isRecent
                    ? AppColors.background.withValues(alpha: 0.7)
                    : AppColors.background.withValues(alpha: 0.7),
                fontSize: 10.sp,
              ),
            ),
            SizedBox(height: 4.h),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.zero,
              child: LinearProgressIndicator(
                value: 1.0,
                minHeight: 6,
                backgroundColor: isRecent
                    ? AppColors.background.withValues(alpha: 0.2)
                    : AppColors.progressBg.withValues(alpha: 0.2),
                valueColor: AlwaysStoppedAnimation(
                  isRecent ? AppColors.background : AppColors.background,
                ),
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              '100%',
              style: AppTextStyles.labelSmall.copyWith(
                color: isRecent
                    ? AppColors.background.withValues(alpha: 0.8)
                    : AppColors.background,
                fontSize: 10.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
