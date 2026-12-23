import 'package:flutter/material.dart';

void main() => runApp(const SwarnaApp());

class SwarnaApp extends StatelessWidget {
  const SwarnaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Swarna Manager',
      home: Scaffold(body: Center(child: Text('Swarna Manager'))),
    );
  }
}
