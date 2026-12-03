import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/aula.dart';
import '../services/aula_service.dart';
import '../services/regra_aula_exception.dart';

/// Detalhes da aula: cancelamento (RF19), aceite/recusa (RF13) e conclusão.
class AulaDetalheViewModel extends ChangeNotifier with NotificacaoSegura {
  AulaDetalheViewModel({
    required this._service,
    required this.sessao,
    required this.aulaId,
  });

  final AulaService _service;
  final SessaoAulas sessao;
  final int aulaId;

  Aula? _aula;
  bool _carregando = false;
  String _erroCarregamento = '';
  String? _erro;
  String? _feedback;
  bool _ocupado = false;
  bool _processando = false;

  bool get ehAluno => sessao.perfil == PerfilAulas.aluno;
  bool get carregando => _carregando;
  String? get erro => _erro;
  String? get feedback => _feedback;
  bool get ocupado => _ocupado || _processando;

  /// Se uma ação (cancelar, responder, concluir) está sendo enviada.
  bool get processando => _processando;

  /// Aula atual, ou null se não foi carregada ou não pertence à sessão.
  Aula? get aula => _aula;
  String get erroCarregamento => _erroCarregamento;

  /// Local, observações e justificativa só existem nos dados locais.
  bool get registraDetalhes => _service.registraDetalhesLocais;

  String get prazoCancelamento =>
      descreverAntecedencia(_service.antecedenciaCancelamento);

  /// Motivo pelo qual o aluno não pode cancelar, ou null se pode.
  String? get impedimentoCancelamento {
    final atual = _aula;
    return atual == null ? null : _service.impedimentoCancelamento(atual);
  }

  /// Motivo pelo qual o instrutor não pode concluir, ou null se pode.
  String? get impedimentoConclusao {
    final atual = _aula;
    return atual == null ? null : _service.impedimentoConclusao(atual);
  }

  bool get podeCancelar => ehAluno && (_aula?.status.ativa ?? false);
  bool get podeResponder => !ehAluno && _aula?.status == StatusAula.solicitada;
  bool get podeConcluir => !ehAluno && _aula?.status == StatusAula.confirmada;

  Future<void> carregar() async {
    _carregando = true;
    notificar();
    try {
      _aula = await _service.buscarAula(aulaId, sessao);
      _erroCarregamento = '';
    } on RegraAulaException catch (erro) {
      _aula = null;
      _erroCarregamento = erro.mensagem;
    }
    _carregando = false;
    notificar();
  }

  /// Marca a tela como ocupada enquanto um diálogo de confirmação está aberto.
  void definirOcupado(bool valor) {
    _ocupado = valor;
    notificar();
  }

  Future<void> cancelar() => _executar(
    () => _service.cancelar(aulaId, sessao),
    'Aula cancelada. O horário voltou a ficar disponível.',
  );

  Future<void> responder({
    required bool aceitar,
    String motivo = '',
  }) => _executar(
    () => _service.responder(aulaId, sessao, aceitar: aceitar, motivo: motivo),
    aceitar
        ? 'Aula confirmada. O aluno já pode consultar a atualização.'
        : 'Solicitação recusada. A aula foi cancelada e o horário liberado.',
  );

  Future<void> concluir() => _executar(
    () => _service.concluir(aulaId, sessao),
    'Aula concluída. O aluno já pode avaliá-la.',
  );

  Future<void> _executar(Future<void> Function() acao, String feedback) async {
    _processando = true;
    notificar();
    try {
      await acao();
      _erro = null;
      _feedback = feedback;
    } on RegraAulaException catch (erro) {
      _erro = erro.mensagem;
      _feedback = null;
    }
    try {
      _aula = await _service.buscarAula(aulaId, sessao);
    } on RegraAulaException catch (erro) {
      _erro ??= erro.mensagem;
    }
    _processando = false;
    notificar();
  }
}
