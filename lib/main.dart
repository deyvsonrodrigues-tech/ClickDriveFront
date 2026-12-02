import 'package:flutter/material.dart';

import 'core/tema.dart';
import 'features/usuario/views/acesso_screen.dart';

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
      // Login primeiro (RF02); depois, o menu do usuário autenticado.
      home: const AcessoScreen(),
    );
  }
}
