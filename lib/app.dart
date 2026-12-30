import 'package:flutter/material.dart';

import 'screens/auth/auth_gate.dart';
import 'theme/sharecart_theme.dart';

class ShareCartApp extends StatelessWidget {
  final GlobalKey<NavigatorState> appNavigatorKey;

  const ShareCartApp({super.key, required this.appNavigatorKey});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'Share Cart',
      debugShowCheckedModeBanner: false,
      theme: ShareCartTheme.light,
      darkTheme: ShareCartTheme.dark,
      themeMode: ThemeMode.system,
      home: const AuthGate(),
    );
  }
}
