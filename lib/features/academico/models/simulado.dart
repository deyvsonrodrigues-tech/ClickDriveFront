import 'questao.dart';

/// Espelha o `SimuladoResponseDTO` da API, com as respostas do aluno.
class Simulado {
  const Simulado({
    required this.id,
    required this.alunoId,
    required this.questoes,
    this.respostas = const {},
    this.dataRealizacao,
    this.pontuacao,
    this.aprovado,
  });

  final int id;
  final int alunoId;
  final List<Questao> questoes;

  /// Opção escolhida por questão: `questaoId -> opcaoId`.
  final Map<int, int> respostas;

  /// Preenchidos quando o simulado é finalizado.
  final DateTime? dataRealizacao;
  final int? pontuacao;
  final bool? aprovado;

  bool get finalizado => dataRealizacao != null;
  int get total => questoes.length;
  double get percentual => total == 0 ? 0 : (pontuacao ?? 0) / total;

  bool acertou(Questao questao) =>
      respostas[questao.id] == questao.opcaoCorreta.id;
}
