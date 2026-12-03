import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/aula.dart';
import '../services/aula_service.dart';
import '../services/regra_aula_exception.dart';

/// Período de filtro, com início e fim inclusivos (apenas a data importa).
class PeriodoAulas {
  const PeriodoAulas(this.inicio, this.fim);

  final DateTime inicio;
  final DateTime fim;
}

/// RF08 (aluno) e RF13 (instrutor) - lista de aulas com filtros.
class HistoricoAulasViewModel extends ChangeNotifier with NotificacaoSegura {
  HistoricoAulasViewModel({required this._service, required this.sessao})
    : _status = sessao.perfil == PerfilAulas.instrutor
          ? StatusAula.solicitada
          : null;

  final AulaService _service;
  final SessaoAulas sessao;
  StatusAula? _status;
  PeriodoAulas? _periodo;
  List<Aula> _todas = const [];
  bool _carregando = false;
  bool _carregou = false;
  String? _erro;

  bool get ehInstrutor => sessao.perfil == PerfilAulas.instrutor;
  String get titulo => ehInstrutor ? 'Solicitações de aula' : 'Minhas aulas';
  String get descricao => ehInstrutor
      ? 'Confira os dados antes de aceitar ou recusar.'
      : 'Acompanhe suas solicitações e seu histórico.';
  StatusAula? get status => _status;
  PeriodoAulas? get periodo => _periodo;
  DateTime get agora => _service.agora;
  bool get carregando => _carregando;

  /// Se a lista já foi lida ao menos uma vez com sucesso.
  bool get carregou => _carregou;
  String? get erro => _erro;

  List<Aula> get aulas => _todas.where((aula) {
    final data = DateTime(aula.inicio.year, aula.inicio.month, aula.inicio.day);
    final periodo = _periodo;
    return (_status == null || aula.status == _status) &&
        (periodo == null ||
            !data.isBefore(periodo.inicio) && !data.isAfter(periodo.fim));
  }).toList();

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notificar();
    try {
      _todas = await _service.listarAulas(sessao);
      _carregou = true;
    } on RegraAulaException catch (erro) {
      _erro = erro.mensagem;
    }
    _carregando = false;
    notificar();
  }

  void filtrarStatus(StatusAula? status) {
    _status = status;
    notificar();
  }

  void filtrarPeriodo(PeriodoAulas? periodo) {
    _periodo = periodo;
    notificar();
  }

  /// Recarrega a lista após voltar dos detalhes de uma aula.
  Future<void> atualizar() => carregar();
}
