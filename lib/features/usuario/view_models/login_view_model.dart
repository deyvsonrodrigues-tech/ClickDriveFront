import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/usuario.dart';
import '../services/regra_usuario_exception.dart';
import '../services/usuario_services.dart';

/// RF02 - Tela de login.
class LoginViewModel extends ChangeNotifier with NotificacaoSegura {
  LoginViewModel(this._service);

  final AutenticacaoService _service;
  bool _enviando = false;
  String? _erro;

  bool get enviando => _enviando;
  String? get erro => _erro;

  /// Devolve o usuário autenticado ou `null` (com [erro] preenchido).
  Future<UsuarioSessao?> entrar({
    required String email,
    required String senha,
  }) async {
    if (_enviando) return null;
    _enviando = true;
    _erro = null;
    notificar();
    try {
      return await _service.entrar(email: email, senha: senha);
    } catch (erro) {
      _erro = mensagemDoErroUsuario(erro, 'Não foi possível entrar agora.');
      return null;
    } finally {
      _enviando = false;
      notificar();
    }
  }

  void limparErro() {
    if (_erro == null) return;
    _erro = null;
    notificar();
  }
}
