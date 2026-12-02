import '../../models/questao.dart';
import '../academico_services.dart';
import '../validacao.dart';
import 'cliente_api.dart';

/// RF18 - Banco de questões pela API (`/questoes`).
class QuestaoServiceApi implements QuestaoService {
  QuestaoServiceApi(this._api);

  final ClienteApiAcademico _api;

  @override
  Future<List<Questao>> listar() async {
    final json = await _api.get('/questoes');
    return itensDaResposta(json).map(Questao.fromJson).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
  }

  @override
  Future<Questao> salvar({
    int id = 0,
    required String enunciado,
    required String categoria,
    required List<String> opcoes,
    required int indiceCorreta,
  }) async {
    // A API devolve erro 500 sem mensagem para dados inválidos, então as
    // regras são conferidas aqui antes de enviar.
    final textos = validarQuestao(
      enunciado: enunciado,
      categoria: categoria,
      opcoes: opcoes,
      indiceCorreta: indiceCorreta,
      categoriaAtual: categoria,
    );
    final corpo = {
      'enunciado': enunciado.trim(),
      'categoria': categoria,
      'opcoes': [
        for (var i = 0; i < textos.length; i++)
          {'texto': textos[i], 'correta': i == indiceCorreta},
      ],
    };
    final json = id == 0
        ? await _api.post('/questoes', corpo)
        : await _api.put('/questoes/$id', corpo);
    return Questao.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<void> remover(int id) async {
    try {
      await _api.delete('/questoes/$id');
    } on ErroApi catch (erro) {
      if ((erro.statusCode ?? 0) >= 500) {
        throw ErroApi(
          'A API não removeu a questão. Ela provavelmente já foi usada em '
          'simulados realizados.',
          statusCode: erro.statusCode,
        );
      }
      rethrow;
    }
  }
}
