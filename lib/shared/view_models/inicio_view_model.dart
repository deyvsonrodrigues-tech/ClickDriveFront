import 'package:flutter/foundation.dart';

import '../../features/aulas/data/aulas_ficticias.dart';
import '../../features/aulas/models/aula.dart';

/// Menu inicial: perfil demonstrativo escolhido (não é autenticação).
class InicioViewModel extends ChangeNotifier {
  PerfilAulas _perfil = PerfilAulas.aluno;

  PerfilAulas get perfil => _perfil;
  bool get ehAluno => _perfil == PerfilAulas.aluno;
  SessaoAulas get sessao =>
      ehAluno ? AulasFicticias.aluno : AulasFicticias.instrutor;
  String get saudacao =>
      ehAluno ? 'Olá, ${AulasFicticias.nomeAluno}' : 'Olá, Carlos Eduardo';

  void selecionarPerfil(PerfilAulas perfil) {
    _perfil = perfil;
    notifyListeners();
  }
}
