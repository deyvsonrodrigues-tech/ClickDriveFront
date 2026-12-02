import 'package:flutter/foundation.dart';

import '../../aulas/models/aula.dart';
import '../services/academico_services.dart';
import 'notificacao_segura.dart';

/// RF09 - Aulas concluídas: o aluno avalia, o instrutor consulta as notas.
class AvaliacoesViewModel extends ChangeNotifier with NotificacaoSegura {
  AvaliacoesViewModel({required this._service, required this.sessao});

  final AvaliacaoService _service;
  final SessaoAulas sessao;
  List<AulaAvaliavel> _itens = const [];
  bool _carregando = false;
  String? _erro;

  bool get ehAluno => sessao.perfil == PerfilAulas.aluno;
  String get titulo => ehAluno ? 'Avaliar aulas' : 'Avaliações recebidas';
  bool get carregando => _carregando;
  String? get erro => _erro;

  List<AulaAvaliavel> get pendentes =>
      _itens.where((item) => !item.avaliada).toList();
  List<AulaAvaliavel> get avaliadas =>
      _itens.where((item) => item.avaliada).toList();

  /// Média das notas recebidas, ou null se ainda não houver.
  double? get media {
    final notas = [for (final item in avaliadas) item.avaliacao!.nota];
    if (notas.isEmpty) return null;
    return notas.reduce((a, b) => a + b) / notas.length;
  }

  String get mediaTexto {
    final valor = media;
    return valor == null
        ? 'Sem avaliações'
        : valor.toStringAsFixed(1).replaceAll('.', ',');
  }

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notificar();
    try {
      _itens = await _service.aulasConcluidas(sessao);
    } catch (erro) {
      _erro = mensagemDoErro(erro, 'Não foi possível carregar as aulas.');
    }
    _carregando = false;
    notificar();
  }

  /// Recarrega a lista após uma avaliação.
  Future<void> atualizar() => carregar();
}
