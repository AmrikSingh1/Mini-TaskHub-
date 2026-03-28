import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/models/profile_model.dart';
import 'package:mini_taskhub/models/task_model.dart';
import 'package:mini_taskhub/providers/task_provider.dart';
import 'package:mini_taskhub/services/supabase_service.dart';
import 'package:mini_taskhub/utils/validators.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mini_taskhub/widgets/app_button.dart';

class CreateTaskScreen extends StatefulWidget {
  /// If provided, we are in "edit" mode and will patch this task
  final Task? taskToEdit;

  const CreateTaskScreen({super.key, this.taskToEdit});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _searchController = TextEditingController();
  final _workController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isSubmitting = false;
  late AnimationController _animController;

  // Team members
  final List<Profile> _addedMembers = [];
  List<Profile> _searchResults = [];
  bool _isSearching = false;
  bool _showSearch = false;

  // Works
  final List<String> _works = [];

  bool get _isEdit => widget.taskToEdit != null;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();

    if (_isEdit) {
      final t = widget.taskToEdit!;
      _titleController.text = t.title;
      _descController.text = t.description ?? '';
      _selectedDate = t.dueDate;
      if (t.timeOfDay != null) {
        final parts = t.timeOfDay!.split(':');
        if (parts.length >= 2) {
          _selectedTime = TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 9,
            minute: int.tryParse(parts[1]) ?? 0,
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _searchController.dispose();
    _workController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: ColorScheme.dark(
            primary: AppColors.accent,
            onPrimary: AppColors.black,
            surface: AppColors.background,
            onSurface: AppColors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: ColorScheme.dark(
            primary: AppColors.accent,
            onPrimary: AppColors.black,
            surface: AppColors.background,
            onSurface: AppColors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (time != null) setState(() => _selectedTime = time);
  }

  Future<void> _searchUsers(String query) async {
    if (query.trim().length < 2) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _isSearching = true);
    final results = await SupabaseService.instance.searchUsers(query.trim());
    // Filter out already-added members
    final addedIds = _addedMembers.map((m) => m.id).toSet();
    setState(() {
      _searchResults = results.where((p) => !addedIds.contains(p.id)).toList();
      _isSearching = false;
    });
  }

  void _addMember(Profile profile) {
    setState(() {
      if (!_addedMembers.any((m) => m.id == profile.id)) {
        _addedMembers.add(profile);
      }
      _searchResults = [];
      _searchController.clear();
      _showSearch = false;
    });
  }

  void _removeMember(String id) {
    setState(() => _addedMembers.removeWhere((m) => m.id == id));
  }

  void _addWork() {
    final title = _workController.text.trim();
    if (title.isEmpty) return;
    setState(() {
      _works.add(title);
      _workController.clear();
    });
  }

  void _removeWork(int index) {
    setState(() => _works.removeAt(index));
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final timeStr = _selectedTime != null
        ? '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}'
        : null;

    bool success;
    if (_isEdit) {
      // Update existing task (simplified — just update via provider)
      final taskProv = context.read<TaskProvider>();
      success = await taskProv.updateTask(
        widget.taskToEdit!,
        title: _titleController.text.trim(),
        description: _descController.text.trim().isNotEmpty
            ? _descController.text.trim()
            : null,
        dueDate: _selectedDate,
        timeOfDay: timeStr,
      );
    } else {
      success = await context.read<TaskProvider>().addTask(
        title: _titleController.text.trim(),
        description: _descController.text.trim().isNotEmpty
            ? _descController.text.trim()
            : null,
        dueDate: _selectedDate,
        timeOfDay: timeStr,
        memberIds: _addedMembers.map((m) => m.id).toList(),
        workTitles: _works,
      );
    }

    setState(() => _isSubmitting = false);
    if (success && mounted) {
      Navigator.pop(context);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<TaskProvider>().error ?? 'Unknown error'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: _animController,
            curve: Curves.easeIn,
          ),
          child: Column(
            children: [
              // ── Header ───────────────────────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 16.h),
                child: Row(
                  children: [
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
                          _isEdit ? 'Edit Task' : 'Create New Task',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 24.w),
                  ],
                ),
              ),

              // ── Form ─────────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: 22.w),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 16.h),

                        // Task Title
                        Text('Task Title', style: AppTextStyles.titleSmall),
                        SizedBox(height: 12.h),
                        TextFormField(
                          controller: _titleController,
                          style: AppTextStyles.bodySmall,
                          validator: (v) =>
                              Validators.required(v, 'Task title'),
                          decoration: const InputDecoration(
                            hintText: 'Hi-Fi Wireframe',
                          ),
                        ),
                        SizedBox(height: 24.h),

                        // Task Details
                        Text('Task Details', style: AppTextStyles.titleSmall),
                        SizedBox(height: 12.h),
                        TextFormField(
                          controller: _descController,
                          style: AppTextStyles.bodySmall,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText:
                                'Lorem Ipsum is simply dummy text of the printing and typesetting industry...',
                            alignLabelWithHint: true,
                          ),
                        ),
                        SizedBox(height: 24.h),

                        // ── Add Team Members ──────────────────────
                        Text(
                          'Add team members',
                          style: AppTextStyles.titleSmall,
                        ),
                        SizedBox(height: 12.h),
                        _buildTeamMembersSection(),
                        SizedBox(height: 24.h),

                        // ── Time & Date ───────────────────────────
                        Text('Time & Date', style: AppTextStyles.titleSmall),
                        SizedBox(height: 12.h),
                        Row(
                          children: [
                            // Time picker
                            Expanded(
                              child: GestureDetector(
                                onTap: _pickTime,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 14.w,
                                    vertical: 16.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.zero,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36.w,
                                        height: 36.h,
                                        decoration: BoxDecoration(
                                          color: AppColors.accent,
                                          borderRadius: BorderRadius.zero,
                                        ),
                                        child: Center(
                                          child: Image.asset(
                                            'assets/images/clock.png',
                                            width: 20.sp,
                                            color: AppColors.black,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 12.w),
                                      Text(
                                        _selectedTime != null
                                            ? _selectedTime!.format(context)
                                            : '10:30 AM',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: _selectedTime != null
                                              ? AppColors.white
                                              : AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            // Date picker
                            Expanded(
                              child: GestureDetector(
                                onTap: _pickDate,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 14.w,
                                    vertical: 16.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.zero,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36.w,
                                        height: 36.h,
                                        decoration: BoxDecoration(
                                          color: AppColors.accent,
                                          borderRadius: BorderRadius.zero,
                                        ),
                                        child: Center(
                                          child: Image.asset(
                                            'assets/images/calendar.png',
                                            width: 20.sp,
                                            color: AppColors.black,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 12.w),
                                      Flexible(
                                        child: Text(
                                          _selectedDate != null
                                              ? DateFormat(
                                                  'dd/MM/yyyy',
                                                ).format(_selectedDate!)
                                              : '15/11/2022',
                                          style: AppTextStyles.bodySmall
                                              .copyWith(
                                                color: _selectedDate != null
                                                    ? AppColors.white
                                                    : AppColors.textMuted,
                                              ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 30.h),

                        // ── Add Work Section ──────────────────────
                        _buildWorkSection(),
                        SizedBox(height: 40.h),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Submit Button ─────────────────────────────────────
              Padding(
                padding: EdgeInsets.all(22.w),
                child: AppButton(
                  height: 67.h,
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? SizedBox(
                          width: 24.w,
                          height: 24.h,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.black,
                          ),
                        )
                      : Text(
                          _isEdit ? 'Save' : 'Create',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontSize: 18.sp,
                            color: AppColors.black,
                            height: 1.0,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeamMembersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Chips row
        Wrap(
          spacing: 10.w,
          runSpacing: 10.h,
          children: [
            // Added member chips
            ..._addedMembers.map(
              (m) => Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.zero,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 13.r,
                      backgroundColor: AppColors.accent,
                      child: Text(
                        m.username.isNotEmpty
                            ? m.username[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.black,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      m.fullName ?? m.username,
                      style: AppTextStyles.bodySmall,
                    ),
                    SizedBox(width: 8.w),
                    GestureDetector(
                      onTap: () => _removeMember(m.id),
                      child: Icon(
                        Icons.close,
                        size: 16.sp,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Plus button to open search
            GestureDetector(
              onTap: () => setState(() => _showSearch = !_showSearch),
              child: Container(
                width: 44.w,
                height: 44.h,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.zero,
                ),
                child: Icon(Icons.add, color: AppColors.black, size: 22.sp),
              ),
            ),
          ],
        ),

        // Search field (shown when plus is tapped)
        if (_showSearch) ...[
          SizedBox(height: 12.h),
          TextField(
            controller: _searchController,
            autofocus: true,
            style: AppTextStyles.bodySmall,
            decoration: InputDecoration(
              hintText: 'Search by username...',
              hintStyle: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: AppColors.textMuted,
                size: 20.sp,
              ),
              suffixIcon: _isSearching
                  ? Padding(
                      padding: EdgeInsets.all(14.w),
                      child: SizedBox(
                        width: 16.w,
                        height: 16.h,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accent,
                        ),
                      ),
                    )
                  : null,
            ),
            onChanged: _searchUsers,
          ),
          if (_searchResults.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.zero,
              ),
              child: Column(
                children: _searchResults
                    .map(
                      (p) => ListTile(
                        leading: CircleAvatar(
                          radius: 18.r,
                          backgroundColor: AppColors.accent,
                          child: Text(
                            p.username.isNotEmpty
                                ? p.username[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              color: AppColors.black,
                              fontSize: 14.sp,
                            ),
                          ),
                        ),
                        title: Text(
                          p.fullName ?? p.username,
                          style: AppTextStyles.bodySmall,
                        ),
                        subtitle: Text(
                          '@${p.username}',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        onTap: () => _addMember(p),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildWorkSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Works list
        if (_works.isNotEmpty) ...[
          ..._works.asMap().entries.map(
            (entry) => Container(
              margin: EdgeInsets.only(bottom: 10.h),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.zero,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.drag_indicator,
                    color: AppColors.textMuted,
                    size: 18.sp,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(entry.value, style: AppTextStyles.bodySmall),
                  ),
                  GestureDetector(
                    onTap: () => _removeWork(entry.key),
                    child: Icon(
                      Icons.close,
                      color: AppColors.textMuted,
                      size: 18.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 8.h),
        ],

        // Add work input row
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _workController,
                style: AppTextStyles.bodySmall,
                decoration: InputDecoration(
                  hintText: 'Add a work item...',
                  hintStyle: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                onSubmitted: (_) => _addWork(),
              ),
            ),
            SizedBox(width: 10.w),
            GestureDetector(
              onTap: _addWork,
              child: Container(
                width: 48.w,
                height: 48.h,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.zero,
                ),
                child: Icon(Icons.add, color: AppColors.accent, size: 22.sp),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        GestureDetector(
          onTap: _addWork,
          child: Center(
            child: Text(
              'Add Work',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
