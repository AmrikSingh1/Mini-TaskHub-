import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mini_taskhub/app/constants.dart';
import 'package:mini_taskhub/models/task_model.dart';
import 'package:mini_taskhub/models/task_work_model.dart';
import 'package:mini_taskhub/models/message_model.dart';
import 'package:mini_taskhub/models/profile_model.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  SupabaseClient get _client => Supabase.instance.client;

  // ── Auth ──────────────────────────────────────────

  User? get currentUser => _client.auth.currentUser;
  String? get currentUserId => currentUser?.id;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    String? fullName,
    String? username,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName ?? ''},
    );
    if (response.user != null) {
      try {
        await _client.from(AppConstants.profilesTable).upsert({
          'id': response.user!.id,
          'full_name': fullName ?? email.split('@').first,
          'username': username ?? email.split('@').first,
        });
      } catch (_) {
        // Ignore if profiles trigger already handles this or it fails
      }
    }
    return response;
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Sends a password-reset email via Supabase Auth.
  Future<void> sendPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  Future<bool> signInWithGoogle() async {
    final googleSignIn = GoogleSignIn(serverClientId: AppConstants.webClientId);

    final googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      return false; // User canceled the sign-in flow
    }

    final googleAuth = await googleUser.authentication;
    final accessToken = googleAuth.accessToken;
    final idToken = googleAuth.idToken;

    if (idToken == null) {
      throw 'No ID Token found.';
    }

    final response = await _client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
    return response.session != null;
  }

  // ── Profile ───────────────────────────────────────

  Future<void> signOut() async {
    try {
      final googleSignIn = GoogleSignIn(
        serverClientId: AppConstants.webClientId,
      );
      await googleSignIn.disconnect();
    } catch (_) {
      // Ignore if google sign in wasn't used or fails
    }
    await _client.auth.signOut();
  }

  /// Updates the authenticated user's password.
  Future<void> updatePassword(String newPassword) async {
    await _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  Future<Profile?> getProfile(String userId) async {
    final data = await _client
        .from(AppConstants.profilesTable)
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return Profile.fromJson(data);
  }

  Future<List<Profile>> searchUsers(String query) async {
    if (query.isEmpty) return [];
    final data = await _client
        .from(AppConstants.profilesTable)
        .select()
        .ilike('username', '%$query%')
        .neq('id', currentUserId ?? '')
        .limit(20);
    return (data as List).map((e) => Profile.fromJson(e)).toList();
  }

  Future<bool> isUsernameAvailable(String username) async {
    if (username.trim().isEmpty) return false;
    final data = await _client
        .from(AppConstants.profilesTable)
        .select('id')
        .eq('username', username.trim())
        .maybeSingle();
    return data == null;
  }

  Future<void> updateUsername(String userId, String username) async {
    await _client
        .from(AppConstants.profilesTable)
        .update({'username': username.trim()})
        .eq('id', userId);
  }

  Future<void> updateAvatar(String userId, String url) async {
    await _client
        .from(AppConstants.profilesTable)
        .update({'avatar_url': url})
        .eq('id', userId);
  }

  Future<void> updateProfileData(String userId, {String? fullName, String? username, String? avatarUrl}) async {
    final Map<String, dynamic> updates = {};
    if (fullName != null) updates['full_name'] = fullName.trim();
    if (username != null) updates['username'] = username.trim();
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
    
    if (updates.isNotEmpty) {
      await _client
          .from(AppConstants.profilesTable)
          .update(updates)
          .eq('id', userId);
    }
  }

  Future<void> updateLastSeen() async {
    final userId = currentUserId;
    if (userId == null) return;
    try {
      await _client.from(AppConstants.profilesTable).update({
        'last_seen': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', userId);
    } catch (_) {}
  }

  // ── Tasks ─────────────────────────────────────────

  Future<List<Task>> fetchTasks() async {
    final uid = currentUserId;
    if (uid == null) return [];
    // Fetch tasks owned by user OR where user is a member
    final ownedData = await _client
        .from(AppConstants.tasksTable)
        .select('*, task_works(*), task_members(profiles(*))')
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    final memberData = await _client
        .from(AppConstants.taskMembersTable)
        .select('task_id')
        .eq('user_id', uid);
    final memberTaskIds = (memberData as List)
        .map((e) => e['task_id'].toString())
        .toList();
    List<dynamic> allData = List.from(ownedData);
    if (memberTaskIds.isNotEmpty) {
      final memberTasks = await _client
          .from(AppConstants.tasksTable)
          .select('*, task_works(*), task_members(profiles(*))')
          .inFilter('id', memberTaskIds)
          .neq('user_id', uid)
          .order('created_at', ascending: false);
      allData.addAll(memberTasks);
    }
    return allData.map((e) => Task.fromJson(e)).toList();
  }

  Future<Task> createTask({
    required String title,
    String? description,
    DateTime? dueDate,
    String? timeOfDay,
    List<String> memberIds = const [],
    List<String> workTitles = const [],
  }) async {
    final data = await _client
        .from(AppConstants.tasksTable)
        .insert({
          'user_id': currentUserId,
          'title': title,
          'description': description,
          'status': 'pending',
          'due_date': dueDate?.toIso8601String(),
          'time_of_day': timeOfDay,
        })
        .select()
        .single();
    final task = Task.fromJson(data);
    // Insert members
    if (memberIds.isNotEmpty) {
      await _client
          .from(AppConstants.taskMembersTable)
          .insert(
            memberIds
                .map(
                  (uid) => {
                    'task_id': int.parse(task.id),
                    'user_id': uid,
                    'added_by': currentUserId,
                  },
                )
                .toList(),
          );
    }
    // Insert work items
    if (workTitles.isNotEmpty) {
      await _client
          .from(AppConstants.taskWorksTable)
          .insert(
            workTitles
                .map((t) => {'task_id': int.parse(task.id), 'title': t})
                .toList(),
          );
    }

    // Return full task
    final completeData = await _client
        .from(AppConstants.tasksTable)
        .select('*, task_works(*), task_members(profiles(*))')
        .eq('id', task.id)
        .single();

    return Task.fromJson(completeData);
  }

  // ── Task Members ──────────────────────────────────

  Future<List<Profile>> fetchTaskMembers(String taskId) async {
    final data = await _client
        .from(AppConstants.taskMembersTable)
        .select('user_id')
        .eq('task_id', taskId);
    final userIds = (data as List).map((e) => e['user_id'] as String).toList();
    if (userIds.isEmpty) return [];
    final profiles = await _client
        .from(AppConstants.profilesTable)
        .select()
        .inFilter('id', userIds);
    return (profiles as List).map((e) => Profile.fromJson(e)).toList();
  }

  // ── Task Works ────────────────────────────────────

  Future<List<TaskWork>> fetchTaskWorks(String taskId) async {
    final data = await _client
        .from(AppConstants.taskWorksTable)
        .select()
        .eq('task_id', taskId)
        .order('created_at');
    return (data as List).map((e) => TaskWork.fromJson(e)).toList();
  }

  Future<TaskWork> addTaskWork(String taskId, String title) async {
    final data = await _client
        .from(AppConstants.taskWorksTable)
        .insert({'task_id': int.parse(taskId), 'title': title})
        .select()
        .single();
    return TaskWork.fromJson(data);
  }

  Future<void> toggleTaskWork(String workId, bool isDone) async {
    await _client
        .from(AppConstants.taskWorksTable)
        .update({'is_done': isDone})
        .eq('id', workId);
  }

  Future<void> deleteTaskWork(String workId) async {
    await _client.from(AppConstants.taskWorksTable).delete().eq('id', workId);
  }

  Future<void> renameTaskWork(String workId, String newTitle) async {
    await _client
        .from(AppConstants.taskWorksTable)
        .update({'title': newTitle})
        .eq('id', workId);
  }

  Future<void> addTaskMember(String taskId, String userId) async {
    await _client.from(AppConstants.taskMembersTable).upsert({
      'task_id': int.parse(taskId),
      'user_id': userId,
    });
  }

  Future<void> removeTaskMember(String taskId, String userId) async {
    await _client
        .from(AppConstants.taskMembersTable)
        .delete()
        .eq('task_id', taskId)
        .eq('user_id', userId);
  }

  Future<void> deleteTask(String taskId) async {
    await _client.from(AppConstants.tasksTable).delete().eq('id', taskId);
  }

  Future<void> updateTask(Task task) async {
    await _client
        .from(AppConstants.tasksTable)
        .update({
          'title': task.title,
          'description': task.description,
          'due_date': task.dueDate?.toIso8601String(),
          'time_of_day': task.timeOfDay,
        })
        .eq('id', task.id);
  }

  Future<Task> toggleTaskStatus(Task task) async {
    final newStatus = task.isCompleted ? 'pending' : 'completed';
    final data = await _client
        .from(AppConstants.tasksTable)
        .update({'status': newStatus})
        .eq('id', task.id)
        .select()
        .single();
    return Task.fromJson(data);
  }

  // ── Chat Rooms ────────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchChatRooms() async {
    final userId = currentUserId;
    if (userId == null) return [];

    // Get rooms the user is a member of
    final roomMemberships = await _client
        .from(AppConstants.roomMembersTable)
        .select('room_id')
        .eq('user_id', userId);

    final roomIds = (roomMemberships as List)
        .map((e) => e['room_id'] as String)
        .toList();
    if (roomIds.isEmpty) return [];

    final rooms = await _client
        .from(AppConstants.chatRoomsTable)
        .select()
        .inFilter('id', roomIds)
        .order('created_at', ascending: false);

    final result = <Map<String, dynamic>>[];

    for (final room in rooms) {
      final roomId = room['id'] as String;

      // Get members
      final membersData = await _client
          .from(AppConstants.roomMembersTable)
          .select('user_id')
          .eq('room_id', roomId);
      final memberIds = (membersData as List)
          .map((e) => e['user_id'] as String)
          .toList();

      final profiles = <Profile>[];
      for (final memberId in memberIds) {
        final profile = await getProfile(memberId);
        if (profile != null) profiles.add(profile);
      }

      // Get last message
      final lastMsgData = await _client
          .from(AppConstants.messagesTable)
          .select()
          .eq('room_id', roomId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      result.add({
        'room': room,
        'members': profiles,
        'lastMessage': lastMsgData != null
            ? Message.fromJson(lastMsgData)
            : null,
      });
    }

    return result;
  }

  Future<String> getOrCreateChatRoom(String otherUserId) async {
    final userId = currentUserId!;

    // Check for existing room
    final myRooms = await _client
        .from(AppConstants.roomMembersTable)
        .select('room_id')
        .eq('user_id', userId);
    final otherRooms = await _client
        .from(AppConstants.roomMembersTable)
        .select('room_id')
        .eq('user_id', otherUserId);

    final myRoomIds = (myRooms as List)
        .map((e) => e['room_id'] as String)
        .toSet();
    final otherRoomIds = (otherRooms as List)
        .map((e) => e['room_id'] as String)
        .toSet();
    final commonRooms = myRoomIds.intersection(otherRoomIds);

    if (commonRooms.isNotEmpty) return commonRooms.first;

    // Create new room
    final roomData = await _client
        .from(AppConstants.chatRoomsTable)
        .insert({})
        .select()
        .single();
    final roomId = roomData['id'] as String;

    await _client.from(AppConstants.roomMembersTable).insert([
      {'room_id': roomId, 'user_id': userId},
      {'room_id': roomId, 'user_id': otherUserId},
    ]);

    return roomId;
  }

  // ── Messages ──────────────────────────────────────

  Future<List<Message>> fetchMessages(String roomId) async {
    final data = await _client
        .from(AppConstants.messagesTable)
        .select()
        .eq('room_id', roomId)
        .order('created_at', ascending: true);
    return (data as List).map((e) => Message.fromJson(e)).toList();
  }

  Future<Message> sendMessage({
    required String roomId,
    required String content,
    String? imageUrl,
  }) async {
    final data = await _client
        .from(AppConstants.messagesTable)
        .insert({
          'room_id': roomId,
          'sender_id': currentUserId,
          'content': content,
          if (imageUrl != null) 'image_url': imageUrl,
        })
        .select()
        .single();
    return Message.fromJson(data);
  }

  RealtimeChannel subscribeToMessages(
    String roomId,
    void Function(Message) onMessage,
  ) {
    return _client
        .channel('messages:$roomId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: AppConstants.messagesTable,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (payload) {
            final msg = Message.fromJson(payload.newRecord);
            onMessage(msg);
          },
        )
        .subscribe();
  }

  // ── Storage ───────────────────────────────────────

  Future<String?> uploadAvatar(File file) async {
    final uid = currentUserId;
    if (uid == null) return null;
    final ext = file.path.split('.').last;
    final path = '$uid/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage.from('avatars').upload(path, file);
    return _client.storage.from('avatars').getPublicUrl(path);
  }

  Future<String?> uploadChatImage(File file) async {
    final uid = currentUserId;
    if (uid == null) return null;
    final ext = file.path.split('.').last;
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage.from('chat-images').upload(path, file);
    return _client.storage.from('chat-images').getPublicUrl(path);
  }
}
