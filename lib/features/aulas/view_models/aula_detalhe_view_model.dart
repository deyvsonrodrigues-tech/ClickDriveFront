import 'package:flutter/foundation.dart';

import '../models/aula.dart';
import '../services/aula_service_local.dart';

/// Detalhes da aula: cancelamento (RF19) e aceite/recusa (RF13).
class AulaDetalheViewModel extends ChangeNotifier {
  AulaDetalheViewModel({
    required this._service,
    required this.sessao,
    required this.aulaId,
  });

  final AulaServiceLocal _service;
  final SessaoAulas sessao;
  final int aulaId;

  String? _erro;
  String? _feedback;
  bool _ocupado = false;

  bool get ehAluno => sessao.perfil == PerfilAulas.aluno;
  String? get erro => _erro;
  String? get feedback => _feedback;
  bool get ocupado => _ocupado;

  /// Aula atual, ou null se não pertencer a esta sessão.
  Aula? get aula {
    try {
      return _service.buscarAula(aulaId, sessao);
    } on RegraAulaException {
      return null;
    }
  }

  String get erroCarregamento {
    try {
      _service.buscarAula(aulaId, sessao);
      return '';
    } on RegraAulaException catch (erro) {
      return erro.mensagem;
    }
  }

  /// Motivo pelo qual o aluno não pode cancelar, ou null se pode.
  String? get impedimentoCancelamento {
    final atual = aula;
    return atual == null ? null : _service.impedimentoCancelamento(atual);
  }

  bool get podeCancelar => ehAluno && (aula?.status.ativa ?? false);
  bool get podeResponder => !ehAluno && aula?.status == StatusAula.solicitada;

  /// Marca a tela como ocupada enquanto um diálogo de confirmação está aberto.
  void definirOcupado(bool valor) {
    _ocupado = valor;
    notifyListeners();
  }

  void cancelar() => _executar(
    () => _service.cancelar(aulaId, sessao),
    'Aula cancelada. O horário voltou a ficar disponível.',
  );

  void responder({required bool aceitar, String motivo = ''}) => _executar(
    () => _service.responder(aulaId, sessao, aceitar: aceitar, motivo: motivo),
    aceitar
        ? 'Aula confirmada. O aluno já pode consultar a atualização.'
        : 'Solicitação recusada. A aula foi cancelada e o horário liberado.',
  );

  void _executar(VoidCallback acao, String feedback) {
    try {
      acao();
      _erro = null;
      _feedback = feedback;
    } on RegraAulaException catch (erro) {
      _erro = erro.mensagem;
      _feedback = null;
    }
    notifyListeners();
  }
}
