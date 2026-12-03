import 'package:flutter/foundation.dart';

import '../models/simulado.dart';
import '../services/academico_services.dart';
import 'notificacao_segura.dart';

/// RF10/RF11 - Início de simulados e histórico de resultados do aluno.
class SimuladosViewModel extends ChangeNotifier with NotificacaoSegura {
  SimuladosViewModel({required this._service, required this.alunoId});

  final SimuladoService _service;
  final int alunoId;
  List<Simulado> _historico = const [];
  bool _carregando = false;
  bool _iniciando = false;
  String? _erro;

  String? get erro => _erro;
  bool get carregando => _carregando;
  bool get iniciando => _iniciando;
  List<Simulado> get historico => _historico;
  int get aprovacoes => _historico.where((s) => s.aprovado == true).length;

  /// Maior número de acertos já obtido, ou null sem histórico.
  int? get melhorNota {
    final notas = _historico.map((s) => s.pontuacao ?? 0);
    return notas.isEmpty ? null : notas.reduce((a, b) => a > b ? a : b);
  }

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notificar();
    try {
      _historico = await _service.historico(alunoId);
    } catch (erro) {
      _erro = mensagemDoErro(erro, 'Não foi possível carregar os resultados.');
    }
    _carregando = false;
    notificar();
  }

  /// Sorteia um novo simulado, ou retorna null e expõe [erro].
  Future<Simulado?> iniciar() async {
    if (_iniciando) return null;
    _iniciando = true;
    _erro = null;
    notificar();
    try {
      return await _service.gerar(alunoId);
    } catch (erro) {
      _erro = mensagemDoErro(erro, 'Não foi possível iniciar o simulado.');
      return null;
    } finally {
      _iniciando = false;
      notificar();
    }
  }

  /// Recarrega o histórico após voltar de um simulado.
  Future<void> atualizar() => carregar();
}
