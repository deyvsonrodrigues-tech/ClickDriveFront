import '../data/questoes_ficticias.dart';
import '../models/questao.dart';
import 'regra_academica_exception.dart';

/// RF18 - Banco de questões em memória, compartilhado com os simulados.
class QuestaoServiceLocal {
  QuestaoServiceLocal({List<Questao>? questoes})
    : _questoes = List.of(questoes ?? QuestoesFicticias.questoes());

  static const minimoOpcoes = 4;
  static const maximoOpcoes = 5;

  final List<Questao> _questoes;

  List<Questao> listar() =>
      List.of(_questoes)
        ..sort((primeira, segunda) => primeira.id.compareTo(segunda.id));

  Questao buscar(int id) => _questoes.firstWhere(
    (questao) => questao.id == id,
    orElse: () =>
        throw const RegraAcademicaException('Questão não encontrada.'),
  );

  /// Cria (id 0) ou atualiza uma questão. Os ids das opções são gerados aqui.
  Questao salvar({
    int id = 0,
    required String enunciado,
    required String categoria,
    required List<String> opcoes,
    required int indiceCorreta,
  }) {
    final textos = opcoes.map((texto) => texto.trim()).toList();
    if (enunciado.trim().isEmpty) {
      throw const RegraAcademicaException('Informe o enunciado da questão.');
    }
    if (!categoriasQuestao.contains(categoria)) {
      throw const RegraAcademicaException('Escolha uma categoria válida.');
    }
    if (textos.length < minimoOpcoes || textos.length > maximoOpcoes) {
      throw const RegraAcademicaException(
        'A questão deve ter de 4 a 5 opções.',
      );
    }
    if (textos.any((texto) => texto.isEmpty)) {
      throw const RegraAcademicaException(
        'Preencha o texto de todas as opções.',
      );
    }
    if (textos.toSet().length != textos.length) {
      throw const RegraAcademicaException('As opções não podem se repetir.');
    }
    if (indiceCorreta < 0 || indiceCorreta >= textos.length) {
      throw const RegraAcademicaException(
        'Marque exatamente uma opção correta.',
      );
    }

    final indice = _questoes.indexWhere((questao) => questao.id == id);
    if (id != 0 && indice < 0) {
      throw const RegraAcademicaException('Questão não encontrada.');
    }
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

  void remover(int id) {
    buscar(id);
    _questoes.removeWhere((questao) => questao.id == id);
  }
}
