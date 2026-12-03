import '../../models/questao.dart';
import '../../models/simulado.dart';
import '../academico_services.dart';
import 'academico_api_config.dart';
import 'cliente_api.dart';

/// RF10/RF11 - Simulados pela API (`/simulados`).
///
/// A API não guarda as respostas do aluno nem marca quando o simulado foi
/// finalizado (a data é a da geração). Por isso este serviço lembra, durante
/// a sessão, as respostas e os simulados finalizados aqui; os demais entram
/// no histórico quando têm pontuação.
class SimuladoServiceApi implements SimuladoService {
  SimuladoServiceApi(this._api);

  final ClienteApiAcademico _api;
  final Map<int, Map<int, int>> _respostas = {};

  @override
  Future<Simulado> gerar(int alunoId) async {
    final dynamic json;
    try {
      json = await _api.post(
        '/simulados/gerar/${AcademicoApiConfig.alunoId(alunoId)}',
      );
    } on ErroApi catch (erro) {
      if (erro.statusCode == 400) {
        throw const ErroApi(
          'O banco de questões ainda não tem questões para gerar um simulado.',
          statusCode: 400,
        );
      }
      rethrow;
    }
    final simulado = _simulado(json as Map<String, dynamic>, alunoId);
    if (simulado.questoes.isEmpty) {
      throw const ErroApi(
        'O banco de questões ainda não tem questões para gerar um simulado.',
      );
    }
    // Ainda não finalizado: a data só vale depois da correção.
    return Simulado(
      id: simulado.id,
      alunoId: alunoId,
      questoes: simulado.questoes,
    );
  }

  @override
  Future<Simulado> finalizar(
    int simuladoId,
    int alunoId,
    Map<int, int> respostas,
  ) async {
    final json = await _api.post('/simulados/finalizar', {
      'simuladoId': simuladoId,
      'respostas': [
        for (final MapEntry(key: questaoId, value: opcaoId)
            in respostas.entries)
          {'questaoId': questaoId, 'opcaoId': opcaoId},
      ],
    });
    _respostas[simuladoId] = Map.unmodifiable(respostas);
    final resultado = _simulado(json as Map<String, dynamic>, alunoId);
    return Simulado(
      id: resultado.id,
      alunoId: alunoId,
      questoes: resultado.questoes,
      respostas: _respostas[simuladoId]!,
      dataRealizacao: resultado.dataRealizacao ?? DateTime.now(),
      pontuacao: resultado.pontuacao ?? 0,
      aprovado: resultado.aprovado ?? false,
    );
  }

  @override
  Future<List<Simulado>> historico(int alunoId) async {
    final idApi = AcademicoApiConfig.alunoId(alunoId);
    final json = await _api.get('/simulados');
    return [
      for (final item in itensDaResposta(json))
        if ((item['alunoId'] as num?)?.toInt() == idApi)
          _simulado(item, alunoId),
    ].where(_finalizado).toList()..sort(
      (a, b) => (b.dataRealizacao ?? DateTime(0)).compareTo(
        a.dataRealizacao ?? DateTime(0),
      ),
    );
  }

  bool _finalizado(Simulado simulado) =>
      _respostas.containsKey(simulado.id) ||
      (simulado.pontuacao ?? 0) > 0 ||
      simulado.aprovado == true;

  Simulado _simulado(Map<String, dynamic> json, int alunoId) {
    final id = (json['id'] as num).toInt();
    final data = json['dataRealizacao'];
    return Simulado(
      id: id,
      alunoId: alunoId,
      questoes: [
        for (final questao in (json['questoes'] as List? ?? const []))
          Questao.fromJson(questao as Map<String, dynamic>),
      ],
      respostas: _respostas[id] ?? const {},
      dataRealizacao: data is String
          ? DateTime.tryParse(data) ?? DateTime.now()
          : DateTime.now(),
      pontuacao: (json['pontuacao'] as num?)?.toInt(),
      aprovado: json['aprovado'] as bool?,
    );
  }
}
