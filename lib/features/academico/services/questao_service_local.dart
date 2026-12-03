import '../data/questoes_ficticias.dart';
import '../models/questao.dart';
import '../models/regras.dart';
import 'academico_services.dart';
import 'regra_academica_exception.dart';
import 'validacao.dart';

/// RF18 - Banco de questões em memória, compartilhado com os simulados.
class QuestaoServiceLocal implements QuestaoService {
  QuestaoServiceLocal({List<Questao>? questoes})
    : _questoes = List.of(questoes ?? QuestoesFicticias.questoes());

  static const minimoOpcoes = RegrasQuestao.minimoOpcoes;
  static const maximoOpcoes = RegrasQuestao.maximoOpcoes;

  final List<Questao> _questoes;

  /// Leitura síncrona, usada pelo simulado local.
  List<Questao> get todas =>
      List.of(_questoes)
        ..sort((primeira, segunda) => primeira.id.compareTo(segunda.id));

  @override
  Future<List<Questao>> listar() async => todas;

  Questao buscar(int id) => _questoes.firstWhere(
    (questao) => questao.id == id,
    orElse: () =>
        throw const RegraAcademicaException('Questão não encontrada.'),
  );

  @override
  Future<Questao> salvar({
    int id = 0,
    required String enunciado,
    required String categoria,
    required List<String> opcoes,
    required int indiceCorreta,
  }) async {
    final indice = _questoes.indexWhere((questao) => questao.id == id);
    if (id != 0 && indice < 0) {
      throw const RegraAcademicaException('Questão não encontrada.');
    }
    final textos = validarQuestao(
      enunciado: enunciado,
      categoria: categoria,
      opcoes: opcoes,
      indiceCorreta: indiceCorreta,
      categoriaAtual: indice >= 0 ? _questoes[indice].categoria : null,
    );
    final novoId = id != 0
        ? id
        : _questoes.fold(0, (maior, q) => q.id > maior ? q.id : maior) + 1;
    final questao = Questao(
      id: novoId,
      enunciado: enunciado.trim(),
      categoria: categoria,
      opcoes: [
        for (var i = 0; i < textos.length; i++)
          Opcao(
            id: novoId * 10 + i + 1,
            texto: textos[i],
            correta: i == indiceCorreta,
          ),
      ],
    );
    if (indice >= 0) {
      _questoes[indice] = questao;
    } else {
      _questoes.add(questao);
    }
    return questao;
  }

  @override
  Future<void> remover(int id) async {
    buscar(id);
    _questoes.removeWhere((questao) => questao.id == id);
  }
}
