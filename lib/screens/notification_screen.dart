import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/models/task_model.dart';
import 'package:mini_taskhub/models/chat_room_model.dart';
import 'package:mini_taskhub/providers/auth_provider.dart';
import 'package:mini_taskhub/providers/task_provider.dart';
import 'package:mini_taskhub/providers/message_provider.dart';
import 'package:mini_taskhub/screens/task_detail_screen.dart';
import 'package:mini_taskhub/screens/chat_screen.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TaskProvider>().fetchTasks();
      context.read<MessageProvider>().fetchChatRooms();
    });
  }

  // ── Helpers ─────────────────────────────────────────────────
  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('d MMM').format(dt);
  }

  bool _isToday(DateTime? dt) {
    if (dt == null) return false;
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  bool _isOverdue(DateTime? dt) {
    if (dt == null) return false;
    final now = DateTime.now();
    return dt.isBefore(DateTime(now.year, now.month, now.day));
  }

  // ── Build notification list from real data ───────────────────
  List<_NotifEntry> _buildEntries(
    List<Task> tasks,
    List<ChatRoom> chatRooms,
    String currentUserId,
  ) {
    final List<_NotifEntry> entries = [];
    final now = DateTime.now();

    // 1. Overdue pending tasks
    for (final t in tasks) {
      if (!t.isCompleted && _isOverdue(t.dueDate)) {
        entries.add(
          _NotifEntry(
            type: _NotifType.overdue,
            title: 'Task Overdue',
            subtitle: '"${t.title}" was due on ${DateFormat('d MMM').format(t.dueDate!)}',
            date: t.dueDate!,
            sortKey: now.difference(t.dueDate!).inSeconds.toDouble(),
            task: t,
          ),
        );
      }
    }

    // 2. Tasks due today
    for (final t in tasks) {
      if (!t.isCompleted && _isToday(t.dueDate)) {
        entries.add(
          _NotifEntry(
            type: _NotifType.dueToday,
            title: 'Due Today',
            subtitle: '"${t.title}" is due today${t.timeOfDay != null ? ' at ${t.timeOfDay}' : ''}',
            date: t.dueDate!,
            sortKey: 0,
            task: t,
          ),
        );
      }
    }

    // 3. Recently completed tasks (completed within last 24h)
    for (final t in tasks) {
      if (t.isCompleted) {
        final age = now.difference(t.createdAt);
        if (age.inHours < 48) {
          entries.add(
            _NotifEntry(
              type: _NotifType.completed,
              title: 'Task Completed',
              subtitle: '"${t.title}" has been marked as complete',
              date: t.createdAt,
              sortKey: age.inSeconds.toDouble(),
              task: t,
            ),
          );
        }
      }
    }

    // 4. New tasks created recently (by others in members list)
    for (final t in tasks) {
      if (!t.isCompleted && !_isOverdue(t.dueDate) && !_isToday(t.dueDate)) {
        final age = now.difference(t.createdAt);
        if (age.inHours < 24) {
          entries.add(
            _NotifEntry(
              type: _NotifType.newTask,
              title: 'New Task Added',
              subtitle: '"${t.title}" has been added to your tasks',
              date: t.createdAt,
              sortKey: age.inSeconds.toDouble(),
              task: t,
            ),
          );
        }
      }
    }

    // 5. Unread / latest messages from each chat room
    for (final room in chatRooms) {
      final msg = room.lastMessage;
      if (msg == null) continue;

      // Only show messages NOT sent by the current user
      if (msg.senderId == currentUserId) continue;

      final age = now.difference(msg.createdAt);
      final other = room.otherMember(currentUserId);
      final senderName = other?.fullName ?? other?.username ?? 'Someone';

      entries.add(
        _NotifEntry(
          type: _NotifType.message,
          title: 'New Message from $senderName',
          subtitle: msg.content.isNotEmpty ? msg.content : '📷 Image',
          date: msg.createdAt,
          sortKey: age.inSeconds.toDouble(),
          chatRoom: room,
          avatarUrl: other?.avatarUrl,
          senderName: senderName,
        ),
      );
    }

    // Sort by most recent first (sortKey = seconds ago, lower = newer)
    entries.sort((a, b) => a.sortKey.compareTo(b.sortKey));

    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final taskProv = context.watch<TaskProvider>();
    final msgProv = context.watch<MessageProvider>();
    final currentUserId = auth.user?.id ?? '';

    final entries = _buildEntries(
      taskProv.tasks,
      msgProv.chatRooms,
      currentUserId,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 16.h),
              child: Center(
                child: Text(
                  'Notifications',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

            // Loading
            if (taskProv.isLoading || msgProv.isLoading)
              Expanded(
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.accent,
                    strokeWidth: 2,
                  ),
                ),
              )

            // Empty state
            else if (entries.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Iconsax.notification_copy,
                        color: AppColors.textMuted,
                        size: 52.sp,
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        'You\'re all caught up!',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: AppColors.textHint,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        'No new tasks or messages right now.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              )

            // Real notification list
            else
              Expanded(
                child: ListView.separated(
                  padding:
                      EdgeInsets.symmetric(horizontal: 22.w, vertical: 8.h),
                  itemCount: entries.length,
                  separatorBuilder: (_, __) =>
                      Divider(color: AppColors.divider, height: 1.h),
                  itemBuilder: (_, i) => _buildTile(entries[i], currentUserId),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(_NotifEntry n, String currentUserId) {
    Widget iconWidget;
    Color iconColor;
    Color iconBg;

    switch (n.type) {
      case _NotifType.overdue:
        iconColor = Colors.redAccent;
        iconBg = Colors.redAccent.withValues(alpha: 0.15);
        iconWidget = Icon(Iconsax.clock_copy, color: iconColor, size: 20.sp);
        break;
      case _NotifType.dueToday:
        iconColor = Colors.orange.shade400;
        iconBg = Colors.orange.shade400.withValues(alpha: 0.15);
        iconWidget = Icon(Iconsax.calendar_1_copy, color: iconColor, size: 20.sp);
        break;
      case _NotifType.completed:
        iconColor = Colors.green.shade400;
        iconBg = Colors.green.shade400.withValues(alpha: 0.15);
        iconWidget =
            Icon(Iconsax.tick_circle_copy, color: iconColor, size: 20.sp);
        break;
      case _NotifType.newTask:
        iconColor = Colors.blue.shade400;
        iconBg = Colors.blue.shade400.withValues(alpha: 0.15);
        iconWidget =
            Icon(Iconsax.task_square_copy, color: iconColor, size: 20.sp);
        break;
      case _NotifType.message:
        iconColor = AppColors.accent;
        iconBg = AppColors.accent.withValues(alpha: 0.15);
        if (n.avatarUrl != null) {
          iconWidget = CircleAvatar(
            radius: 20.r,
            backgroundImage: NetworkImage(n.avatarUrl!),
          );
        } else {
          iconWidget = CircleAvatar(
            radius: 20.r,
            backgroundColor: iconBg,
            child: Text(
              (n.senderName?.isNotEmpty == true)
                  ? n.senderName![0].toUpperCase()
                  : '?',
              style: TextStyle(
                color: iconColor,
                fontWeight: FontWeight.bold,
                fontSize: 14.sp,
              ),
            ),
          );
        }
        break;
    }

    return InkWell(
      onTap: () {
        if (n.type == _NotifType.message && n.chatRoom != null) {
          final other = n.chatRoom!.otherMember(currentUserId);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatScreen(
                roomId: n.chatRoom!.id,
                otherUserName: other?.fullName ?? other?.username ?? 'Chat',
                avatarUrl: other?.avatarUrl,
                lastSeen: other?.lastSeen,
                otherUserId: other?.id,
              ),
            ),
          );
        } else if (n.task != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TaskDetailScreen(task: n.task!),
            ),
          );
        }
      },
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon / avatar
            SizedBox(
              width: 42.w,
              height: 42.h,
              child: n.type == _NotifType.message
                  ? iconWidget
                  : Container(
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.zero,
                      ),
                      child: Center(child: iconWidget),
                    ),
            ),
            SizedBox(width: 14.w),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.title, style: AppTextStyles.labelMedium),
                  SizedBox(height: 4.h),
                  Text(
                    n.subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textHint,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            // Timestamp
            Text(
              _formatTime(n.date),
              style:
                  AppTextStyles.navLabel.copyWith(fontSize: 10.sp),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Data model ───────────────────────────────────────────────
enum _NotifType { overdue, dueToday, completed, newTask, message }

class _NotifEntry {
  final _NotifType type;
  final String title;
  final String subtitle;
  final DateTime date;
  /// Lower = shown first (seconds since event happened)
  final double sortKey;
  final Task? task;
  final ChatRoom? chatRoom;
  final String? avatarUrl;
  final String? senderName;

  _NotifEntry({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.sortKey,
    this.task,
    this.chatRoom,
    this.avatarUrl,
    this.senderName,
  });
}
