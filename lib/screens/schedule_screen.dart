import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/providers/task_provider.dart';
import 'package:mini_taskhub/widgets/task_tile.dart';
import 'package:mini_taskhub/screens/task_detail_screen.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late DateTime _selectedDate;
  late DateTime _currentMonth;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _currentMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  @override
  Widget build(BuildContext context) {
    final taskProv = context.watch<TaskProvider>();
    final tasksForDay = taskProv.tasksForDate(_selectedDate);
    final allTasks = taskProv.tasks;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 16.h),
              child: Row(
                children: [
                  Expanded(
                    child: Center(
                      child: Text(
                        'Schedule',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Month navigation
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 22.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => setState(() {
                      _currentMonth = DateTime(
                        _currentMonth.year,
                        _currentMonth.month - 1,
                      );
                    }),
                    child: Image.asset(
                      'assets/images/arrowleft.png',
                      color: AppColors.white,
                      width: 20.sp,
                    ),
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_currentMonth),
                    style: AppTextStyles.titleSmall,
                  ),
                  GestureDetector(
                    onTap: () => setState(() {
                      _currentMonth = DateTime(
                        _currentMonth.year,
                        _currentMonth.month + 1,
                      );
                    }),
                    child: Icon(
                      Iconsax.arrow_right_3_copy,
                      color: AppColors.white,
                      size: 20.sp,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            // Calendar grid
            _buildCalendarGrid(),
            SizedBox(height: 20.h),
            // Tasks for selected date
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 22.w),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  DateFormat('EEE, d MMM').format(_selectedDate),
                  style: AppTextStyles.titleLarge.copyWith(
                    color: AppColors.accent,
                  ),
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Expanded(
              child: (tasksForDay.isEmpty && allTasks.isEmpty)
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/calendar.png',
                            width: 48.sp,
                            color: AppColors.textMuted,
                          ),
                          SizedBox(height: 12.h),
                          Text(
                            'No tasks for this day',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.symmetric(horizontal: 22.w),
                      itemCount: tasksForDay.isNotEmpty
                          ? tasksForDay.length
                          : allTasks.length,
                      separatorBuilder: (_, __) => SizedBox(height: 12.h),
                      itemBuilder: (_, i) {
                        final task = tasksForDay.isNotEmpty
                            ? tasksForDay[i]
                            : allTasks[i];
                        return TaskTile(
                          task: task,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TaskDetailScreen(task: task),
                            ),
                          ),
                          onDelete: () => taskProv.deleteTask(task.id),
                          onToggle: () => taskProv.toggleTask(task),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final daysInMonth = DateUtils.getDaysInMonth(
      _currentMonth.year,
      _currentMonth.month,
    );
    final firstWeekday = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    ).weekday;
    final dayLabels = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    final today = DateTime.now();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 22.w),
      child: Column(
        children: [
          // Day labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: dayLabels
                .map(
                  (d) => SizedBox(
                    width: 36.w,
                    child: Center(
                      child: Text(
                        d,
                        style: AppTextStyles.caption.copyWith(fontSize: 12.sp),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          SizedBox(height: 8.h),
          // Days grid
          ...List.generate(6, (week) {
            return Padding(
              padding: EdgeInsets.only(bottom: 4.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(7, (weekday) {
                  final dayIndex = week * 7 + weekday - (firstWeekday - 1);
                  if (dayIndex < 1 || dayIndex > daysInMonth) {
                    return SizedBox(width: 36.w, height: 36.h);
                  }
                  final date = DateTime(
                    _currentMonth.year,
                    _currentMonth.month,
                    dayIndex,
                  );
                  final isSelected =
                      date.year == _selectedDate.year &&
                      date.month == _selectedDate.month &&
                      date.day == _selectedDate.day;
                  final isToday =
                      date.year == today.year &&
                      date.month == today.month &&
                      date.day == today.day;

                  return GestureDetector(
                    onTap: () => setState(() => _selectedDate = date),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 36.w,
                      height: 36.h,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.accent
                            : isToday
                            ? AppColors.accent.withValues(alpha: 0.2)
                            : Colors.transparent,
                        borderRadius: BorderRadius.zero,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$dayIndex',
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: isSelected || isToday
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: isSelected
                              ? AppColors.background
                              : AppColors.white,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }
}
