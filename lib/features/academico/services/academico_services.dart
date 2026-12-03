import '../../aulas/models/aula.dart';
import '../models/avaliacao.dart';
import '../models/questao.dart';
import '../models/simulado.dart';

/// Contratos do módulo acadêmico. Há uma implementação local (dados em
/// memória) e uma que consome a clickDriveAPI; os ViewModels só conhecem
/// estes contratos. Falhas de regra ou de comunicação chegam como
/// `RegraAcademicaException`, com mensagem pronta para a tela.

/// RF18 - Banco de questões.
abstract interface class QuestaoService {
  Future<List<Questao>> listar();

  /// Cria (id 0) ou atualiza a questão e devolve a versão salva.
  Future<Questao> salvar({
    int id = 0,
    required String enunciado,
    required String categoria,
    required List<String> opcoes,
    required int indiceCorreta,
  });

  Future<void> remover(int id);
}

/// RF10/RF11 - Simulados.
abstract interface class SimuladoService {
  Future<Simulado> gerar(int alunoId);

  /// Corrige as respostas (`questaoId -> opcaoId`) e devolve o resultado.
  Future<Simulado> finalizar(
    int simuladoId,
    int alunoId,
    Map<int, int> respostas,
  );

  /// Simulados finalizados do aluno, do mais recente para o mais antigo.
  Future<List<Simulado>> historico(int alunoId);
}

/// Aula concluída junto com a avaliação, se já existir.
class AulaAvaliavel {
  const AulaAvaliavel(this.aula, this.avaliacao);

  final Aula aula;
  final Avaliacao? avaliacao;

  bool get avaliada => avaliacao != null;
}

/// RF09 - Avaliação das aulas concluídas.
abstract interface class AvaliacaoService {
  /// Aulas concluídas da sessão (aluno ou instrutor) com suas avaliações.
  Future<List<AulaAvaliavel>> aulasConcluidas(SessaoAulas sessao);

  Future<Avaliacao> avaliar({
    required SessaoAulas sessao,
    required int aulaId,
    required int nota,
    String comentario = '',
  });
}
