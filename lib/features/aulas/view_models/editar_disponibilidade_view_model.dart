import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/aula.dart';
import '../models/disponibilidade.dart';
import '../services/aula_service.dart';
import '../services/regra_aula_exception.dart';

/// RF12 - Cadastro e edição de um intervalo de disponibilidade.
class EditarDisponibilidadeViewModel extends ChangeNotifier
    with NotificacaoSegura {
  EditarDisponibilidadeViewModel({
    required this._service,
    required this.sessao,
    this.disponibilidade,
    this._categoria = '',
  }) : _dia = disponibilidade?.diasSemana ?? DateTime.monday;

  final AulaService _service;
  final SessaoAulas sessao;
  final Disponibilidade? disponibilidade;
  int _dia;
  String _categoria;
  String? _erro;
  bool _salvando = false;

  bool get editando => disponibilidade != null;
  String get titulo => editando ? 'Editar horário' : 'Adicionar horário';
  int get dia => _dia;
  String? get erro => _erro;
  bool get salvando => _salvando;
  String get categoria => _categoria;
  int get inicioInicial => disponibilidade?.horario ?? 8 * 60;
  int get fimInicial => disponibilidade?.horaFim ?? 12 * 60;

  /// Lê a categoria atendida, se ainda não foi informada pela tela anterior.
  Future<void> carregar() async {
    if (_categoria.isNotEmpty) return;
    try {
      _categoria = (await _service.instrutor(sessao.usuarioId)).categoria;
    } on RegraAulaException catch (erro) {
      _erro = erro.mensagem;
    }
    notificar();
  }

  void selecionarDia(int dia) {
    _dia = dia;
    notificar();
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
  Future<bool> salvar({required String inicio, required String fim}) async {
    if (_salvando) return false;
    _salvando = true;
    _erro = null;
    notificar();
    try {
      await _service.salvarDisponibilidade(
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
      return false;
    } finally {
      _salvando = false;
      notificar();
    }
  }
}
