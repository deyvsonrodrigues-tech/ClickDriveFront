import '../../aulas/models/aula.dart';
import '../../aulas/services/aula_service_local.dart';
import '../models/avaliacao.dart';
import '../models/regras.dart';
import 'academico_services.dart';
import 'regra_academica_exception.dart';
import 'validacao.dart';

export 'academico_services.dart' show AulaAvaliavel;

/// RF09 - Avaliação das aulas concluídas, ligada às aulas do módulo de agenda.
class AvaliacaoServiceLocal implements AvaliacaoService {
  AvaliacaoServiceLocal({required this._aulas});

  static const tamanhoMaximoComentario =
      RegrasAvaliacao.tamanhoMaximoComentario;

  final AulaServiceLocal _aulas;
  final List<Avaliacao> _avaliacoes = [];

  Avaliacao? avaliacaoDaAula(int aulaId) {
    for (final avaliacao in _avaliacoes) {
      if (avaliacao.aulaId == aulaId) return avaliacao;
    }
    return null;
  }

  @override
  Future<List<AulaAvaliavel>> aulasConcluidas(SessaoAulas sessao) async => [
    for (final aula in _aulas.listarAulas(sessao))
      if (aula.status == StatusAula.concluida)
        AulaAvaliavel(aula, avaliacaoDaAula(aula.id)),
  ];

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
    final Aula aula;
    try {
      aula = _aulas.buscarAula(aulaId, sessao);
    } on RegraAulaException catch (erro) {
      throw RegraAcademicaException(erro.mensagem);
    }
    if (aula.status != StatusAula.concluida) {
      throw const RegraAcademicaException(
        'Só é possível avaliar aulas concluídas.',
      );
    }
    if (avaliacaoDaAula(aulaId) != null) {
      throw const RegraAcademicaException(
        'Esta aula já foi avaliada e não pode receber outra avaliação.',
      );
    }
    validarAvaliacao(nota: nota, comentario: comentario);
    final avaliacao = Avaliacao(
      id: _avaliacoes.length + 1,
      nota: nota,
      comentario: comentario.trim(),
      aulaId: aulaId,
    );
    _avaliacoes.add(avaliacao);
    return avaliacao;
  }
}
