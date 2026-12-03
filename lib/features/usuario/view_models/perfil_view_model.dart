import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/perfis.dart';
import '../models/usuario.dart';
import '../services/regra_usuario_exception.dart';
import '../services/usuario_services.dart';
import '../services/validacao_usuario.dart';

/// RF15 - Perfil do aluno (contato + dados de aluno) ou do instrutor
/// (contato + dados profissionais).
class PerfilViewModel extends ChangeNotifier with NotificacaoSegura {
  PerfilViewModel({
    required this._service,
    required this._usuario,
    required this.perfil,
  });

  final PerfilService _service;

  /// [PerfilUsuario.aluno] ou [PerfilUsuario.instrutor].
  final PerfilUsuario perfil;

  UsuarioSessao _usuario;
  DadosAluno? _aluno;
  PerfilProfissional? _profissional;
  bool _carregando = false;
  bool _salvando = false;
  String? _erroCarga;
  String? _erro;
  String? _categoria;
  DateTime? _dataNascimento;

  bool get ehInstrutor => perfil == PerfilUsuario.instrutor;
  UsuarioSessao get usuario => _usuario;
  DadosAluno? get aluno => _aluno;
  PerfilProfissional? get profissional => _profissional;
  bool get carregando => _carregando;
  bool get salvando => _salvando;
  String? get erroCarga => _erroCarga;
  String? get erro => _erro;
  String? get categoria => _categoria;
  DateTime? get dataNascimento => _dataNascimento;
  bool get carregado => ehInstrutor ? _profissional != null : _aluno != null;

  Future<void> carregar() async {
    _carregando = true;
    _erroCarga = null;
    notificar();
    try {
      _usuario = await _service.buscarUsuario(_usuario.id);
      if (ehInstrutor) {
        _profissional = await _service.buscarProfissional(_usuario.id);
        _categoria = _categoriaValida(_profissional!.categoria);
      } else {
        _aluno = await _service.buscarAluno(_usuario.id);
        _categoria = _categoriaValida(_aluno!.categoriaPretendida);
        _dataNascimento = _aluno!.dataNascimento;
      }
    } catch (erro) {
      _erroCarga = mensagemDoErroUsuario(
        erro,
        'Não foi possível carregar o perfil.',
      );
    }
    _carregando = false;
    notificar();
  }

  static String? _categoriaValida(String categoria) =>
      categoriasCnh.contains(categoria) ? categoria : null;

  void escolherCategoria(String? categoria) {
    _categoria = categoria;
    notificar();
  }

  void escolherDataNascimento(DateTime? data) {
    _dataNascimento = data;
    notificar();
  }

  /// Salva só o que mudou. Devolve `true` em caso de sucesso.
  ///
  /// Para o aluno, use [cpf] e [cidade]; para o instrutor,
  /// [credenciamentoDetran] e [valorHora] (texto como digitado).
  Future<bool> salvar({
    required String nome,
    required String email,
    required String telefone,
    String cpf = '',
    String cidade = '',
    String credenciamentoDetran = '',
    String valorHora = '',
  }) async {
    if (_salvando || !carregado) return false;
    _salvando = true;
    _erro = null;
    notificar();
    try {
      if (_contatoMudou(nome, email, telefone)) {
        _usuario = await _service.atualizarUsuario(
          _usuario.id,
          nome: nome,
          email: email,
          telefone: telefone,
        );
      }
      if (ehInstrutor) {
        await _salvarProfissional(credenciamentoDetran, valorHora);
      } else {
        await _salvarAluno(cpf, cidade);
      }
      return true;
    } catch (erro) {
      _erro = mensagemDoErroUsuario(erro, 'Não foi possível salvar o perfil.');
      return false;
    } finally {
      _salvando = false;
      notificar();
    }
  }

  bool _contatoMudou(String nome, String email, String telefone) =>
      nome.trim() != _usuario.nome ||
      email.trim() != _usuario.email ||
      ValidacaoUsuario.apenasDigitos(telefone) !=
          ValidacaoUsuario.apenasDigitos(_usuario.telefone);

  Future<void> _salvarAluno(String cpf, String cidade) async {
    final atual = _aluno!;
    final mudou =
        ValidacaoUsuario.apenasDigitos(cpf) !=
            ValidacaoUsuario.apenasDigitos(atual.cpf) ||
        cidade.trim() != atual.cidade ||
        _categoria != atual.categoriaPretendida ||
        _dataNascimento != atual.dataNascimento;
    if (!mudou) return;
    _aluno = await _service.atualizarAluno(
      atual.usuarioId,
      cpf: cpf,
      dataNascimento: _dataNascimento,
      cidade: cidade,
      categoriaPretendida: _categoria ?? '',
    );
  }

  Future<void> _salvarProfissional(String credenciamento, String valor) async {
    final atual = _profissional!;
    final erroValor = ValidacaoUsuario.valorHora(valor);
    if (erroValor != null) throw RegraUsuarioException(erroValor);
    final valorHora = ValidacaoUsuario.lerValor(valor)!;
    final mudou =
        credenciamento.trim() != atual.credenciamentoDetran ||
        _categoria != atual.categoria ||
        valorHora != atual.valorHora;
    if (!mudou) return;
    _profissional = await _service.atualizarProfissional(
      atual.instrutorId,
      credenciamentoDetran: credenciamento,
      categoria: _categoria ?? '',
      valorHora: valorHora,
    );
  }
}
