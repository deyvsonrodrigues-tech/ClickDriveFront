import 'package:flutter/foundation.dart';

import '../models/usuario.dart';

/// Usuário autenticado no aplicativo (RF02).
///
/// A sessão fica só na memória: sair ou fechar o aplicativo a descarta.
class SessaoViewModel extends ChangeNotifier {
  UsuarioSessao? _usuario;

  UsuarioSessao? get usuario => _usuario;
  bool get autenticado => _usuario != null;

  void iniciar(UsuarioSessao usuario) {
    _usuario = usuario;
    notifyListeners();
  }

  /// Dados de contato alterados no perfil (nome, e-mail, telefone).
  void atualizar(UsuarioSessao usuario) {
    if (_usuario?.id != usuario.id) return;
    _usuario = usuario;
    notifyListeners();
  }

  void sair() {
    _usuario = null;
    notifyListeners();
  }
}
