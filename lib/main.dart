import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mini_taskhub/app/constants.dart';
import 'package:mini_taskhub/app/theme.dart';
import 'package:mini_taskhub/providers/auth_provider.dart';
import 'package:mini_taskhub/providers/task_provider.dart';
import 'package:mini_taskhub/providers/message_provider.dart';
import 'package:mini_taskhub/screens/boot_splash_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    anonKey: AppConstants.supabaseAnonKey,
  );

  runApp(const MiniTaskHub());
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MiniTaskHub extends StatelessWidget {
  const MiniTaskHub({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(create: (_) => MessageProvider()),
      ],
      child: ScreenUtilInit(
        designSize: const Size(428, 926),
        minTextAdapt: true,
        splitScreenMode: true,
          builder: (context, child) => ValueListenableBuilder<bool>(
            valueListenable: AppColors.isLightMode,
            builder: (context, isLight, _) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: MaterialApp(
                navigatorKey: navigatorKey,
                title: 'Mini TaskHub',
                debugShowCheckedModeBanner: false,
                theme: isLight ? ThemeData.light() : AppTheme.darkTheme,
                home: const BootSplashScreen(),
              ),
            ),
          ),
      ),
    );
  }

}
