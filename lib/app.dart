import 'package:flutter/material.dart';

import 'ui/theme/app_theme.dart';
import 'ui/pages/auth_gate.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.home});
  final Widget? home;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Rukun • Kepanitiaan',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: home ?? const AuthGate(),
  );
}
