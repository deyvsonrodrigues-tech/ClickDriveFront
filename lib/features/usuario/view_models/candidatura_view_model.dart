import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/candidatura.dart';
import '../models/usuario.dart';
import '../services/regra_usuario_exception.dart';
import '../services/usuario_services.dart';
import '../services/validacao_usuario.dart';

/// RF03 - Candidatura a instrutor: acompanhar a atual e enviar uma nova.
class CandidaturaViewModel extends ChangeNotifier with NotificacaoSegura {
  CandidaturaViewModel({required this._service, required this.usuario});

  final CandidaturaService _service;
  final UsuarioSessao usuario;

  List<Candidatura> _candidaturas = const [];
  bool _carregando = false;
  bool _enviando = false;
  String? _erroCarga;
  String? _erro;
  String? _categoria;
  DocumentoAnexo? _documento;

  List<Candidatura> get candidaturas => _candidaturas;
  bool get carregando => _carregando;
  bool get enviando => _enviando;
  String? get erroCarga => _erroCarga;
  String? get erro => _erro;
  String? get categoria => _categoria;
  DocumentoAnexo? get documento => _documento;

  /// Candidatura mais recente, se houver.
  Candidatura? get atual => _candidaturas.isEmpty ? null : _candidaturas.first;

  bool get jaEhInstrutor => usuario.tem(PerfilUsuario.instrutor);

  /// Candidatura que impede um novo envio (pendente, em análise ou aprovada).
  Candidatura? get bloqueio {
    for (final candidatura in _candidaturas) {
      if (candidatura.status.bloqueiaNova) return candidatura;
    }
    return null;
  }

  bool get podeEnviar => !jaEhInstrutor && bloqueio == null;

  Future<void> carregar() async {
    _carregando = true;
    _erroCarga = null;
    notificar();
    try {
      _candidaturas = await _service.doUsuario(usuario.id);
    } catch (erro) {
      _erroCarga = mensagemDoErroUsuario(
        erro,
        'Não foi possível consultar suas candidaturas.',
      );
    }
    _carregando = false;
    notificar();
  }

  void escolherCategoria(String? categoria) {
    _categoria = categoria;
    _erro = null;
    notificar();
  }

  /// Anexa o arquivo escolhido, conferindo formato e tamanho na hora.
  void anexar(DocumentoAnexo? documento) {
    if (documento == null) return;
    final problema = ValidacaoUsuario.documento(
      documento.nome,
      documento.tamanho,
    );
    _erro = problema;
    _documento = problema == null ? documento : null;
    notificar();
  }

  void removerDocumento() {
    _documento = null;
    notificar();
  }

  /// Envia a candidatura. Devolve `true` quando a API a registrou.
  Future<bool> enviar() async {
    if (_enviando || !podeEnviar) return false;
    final problema =
        ValidacaoUsuario.categoria(_categoria) ??
        ValidacaoUsuario.documento(_documento?.nome, _documento?.tamanho);
    if (problema != null) {
      _erro = problema;
      notificar();
      return false;
    }
    _enviando = true;
    _erro = null;
    notificar();
    try {
      final nova = await _service.enviar(
        usuario: usuario,
        categoriaPretendida: _categoria!,
        documento: _documento!,
      );
      _candidaturas = [nova, ..._candidaturas.where((c) => c.id != nova.id)];
      _documento = null;
      _categoria = null;
      return true;
    } catch (erro) {
      _erro = mensagemDoErroUsuario(
        erro,
        'Não foi possível enviar a candidatura.',
      );
      return false;
    } finally {
      _enviando = false;
      notificar();
    }
  }
}
