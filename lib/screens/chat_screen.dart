import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/providers/message_provider.dart';
import 'package:mini_taskhub/services/supabase_service.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ChatScreen extends StatefulWidget {
  final String roomId;
  final String otherUserName;
  final DateTime? lastSeen;
  final String? avatarUrl;
  /// The other user's ID, used for live last_seen polling
  final String? otherUserId;

  const ChatScreen({
    super.key,
    required this.roomId,
    required this.otherUserName,
    this.lastSeen,
    this.avatarUrl,
    this.otherUserId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isUploadingImage = false;
  File? _pendingImage; // staged image waiting to be sent

  /// Live-updated last_seen fetched from the DB every 30 s
  DateTime? _liveLastSeen;
  Timer? _lastSeenTimer;

  @override
  void initState() {
    super.initState();
    _liveLastSeen = widget.lastSeen;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MessageProvider>().openRoom(widget.roomId);
    });

    // Poll the other user's last_seen every 30 seconds
    _startLastSeenPolling();
  }

  void _startLastSeenPolling() {
    if (widget.otherUserId == null) return;
    _pollLastSeen(); // fetch immediately
    _lastSeenTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _pollLastSeen(),
    );
  }

  Future<void> _pollLastSeen() async {
    if (widget.otherUserId == null) return;
    try {
      final profile = await SupabaseService.instance.getProfile(widget.otherUserId!);
      if (profile != null && mounted) {
        setState(() {
          _liveLastSeen = profile.lastSeen;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _lastSeenTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty && _pendingImage == null) return;
    _messageController.clear();

    if (_pendingImage != null) {
      final imageFile = _pendingImage;
      setState(() {
        _pendingImage = null;
        _isUploadingImage = true;
      });
      try {
        final url = await SupabaseService.instance.uploadChatImage(imageFile!);
        if (url != null && mounted) {
          await context.read<MessageProvider>().sendMessage(text, imageUrl: url);
          _scrollToBottom();
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to upload image')),
          );
        }
      } finally {
        if (mounted) setState(() => _isUploadingImage = false);
      }
    } else {
      await context.read<MessageProvider>().sendMessage(text);
      _scrollToBottom();
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null && mounted) {
      setState(() => _pendingImage = File(pickedFile.path));
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── IST helper ────────────────────────────────────
  static final _istOffset = const Duration(hours: 5, minutes: 30);

  DateTime _toIst(DateTime dt) => dt.toUtc().add(_istOffset);

  /// Format a message timestamp in IST: just the time (hh:mm a)
  String _msgTime(DateTime dt) => DateFormat('hh:mm a').format(_toIst(dt));

  /// Format the date separator in IST
  String _dateLabel(DateTime dt) =>
      DateFormat('MMMM d, yyyy').format(_toIst(dt));

  bool _sameDayIst(DateTime a, DateTime b) {
    final ia = _toIst(a);
    final ib = _toIst(b);
    return ia.year == ib.year && ia.month == ib.month && ia.day == ib.day;
  }

  // ── Last-seen formatter (IST-aware) ───────────────
  String _formatLastSeen(DateTime? lastSeen) {
    if (lastSeen == null) return 'Offline';
    final nowIst = _toIst(DateTime.now());
    final seenIst = _toIst(lastSeen);
    final diff = nowIst.difference(seenIst);

    if (diff.inMinutes < 5) return 'Online';

    final timeStr = DateFormat('hh:mm a').format(seenIst);
    final todayIst = DateTime(nowIst.year, nowIst.month, nowIst.day);
    final yesterdayIst = todayIst.subtract(const Duration(days: 1));
    final seenDay = DateTime(seenIst.year, seenIst.month, seenIst.day);

    if (seenDay == todayIst) return 'Last seen today at $timeStr';
    if (seenDay == yesterdayIst) return 'Last seen yesterday at $timeStr';
    return 'Last seen ${DateFormat('d MMM').format(seenIst)} at $timeStr';
  }

  @override
  Widget build(BuildContext context) {
    final msgProv = context.watch<MessageProvider>();
    final currentUserId = SupabaseService.instance.currentUserId ?? '';

    // Auto scroll when new messages arrive
    if (msgProv.messages.isNotEmpty) {
      _scrollToBottom();
    }

    final formattedLastSeen = _formatLastSeen(_liveLastSeen);
    final isOnline = formattedLastSeen == 'Online';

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
                  GestureDetector(
                    onTap: () {
                      context.read<MessageProvider>().closeRoom();
                      Navigator.pop(context);
                    },
                    child: Image.asset(
                      'assets/images/arrowleft.png',
                      color: AppColors.white,
                      width: 24.sp,
                    ),
                  ),
                  SizedBox(width: 14.w),
                  CircleAvatar(
                    radius: 18.r,
                    backgroundColor: AppColors.accent,
                    backgroundImage: widget.avatarUrl != null
                        ? NetworkImage(widget.avatarUrl!)
                        : null,
                    child: widget.avatarUrl == null
                        ? Text(
                            widget.otherUserName.isNotEmpty
                                ? widget.otherUserName[0].toUpperCase()
                                : 'U',
                            style: TextStyle(
                              color: AppColors.black,
                              fontWeight: FontWeight.w600,
                              fontSize: 14.sp,
                            ),
                          )
                        : null,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.otherUserName,
                          style: AppTextStyles.labelMedium,
                        ),
                        Row(
                          children: [
                            if (isOnline)
                              Container(
                                width: 7.w,
                                height: 7.w,
                                margin: EdgeInsets.only(right: 5.w),
                                decoration: const BoxDecoration(
                                  color: Colors.greenAccent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            Text(
                              formattedLastSeen,
                              style: AppTextStyles.navLabel.copyWith(
                                color: isOnline
                                    ? Colors.greenAccent
                                    : AppColors.textMuted,
                                fontSize: 11.sp,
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
            Divider(color: AppColors.divider, height: 1.h),
            // Messages list
            Expanded(
              child: msgProv.messages.isEmpty
                  ? Center(
                      child: Text(
                        'Say hi to ${widget.otherUserName}! 👋',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: EdgeInsets.symmetric(
                        horizontal: 22.w,
                        vertical: 16.h,
                      ),
                      itemCount: msgProv.messages.length,
                      itemBuilder: (_, i) {
                        final msg = msgProv.messages[i];
                        final isMe = msg.senderId == currentUserId;
                        final showDate = i == 0 ||
                            !_sameDayIst(
                              msg.createdAt,
                              msgProv.messages[i - 1].createdAt,
                            );

                        return Column(
                          children: [
                            if (showDate)
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 12.h),
                                child: Text(
                                  _dateLabel(msg.createdAt),
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11.sp,
                                  ),
                                ),
                              ),
                            _messageBubble(msg, isMe),
                          ],
                        );
                      },
                    ),
            ),
            // Image preview (if image is staged)
            if (_pendingImage != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 8.h),
                color: AppColors.darkSurface,
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6.r),
                      child: Image.file(
                        _pendingImage!,
                        width: 64.w,
                        height: 64.h,
                        fit: BoxFit.cover,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        'Image ready — type a caption or tap send',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 12.sp,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _pendingImage = null),
                      child: Icon(Icons.close_rounded,
                          color: AppColors.textMuted, size: 20.sp),
                    ),
                  ],
                ),
              ),
            // Input bar
            Container(
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: AppColors.darkSurface,
                border: Border(
                  top: BorderSide(color: AppColors.divider, width: 1.w),
                ),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: _isUploadingImage
                        ? SizedBox(
                            width: 24.sp,
                            height: 24.sp,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.accent,
                            ),
                          )
                        : Image.asset(
                            'assets/images/elementequal.png',
                            color: _pendingImage != null
                                ? AppColors.accent
                                : AppColors.textMuted,
                            width: 24.sp,
                          ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: AppTextStyles.bodySmall,
                      decoration: InputDecoration(
                        hintText: _pendingImage != null
                            ? 'Add a caption (optional)...'
                            : 'Write a message...',
                        hintStyle: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                        border: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  GestureDetector(
                    onTap: _sendMessage,
                    child: Container(
                      width: 40.w,
                      height: 40.h,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.zero,
                      ),
                      child: Center(
                        child: Image.asset(
                          'assets/images/send.png',
                          color: AppColors.background,
                          width: 20.sp,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _messageBubble(dynamic msg, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: 8.h),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        decoration: BoxDecoration(
          color: isMe ? AppColors.accent : AppColors.chatBubbleReceiver,
          borderRadius: BorderRadius.zero,
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (msg.imageUrl != null)
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Image.network(
                  msg.imageUrl!,
                  width: 200.w,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.error),
                ),
              ),
            if (msg.content.isNotEmpty)
              Text(
                msg.content,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isMe ? AppColors.background : AppColors.white,
                ),
              ),
            SizedBox(height: 4.h),
            Text(
              _msgTime(msg.createdAt), // IST time
              style: TextStyle(
                fontSize: 10.sp,
                color: isMe
                    ? AppColors.background.withValues(alpha: 0.6)
                    : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
