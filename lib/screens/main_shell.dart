import 'package:flutter/material.dart';
import 'package:mini_taskhub/screens/home_screen.dart';
import 'package:mini_taskhub/screens/messages_screen.dart';
import 'package:mini_taskhub/screens/schedule_screen.dart';
import 'package:mini_taskhub/screens/notification_screen.dart';
import 'package:mini_taskhub/screens/create_task_screen.dart';
import 'package:mini_taskhub/widgets/bottom_nav_bar.dart';
import 'package:mini_taskhub/services/supabase_service.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SupabaseService.instance.updateLastSeen();
    });
  }

  final _pages = const [
    HomeScreen(),
    MessagesScreen(),
    ScheduleScreen(),
    NotificationScreen(),
  ];

  void _onNavTap(int index) {
    setState(() => _currentIndex = index);
  }

  void _onAddPressed() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const CreateTaskScreen(),
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onNavTap,
        onAddPressed: _onAddPressed,
      ),
      // Profile FAB - accessible via avatar tap on home
    );
  }
}
