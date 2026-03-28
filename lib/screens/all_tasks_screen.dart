import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/models/task_model.dart';
import 'package:mini_taskhub/providers/task_provider.dart';
import 'package:mini_taskhub/widgets/task_tile.dart';
import 'package:mini_taskhub/screens/task_detail_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AllTasksScreen extends StatelessWidget {
  final String title;
  final bool isCompleted;

  const AllTasksScreen({
    super.key,
    required this.title,
    required this.isCompleted,
  });

  void _openTaskDetail(BuildContext context, Task task) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            TaskDetailScreen(task: task),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;
          var tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final taskProv = context.watch<TaskProvider>();
    final tasks = isCompleted ? taskProv.completedTasks : taskProv.pendingTasks;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Padding(
            padding: EdgeInsets.all(16.sp),
            child: Image.asset(
              'assets/images/arrowleft.png',
              color: AppColors.white,
            ),
          ),
        ),
        title: Text(
          title,
          style: AppTextStyles.titleMedium.copyWith(color: AppColors.white),
        ),
        centerTitle: true,
      ),
      body: tasks.isEmpty
          ? Center(
              child: Text(
                'No tasks found',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.all(22.w),
              itemCount: tasks.length,
              itemBuilder: (context, i) {
                final task = tasks[i];
                return Padding(
                  padding: EdgeInsets.only(bottom: 12.h),
                  child: TaskTile(
                    task: task,
                    onTap: () => _openTaskDetail(context, task),
                    onDelete: () => taskProv.deleteTask(task.id),
                    onToggle: () => taskProv.toggleTask(task),
                  ),
                );
              },
            ),
    );
  }
}
