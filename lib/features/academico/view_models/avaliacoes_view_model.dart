import 'package:flutter/foundation.dart';

import '../../aulas/models/aula.dart';
import '../services/avaliacao_service_local.dart';

/// RF09 - Aulas concluídas: o aluno avalia, o instrutor consulta as notas.
class AvaliacoesViewModel extends ChangeNotifier {
  AvaliacoesViewModel({required this._service, required this.sessao});

  final AvaliacaoServiceLocal _service;
  final SessaoAulas sessao;

  bool get ehAluno => sessao.perfil == PerfilAulas.aluno;
  String get titulo => ehAluno ? 'Avaliar aulas' : 'Avaliações recebidas';

  List<AulaAvaliavel> get _itens => _service.aulasConcluidas(sessao);
  List<AulaAvaliavel> get pendentes =>
      _itens.where((item) => !item.avaliada).toList();
  List<AulaAvaliavel> get avaliadas =>
      _itens.where((item) => item.avaliada).toList();

  double? get media => _service.mediaDoInstrutor(sessao);
  String get mediaTexto {
    final valor = media;
    return valor == null
        ? 'Sem avaliações'
        : valor.toStringAsFixed(1).replaceAll('.', ',');
  }

  /// Recarrega a lista após voltar da tela de avaliação.
  void atualizar() => notifyListeners();
}
