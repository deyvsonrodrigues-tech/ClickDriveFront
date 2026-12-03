import 'package:flutter/foundation.dart';

import '../models/aula.dart';
import '../services/aula_service_local.dart';

/// Período de filtro, com início e fim inclusivos (apenas a data importa).
class PeriodoAulas {
  const PeriodoAulas(this.inicio, this.fim);

  final DateTime inicio;
  final DateTime fim;
}

/// RF08 (aluno) e RF13 (instrutor) - lista de aulas com filtros.
class HistoricoAulasViewModel extends ChangeNotifier {
  HistoricoAulasViewModel({required this._service, required this.sessao})
    : _status = sessao.perfil == PerfilAulas.instrutor
          ? StatusAula.solicitada
          : null;

  final AulaServiceLocal _service;
  final SessaoAulas sessao;
  StatusAula? _status;
  PeriodoAulas? _periodo;

  bool get ehInstrutor => sessao.perfil == PerfilAulas.instrutor;
  String get titulo => ehInstrutor ? 'Solicitações de aula' : 'Minhas aulas';
  String get descricao => ehInstrutor
      ? 'Confira os dados antes de aceitar ou recusar.'
      : 'Acompanhe suas solicitações e seu histórico.';
  StatusAula? get status => _status;
  PeriodoAulas? get periodo => _periodo;
  DateTime get agora => _service.agora;

  List<Aula> get aulas => _service.listarAulas(sessao).where((aula) {
    final data = DateTime(aula.inicio.year, aula.inicio.month, aula.inicio.day);
    final periodo = _periodo;
    return (_status == null || aula.status == _status) &&
        (periodo == null ||
            !data.isBefore(periodo.inicio) && !data.isAfter(periodo.fim));
  }).toList();

  void filtrarStatus(StatusAula? status) {
    _status = status;
    notifyListeners();
  }

  void filtrarPeriodo(PeriodoAulas? periodo) {
    _periodo = periodo;
    notifyListeners();
  }

  /// Recarrega a lista após voltar dos detalhes de uma aula.
  void atualizar() => notifyListeners();
}
