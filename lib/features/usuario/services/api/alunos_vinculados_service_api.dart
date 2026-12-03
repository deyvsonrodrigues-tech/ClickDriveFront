import '../../../academico/services/api/cliente_api.dart';
import '../../models/perfis.dart';
import '../usuario_services.dart';
import 'conversoes.dart';

/// RF14 - Alunos vinculados às aulas do instrutor.
///
/// A API não tem uma rota própria para isso, então o serviço junta as aulas
/// do instrutor (`GET /aulas/instrutor/{id}`, todas as páginas) e busca os
/// dados de cada aluno em `GET /alunos/{id}`. Só aparecem alunos que têm
/// aula com este instrutor (UC10: nada de dados não vinculados).
class AlunosVinculadosServiceApi implements AlunosVinculadosService {
  AlunosVinculadosServiceApi(
    this._api, {
    DateTime Function()? relogio,
    this.tamanhoPagina = 100,
  }) : _relogio = relogio ?? DateTime.now;

  final ClienteApiAcademico _api;
  final DateTime Function() _relogio;
  final int tamanhoPagina;

  /// Evita ler páginas sem fim se a API devolver metadados inconsistentes.
  static const _limitePaginas = 50;

  @override
  Future<List<AlunoVinculado>> listar(int instrutorId) async {
    final aulas = await _aulasDoInstrutor(instrutorId);
    final porAluno = <int, List<_AulaResumo>>{};
    for (final aula in aulas) {
      porAluno.putIfAbsent(aula.alunoId, () => []).add(aula);
    }
    final agora = _relogio();
    final alunos = await Future.wait([
      for (final MapEntry(key: alunoId, value: aulasDoAluno)
          in porAluno.entries)
        _montar(alunoId, aulasDoAluno, agora),
    ]);
    return alunos
      ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
  }

  Future<List<_AulaResumo>> _aulasDoInstrutor(int instrutorId) async {
    final aulas = <_AulaResumo>[];
    for (var numero = 0; numero < _limitePaginas; numero++) {
      final pagina = lerPagina(
        await _api.get(
          '/aulas/instrutor/$instrutorId',
          consulta: {'page': '$numero', 'size': '$tamanhoPagina'},
        ),
        _AulaResumo.fromJson,
      );
      aulas.addAll(pagina.itens.whereType<_AulaResumo>());
      if (!pagina.temProxima) break;
    }
    return aulas;
  }

  Future<AlunoVinculado> _montar(
    int alunoId,
    List<_AulaResumo> aulas,
    DateTime agora,
  ) async {
    final dados = await _dadosDoAluno(alunoId);
    final porStatus = <String, int>{};
    DateTime? proxima;
    DateTime? ultima;
    for (final aula in aulas) {
      porStatus[aula.status] = (porStatus[aula.status] ?? 0) + 1;
      final ativa = aula.status == 'SOLICITADA' || aula.status == 'CONFIRMADA';
      if (ativa && !aula.inicio.isBefore(agora)) {
        if (proxima == null || aula.inicio.isBefore(proxima)) {
          proxima = aula.inicio;
        }
      }
      if (aula.status == 'CONCLUIDA') {
        if (ultima == null || aula.inicio.isAfter(ultima)) ultima = aula.inicio;
      }
    }
    return AlunoVinculado(
      id: alunoId,
      nome: (dados?['nome'] as String?) ?? 'Aluno #$alunoId',
      email: dados?['email'] as String? ?? '',
      telefone: dados?['telefone'] as String? ?? '',
      cidade: dados?['cidade'] as String? ?? '',
      categoriaPretendida: dados?['categoriaPretendida'] as String? ?? '',
      aulasPorStatus: porStatus,
      proximaAula: proxima,
      ultimaAula: ultima,
    );
  }

  Future<Map<String, dynamic>?> _dadosDoAluno(int alunoId) async {
    try {
      return await _api.get('/alunos/$alunoId') as Map<String, dynamic>;
    } on ErroApi catch (erro) {
      // Sem conexão, a lista toda falha; aluno removido mostra só o id.
      if (erro.semConexao) rethrow;
      return null;
    }
  }
}

/// O que importa de uma aula (`AulaResponseDTO`) para montar a lista.
class _AulaResumo {
  const _AulaResumo(this.alunoId, this.inicio, this.status);

  static _AulaResumo? fromJson(Map<String, dynamic> json) {
    final alunoId = (json['alunoId'] as num?)?.toInt();
    final data = DateTime.tryParse(json['data'] as String? ?? '');
    if (alunoId == null || data == null) return null;
    final horario = (json['horario'] as String? ?? '00:00').split(':');
    return _AulaResumo(
      alunoId,
      DateTime(
        data.year,
        data.month,
        data.day,
        int.tryParse(horario[0]) ?? 0,
        horario.length > 1 ? int.tryParse(horario[1]) ?? 0 : 0,
      ),
      json['status'] as String? ?? '',
    );
  }

  final int alunoId;
  final DateTime inicio;
  final String status;
}
