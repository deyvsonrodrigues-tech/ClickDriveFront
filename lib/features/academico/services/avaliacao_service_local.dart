import '../../aulas/models/aula.dart';
import '../../aulas/services/aula_service_local.dart';
import '../models/avaliacao.dart';
import 'regra_academica_exception.dart';

/// Aula concluída junto com a avaliação, se já existir.
class AulaAvaliavel {
  const AulaAvaliavel(this.aula, this.avaliacao);

  final Aula aula;
  final Avaliacao? avaliacao;

  bool get avaliada => avaliacao != null;
}

/// RF09 - Avaliação das aulas concluídas, ligada às aulas do módulo de agenda.
class AvaliacaoServiceLocal {
  AvaliacaoServiceLocal({required this._aulas});

  static const tamanhoMaximoComentario = 500;

  final AulaServiceLocal _aulas;
  final List<Avaliacao> _avaliacoes = [];

  Avaliacao? avaliacaoDaAula(int aulaId) {
    for (final avaliacao in _avaliacoes) {
      if (avaliacao.aulaId == aulaId) return avaliacao;
    }
    return null;
  }

  /// Aulas concluídas da sessão (aluno ou instrutor) com suas avaliações.
  List<AulaAvaliavel> aulasConcluidas(SessaoAulas sessao) => [
    for (final aula in _aulas.listarAulas(sessao))
      if (aula.status == StatusAula.concluida)
        AulaAvaliavel(aula, avaliacaoDaAula(aula.id)),
  ];

  /// Média das notas recebidas pelo instrutor, ou null se não houver.
  double? mediaDoInstrutor(SessaoAulas sessao) {
    final notas = [
      for (final item in aulasConcluidas(sessao))
        if (item.avaliacao != null) item.avaliacao!.nota,
    ];
    if (notas.isEmpty) return null;
    return notas.reduce((a, b) => a + b) / notas.length;
  }

  Avaliacao avaliar({
    required SessaoAulas sessao,
    required int aulaId,
    required int nota,
    String comentario = '',
  }) {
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
    if (nota < 1 || nota > 5) {
      throw const RegraAcademicaException(
        'A nota da avaliação deve estar entre 1 e 5.',
      );
    }
    if (comentario.trim().length > tamanhoMaximoComentario) {
      throw const RegraAcademicaException(
        'Use até 500 caracteres no comentário.',
      );
    }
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
