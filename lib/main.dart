import 'package:flutter/material.dart';

import 'core/app_info.dart';
import 'core/app_theme.dart';
import 'pages/splash_page.dart';
import 'services/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await settings.load();
  runApp(const TilawahApp());
}

class TilawahApp extends StatelessWidget {
  const TilawahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: AppInfo.name,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: settings.themeMode,
        home: const SplashPage(),
      ),
    );
  }
}
