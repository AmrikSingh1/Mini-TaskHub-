import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/models/task_model.dart';
import 'package:mini_taskhub/models/task_work_model.dart';
import 'package:mini_taskhub/models/profile_model.dart';
import 'package:mini_taskhub/providers/task_provider.dart';
import 'package:mini_taskhub/services/supabase_service.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mini_taskhub/widgets/app_button.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:confetti/confetti.dart';

class TaskDetailScreen extends StatefulWidget {
  final Task task;
  const TaskDetailScreen({super.key, required this.task});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late ConfettiController _confettiCtrl;
  late Task _task; // mutable local copy
  List<TaskWork> _works = [];
  List<Profile> _members = [];
  bool _isLoading = true;
  bool _isSaving = false;

  // tracks pending changes
  final Set<String> _toggledWorkIds = {};
  final List<String> _newWorkTitles = [];
  bool _metaChanged = false; // title/description/date/time/members changed

  bool get _hasChanges =>
      _toggledWorkIds.isNotEmpty ||
      _newWorkTitles.isNotEmpty ||
      _metaChanged;

  @override
  void initState() {
    super.initState();
    _confettiCtrl = ConfettiController(duration: const Duration(seconds: 2));
    _task = widget.task;
    _loadData();
  }

  @override
  void dispose() {
    _confettiCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final works = await SupabaseService.instance.fetchTaskWorks(_task.id);
    final members = await SupabaseService.instance.fetchTaskMembers(_task.id);
    if (mounted) {
      setState(() {
        _works = works;
        _members = members;
        _isLoading = false;
      });
    }
  }

  int get _completedCount => _works.where((w) => w.isDone).length;
  double get _progress => _works.isEmpty ? 0 : _completedCount / _works.length;

  // ── Save ──────────────────────────────────────────────────────
  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);

    // Update task meta if changed
    if (_metaChanged) {
      await SupabaseService.instance.updateTask(_task);
    }

    // Apply work toggles
    for (final id in _toggledWorkIds) {
      if (!id.startsWith('temp_')) {
        final work = _works.firstWhere((w) => w.id == id);
        await SupabaseService.instance.toggleTaskWork(id, work.isDone);
      }
    }

    // Apply new works
    for (final title in _newWorkTitles) {
      await SupabaseService.instance.addTaskWork(_task.id, title);
    }

    final latestWorks =
        await SupabaseService.instance.fetchTaskWorks(_task.id);
    if (latestWorks.isNotEmpty) {
      final allDone = latestWorks.every((w) => w.isDone);
      if (allDone && !_task.isCompleted) {
        // 100% → mark completed
        _confettiCtrl.play();
        await SupabaseService.instance.toggleTaskStatus(_task);
        _task = _task.copyWith(status: 'completed');
        
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) Navigator.pop(context);
        });
      } else if (!allDone && _task.isCompleted) {
        // Not 100% → revert to pending
        await SupabaseService.instance.toggleTaskStatus(_task);
        _task = _task.copyWith(status: 'pending');
      }
    }

    if (mounted) {
      // Ensure the local task model is fully updated with the new array of works before sending to Home Screen.
      _task = _task.copyWith(works: latestWorks);
      context.read<TaskProvider>().updateTaskLocally(_task);
      setState(() {
        _isSaving = false;
        _toggledWorkIds.clear();
        _newWorkTitles.clear();
        _metaChanged = false;
        _works = latestWorks;
      });
    }
  }


  void _toggleWork(TaskWork work) {
    setState(() {
      work.isDone = !work.isDone;
      if (!work.id.startsWith('temp_')) {
        if (_toggledWorkIds.contains(work.id)) {
          _toggledWorkIds.remove(work.id);
        } else {
          _toggledWorkIds.add(work.id);
        }
      }
    });
  }

  // ── Add Work dialog ───────────────────────────────────────────
  Future<void> _addWork() async {
    final ctrl = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: Text('Add Work',
            style: AppTextStyles.titleSmall.copyWith(color: AppColors.white)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: AppTextStyles.bodySmall,
          decoration: const InputDecoration(hintText: 'Work item title'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.textMuted)),
          ),
          AppButton(
            width: 80.w,
            height: 48.h,
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text('Add',
                style: AppTextStyles.bodySmall.copyWith(height: 1.1)),
          ),
        ],
      ),
    );
    if (title != null && title.isNotEmpty) {
      setState(() {
        _newWorkTitles.add(title);
        _works.add(TaskWork(
          id: 'temp_${_newWorkTitles.length}',
          taskId: _task.id,
          title: title,
          isDone: false,
        ));
      });
    }
  }

  // ── Rename Work ───────────────────────────────────────────────
  Future<void> _renameWork(TaskWork work) async {
    final ctrl = TextEditingController(text: work.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: Text('Rename Work',
            style: AppTextStyles.titleSmall.copyWith(color: AppColors.white)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: AppTextStyles.bodySmall,
          decoration: const InputDecoration(hintText: 'Work item title'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.textMuted)),
          ),
          AppButton(
            width: 80.w,
            height: 48.h,
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text('Save',
                style: AppTextStyles.bodySmall.copyWith(height: 1.1)),
          ),
        ],
      ),
    );
    if (newTitle != null && newTitle.isNotEmpty && newTitle != work.title) {
      if (!work.id.startsWith('temp_')) {
        await SupabaseService.instance.renameTaskWork(work.id, newTitle);
      }
      setState(() {
        work.title = newTitle;
      });
    }
  }

  // ── Delete Work with confirmation ─────────────────────────────
  Future<void> _deleteWork(TaskWork work) async {
    final confirmed = await _showDeleteConfirm(
      title: 'Delete Work',
      message: 'Remove "${work.title}" from this task?',
    );
    if (confirmed != true) return;
    if (!work.id.startsWith('temp_')) {
      await SupabaseService.instance.deleteTaskWork(work.id);
    }
    setState(() {
      _works.removeWhere((w) => w.id == work.id);
      _newWorkTitles.remove(work.title);
    });
  }

  // ── Edit Title / Description dialog ──────────────────────────
  Future<void> _editTitleAndDescription() async {
    final titleCtrl = TextEditingController(text: _task.title);
    final descCtrl = TextEditingController(text: _task.description ?? '');
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: Text('Edit Task',
            style: AppTextStyles.titleSmall.copyWith(color: AppColors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              style: AppTextStyles.bodySmall,
              decoration: const InputDecoration(
                  labelText: 'Title', hintText: 'Task title'),
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: descCtrl,
              style: AppTextStyles.bodySmall,
              maxLines: 4,
              decoration: const InputDecoration(
                  labelText: 'Description', hintText: 'Task description'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.textMuted)),
          ),
          AppButton(
            width: 80.w,
            height: 48.h,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Save',
                style: AppTextStyles.bodySmall.copyWith(height: 1.1)),
          ),
        ],
      ),
    );
    if (result == true && titleCtrl.text.trim().isNotEmpty) {
      setState(() {
        _task = _task.copyWith(
          title: titleCtrl.text.trim(),
          description: descCtrl.text.trim().isEmpty
              ? null
              : descCtrl.text.trim(),
        );
        _metaChanged = true;
      });
    }
  }

  // ── Edit Date / Time dialog ───────────────────────────────────
  Future<void> _editDateTime() async {
    DateTime? pickedDate = _task.dueDate;
    TimeOfDay? pickedTime;
    if (_task.timeOfDay != null) {
      final parts = _task.timeOfDay!.split(':');
      if (parts.length == 2) {
        pickedTime = TimeOfDay(
          hour: int.tryParse(parts[0]) ?? 0,
          minute: int.tryParse(parts[1]) ?? 0,
        );
      }
    }

    // Pick date
    final date = await showDatePicker(
      context: context,
      initialDate: pickedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: ColorScheme.dark(
            primary: AppColors.accent,
            surface: AppColors.surface,
          ),
        ),
        child: child!,
      ),
    );
    if (!mounted) return;
    if (date != null) pickedDate = date;

    // Pick time (optional)
    final time = await showTimePicker(
      context: context,
      initialTime: pickedTime ?? TimeOfDay.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: ColorScheme.dark(
            primary: AppColors.accent,
            surface: AppColors.surface,
          ),
        ),
        child: child!,
      ),
    );
    if (!mounted) return;
    if (time != null) pickedTime = time;

    if (pickedDate != null) {
      setState(() {
        _task = _task.copyWith(
          dueDate: pickedDate,
          timeOfDay: pickedTime != null
              ? '${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}'
              : _task.timeOfDay,
        );
        _metaChanged = true;
      });
    }
  }

  // ── Manage Members sheet ──────────────────────────────────────
  Future<void> _manageMembers() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (ctx) => _MembersSheet(
        taskId: _task.id,
        currentMembers: _members,
        onMembersChanged: (updated) {
          setState(() {
            _members = updated;
            _metaChanged = true;
          });
        },
      ),
    );
  }

  // ── Delete task confirmation ──────────────────────────────────
  Future<void> _deleteTask() async {
    final confirmed = await _showDeleteConfirm(
      title: 'Delete Task',
      message:
          'Are you sure you want to permanently delete "${_task.title}"? This cannot be undone.',
    );
    if (confirmed != true) return;
    if (mounted) {
      context.read<TaskProvider>().deleteTask(_task.id);
      Navigator.pop(context);
    }
  }

  // ── Generic confirmation dialog ───────────────────────────────
  Future<bool?> _showDeleteConfirm({
    required String title,
    required String message,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: Text(title,
            style: AppTextStyles.titleSmall.copyWith(color: AppColors.white)),
        content: Text(message,
            style: AppTextStyles.bodySmall
                .copyWith(color: AppColors.textHint, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete',
                style: AppTextStyles.bodySmall
                    .copyWith(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  // ── Top-right options menu ────────────────────────────────────
  void _showOptionsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sheetTile(
              icon: Iconsax.edit_2_copy,
              label: 'Edit Title & Description',
              onTap: () {
                Navigator.pop(context);
                _editTitleAndDescription();
              },
            ),
            _sheetTile(
              icon: Iconsax.calendar_1_copy,
              label: 'Edit Date & Time',
              onTap: () {
                Navigator.pop(context);
                _editDateTime();
              },
            ),
            _sheetTile(
              icon: Iconsax.profile_2user_copy,
              label: 'Manage Team Members',
              onTap: () {
                Navigator.pop(context);
                _manageMembers();
              },
            ),
            Divider(color: AppColors.divider),
            _sheetTile(
              icon: Iconsax.trash_copy,
              label: 'Delete Task',
              color: Colors.redAccent,
              onTap: () {
                Navigator.pop(context);
                _deleteTask();
              },
            ),
            SizedBox(height: 8.h),
          ],
        ),
      ),
    );
  }

  Widget _sheetTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final c = color ?? AppColors.white;
    return ListTile(
      leading: Icon(icon, color: c, size: 22.sp),
      title: Text(label,
          style: AppTextStyles.labelMedium.copyWith(color: c)),
      onTap: onTap,
    );
  }

  // ── Build ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final progressPct = (_progress * 100).round();

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
            // ── App Bar ──────────────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 16.h),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () async {
                      if (_hasChanges) {
                        await _saveChanges();
                        // If it hit 100%, it will pop after a delay inside _saveChanges. 
                        // If not, we pop immediately here.
                        if (mounted && !_task.isCompleted) {
                          Navigator.pop(context);
                        }
                      } else {
                        Navigator.pop(context);
                      }
                    },
                    child: Image.asset(
                      'assets/images/arrowleft.png',
                      color: AppColors.white,
                      width: 24.sp,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        'Task Details',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  if (_hasChanges)
                    _isSaving
                        ? SizedBox(
                            width: 20.sp,
                            height: 20.sp,
                            child: CircularProgressIndicator(
                              color: AppColors.accent,
                              strokeWidth: 2,
                            ),
                          )
                        : TextButton(
                            onPressed: _saveChanges,
                            child: Text(
                              'Save',
                              style: AppTextStyles.labelMedium.copyWith(
                                color: AppColors.accent,
                                fontSize: 16.sp,
                              ),
                            ),
                          )
                  else
                    // Options menu ⋮
                    GestureDetector(
                      onTap: _showOptionsMenu,
                      child: Icon(
                        Icons.more_vert_rounded,
                        color: AppColors.white,
                        size: 26.sp,
                      ),
                    ),
                ],
              ),
            ),

            // ── Content ──────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 22.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Task title
                    Text(
                      _task.title,
                      style: AppTextStyles.headingSmall.copyWith(
                        fontFamily: 'PilatExtended',
                        fontSize: 22.sp,
                      ),
                    ),
                    SizedBox(height: 20.h),

                    // ── Due Date & Team row ──────────────────────
                    Row(
                      children: [
                        // Due Date card (tappable)
                        Expanded(
                          child: GestureDetector(
                            onTap: _editDateTime,
                            child: Container(
                              padding: EdgeInsets.all(12.w),
                              decoration: BoxDecoration(
                                color: AppColors.accent,
                                borderRadius: BorderRadius.zero,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40.w,
                                    height: 40.h,
                                    decoration: BoxDecoration(
                                      color:
                                          AppColors.background.withOpacity(0.2),
                                      borderRadius: BorderRadius.zero,
                                    ),
                                    child: Center(
                                      child: Image.asset(
                                        'assets/images/calendar.png',
                                        width: 22.sp,
                                        color: AppColors.background,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Due Date',
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                            color: AppColors.background
                                                .withOpacity(0.7),
                                            fontSize: 11.sp,
                                          ),
                                        ),
                                        Text(
                                          _task.dueDate != null
                                              ? DateFormat('dd MMM')
                                                  .format(_task.dueDate!)
                                              : 'Tap to set',
                                          style: AppTextStyles.labelMedium
                                              .copyWith(
                                            color: AppColors.background,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15.sp,
                                          ),
                                        ),
                                        if (_task.timeOfDay != null)
                                          Text(
                                            _task.timeOfDay!,
                                            style: AppTextStyles.labelSmall
                                                .copyWith(
                                              color: AppColors.background
                                                  .withOpacity(0.75),
                                              fontSize: 11.sp,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.edit_rounded,
                                    size: 14.sp,
                                    color:
                                        AppColors.background.withOpacity(0.6),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 16.w),

                        // Project Team card (tappable)
                        Expanded(
                          child: GestureDetector(
                            onTap: _manageMembers,
                            child: Container(
                              padding: EdgeInsets.all(12.w),
                              decoration: BoxDecoration(
                                color: AppColors.accent,
                                borderRadius: BorderRadius.zero,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40.w,
                                    height: 40.h,
                                    decoration: BoxDecoration(
                                      color:
                                          AppColors.background.withOpacity(0.2),
                                      borderRadius: BorderRadius.zero,
                                    ),
                                    child: Center(
                                      child: Image.asset(
                                        'assets/images/profile2user.png',
                                        width: 22.sp,
                                        color: AppColors.background,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Project Team',
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                            color: AppColors.background
                                                .withOpacity(0.7),
                                            fontSize: 11.sp,
                                          ),
                                        ),
                                        _isLoading
                                            ? SizedBox(
                                                height: 18.h,
                                                width: 50.w,
                                                child: LinearProgressIndicator(
                                                  color: AppColors.background,
                                                  backgroundColor: AppColors
                                                      .background
                                                      .withOpacity(0.2),
                                                ),
                                              )
                                            : _buildMemberAvatars(),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.edit_rounded,
                                    size: 14.sp,
                                    color:
                                        AppColors.background.withOpacity(0.6),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 28.h),

                    // ── Project Details ──────────────────────────
                    Text('Project Details', style: AppTextStyles.titleSmall),
                    SizedBox(height: 10.h),
                    Text(
                      _task.description ??
                          'No description provided for this task.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textHint,
                        height: 1.6,
                      ),
                    ),
                    SizedBox(height: 28.h),

                    // ── Project Progress ─────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Project Progress',
                            style: AppTextStyles.titleSmall),
                        SizedBox(
                          width: 64.w,
                          height: 64.h,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: _progress,
                                strokeWidth: 4,
                                backgroundColor: AppColors.progressBg,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.accent),
                              ),
                              Text(
                                '$progressPct%',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 24.h),

                    // ── All Works ────────────────────────────────
                    Text('All Works', style: AppTextStyles.titleSmall),
                    SizedBox(height: 14.h),

                    if (_isLoading)
                      Center(
                          child: CircularProgressIndicator(
                              color: AppColors.accent))
                    else if (_works.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 20.h),
                        child: Center(
                          child: Text(
                            'No works yet. Tap "Add Work" to begin.',
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.textMuted),
                          ),
                        ),
                      )
                    else
                      ..._works.map((work) => _buildWorkTile(work)),

                    SizedBox(height: 30.h),
                  ],
                ),
              ),
            ),

            // ── Bottom bar ───────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(22.w, 0, 22.w, 22.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: AppButton(
                      height: 60.h,
                      backgroundColor: _hasChanges ? AppColors.accent : AppColors.surface,
                      onPressed: _hasChanges ? _saveChanges : null,
                      child: Text(
                        'Save Updates',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 17.sp,
                          color: _hasChanges ? AppColors.background : AppColors.textMuted,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppButton(
                        width: 60.w,
                        height: 60.h,
                        backgroundColor: AppColors.accent,
                        onPressed: _addWork,
                        child: Icon(
                          Iconsax.add_square_copy,
                          color: AppColors.background,
                          size: 24.sp,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      // Delete button with confirmation
                      AppButton(
                        width: 60.w,
                        height: 60.h,
                        backgroundColor: Colors.redAccent.withOpacity(0.15),
                        onPressed: _deleteTask,
                        child: Icon(
                          Iconsax.trash_copy,
                          color: Colors.redAccent,
                          size: 24.sp,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    Align(
      alignment: Alignment.topCenter,
      child: ConfettiWidget(
        confettiController: _confettiCtrl,
        blastDirectionality: BlastDirectionality.explosive,
        shouldLoop: false,
        colors: const [
          Colors.green,
          Colors.blue,
          Colors.pink,
          Colors.orange,
          Colors.purple
        ],
      ),
    ),
  ],
);
}

  Widget _buildMemberAvatars() {
    if (_members.isEmpty) {
      return Text(
        'Only you',
        style: AppTextStyles.labelMedium.copyWith(
          color: AppColors.background,
          fontSize: 12.sp,
        ),
      );
    }
    return SizedBox(
      height: 22.h,
      child: Row(
        children: _members.take(4).map((m) {
          return Transform.translate(
            offset: Offset(_members.indexOf(m) * -4.0, 0),
            child: CircleAvatar(
              radius: 11.r,
              backgroundColor: AppColors.background,
              child: CircleAvatar(
                radius: 9.r,
                backgroundColor: AppColors.surface,
                child: m.avatarUrl != null
                    ? ClipOval(
                        child: Image.network(
                          m.avatarUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _avatarPlaceholder(m),
                        ),
                      )
                    : _avatarPlaceholder(m),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _avatarPlaceholder(Profile m) {
    return Text(
      m.username.isNotEmpty ? m.username[0].toUpperCase() : '?',
      style: TextStyle(
          fontSize: 9.sp,
          color: AppColors.accent,
          fontWeight: FontWeight.w700),
    );
  }

  Widget _buildWorkTile(TaskWork work) {
    return GestureDetector(
      onTap: () => _toggleWork(work),
      onLongPress: () => _showWorkOptions(work),
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: work.isDone
              ? Border.all(color: AppColors.accent, width: 1.5)
              : null,
          borderRadius: BorderRadius.zero,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    work.title,
                    style: AppTextStyles.titleSmall.copyWith(
                      fontSize: 15.sp,
                      decoration:
                          work.isDone ? TextDecoration.lineThrough : null,
                      color: work.isDone
                          ? AppColors.textMuted
                          : AppColors.white,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    'Hold to rename or delete',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10.sp,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 36.w,
              height: 36.h,
              decoration: BoxDecoration(
                color: work.isDone ? AppColors.accent : AppColors.surface,
                borderRadius: BorderRadius.zero,
                border:
                    work.isDone ? null : Border.all(color: AppColors.accent),
              ),
              child: work.isDone
                  ? Icon(Icons.check,
                      color: AppColors.background, size: 20.sp)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  void _showWorkOptions(TaskWork work) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sheetTile(
              icon: Iconsax.edit_2_copy,
              label: 'Rename "${work.title}"',
              onTap: () {
                Navigator.pop(context);
                _renameWork(work);
              },
            ),
            _sheetTile(
              icon: Iconsax.trash_copy,
              label: 'Delete "${work.title}"',
              color: Colors.redAccent,
              onTap: () {
                Navigator.pop(context);
                _deleteWork(work);
              },
            ),
            SizedBox(height: 8.h),
          ],
        ),
      ),
    );
  }
}

// ── Members management bottom sheet ─────────────────────────────
class _MembersSheet extends StatefulWidget {
  final String taskId;
  final List<Profile> currentMembers;
  final ValueChanged<List<Profile>> onMembersChanged;

  const _MembersSheet({
    required this.taskId,
    required this.currentMembers,
    required this.onMembersChanged,
  });

  @override
  State<_MembersSheet> createState() => _MembersSheetState();
}

class _MembersSheetState extends State<_MembersSheet> {
  late List<Profile> _members;
  List<Profile> _searchResults = [];
  final _searchCtrl = TextEditingController();
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _members = List.from(widget.currentMembers);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _searching = true);
    final results =
        await SupabaseService.instance.searchUsers(q.trim());
    setState(() {
      _searchResults =
          results.where((r) => !_members.any((m) => m.id == r.id)).toList();
      _searching = false;
    });
  }

  Future<void> _addMember(Profile p) async {
    await SupabaseService.instance.addTaskMember(widget.taskId, p.id);
    setState(() {
      _members.add(p);
      _searchResults.removeWhere((r) => r.id == p.id);
    });
    widget.onMembersChanged(_members);
  }

  Future<void> _removeMember(Profile p) async {
    await SupabaseService.instance.removeTaskMember(widget.taskId, p.id);
    setState(() => _members.removeWhere((m) => m.id == p.id));
    widget.onMembersChanged(_members);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 22.w,
        right: 22.w,
        top: 22.h,
        bottom: MediaQuery.of(context).viewInsets.bottom + 22.h,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Manage Team Members', style: AppTextStyles.titleSmall),
          SizedBox(height: 16.h),

          // Current members
          if (_members.isNotEmpty) ...[
            Text('Current Members',
                style: AppTextStyles.labelSmall
                    .copyWith(color: AppColors.textMuted)),
            SizedBox(height: 8.h),
            ..._members.map(
              (m) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 18.r,
                  backgroundColor: AppColors.accent,
                  backgroundImage: m.avatarUrl != null
                      ? NetworkImage(m.avatarUrl!)
                      : null,
                  child: m.avatarUrl == null
                      ? Text(
                          m.username.isNotEmpty
                              ? m.username[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                              color: AppColors.black,
                              fontWeight: FontWeight.w700),
                        )
                      : null,
                ),
                title: Text(m.fullName ?? m.username,
                    style: AppTextStyles.labelMedium),
                subtitle:
                    Text('@${m.username}', style: AppTextStyles.caption),
                trailing: IconButton(
                  icon: Icon(Icons.remove_circle_outline,
                      color: Colors.redAccent, size: 22.sp),
                  onPressed: () => _removeMember(m),
                ),
              ),
            ),
            Divider(color: AppColors.divider),
          ],

          // Search to add
          Text('Add Member',
              style: AppTextStyles.labelSmall
                  .copyWith(color: AppColors.textMuted)),
          SizedBox(height: 8.h),
          TextField(
            controller: _searchCtrl,
            style: AppTextStyles.bodySmall,
            decoration: InputDecoration(
              hintText: 'Search by username...',
              prefixIcon: Icon(Iconsax.search_normal_1_copy,
                  color: AppColors.textMuted),
              suffixIcon: _searching
                  ? Padding(
                      padding: EdgeInsets.all(12.w),
                      child: SizedBox(
                        width: 16.w,
                        height: 16.w,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.accent),
                      ),
                    )
                  : null,
            ),
            onChanged: _search,
          ),
          if (_searchResults.isNotEmpty)
            SizedBox(
              height: 160.h,
              child: ListView.builder(
                itemCount: _searchResults.length,
                itemBuilder: (_, i) {
                  final u = _searchResults[i];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 16.r,
                      backgroundColor: AppColors.accent,
                      backgroundImage: u.avatarUrl != null
                          ? NetworkImage(u.avatarUrl!)
                          : null,
                      child: u.avatarUrl == null
                          ? Text(
                              u.username.isNotEmpty
                                  ? u.username[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                  color: AppColors.black,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.sp),
                            )
                          : null,
                    ),
                    title: Text(u.fullName ?? u.username,
                        style: AppTextStyles.labelMedium),
                    subtitle:
                        Text('@${u.username}', style: AppTextStyles.caption),
                    trailing: IconButton(
                      icon: Icon(Icons.add_circle_outline,
                          color: AppColors.accent, size: 22.sp),
                      onPressed: () => _addMember(u),
                    ),
                  );
                },
              ),
            ),
          SizedBox(height: 8.h),
        ],
      ),
    );
  }
}
