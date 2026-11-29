import 'package:flutter/foundation.dart';

import '../models/questao.dart';
import '../models/simulado.dart';
import '../services/regra_academica_exception.dart';
import '../services/simulado_service_local.dart';

/// RF10 - Responder o simulado, uma questão por vez.
class RealizarSimuladoViewModel extends ChangeNotifier {
  RealizarSimuladoViewModel({required this._service, required this.simulado});

  final SimuladoServiceLocal _service;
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
  String? get erro => _erro;
  double get progresso => total == 0 ? 0 : respondidas / total;

  bool respondida(int indice) =>
      _respostas.containsKey(simulado.questoes[indice].id);

  void responder(int opcaoId) {
    _respostas[questaoAtual.id] = opcaoId;
    _erro = null;
    notifyListeners();
  }

  void irPara(int indice) {
    if (indice < 0 || indice >= total) return;
    _indice = indice;
    notifyListeners();
  }

  void proxima() => irPara(_indice + 1);
  void anterior() => irPara(_indice - 1);

  /// Corrige o simulado. Retorna o resultado, ou null e expõe [erro].
  Simulado? finalizar() {
    if (_finalizando) return null;
    _finalizando = true;
    try {
      return _service.finalizar(simulado.id, simulado.alunoId, _respostas);
    } on RegraAcademicaException catch (erro) {
      _erro = erro.mensagem;
      _finalizando = false;
      notifyListeners();
      return null;
    }
  }
}
