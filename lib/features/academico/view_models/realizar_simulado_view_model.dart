import 'package:flutter/foundation.dart';

import '../models/questao.dart';
import '../models/simulado.dart';
import '../services/academico_services.dart';
import 'notificacao_segura.dart';

/// RF10 - Responder o simulado, uma questão por vez.
class RealizarSimuladoViewModel extends ChangeNotifier with NotificacaoSegura {
  RealizarSimuladoViewModel({required this._service, required this.simulado});

  final SimuladoService _service;
  final Simulado simulado;
  final Map<int, int> _respostas = {};
  int _indice = 0;
  String? _erro;
  bool _finalizando = false;

  int get indice => _indice;
  int get total => simulado.total;
  Questao get questaoAtual => simulado.questoes[_indice];
  int? get respostaAtual => _respostas[questaoAtual.id];
  bool get primeira => _indice == 0;
  bool get ultima => _indice == total - 1;
  int get respondidas => _respostas.length;
  int get pendentes => total - respondidas;
  bool get podeFinalizar => pendentes == 0 && !_finalizando;
  bool get iniciado => _respostas.isNotEmpty;
  bool get finalizando => _finalizando;
  String? get erro => _erro;
  double get progresso => total == 0 ? 0 : respondidas / total;

  bool respondida(int indice) =>
      _respostas.containsKey(simulado.questoes[indice].id);

  void responder(int opcaoId) {
    _respostas[questaoAtual.id] = opcaoId;
    _erro = null;
    notificar();
  }

  void irPara(int indice) {
    if (indice < 0 || indice >= total) return;
    _indice = indice;
    notificar();
  }

  void proxima() => irPara(_indice + 1);
  void anterior() => irPara(_indice - 1);

  /// Corrige o simulado. Retorna o resultado, ou null e expõe [erro].
  Future<Simulado?> finalizar() async {
    if (_finalizando) return null;
    _finalizando = true;
    _erro = null;
    notificar();
    try {
      return await _service.finalizar(
        simulado.id,
        simulado.alunoId,
        Map.of(_respostas),
      );
    } catch (erro) {
      _erro = mensagemDoErro(erro, 'Não foi possível finalizar o simulado.');
      _finalizando = false;
      notificar();
      return null;
    }
  }
}
