import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/providers/auth_provider.dart';
import 'package:mini_taskhub/providers/task_provider.dart';
import 'package:mini_taskhub/widgets/task_tile.dart';
import 'package:mini_taskhub/screens/task_detail_screen.dart';
import 'package:mini_taskhub/screens/all_tasks_screen.dart';
import 'package:mini_taskhub/screens/profile_screen.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    // Fetch tasks on load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TaskProvider>().fetchTasks();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final taskProv = context.watch<TaskProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: _animController,
            curve: Curves.easeIn,
          ),
          child: RefreshIndicator(
            color: AppColors.accent,
            backgroundColor: AppColors.surface,
            onRefresh: () => taskProv.fetchTasks(),
            child: CustomScrollView(
              slivers: [
                // Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 22.w,
                      vertical: 20.h,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome Back!',
                                style: AppTextStyles.welcomeSubtitle,
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                auth.displayName,
                                style: AppTextStyles.headingMedium,
                              ),
                            ],
                          ),
                        ),
                        // Profile avatar
                        GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ProfileScreen(),
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 24.r,
                            backgroundColor: AppColors.accent,
                            backgroundImage: auth.profile?.avatarUrl != null
                                ? NetworkImage(auth.profile!.avatarUrl!)
                                : null,
                            child: auth.profile?.avatarUrl == null
                                ? Text(
                                    auth.displayName.isNotEmpty
                                        ? auth.displayName[0].toUpperCase()
                                        : 'U',
                                    style: AppTextStyles.bodyLarge.copyWith(
                                      fontSize: 20.sp,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Search bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 22.w),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 54.h,
                            child: TextField(
                              onChanged: taskProv.setSearchQuery,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.white,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Search tasks...',
                                hintStyle: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textMuted,
                                ),
                                prefixIcon: Icon(
                                  Iconsax.search_normal_1_copy,
                                  color: AppColors.textMuted,
                                  size: 20.sp,
                                ),
                                filled: true,
                                fillColor: AppColors.surface,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.zero,
                                  borderSide: BorderSide(
                                    color: AppColors.surface,
                                    width: 1,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.zero,
                                  borderSide: BorderSide(
                                    color: AppColors.surface,
                                    width: 1,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.zero,
                                  borderSide: BorderSide(
                                    color: AppColors.accent,
                                    width: 1.5,
                                  ),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 14.h,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        PopupMenuButton<bool>(
                          onSelected: (newestFirst) {
                            if (taskProv.isNewestFirst != newestFirst) {
                              taskProv.toggleSortOrder();
                            }
                          },
                          color: AppColors.surface,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          itemBuilder: (_) => [
                            PopupMenuItem<bool>(
                              value: true,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.arrow_downward_rounded,
                                    size: 18.sp,
                                    color: taskProv.isNewestFirst
                                        ? AppColors.accent
                                        : AppColors.textMuted,
                                  ),
                                  SizedBox(width: 10.w),
                                  Text(
                                    'Recent Tasks',
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: taskProv.isNewestFirst
                                          ? AppColors.accent
                                          : AppColors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem<bool>(
                              value: false,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.arrow_upward_rounded,
                                    size: 18.sp,
                                    color: !taskProv.isNewestFirst
                                        ? AppColors.accent
                                        : AppColors.textMuted,
                                  ),
                                  SizedBox(width: 10.w),
                                  Text(
                                    'Old Tasks',
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: !taskProv.isNewestFirst
                                          ? AppColors.accent
                                          : AppColors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          child: Container(
                            width: 54.h,
                            height: 54.h,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.zero,
                            ),
                            child: Center(
                              child: Image.asset(
                                'assets/images/setting4.png',
                                color: AppColors.background,
                                width: 24.sp,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 30.h)),
                // Completed Tasks section
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 22.w),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Completed Tasks',
                          style: AppTextStyles.titleLarge,
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AllTasksScreen(
                                  title: 'Completed Tasks',
                                  isCompleted: true,
                                ),
                              ),
                            );
                          },
                          child: Text(
                            'See all',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 16.h)),
                // Completed tasks horizontal scroll
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 200.h,
                    child: taskProv.completedTasks.isEmpty
                        ? Center(
                            child: Text(
                              'No completed tasks yet',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          )
                        : ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: EdgeInsets.symmetric(horizontal: 22.w),
                            itemCount: taskProv.completedTasks.length,
                            separatorBuilder: (_, __) => SizedBox(width: 16.w),
                            itemBuilder: (_, i) {
                              final task = taskProv.completedTasks[i];
                              return CompletedTaskCard(
                                task: task,
                                isRecent: i == 0,
                                onTap: () => _openTaskDetail(task),
                              );
                            },
                          ),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 30.h)),
                // Ongoing Projects section
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 22.w),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Ongoing Projects',
                          style: AppTextStyles.titleLarge,
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AllTasksScreen(
                                  title: 'Ongoing Projects',
                                  isCompleted: false,
                                ),
                              ),
                            );
                          },
                          child: Text(
                            'See all',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 16.h)),
                // Ongoing tasks list
                taskProv.isLoading
                    ? SliverToBoxAdapter(
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.all(40.w),
                            child: CircularProgressIndicator(
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      )
                    : taskProv.pendingTasks.isEmpty
                    ? SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(40.w),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Iconsax.task_square_copy,
                                  size: 48.sp,
                                  color: AppColors.textMuted,
                                ),
                                SizedBox(height: 12.h),
                                Text(
                                  'No ongoing tasks',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                SizedBox(height: 8.h),
                                Text(
                                  'Tap + to add a new task',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: 22.w),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((_, i) {
                            final task = taskProv.pendingTasks[i];
                            return Padding(
                              padding: EdgeInsets.only(bottom: 12.h),
                              child: TaskTile(
                                task: task,
                                onTap: () => _openTaskDetail(task),
                                onDelete: () => taskProv.deleteTask(task.id),
                                onToggle: () => taskProv.toggleTask(task),
                              ),
                            );
                          }, childCount: taskProv.pendingTasks.length),
                        ),
                      ),
                SliverToBoxAdapter(child: SizedBox(height: 100.h)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openTaskDetail(task) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => TaskDetailScreen(task: task),
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.2),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: FadeTransition(opacity: anim, child: child),
        ),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }
}
