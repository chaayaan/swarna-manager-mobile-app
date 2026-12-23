import 'package:flutter/material.dart';

import 'core/config.dart';
import 'core/theme.dart';

void main() => runApp(const SwarnaApp());

class SwarnaApp extends StatelessWidget {
  const SwarnaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const Scaffold(body: Center(child: Text(AppConfig.appName))),
    );
  }
}
