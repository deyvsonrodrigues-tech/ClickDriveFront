import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/aula.dart';
import '../services/aula_service.dart';
import '../services/regra_aula_exception.dart';

/// RF07 - Solicitação de agendamento de aula.
class SolicitarAulaViewModel extends ChangeNotifier with NotificacaoSegura {
  SolicitarAulaViewModel({
    required this._service,
    required this.sessao,
    required this.instrutorId,
    required this.inicio,
  });

  final AulaService _service;
  final SessaoAulas sessao;
  final int instrutorId;
  final DateTime inicio;

  InstrutorAgenda? _instrutor;
  bool _carregando = false;
  bool _enviando = false;
  String? _erro;

  InstrutorAgenda? get instrutor => _instrutor;
  bool get carregando => _carregando;
  bool get enviando => _enviando;
  String? get erro => _erro;

  /// Local de encontro e observações só existem nos dados locais; a API não
  /// possui esses campos.
  bool get pedeDetalhes => _service.registraDetalhesLocais;

  String get prazoCancelamento =>
      descreverAntecedencia(_service.antecedenciaCancelamento);

  static String? validarLocal(String? valor) =>
      valor == null || valor.trim().isEmpty
      ? 'Informe o local de encontro.'
      : null;

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notificar();
    try {
      _instrutor = await _service.instrutor(instrutorId);
    } on RegraAulaException catch (erro) {
      _erro = erro.mensagem;
    }
    _carregando = false;
    notificar();
  }

  /// Envia a solicitação. Retorna o id da aula criada, ou null em caso de erro.
  Future<int?> solicitar({
    required String local,
    String observacoes = '',
  }) async {
    if (_enviando) return null;
    _enviando = true;
    _erro = null;
    notificar();
    try {
      final instrutor = _instrutor ??= await _service.instrutor(instrutorId);
      final aula = await _service.solicitar(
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
      notificar();
      return null;
    }
  }
}
