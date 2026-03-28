import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/providers/message_provider.dart';
import 'package:mini_taskhub/screens/chat_screen.dart';
import 'package:mini_taskhub/screens/main_shell.dart';
import 'package:mini_taskhub/services/supabase_service.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mini_taskhub/widgets/app_button.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MessageProvider>().fetchChatRooms();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msgProv = context.watch<MessageProvider>();
    final currentUserId = SupabaseService.instance.currentUserId ?? '';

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
              // Header
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 16.h),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const MainShell()),
                          (route) => false,
                        );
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
                          'Messages',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 24.sp),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              // Chat list with pull-to-refresh
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.accent,
                  backgroundColor: AppColors.surface,
                  onRefresh: () => context.read<MessageProvider>().fetchChatRooms(),
                  child: msgProv.isLoading
                      ? Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accent,
                          ),
                        )
                      : msgProv.chatRooms.isEmpty
                      ? ListView(
                          // ListView needed so RefreshIndicator works on empty state
                          children: [
                            SizedBox(height: 100.h),
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/images/messages1.png',
                                    width: 48.sp,
                                    color: AppColors.textMuted,
                                  ),
                                  SizedBox(height: 12.h),
                                  Text(
                                    'No conversations yet',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: EdgeInsets.symmetric(horizontal: 22.w),
                          itemCount: msgProv.chatRooms.length,
                          separatorBuilder: (_, __) => SizedBox(height: 8.h),
                          itemBuilder: (_, i) {
                            final room = msgProv.chatRooms[i];
                            final other = room.otherMember(currentUserId);
                            final name =
                                other?.fullName ?? other?.username ?? 'User';
                            final lastMsg = room.lastMessage?.content ?? '';
                            final time = room.lastMessage != null
                                ? _formatTime(room.lastMessage!.createdAt)
                                : '';

                            return _chatItem(
                              name: name,
                              message: lastMsg,
                              avatarUrl: other?.avatarUrl,
                              time: time,
                              color: _avatarColor(i),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ChatScreen(
                                      roomId: room.id,
                                      otherUserName: name,
                                      lastSeen: other?.lastSeen,
                                      avatarUrl: other?.avatarUrl,
                                      otherUserId: other?.id,
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ),
              // Start chat button
              Padding(
                padding: EdgeInsets.only(right: 22.w, bottom: 22.h, top: 10.h),
                child: Align(
                  alignment: Alignment.centerRight,
                    child: AppButton(
                      width: 150.w,
                      height: 54.h,
                      borderRadius: 12.r, // Adding a slight radius for this button
                      onPressed: () => _showNewChatDialog(context),
                      child: Text(
                        'Start chat',
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontSize: 15.sp,
                          color: AppColors.black,
                          fontWeight: FontWeight.w600,
                          height: 1.0,
                        ),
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

  Widget _chatItem({
    required String name,
    required String message,
    required String time,
    required Color color,
    String? avatarUrl,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24.r,
              backgroundColor: color,
              backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
              child: avatarUrl == null
                  ? Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'U',
                      style: AppTextStyles.bodyLarge.copyWith(fontSize: 16.sp),
                    )
                  : null,
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AppTextStyles.labelMedium),
                  SizedBox(height: 4.h),
                  Text(
                    message.isNotEmpty
                        ? (message.length > 40
                              ? '${message.substring(0, 40)}....'
                              : message)
                        : 'Start a conversation',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textHint,
                      fontSize: 13.sp,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (time.isNotEmpty)
              Text(
                time,
                style: AppTextStyles.navLabel.copyWith(fontSize: 8.sp),
              ),
          ],
        ),
      ),
    );
  }

  void _showNewChatDialog(BuildContext context) {
    final searchController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 22.w,
            right: 22.w,
            top: 22.h,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New Chat', style: AppTextStyles.titleLarge),
              SizedBox(height: 16.h),
              TextField(
                controller: searchController,
                style: AppTextStyles.bodySmall,
                decoration: InputDecoration(
                  hintText: 'Search by username...',
                  prefixIcon: Icon(
                    Iconsax.search_normal_1_copy,
                    color: AppColors.textMuted,
                  ),
                ),
                onChanged: (v) {
                  context.read<MessageProvider>().searchUsers(v);
                },
              ),
              SizedBox(height: 16.h),
              Consumer<MessageProvider>(
                builder: (_, prov, __) {
                  if (prov.searchResults.isEmpty) {
                    return Padding(
                      padding: EdgeInsets.all(20.w),
                      child: Center(
                        child: Text(
                          'Search for users to start chatting',
                          style: AppTextStyles.caption,
                        ),
                      ),
                    );
                  }
                  return SizedBox(
                    height: 200.h,
                    child: ListView.builder(
                      itemCount: prov.searchResults.length,
                      itemBuilder: (_, i) {
                        final user = prov.searchResults[i];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _avatarColor(i),
                            backgroundImage: user.avatarUrl != null
                                ? NetworkImage(user.avatarUrl!)
                                : null,
                            child: user.avatarUrl == null
                                ? Text(
                                    (user.fullName ?? user.username)[0].toUpperCase(),
                                    style: TextStyle(
                                      color: AppColors.black,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  )
                                : null,
                          ),
                          title: Text(
                            user.fullName ?? user.username,
                            style: AppTextStyles.labelMedium,
                          ),
                          subtitle: Text(
                            '@${user.username}',
                            style: AppTextStyles.caption,
                          ),
                          onTap: () async {
                            Navigator.pop(ctx);
                            final roomId = await prov.startChat(user.id);
                            if (roomId != null && context.mounted) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(
                                    roomId: roomId,
                                    otherUserName:
                                        user.fullName ?? user.username,
                                    lastSeen: user.lastSeen,
                                    avatarUrl: user.avatarUrl,
                                    otherUserId: user.id,
                                  ),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  /// Format using IST (UTC+5:30)
  String _formatTime(DateTime dt) {
    final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
    final nowIst = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    final diff = nowIst.difference(ist);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) {
      return DateFormat('hh:mm a').format(ist);
    }
    final todayIst = DateTime(nowIst.year, nowIst.month, nowIst.day);
    final yesterdayIst = todayIst.subtract(const Duration(days: 1));
    final istDay = DateTime(ist.year, ist.month, ist.day);
    if (istDay == todayIst) return DateFormat('hh:mm a').format(ist);
    if (istDay == yesterdayIst) return 'Yesterday';
    return DateFormat('d MMM').format(ist);
  }

  Color _avatarColor(int i) {
    final colors = [
      Colors.blue.shade400,
      Colors.green.shade400,
      Colors.orange.shade400,
      Colors.purple.shade400,
      Colors.teal.shade400,
      Colors.pink.shade400,
    ];
    return colors[i % colors.length];
  }
}
