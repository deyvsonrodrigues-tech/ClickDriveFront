import 'package:flutter/foundation.dart';

import '../models/aula.dart';
import '../services/aula_service_local.dart';

/// Dia exibido no seletor da semana da agenda.
class DiaAgenda {
  const DiaAgenda({
    required this.data,
    required this.selecionado,
    required this.habilitado,
  });

  final DateTime data;
  final bool selecionado;
  final bool habilitado;
}

/// RF06 - Agenda do instrutor vista pelo aluno.
class AgendaInstrutorViewModel extends ChangeNotifier {
  AgendaInstrutorViewModel({
    required AulaServiceLocal service,
    required this.sessao,
    required this.instrutorId,
  }) : _service = service,
       _data = _diaSemHora(service.agora.add(const Duration(days: 1)));

  final AulaServiceLocal _service;
  final SessaoAulas sessao;
  final int instrutorId;
  DateTime _data;

  static DateTime _diaSemHora(DateTime data) =>
      DateTime(data.year, data.month, data.day);

  bool get perfilPermitido => sessao.perfil == PerfilAulas.aluno;
  InstrutorAgenda get instrutor => _service.instrutor(instrutorId);
  DateTime get data => _data;
  DateTime get hoje => _diaSemHora(_service.agora);

  List<DateTime> get horariosLivres =>
      _service.horariosLivres(instrutorId, _data, sessao);

  /// Os 7 dias da semana da data selecionada (segunda a domingo).
  List<DiaAgenda> get semana {
    final inicioSemana = _data.subtract(Duration(days: _data.weekday - 1));
    return [
      for (var indice = 0; indice < 7; indice++)
        DiaAgenda(
          data: inicioSemana.add(Duration(days: indice)),
          selecionado: _data.weekday == indice + 1,
          habilitado: !inicioSemana.add(Duration(days: indice)).isBefore(hoje),
        ),
    ];
  }

  void selecionarData(DateTime data) {
    _data = _diaSemHora(data);
    notifyListeners();
  }

  /// Recalcula os horários após voltar de outra tela.
  void atualizar() => notifyListeners();
}
