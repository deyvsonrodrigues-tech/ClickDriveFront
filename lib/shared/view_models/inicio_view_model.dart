import 'package:flutter/foundation.dart';

import '../../features/aulas/data/aulas_ficticias.dart';
import '../../features/aulas/models/aula.dart';

/// Perfis do menu demonstrativo (não é autenticação).
enum PerfilMenu { aluno, instrutor, admin }

/// Menu inicial: perfil demonstrativo escolhido.
class InicioViewModel extends ChangeNotifier {
  PerfilMenu _perfil = PerfilMenu.aluno;

  PerfilMenu get perfil => _perfil;
  bool get ehAluno => _perfil == PerfilMenu.aluno;
  bool get ehInstrutor => _perfil == PerfilMenu.instrutor;
  bool get ehAdmin => _perfil == PerfilMenu.admin;

  /// Sessão usada pelas telas de aulas e avaliações (aluno ou instrutor).
  SessaoAulas get sessao =>
      ehInstrutor ? AulasFicticias.instrutor : AulasFicticias.aluno;

  String get saudacao => switch (_perfil) {
    PerfilMenu.aluno => 'Olá, ${AulasFicticias.nomeAluno}',
    PerfilMenu.instrutor => 'Olá, Carlos Eduardo',
    PerfilMenu.admin => 'Olá, Administrador',
  };

  void selecionarPerfil(PerfilMenu perfil) {
    _perfil = perfil;
    notifyListeners();
  }
}
