import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/usuario.dart';
import '../services/regra_usuario_exception.dart';
import '../services/usuario_services.dart';

/// RF01 - Tela de cadastro.
class CadastroViewModel extends ChangeNotifier with NotificacaoSegura {
  CadastroViewModel(this._service);

  final AutenticacaoService _service;
  bool _enviando = false;
  String? _erro;
  String? _categoria;
  DateTime? _dataNascimento;

  bool get enviando => _enviando;
  String? get erro => _erro;
  String? get categoria => _categoria;
  DateTime? get dataNascimento => _dataNascimento;

  void escolherCategoria(String? categoria) {
    _categoria = categoria;
    notificar();
  }

  void escolherDataNascimento(DateTime? data) {
    _dataNascimento = data;
    notificar();
  }

  Future<UsuarioSessao?> cadastrar({
    required String nome,
    required String email,
    required String senha,
    required String telefone,
    required String cpf,
    required String cidade,
  }) async {
    if (_enviando) return null;
    _enviando = true;
    _erro = null;
    notificar();
    try {
      return await _service.cadastrar(
        NovoCadastro(
          nome: nome,
          email: email,
          senha: senha,
          telefone: telefone,
          cpf: cpf,
          cidade: cidade,
          categoriaPretendida: _categoria ?? '',
          dataNascimento: _dataNascimento,
        ),
      );
    } catch (erro) {
      _erro = mensagemDoErroUsuario(
        erro,
        'Não foi possível concluir o cadastro.',
      );
      return null;
    } finally {
      _enviando = false;
      notificar();
    }
  }
}
