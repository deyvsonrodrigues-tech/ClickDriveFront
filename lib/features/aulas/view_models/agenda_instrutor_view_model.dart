import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/aula.dart';
import '../services/aula_service.dart';
import '../services/regra_aula_exception.dart';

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
class AgendaInstrutorViewModel extends ChangeNotifier with NotificacaoSegura {
  AgendaInstrutorViewModel({
    required AulaService service,
    required this.sessao,
    required this.instrutorId,
  }) : _service = service,
       _data = _diaSemHora(service.agora.add(const Duration(days: 1)));

  final AulaService _service;
  final SessaoAulas sessao;
  final int instrutorId;
  DateTime _data;
  InstrutorAgenda? _instrutor;
  List<DateTime> _horariosLivres = const [];
  bool _carregando = false;
  String? _erro;
  int _consulta = 0;

  static DateTime _diaSemHora(DateTime data) =>
      DateTime(data.year, data.month, data.day);

  bool get perfilPermitido => sessao.perfil == PerfilAulas.aluno;
  InstrutorAgenda? get instrutor => _instrutor;
  DateTime get data => _data;
  DateTime get hoje => _diaSemHora(_service.agora);
  bool get carregando => _carregando;
  String? get erro => _erro;
  List<DateTime> get horariosLivres => _horariosLivres;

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

  /// Carrega o instrutor e os horários livres da data selecionada.
  Future<void> carregar() async {
    if (!perfilPermitido) return;
    final consulta = ++_consulta;
    _carregando = true;
    _erro = null;
    notificar();
    try {
      final instrutor = await _service.instrutor(instrutorId);
      final horarios = await _service.horariosLivres(
        instrutorId,
        _data,
        sessao,
      );
      if (consulta != _consulta) return;
      _instrutor = instrutor;
      _horariosLivres = horarios;
    } on RegraAulaException catch (erro) {
      if (consulta != _consulta) return;
      _erro = erro.mensagem;
      _horariosLivres = const [];
    }
    _carregando = false;
    notificar();
  }

  Future<void> selecionarData(DateTime data) {
    _data = _diaSemHora(data);
    return carregar();
  }

  /// Recalcula os horários após voltar de outra tela.
  Future<void> atualizar() => carregar();
}
