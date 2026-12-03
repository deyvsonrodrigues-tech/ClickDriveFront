import '../../../aulas/models/aula.dart';
import '../../models/avaliacao.dart';
import '../academico_services.dart';
import '../regra_academica_exception.dart';
import '../validacao.dart';
import 'academico_api_config.dart';
import 'cliente_api.dart';

/// RF09 - Avaliações pela API (`/avaliacoes`).
///
/// A API só aceita avaliações de aulas que existem no banco dela, então as
/// aulas concluídas também são lidas da API (somente leitura):
/// - aluno: `GET /alunos/{id}/aulas/historico?status=CONCLUIDA`;
/// - instrutor: `GET /aulas/instrutor/{id}` e o nome de cada aluno em
///   `GET /alunos/{id}`.
class AvaliacaoServiceApi implements AvaliacaoService {
  AvaliacaoServiceApi(this._api);

  final ClienteApiAcademico _api;
  final Map<int, String> _nomesAlunos = {};

  static const _tamanhoPagina = '200';

  @override
  Future<List<AulaAvaliavel>> aulasConcluidas(SessaoAulas sessao) async {
    final aulas = sessao.perfil == PerfilAulas.aluno
        ? await _aulasDoAluno(AcademicoApiConfig.alunoId(sessao.usuarioId))
        : await _aulasDoInstrutor(
            AcademicoApiConfig.instrutorId(sessao.usuarioId),
          );
    if (aulas.isEmpty) return const [];

    final avaliacoes = {
      for (final json in itensDaResposta(await _api.get('/avaliacoes')))
        if (json['aulaId'] != null)
          (json['aulaId'] as num).toInt(): Avaliacao.fromJson(json),
    };
    return [for (final aula in aulas) AulaAvaliavel(aula, avaliacoes[aula.id])]
      ..sort((a, b) => b.aula.inicio.compareTo(a.aula.inicio));
  }

  Future<List<Aula>> _aulasDoAluno(int alunoId) async {
    final json = await _api.get(
      '/alunos/$alunoId/aulas/historico',
      consulta: {'status': 'CONCLUIDA', 'size': _tamanhoPagina},
    );
    return [
      for (final item in itensDaResposta(json))
        if (item['status'] == 'CONCLUIDA')
          _aula(
            item,
            alunoNome: item['alunoNome'] as String? ?? '',
            instrutorNome: item['instrutorNome'] as String? ?? 'Instrutor',
            valor: (item['valorPagamento'] as num?)?.toDouble() ?? 0,
          ),
    ];
  }

  Future<List<Aula>> _aulasDoInstrutor(int instrutorId) async {
    final json = await _api.get(
      '/aulas/instrutor/$instrutorId',
      consulta: {'size': _tamanhoPagina},
    );
    final concluidas = [
      for (final item in itensDaResposta(json))
        if (item['status'] == 'CONCLUIDA') item,
    ];
    return [
      for (final item in concluidas)
        _aula(
          item,
          alunoNome: await _nomeDoAluno((item['alunoId'] as num).toInt()),
          instrutorNome: '',
          valor: 0,
        ),
    ];
  }

  Future<String> _nomeDoAluno(int alunoId) async {
    final emCache = _nomesAlunos[alunoId];
    if (emCache != null) return emCache;
    try {
      final json = await _api.get('/alunos/$alunoId');
      final nome = (json as Map<String, dynamic>)['nome'] as String?;
      return _nomesAlunos[alunoId] = nome ?? 'Aluno #$alunoId';
    } on ErroApi catch (erro) {
      if (erro.semConexao) rethrow;
      return 'Aluno #$alunoId';
    }
  }

  Aula _aula(
    Map<String, dynamic> json, {
    required String alunoNome,
    required String instrutorNome,
    required double valor,
  }) {
    final data = DateTime.parse(json['data'] as String);
    final horario = (json['horario'] as String? ?? '00:00').split(':');
    return Aula(
      id: (json['id'] as num).toInt(),
      inicio: DateTime(
        data.year,
        data.month,
        data.day,
        int.parse(horario[0]),
        horario.length > 1 ? int.parse(horario[1]) : 0,
      ),
      categoriaVeiculo: json['categoriaVeiculo'] as String? ?? '',
      alunoId: (json['alunoId'] as num?)?.toInt() ?? 0,
      alunoNome: alunoNome,
      instrutorId: (json['instrutorId'] as num?)?.toInt() ?? 0,
      instrutorNome: instrutorNome,
      valor: valor,
      status: StatusAula.concluida,
      local: '',
    );
  }

  @override
  Future<Avaliacao> avaliar({
    required SessaoAulas sessao,
    required int aulaId,
    required int nota,
    String comentario = '',
  }) async {
    if (sessao.perfil != PerfilAulas.aluno) {
      throw const RegraAcademicaException(
        'Somente o aluno pode avaliar a aula.',
      );
    }
    validarAvaliacao(nota: nota, comentario: comentario);
    final json = await _api.post('/avaliacoes', {
      'nota': nota,
      'comentario': comentario.trim(),
      'aulaId': aulaId,
    });
    return Avaliacao.fromJson(json as Map<String, dynamic>);
  }
}
