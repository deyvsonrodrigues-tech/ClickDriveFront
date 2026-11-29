import 'package:flutter/foundation.dart';

import '../models/aula.dart';
import '../models/disponibilidade.dart';
import '../services/aula_service_local.dart';

/// RF12 - Cadastro e edição de um intervalo de disponibilidade.
class EditarDisponibilidadeViewModel extends ChangeNotifier {
  EditarDisponibilidadeViewModel({
    required this._service,
    required this.sessao,
    this.disponibilidade,
  }) : _dia = disponibilidade?.diasSemana ?? DateTime.monday;

  final AulaServiceLocal _service;
  final SessaoAulas sessao;
  final Disponibilidade? disponibilidade;
  int _dia;
  String? _erro;

  bool get editando => disponibilidade != null;
  String get titulo => editando ? 'Editar horário' : 'Adicionar horário';
  int get dia => _dia;
  String? get erro => _erro;
  String get categoria => _service.instrutor(sessao.usuarioId).categoria;
  int get inicioInicial => disponibilidade?.horario ?? 8 * 60;
  int get fimInicial => disponibilidade?.horaFim ?? 12 * 60;

  void selecionarDia(int dia) {
    _dia = dia;
    notifyListeners();
  }

  /// Converte "HH:mm" em minutos desde 00:00, ou null se inválido.
  static int? minutos(String? texto) {
    if (texto == null ||
        !RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(texto.trim())) {
      return null;
    }
    final partes = texto.trim().split(':');
    return int.parse(partes[0]) * 60 + int.parse(partes[1]);
  }

  static String? validarInicio(String? texto) =>
      minutos(texto) == null ? 'Informe um horário válido, como 08:00.' : null;

  static String? validarFim(String? texto, String? textoInicio) {
    final fim = minutos(texto);
    if (fim == null) return 'Informe um horário válido, como 12:00.';
    final inicio = minutos(textoInicio);
    if (inicio != null && fim - inicio < 60) {
      return 'O intervalo deve ter pelo menos 1 hora.';
    }
    return null;
  }

  /// Salva o intervalo. Retorna false e expõe [erro] se a regra impedir.
  bool salvar({required String inicio, required String fim}) {
    try {
      _service.salvarDisponibilidade(
        sessao,
        Disponibilidade(
          id: disponibilidade?.id ?? 0,
          instrutorId: sessao.usuarioId,
          diasSemana: _dia,
          horario: minutos(inicio)!,
          horaFim: minutos(fim)!,
        ),
      );
      return true;
    } on RegraAulaException catch (erro) {
      _erro = erro.mensagem;
      notifyListeners();
      return false;
    }
  }
}
