import 'package:flutter/foundation.dart';

import '../models/aula.dart';
import '../services/aula_service_local.dart';

/// RF07 - Solicitação de agendamento de aula.
class SolicitarAulaViewModel extends ChangeNotifier {
  SolicitarAulaViewModel({
    required this._service,
    required this.sessao,
    required this.instrutorId,
    required this.inicio,
  });

  final AulaServiceLocal _service;
  final SessaoAulas sessao;
  final int instrutorId;
  final DateTime inicio;

  bool _enviando = false;
  String? _erro;

  InstrutorAgenda get instrutor => _service.instrutor(instrutorId);
  bool get enviando => _enviando;
  String? get erro => _erro;

  static String? validarLocal(String? valor) =>
      valor == null || valor.trim().isEmpty
      ? 'Informe o local de encontro.'
      : null;

  /// Envia a solicitação. Retorna o id da aula criada, ou null em caso de erro.
  int? solicitar({required String local, String observacoes = ''}) {
    if (_enviando) return null;
    _enviando = true;
    _erro = null;
    notifyListeners();
    try {
      final aula = _service.solicitar(
        sessao: sessao,
        instrutorId: instrutorId,
        inicio: inicio,
        categoriaVeiculo: instrutor.categoria,
        local: local,
        observacoes: observacoes,
      );
      return aula.id;
    } on RegraAulaException catch (erro) {
      _erro = erro.mensagem;
      _enviando = false;
      notifyListeners();
      return null;
    }
  }
}
