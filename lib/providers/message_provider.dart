import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mini_taskhub/models/message_model.dart';
import 'package:mini_taskhub/models/chat_room_model.dart';
import 'package:mini_taskhub/models/profile_model.dart';
import 'package:mini_taskhub/services/supabase_service.dart';

class MessageProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService.instance;

  List<ChatRoom> _chatRooms = [];
  List<Message> _messages = [];
  List<Profile> _searchResults = [];
  bool _isLoading = false;
  String? _error;
  String? _activeRoomId;
  RealtimeChannel? _subscription;

  List<ChatRoom> get chatRooms => _chatRooms;
  List<Message> get messages => _messages;
  List<Profile> get searchResults => _searchResults;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchChatRooms() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _service.fetchChatRooms();
      _chatRooms = data.map((e) {
        return ChatRoom.fromJson(
          e['room'] as Map<String, dynamic>,
          members: (e['members'] as List<Profile>),
          lastMessage: e['lastMessage'] as Message?,
        );
      }).toList();
    } catch (e) {
      _error = 'Failed to load chats';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> openRoom(String roomId) async {
    _activeRoomId = roomId;
    _messages = [];
    notifyListeners();

    try {
      _messages = await _service.fetchMessages(roomId);
      notifyListeners();
    } catch (e) {
      _error = 'Failed to fetch messages';
      notifyListeners();
    }

    // Subscribe to real-time
    _subscription?.unsubscribe();
    _subscription = _service.subscribeToMessages(roomId, (msg) {
      // Avoid duplicates
      if (!_messages.any((m) => m.id == msg.id)) {
        _messages.add(msg);
        notifyListeners();
      }
    });
  }

  Future<bool> sendMessage(String content, {String? imageUrl}) async {
    if (_activeRoomId == null || (content.trim().isEmpty && imageUrl == null)) {
      return false;
    }
    try {
      final msg = await _service.sendMessage(
        roomId: _activeRoomId!,
        content: content.trim(),
        imageUrl: imageUrl,
      );
      // Add locally if not already added by realtime
      if (!_messages.any((m) => m.id == msg.id)) {
        _messages.add(msg);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = 'Failed to send message';
      notifyListeners();
      return false;
    }
  }

  Future<String?> startChat(String otherUserId) async {
    try {
      final roomId = await _service.getOrCreateChatRoom(otherUserId);
      return roomId;
    } catch (e) {
      _error = 'Failed to create chat';
      notifyListeners();
      return null;
    }
  }

  Future<void> searchUsers(String query) async {
    if (query.trim().isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }
    try {
      _searchResults = await _service.searchUsers(query.trim());
      notifyListeners();
    } catch (e) {
      _searchResults = [];
      notifyListeners();
    }
  }

  void closeRoom() {
    _subscription?.unsubscribe();
    _subscription = null;
    _activeRoomId = null;
    _messages = [];
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.unsubscribe();
    super.dispose();
  }
}
