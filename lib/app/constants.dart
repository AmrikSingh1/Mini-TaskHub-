class AppConstants {
  AppConstants._();

  static const String supabaseUrl = 'https://kllnrbubvhunhvzfeswz.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_iIXgPNzOXAkcRrQj63m38g_WFq7V2HE';

  /// Web Client ID
  static const String webClientId =
      '1018805393932-ldi73kv3jcdrg131a8dl7fsmd6bof3jh.apps.googleusercontent.com';

  /// iOS Client ID (or generic placeholder for now)
  static const String iosClientId =
      'YOUR_IOS_CLIENT_ID_HERE.apps.googleusercontent.com';

  // Table names
  static const String tasksTable = 'tasks';
  static const String profilesTable = 'profiles';
  static const String chatRoomsTable = 'chat_rooms';
  static const String roomMembersTable = 'room_members';
  static const String messagesTable = 'messages';
  static const String taskMembersTable = 'task_members';
  static const String taskWorksTable = 'task_works';
}
