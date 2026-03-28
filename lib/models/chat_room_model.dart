import 'package:mini_taskhub/models/message_model.dart';
import 'package:mini_taskhub/models/profile_model.dart';

class ChatRoom {
  final String id;
  final DateTime createdAt;
  final List<Profile> members;
  final Message? lastMessage;

  ChatRoom({
    required this.id,
    required this.createdAt,
    this.members = const [],
    this.lastMessage,
  });

  factory ChatRoom.fromJson(
    Map<String, dynamic> json, {
    List<Profile> members = const [],
    Message? lastMessage,
  }) {
    return ChatRoom(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      members: members,
      lastMessage: lastMessage,
    );
  }

  /// Returns the other participant's profile in a 1-on-1 chat.
  Profile? otherMember(String currentUserId) {
    try {
      return members.firstWhere((m) => m.id != currentUserId);
    } catch (_) {
      return members.isNotEmpty ? members.first : null;
    }
  }
}
