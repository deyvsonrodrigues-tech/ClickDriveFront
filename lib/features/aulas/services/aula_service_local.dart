import '../data/aulas_ficticias.dart';
import '../models/aula.dart';
import '../models/disponibilidade.dart';
import 'aula_service.dart';
import 'regra_aula_exception.dart';

export 'regra_aula_exception.dart';

/// Regras do módulo de aulas em memória (dados fictícios). Usado pelos testes
/// e pelo modo de demonstração por meio de `AulaServiceMemoria`.
class AulaServiceLocal {
  AulaServiceLocal({
    DateTime Function()? relogio,
    List<Aula>? aulas,
    List<Disponibilidade>? disponibilidades,
    List<InstrutorAgenda>? instrutores,
  }) : _relogio = relogio ?? DateTime.now,
       _aulas = List.of(
         aulas ?? AulasFicticias.aulas((relogio ?? DateTime.now)()),
       ),
       _disponibilidades = List.of(
         disponibilidades ?? AulasFicticias.disponibilidades(),
       ),
       _instrutores = List.of(instrutores ?? AulasFicticias.instrutores);

  static const duracaoAula = Duration(hours: 1);
  static const antecedenciaCancelamento = Duration(hours: 12);
  final DateTime Function() _relogio;
  final List<Aula> _aulas;
  final List<Disponibilidade> _disponibilidades;
  final List<InstrutorAgenda> _instrutores;

  DateTime get agora => _relogio();

  InstrutorAgenda instrutor(int id) => _instrutores.firstWhere(
    (item) => item.id == id && item.aprovado,
    orElse: () => throw const RegraAulaException('Instrutor indisponível.'),
  );

  List<Aula> listarAulas(SessaoAulas sessao) =>
      _aulas.where((aula) => _pertence(aula, sessao)).toList()..sort(
        (primeira, segunda) => segunda.inicio.compareTo(primeira.inicio),
      );

  bool _pertence(Aula aula, SessaoAulas sessao) =>
      sessao.perfil == PerfilAulas.aluno
      ? aula.alunoId == sessao.usuarioId
      : aula.instrutorId == sessao.usuarioId;

  Aula buscarAula(int id, SessaoAulas sessao) => _aulas.firstWhere(
    (aula) => aula.id == id && _pertence(aula, sessao),
    orElse: () =>
        throw const RegraAulaException('Aula não encontrada para este perfil.'),
  );

  List<Disponibilidade> listarDisponibilidades(int instrutorId) =>
      _disponibilidades
          .where((item) => item.instrutorId == instrutorId && item.ativo)
          .toList()
        ..sort((primeira, segunda) {
          final dia = primeira.diasSemana.compareTo(segunda.diasSemana);
          return dia == 0 ? primeira.horario.compareTo(segunda.horario) : dia;
        });

  List<DateTime> horariosLivres(
    int instrutorId,
    DateTime data,
    SessaoAulas sessao,
  ) {
    _exigirPerfil(sessao, PerfilAulas.aluno);
    instrutor(instrutorId);
    final horarios = <DateTime>{};
    for (final disponibilidade in listarDisponibilidades(instrutorId)) {
      if (disponibilidade.diasSemana != data.weekday) continue;
      for (
        var minuto = disponibilidade.horario;
        minuto + duracaoAula.inMinutes <= disponibilidade.horaFim;
        minuto += duracaoAula.inMinutes
      ) {
        final inicio = DateTime(data.year, data.month, data.day, 0, minuto);
        if (inicio.isAfter(agora) &&
            !_temConflito(inicio, instrutorId, sessao.usuarioId)) {
          horarios.add(inicio);
        }
      }
    }
    return horarios.toList()..sort();
  }

  bool _sobrepoe(DateTime primeiro, DateTime segundo) =>
      primeiro.isBefore(segundo.add(duracaoAula)) &&
      segundo.isBefore(primeiro.add(duracaoAula));

  bool _temConflito(
    DateTime inicio,
    int instrutorId,
    int alunoId, {
    int? ignorarId,
  }) => _aulas.any(
    (aula) =>
        aula.id != ignorarId &&
        aula.status.ativa &&
        (aula.instrutorId == instrutorId || aula.alunoId == alunoId) &&
        _sobrepoe(inicio, aula.inicio),
  );

  Aula solicitar({
    required SessaoAulas sessao,
    required int instrutorId,
    required DateTime inicio,
    required String categoriaVeiculo,
    required String local,
    String observacoes = '',
  }) {
    _exigirPerfil(sessao, PerfilAulas.aluno);
    final professor = instrutor(instrutorId);
    if (categoriaVeiculo != professor.categoria) {
      throw const RegraAulaException('Categoria incompatível com o instrutor.');
    }
    if (local.trim().isEmpty ||
        local.trim().length > 160 ||
        observacoes.trim().length > 300) {
      throw const RegraAulaException(
        'Informe um local válido e revise as observações.',
      );
    }
    if (!horariosLivres(instrutorId, inicio, sessao).contains(inicio)) {
      throw const RegraAulaException(
        'Este horário não está mais disponível. Escolha outro na agenda.',
      );
    }
    final aula = Aula(
      id:
          _aulas.fold(0, (maior, item) => item.id > maior ? item.id : maior) +
          1,
      inicio: inicio,
      categoriaVeiculo: categoriaVeiculo,
      alunoId: sessao.usuarioId,
      alunoNome: AulasFicticias.nomeAluno,
      instrutorId: professor.id,
      instrutorNome: professor.nome,
      valor: professor.valorHora,
      status: StatusAula.solicitada,
      local: local.trim(),
      observacoes: observacoes.trim(),
    );
    _aulas.add(aula);
    return aula;
  }

  String? impedimentoCancelamento(Aula aula) {
    if (!aula.status.ativa) {
      return 'Somente aulas solicitadas ou confirmadas podem ser canceladas.';
    }
    if (aula.inicio.difference(agora) < antecedenciaCancelamento) {
      return 'Cancelamento indisponível: é necessário ter pelo menos 12 horas de antecedência.';
    }
    return null;
  }

  void cancelar(int id, SessaoAulas sessao) {
    _exigirPerfil(sessao, PerfilAulas.aluno);
    final aula = buscarAula(id, sessao);
    final impedimento = impedimentoCancelamento(aula);
    if (impedimento != null) throw RegraAulaException(impedimento);
    _substituir(aula.comStatus(StatusAula.cancelada));
  }

  String? impedimentoConclusao(Aula aula) =>
      impedimentoConclusaoPadrao(aula, agora);

  /// Instrutor conclui a aula confirmada depois do horário de início.
  void concluir(int id, SessaoAulas sessao) {
    _exigirPerfil(sessao, PerfilAulas.instrutor);
    final aula = buscarAula(id, sessao);
    final impedimento = impedimentoConclusao(aula);
    if (impedimento != null) throw RegraAulaException(impedimento);
    _substituir(aula.comStatus(StatusAula.concluida));
  }

  void responder(
    int id,
    SessaoAulas sessao, {
    required bool aceitar,
    String motivo = '',
  }) {
    _exigirPerfil(sessao, PerfilAulas.instrutor);
    instrutor(sessao.usuarioId);
    final aula = buscarAula(id, sessao);
    if (aula.status != StatusAula.solicitada) {
      throw const RegraAulaException(
        'Esta solicitação não está mais pendente.',
      );
    }
    if (aceitar &&
        (!aula.inicio.isAfter(agora) ||
            _temConflito(
              aula.inicio,
              aula.instrutorId,
              aula.alunoId,
              ignorarId: aula.id,
            ))) {
      throw const RegraAulaException(
        'Não é possível aceitar: horário passado ou em conflito.',
      );
    }
    if (motivo.trim().length > 300) {
      throw const RegraAulaException(
        'Use até 300 caracteres na justificativa.',
      );
    }
    _substituir(
      aula.comStatus(
        aceitar ? StatusAula.confirmada : StatusAula.cancelada,
        motivoRecusa: aceitar ? '' : motivo.trim(),
      ),
    );
  }

  void _substituir(Aula aula) {
    _aulas[_aulas.indexWhere((item) => item.id == aula.id)] = aula;
  }

  void salvarDisponibilidade(SessaoAulas sessao, Disponibilidade nova) {
    _exigirPerfil(sessao, PerfilAulas.instrutor);
    instrutor(sessao.usuarioId);
    if (nova.instrutorId != sessao.usuarioId) {
      throw const RegraAulaException('Disponibilidade de outro instrutor.');
    }
    if (nova.diasSemana < 1 ||
        nova.diasSemana > 7 ||
        nova.horario < 0 ||
        nova.horaFim >= 24 * 60 ||
        nova.horaFim - nova.horario < duracaoAula.inMinutes) {
      throw const RegraAulaException(
        'Informe um intervalo de pelo menos 1 hora, com fim após o início.',
      );
    }
    final indice = _disponibilidades.indexWhere((item) => item.id == nova.id);
    if (nova.id != 0 &&
        (indice < 0 ||
            _disponibilidades[indice].instrutorId != sessao.usuarioId)) {
      throw const RegraAulaException('Disponibilidade não encontrada.');
    }
    if (indice >= 0) {
      _validarAlteracaoDisponibilidade(_disponibilidades[indice]);
    }
    if (listarDisponibilidades(sessao.usuarioId).any(
      (item) =>
          item.id != nova.id &&
          item.diasSemana == nova.diasSemana &&
          nova.horario < item.horaFim &&
          item.horario < nova.horaFim,
    )) {
      throw const RegraAulaException(
        'Já existe disponibilidade neste intervalo.',
      );
    }
    _validarAlteracaoDisponibilidade(nova);
    if (indice >= 0) {
      _disponibilidades[indice] = nova;
    } else {
      _disponibilidades.add(
        Disponibilidade(
          id:
              _disponibilidades.fold(
                0,
                (maior, item) => item.id > maior ? item.id : maior,
              ) +
              1,
          instrutorId: nova.instrutorId,
          diasSemana: nova.diasSemana,
          horario: nova.horario,
          horaFim: nova.horaFim,
          ativo: nova.ativo,
        ),
      );
    }
  }

  void removerDisponibilidade(int id, SessaoAulas sessao) {
    _exigirPerfil(sessao, PerfilAulas.instrutor);
    instrutor(sessao.usuarioId);
    final atual = listarDisponibilidades(sessao.usuarioId).firstWhere(
      (item) => item.id == id,
      orElse: () =>
          throw const RegraAulaException('Disponibilidade não encontrada.'),
    );
    _validarAlteracaoDisponibilidade(atual);
    _disponibilidades.removeWhere((item) => item.id == id);
  }

  void _validarAlteracaoDisponibilidade(Disponibilidade disponibilidade) {
    final conflito = _aulas.any((aula) {
      final minuto = aula.inicio.hour * 60 + aula.inicio.minute;
      return aula.instrutorId == disponibilidade.instrutorId &&
          aula.status.ativa &&
          aula.inicio.add(duracaoAula).isAfter(agora) &&
          aula.inicio.weekday == disponibilidade.diasSemana &&
          minuto < disponibilidade.horaFim &&
          disponibilidade.horario < minuto + duracaoAula.inMinutes;
    });
    if (conflito) {
      throw const RegraAulaException(
        'Este intervalo possui aula solicitada ou confirmada. Mantenha o horário ou resolva a solicitação primeiro.',
      );
    }
  }

  void _exigirPerfil(SessaoAulas sessao, PerfilAulas esperado) {
    if (sessao.perfil != esperado) {
      throw const RegraAulaException('Ação indisponível para este perfil.');
    }
  }
}
