import 'package:flutter/foundation.dart';

import '../models/simulado.dart';
import '../services/regra_academica_exception.dart';
import '../services/simulado_service_local.dart';

/// RF10/RF11 - Início de simulados e histórico de resultados do aluno.
class SimuladosViewModel extends ChangeNotifier {
  SimuladosViewModel({required this._service, required this.alunoId});

  final SimuladoServiceLocal _service;
  final int alunoId;
  String? _erro;

  String? get erro => _erro;
  List<Simulado> get historico => _service.historico(alunoId);
  int get aprovacoes => historico.where((s) => s.aprovado == true).length;

  /// Maior número de acertos já obtido, ou null sem histórico.
  int? get melhorNota {
    final notas = historico.map((s) => s.pontuacao ?? 0);
    return notas.isEmpty ? null : notas.reduce((a, b) => a > b ? a : b);
  }

  /// Sorteia um novo simulado, ou retorna null e expõe [erro].
  Simulado? iniciar() {
    try {
      final simulado = _service.gerar(alunoId);
      _erro = null;
      return simulado;
    } on RegraAcademicaException catch (erro) {
      _erro = erro.mensagem;
      return null;
    } finally {
      notifyListeners();
    }
  }

  /// Recarrega o histórico após voltar de um simulado.
  void atualizar() => notifyListeners();
}
