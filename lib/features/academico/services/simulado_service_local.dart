import 'dart:math';

import '../models/regras.dart';
import '../models/simulado.dart';
import 'academico_services.dart';
import 'questao_service_local.dart';
import 'regra_academica_exception.dart';

/// RF10 e RF11 - Geração, correção e histórico de simulados.
///
/// Segue as regras da API: 5 questões sorteadas e aprovação com pelo menos
/// 4 acertos (70% arredondado para cima).
class SimuladoServiceLocal implements SimuladoService {
  SimuladoServiceLocal({
    required this._questoes,
    Random? sorteio,
    DateTime Function()? relogio,
  }) : _sorteio = sorteio ?? Random(),
       _relogio = relogio ?? DateTime.now;

  static const questoesPorSimulado = RegrasSimulado.questoesPorSimulado;
  static const acertosParaAprovar = RegrasSimulado.acertosParaAprovar;

  final QuestaoServiceLocal _questoes;
  final Random _sorteio;
  final DateTime Function() _relogio;
  final List<Simulado> _simulados = [];

  /// Sorteia as questões. A prova guarda uma cópia, então edições no banco
  /// não afetam um simulado já iniciado.
  @override
  Future<Simulado> gerar(int alunoId) async {
    final banco = _questoes.todas;
    if (banco.length < questoesPorSimulado) {
      throw const RegraAcademicaException(
        'O banco de questões ainda não tem questões suficientes para um simulado.',
      );
    }
    banco.shuffle(_sorteio);
    final simulado = Simulado(
      id: _simulados.length + 1,
      alunoId: alunoId,
      questoes: banco.take(questoesPorSimulado).toList(),
    );
    _simulados.add(simulado);
    return simulado;
  }

  /// Corrige as respostas (`questaoId -> opcaoId`) e registra o resultado.
  @override
  Future<Simulado> finalizar(
    int simuladoId,
    int alunoId,
    Map<int, int> respostas,
  ) async {
    final simulado = buscar(simuladoId, alunoId);
    if (simulado.finalizado) {
      throw const RegraAcademicaException('Este simulado já foi finalizado.');
    }
    final pendentes = simulado.questoes
        .where((questao) => questao.opcao(respostas[questao.id]) == null)
        .length;
    if (pendentes > 0) {
      throw RegraAcademicaException(
        'Responda todas as questões antes de finalizar ($pendentes pendente(s)).',
      );
    }
    final acertos = simulado.questoes
        .where((questao) => respostas[questao.id] == questao.opcaoCorreta.id)
        .length;
    final finalizado = Simulado(
      id: simulado.id,
      alunoId: alunoId,
      questoes: simulado.questoes,
      respostas: Map.unmodifiable(respostas),
      dataRealizacao: _relogio(),
      pontuacao: acertos,
      aprovado: acertos >= acertosParaAprovar,
    );
    _simulados[_simulados.indexOf(simulado)] = finalizado;
    return finalizado;
  }

  Simulado buscar(int simuladoId, int alunoId) => _simulados.firstWhere(
    (simulado) => simulado.id == simuladoId && simulado.alunoId == alunoId,
    orElse: () =>
        throw const RegraAcademicaException('Simulado não encontrado.'),
  );

  /// Simulados finalizados do aluno, do mais recente para o mais antigo.
  @override
  Future<List<Simulado>> historico(int alunoId) async =>
      _simulados
          .where(
            (simulado) => simulado.alunoId == alunoId && simulado.finalizado,
          )
          .toList()
        ..sort(
          (primeiro, segundo) =>
              segundo.dataRealizacao!.compareTo(primeiro.dataRealizacao!),
        );
}
