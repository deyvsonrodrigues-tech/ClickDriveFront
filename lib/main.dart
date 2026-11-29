import 'package:flutter/material.dart';

import 'core/tema.dart';
import 'shared/views/inicio_screen.dart';

void main() {
  runApp(const ClickDriveApp());
}

class ClickDriveApp extends StatelessWidget {
  const ClickDriveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ClickDrive',
      debugShowCheckedModeBanner: false,
      theme: AppTema.claro,
      darkTheme: AppTema.escuro,
      home: const InicioScreen(),
    );
  }
}
