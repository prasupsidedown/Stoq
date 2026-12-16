import 'package:flutter/material.dart';

import 'LoginScreen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stoq',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: loginAccent,
        fontFamily: 'Instrument Sans',
      ),
      home: const LoginScreen(),
    );
  }
}
