import '../models/questao.dart';
import '../models/simulado.dart';
import '../services/simulado_service_local.dart';

/// Correção de uma questão para revisão no resultado.
class CorrecaoQuestao {
  const CorrecaoQuestao({
    required this.numero,
    required this.questao,
    required this.escolhida,
    required this.acertou,
  });

  final int numero;
  final Questao questao;
  final Opcao? escolhida;
  final bool acertou;

  Opcao get correta => questao.opcaoCorreta;
}

/// RF11 - Resultado do simulado. Não muda depois de finalizado, então não
/// precisa notificar a View.
class ResultadoSimuladoViewModel {
  const ResultadoSimuladoViewModel(this.simulado);

  final Simulado simulado;

  bool get aprovado => simulado.aprovado ?? false;
  int get acertos => simulado.pontuacao ?? 0;
  int get total => simulado.total;
  int get erros => total - acertos;
  DateTime? get data => simulado.dataRealizacao;
  double get fracao => simulado.percentual;
  String get mensagem => aprovado
      ? 'Você passou do mínimo de 70% '
            '(${SimuladoServiceLocal.acertosParaAprovar} de $total questões).'
      : 'Faltou pouco: são necessários '
            '${SimuladoServiceLocal.acertosParaAprovar} acertos de $total (70%).';
  String get situacao => aprovado ? 'Aprovado' : 'Reprovado';
  String get percentual => '${(simulado.percentual * 100).round()}%';
  String get regra =>
      'Mínimo para aprovação: ${SimuladoServiceLocal.acertosParaAprovar} de '
      '${SimuladoServiceLocal.questoesPorSimulado} questões (70%).';

  List<CorrecaoQuestao> get correcoes => [
    for (var i = 0; i < simulado.questoes.length; i++)
      CorrecaoQuestao(
        numero: i + 1,
        questao: simulado.questoes[i],
        escolhida: simulado.questoes[i].opcao(
          simulado.respostas[simulado.questoes[i].id],
        ),
        acertou: simulado.acertou(simulado.questoes[i]),
      ),
  ];
}
