import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/candidatura.dart';
import '../services/regra_usuario_exception.dart';
import '../services/usuario_services.dart';
import '../services/validacao_usuario.dart';

/// Filtros da lista do administrador. "Abertas" (pendentes e em análise) é o
/// padrão, como no UC04.
enum FiltroCandidaturas {
  abertas('Abertas'),
  pendentes('Pendentes'),
  emAnalise('Em análise'),
  aprovadas('Aprovadas'),
  reprovadas('Reprovadas'),
  todas('Todas');

  const FiltroCandidaturas(this.rotulo);

  final String rotulo;

  bool aceita(StatusCandidatura status) => switch (this) {
    abertas => status.aberta,
    pendentes => status == StatusCandidatura.pendente,
    emAnalise => status == StatusCandidatura.emAnalise,
    aprovadas => status == StatusCandidatura.aprovada,
    reprovadas => status == StatusCandidatura.reprovada,
    todas => true,
  };
}

/// RF16 - Validação de candidaturas pelo administrador.
class ValidacaoCandidaturasViewModel extends ChangeNotifier
    with NotificacaoSegura {
  ValidacaoCandidaturasViewModel(this._service);

  final CandidaturaService _service;

  List<Candidatura> _todas = const [];
  bool _carregando = false;
  String? _erro;
  String? _erroAcao;
  FiltroCandidaturas _filtro = FiltroCandidaturas.abertas;
  int? _processando;

  bool get carregando => _carregando;
  String? get erro => _erro;

  /// Erro da última ação (em análise, aprovar ou reprovar).
  String? get erroAcao => _erroAcao;
  FiltroCandidaturas get filtro => _filtro;

  /// Id da candidatura com ação em andamento.
  int? get processando => _processando;

  List<Candidatura> get candidaturas =>
      _todas.where((c) => _filtro.aceita(c.status)).toList();

  int quantidade(FiltroCandidaturas filtro) =>
      _todas.where((c) => filtro.aceita(c.status)).length;

  Candidatura? porId(int id) {
    for (final candidatura in _todas) {
      if (candidatura.id == id) return candidatura;
    }
    return null;
  }

  Uri enderecoDocumento(Candidatura candidatura) =>
      _service.enderecoDocumento(candidatura.documento);

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notificar();
    try {
      _todas = await _service.listarTodas();
    } catch (erro) {
      _erro = mensagemDoErroUsuario(
        erro,
        'Não foi possível carregar as candidaturas.',
      );
    }
    _carregando = false;
    notificar();
  }

  void filtrar(FiltroCandidaturas filtro) {
    _filtro = filtro;
    notificar();
  }

  void limparErroAcao() {
    _erroAcao = null;
    notificar();
  }

  Future<bool> colocarEmAnalise(Candidatura candidatura) {
    if (!candidatura.podeColocarEmAnalise) {
      return _recusar('Só candidaturas pendentes podem ir para análise.');
    }
    return _executar(
      candidatura,
      () => _service.colocarEmAnalise(candidatura.id),
    );
  }

  Future<bool> aprovar(Candidatura candidatura) {
    if (!candidatura.podeDecidir) {
      return _recusar('Esta candidatura já foi decidida.');
    }
    return _executar(candidatura, () => _service.aprovar(candidatura.id));
  }

  Future<bool> reprovar(Candidatura candidatura, String motivo) {
    if (!candidatura.podeDecidir) {
      return _recusar('Esta candidatura já foi decidida.');
    }
    final problema = ValidacaoUsuario.motivoReprovacao(motivo);
    if (problema != null) return _recusar(problema);
    return _executar(
      candidatura,
      () => _service.reprovar(candidatura.id, motivo),
    );
  }

  Future<bool> _recusar(String mensagem) async {
    _erroAcao = mensagem;
    notificar();
    return false;
  }

  Future<bool> _executar(
    Candidatura candidatura,
    Future<Candidatura> Function() acao,
  ) async {
    if (_processando != null) return false;
    _processando = candidatura.id;
    _erroAcao = null;
    notificar();
    try {
      final atualizada = await acao();
      _todas = [
        for (final item in _todas)
          if (item.id == atualizada.id) atualizada else item,
      ];
      return true;
    } catch (erro) {
      _erroAcao = mensagemDoErroUsuario(
        erro,
        'Não foi possível atualizar a candidatura.',
      );
      // A situação pode ter mudado no servidor (UC04, exceção II).
      await _recarregarSilenciosamente();
      return false;
    } finally {
      _processando = null;
      notificar();
    }
  }

  Future<void> _recarregarSilenciosamente() async {
    try {
      _todas = await _service.listarTodas();
    } catch (_) {
      // Mantém a lista atual; o erro da ação já está na tela.
    }
  }
}
