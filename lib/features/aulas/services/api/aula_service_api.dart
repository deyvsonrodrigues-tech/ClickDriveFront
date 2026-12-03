import '../../../academico/services/api/cliente_api.dart';
import '../../models/aula.dart';
import '../../models/disponibilidade.dart';
import '../aula_service.dart';
import '../regra_aula_exception.dart';

/// Aulas e agenda (Dev 2) pela clickDriveAPI.
///
/// Endpoints usados (conferidos na API, revisão 594089c):
/// - leitura de aulas: `GET /aulas/aluno/{id}`, `GET /aulas/instrutor/{id}`,
///   `GET /alunos/{alunoId}/aulas/{aulaId}` e `GET /aulas/{id}`;
/// - RF07: `POST /alunos/{alunoId}/aulas`;
/// - RF19: `PATCH /alunos/{alunoId}/aulas/{aulaId}/cancelar`;
/// - RF13: `PATCH /aulas/{id}/confirmar` e `PATCH /aulas/{id}/cancelar`;
/// - conclusão: `PATCH /aulas/{id}/concluir`;
/// - RF06/RF12: `GET|POST /instrutores/{id}/disponibilidades`,
///   `PUT|DELETE /instrutores/{id}/disponibilidades/{disponibilidadeId}`;
/// - instrutor: `GET /instrutores/{id}/profissional`; aluno: `GET /alunos/{id}`.
///
/// `GET /alunos/{id}/aulas/historico` e `GET /instrutores/{id}/agenda/semana`
/// não são usados para ler aulas: a API guarda essas respostas em cache e
/// não o limpa quando o instrutor confirma, recusa ou conclui uma aula, então
/// o aluno veria o status antigo. As rotas `/aulas/...` não usam cache.
///
/// A API não registra local de encontro, observações nem justificativa da
/// recusa ([registraDetalhesLocais] é falso) e considera 1 dia de
/// antecedência para o cancelamento pelo aluno (`AlunoAulaService`).
class AulaServiceApi implements AulaService {
  AulaServiceApi(this._api, {DateTime Function()? relogio})
    : _relogio = relogio ?? DateTime.now;

  final ClienteApiAcademico _api;
  final DateTime Function() _relogio;
  final Map<int, InstrutorAgenda> _instrutores = {};
  final Map<int, String> _nomesAlunos = {};

  static const duracaoAula = Duration(hours: 1);
  static const _tamanhoPagina = '500';
  static const _diasApi = [
    'MONDAY',
    'TUESDAY',
    'WEDNESDAY',
    'THURSDAY',
    'FRIDAY',
    'SATURDAY',
    'SUNDAY',
  ];

  @override
  DateTime get agora => _relogio();

  @override
  Duration get antecedenciaCancelamento => const Duration(days: 1);

  @override
  bool get registraDetalhesLocais => false;

  /// Converte falhas da API (e da conexão) em [RegraAulaException].
  Future<T> _chamar<T>(Future<T> Function() acao) async {
    try {
      return await acao();
    } on ErroApi catch (erro) {
      throw RegraAulaException(erro.mensagem);
    }
  }

  void _exigirPerfil(SessaoAulas sessao, PerfilAulas esperado) {
    if (sessao.perfil != esperado) {
      throw const RegraAulaException('Ação indisponível para este perfil.');
    }
  }

  // ---------------------------------------------------------------- leitura

  Future<InstrutorAgenda> _buscarInstrutor(int id) async {
    final json =
        await _api.get('/instrutores/$id/profissional') as Map<String, dynamic>;
    return _instrutores[id] = InstrutorAgenda(
      id: (json['instrutorId'] as num?)?.toInt() ?? id,
      nome: json['nome'] as String? ?? 'Instrutor #$id',
      categoria: (json['categoria'] as String? ?? '').trim(),
      valorHora: (json['valorHora'] as num?)?.toDouble() ?? 0,
      aprovado: json['aprovado'] == true,
    );
  }

  /// Dados do instrutor para exibir nas listas (sem exigir aprovação).
  Future<InstrutorAgenda?> _instrutorParaExibir(int id) async {
    final emCache = _instrutores[id];
    if (emCache != null) return emCache;
    try {
      return await _buscarInstrutor(id);
    } on ErroApi catch (erro) {
      if (erro.semConexao) rethrow;
      return null;
    }
  }

  Future<String> _nomeDoAluno(int id) async {
    final emCache = _nomesAlunos[id];
    if (emCache != null) return emCache;
    try {
      final json = await _api.get('/alunos/$id') as Map<String, dynamic>;
      return _nomesAlunos[id] = json['nome'] as String? ?? 'Aluno #$id';
    } on ErroApi catch (erro) {
      if (erro.semConexao) rethrow;
      return 'Aluno #$id';
    }
  }

  @override
  Future<InstrutorAgenda> instrutor(int id) => _chamar(() async {
    final instrutor = await _buscarInstrutor(id);
    if (!instrutor.aprovado) {
      throw const RegraAulaException('Instrutor indisponível.');
    }
    return instrutor;
  });

  @override
  Future<List<Aula>> listarAulas(SessaoAulas sessao) => _chamar(() async {
    final itens = await _aulasDaSessao(sessao);
    final aulas = <Aula>[];
    for (final json in itens) {
      aulas.add(await _comNomes(json));
    }
    return aulas..sort((a, b) => b.inicio.compareTo(a.inicio));
  });

  Future<List<Map<String, dynamic>>> _aulasDaSessao(SessaoAulas sessao) async {
    final caminho = sessao.perfil == PerfilAulas.aluno
        ? '/aulas/aluno/${sessao.usuarioId}'
        : '/aulas/instrutor/${sessao.usuarioId}';
    return itensDaResposta(
      await _api.get(caminho, consulta: {'size': _tamanhoPagina}),
    );
  }

  /// `AulaResponseDTO` não traz nomes nem valor: completa com os dados do
  /// aluno e do instrutor.
  Future<Aula> _comNomes(Map<String, dynamic> json) async {
    final alunoId = (json['alunoId'] as num?)?.toInt() ?? 0;
    final instrutorId = (json['instrutorId'] as num?)?.toInt() ?? 0;
    final instrutor = await _instrutorParaExibir(instrutorId);
    return _aula(
      json,
      alunoNome: await _nomeDoAluno(alunoId),
      instrutorNome: instrutor?.nome ?? 'Instrutor #$instrutorId',
      valor: instrutor?.valorHora ?? 0,
    );
  }

  @override
  Future<Aula> buscarAula(int id, SessaoAulas sessao) => _chamar(() async {
    if (sessao.perfil == PerfilAulas.aluno) {
      final json = await _api.get('/alunos/${sessao.usuarioId}/aulas/$id');
      return _aula(json as Map<String, dynamic>);
    }
    final json = await _api.get('/aulas/$id') as Map<String, dynamic>;
    if ((json['instrutorId'] as num?)?.toInt() != sessao.usuarioId) {
      throw const RegraAulaException('Aula não encontrada para este perfil.');
    }
    return _comNomes(json);
  });

  @override
  Future<List<Disponibilidade>> listarDisponibilidades(int instrutorId) =>
      _chamar(() async {
        final itens = itensDaResposta(
          await _api.get(
            '/instrutores/$instrutorId/disponibilidades',
            consulta: {'size': _tamanhoPagina},
          ),
        );
        return [
          for (final json in itens)
            if (json['ativo'] != false) _disponibilidade(json),
        ]..sort((a, b) {
          final dia = a.diasSemana.compareTo(b.diasSemana);
          return dia == 0 ? a.horario.compareTo(b.horario) : dia;
        });
      });

  @override
  Future<List<DateTime>> horariosLivres(
    int instrutorId,
    DateTime data,
    SessaoAulas sessao,
  ) => _chamar(() async {
    _exigirPerfil(sessao, PerfilAulas.aluno);
    await instrutor(instrutorId);
    final dia = DateTime(data.year, data.month, data.day);
    final disponibilidades = (await listarDisponibilidades(instrutorId))
        .where((item) => item.diasSemana == dia.weekday);
    final ocupadas = [
      ...await _aulasAtivasNoDia('/aulas/instrutor/$instrutorId', dia),
      ...await _aulasAtivasNoDia('/aulas/aluno/${sessao.usuarioId}', dia),
    ];
    final horarios = <DateTime>{};
    for (final disponibilidade in disponibilidades) {
      for (
        var minuto = disponibilidade.horario;
        minuto + duracaoAula.inMinutes <= disponibilidade.horaFim;
        minuto += duracaoAula.inMinutes
      ) {
        final inicio = DateTime(dia.year, dia.month, dia.day, 0, minuto);
        if (inicio.isAfter(agora) &&
            !ocupadas.any((aula) => _sobrepoe(inicio, aula.inicio))) {
          horarios.add(inicio);
        }
      }
    }
    return horarios.toList()..sort();
  });

  Future<List<Aula>> _aulasAtivasNoDia(String caminho, DateTime dia) async {
    final itens = itensDaResposta(
      await _api.get(caminho, consulta: {'size': _tamanhoPagina}),
    );
    return [
      for (final json in itens)
        if (_aula(json) case final aula
            when aula.status.ativa &&
                aula.inicio.year == dia.year &&
                aula.inicio.month == dia.month &&
                aula.inicio.day == dia.day)
          aula,
    ];
  }

  bool _sobrepoe(DateTime primeiro, DateTime segundo) =>
      primeiro.isBefore(segundo.add(duracaoAula)) &&
      segundo.isBefore(primeiro.add(duracaoAula));

  // ------------------------------------------------------------------ aulas

  @override
  Future<Aula> solicitar({
    required SessaoAulas sessao,
    required int instrutorId,
    required DateTime inicio,
    required String categoriaVeiculo,
    String local = '',
    String observacoes = '',
  }) => _chamar(() async {
    _exigirPerfil(sessao, PerfilAulas.aluno);
    final professor = await instrutor(instrutorId);
    final categoria = categoriaVeiculo.trim();
    if (categoria.isEmpty || professor.categoria.isEmpty) {
      throw const RegraAulaException(
        'O instrutor ainda não informou a categoria atendida.',
      );
    }
    if (categoria.toUpperCase() != professor.categoria.toUpperCase()) {
      throw const RegraAulaException('Categoria incompatível com o instrutor.');
    }
    final livres = await horariosLivres(instrutorId, inicio, sessao);
    if (!livres.contains(inicio)) {
      throw const RegraAulaException(
        'Este horário não está mais disponível. Escolha outro na agenda.',
      );
    }
    final json = await _api.post('/alunos/${sessao.usuarioId}/aulas', {
      'instrutorId': instrutorId,
      'data': _dataApi(inicio),
      'horario': _horaApi(inicio.hour * 60 + inicio.minute),
      'categoriaVeiculo': categoria,
    });
    return _aula(json as Map<String, dynamic>);
  });

  @override
  String? impedimentoCancelamento(Aula aula) =>
      impedimentoCancelamentoPadrao(aula, agora, antecedenciaCancelamento);

  @override
  String? impedimentoConclusao(Aula aula) =>
      impedimentoConclusaoPadrao(aula, agora);

  @override
  Future<void> cancelar(int id, SessaoAulas sessao) => _chamar(() async {
    _exigirPerfil(sessao, PerfilAulas.aluno);
    final aula = await buscarAula(id, sessao);
    final impedimento = impedimentoCancelamento(aula);
    if (impedimento != null) throw RegraAulaException(impedimento);
    await _api.patch('/alunos/${sessao.usuarioId}/aulas/$id/cancelar');
  });

  @override
  Future<void> responder(
    int id,
    SessaoAulas sessao, {
    required bool aceitar,
    String motivo = '',
  }) => _chamar(() async {
    _exigirPerfil(sessao, PerfilAulas.instrutor);
    final aula = await buscarAula(id, sessao);
    if (aula.status != StatusAula.solicitada) {
      throw const RegraAulaException(
        'Esta solicitação não está mais pendente.',
      );
    }
    if (aceitar && !aula.inicio.isAfter(agora)) {
      throw const RegraAulaException(
        'Não é possível aceitar: horário passado ou em conflito.',
      );
    }
    await _api.patch('/aulas/$id/${aceitar ? 'confirmar' : 'cancelar'}');
  });

  @override
  Future<void> concluir(int id, SessaoAulas sessao) => _chamar(() async {
    _exigirPerfil(sessao, PerfilAulas.instrutor);
    final aula = await buscarAula(id, sessao);
    final impedimento = impedimentoConclusao(aula);
    if (impedimento != null) throw RegraAulaException(impedimento);
    await _api.patch('/aulas/$id/concluir');
  });

  // -------------------------------------------------------- disponibilidade

  @override
  Future<void> salvarDisponibilidade(
    SessaoAulas sessao,
    Disponibilidade nova,
  ) => _chamar(() async {
    _exigirPerfil(sessao, PerfilAulas.instrutor);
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
    final atuais = await listarDisponibilidades(sessao.usuarioId);
    final anterior = nova.id == 0
        ? null
        : atuais.where((item) => item.id == nova.id).firstOrNull;
    if (nova.id != 0 && anterior == null) {
      throw const RegraAulaException('Disponibilidade não encontrada.');
    }
    if (atuais.any(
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
    final aulas = await _aulasAtivasFuturas(sessao.usuarioId);
    if (anterior != null) _validarAlteracao(anterior, aulas);
    _validarAlteracao(nova, aulas);
    final corpo = {
      'diasSemana': _diasApi[nova.diasSemana - 1],
      'intervalo': {
        'horario': _horaApi(nova.horario),
        'horaFim': _horaApi(nova.horaFim),
      },
      'ativo': true,
    };
    final caminho = '/instrutores/${sessao.usuarioId}/disponibilidades';
    if (anterior == null) {
      await _api.post(caminho, corpo);
    } else {
      await _api.put('$caminho/${nova.id}', corpo);
    }
  });

  @override
  Future<void> removerDisponibilidade(int id, SessaoAulas sessao) =>
      _chamar(() async {
        _exigirPerfil(sessao, PerfilAulas.instrutor);
        final atual = (await listarDisponibilidades(sessao.usuarioId))
            .where((item) => item.id == id)
            .firstOrNull;
        if (atual == null) {
          throw const RegraAulaException('Disponibilidade não encontrada.');
        }
        _validarAlteracao(atual, await _aulasAtivasFuturas(sessao.usuarioId));
        await _api.delete(
          '/instrutores/${sessao.usuarioId}/disponibilidades/$id',
        );
      });

  Future<List<Aula>> _aulasAtivasFuturas(int instrutorId) async {
    final itens = itensDaResposta(
      await _api.get(
        '/aulas/instrutor/$instrutorId',
        consulta: {'size': _tamanhoPagina},
      ),
    );
    return [
      for (final json in itens)
        if (_aula(json) case final aula
            when aula.status.ativa &&
                aula.inicio.add(duracaoAula).isAfter(agora))
          aula,
    ];
  }

  /// UC09: intervalo com aula solicitada ou confirmada futura não muda. A API
  /// não faz essa proteção, então ela é feita aqui antes de enviar.
  void _validarAlteracao(Disponibilidade disponibilidade, List<Aula> aulas) {
    final conflito = aulas.any((aula) {
      final minuto = aula.inicio.hour * 60 + aula.inicio.minute;
      return aula.inicio.weekday == disponibilidade.diasSemana &&
          minuto < disponibilidade.horaFim &&
          disponibilidade.horario < minuto + duracaoAula.inMinutes;
    });
    if (conflito) {
      throw const RegraAulaException(
        'Este intervalo possui aula solicitada ou confirmada. Mantenha o horário ou resolva a solicitação primeiro.',
      );
    }
  }

  // -------------------------------------------------------------- conversão

  static Aula _aula(
    Map<String, dynamic> json, {
    String? alunoNome,
    String? instrutorNome,
    double? valor,
  }) {
    final data = DateTime.parse(json['data'] as String);
    return Aula(
      id: (json['id'] as num).toInt(),
      inicio: DateTime(
        data.year,
        data.month,
        data.day,
        0,
        _minutos(json['horario'] as String?),
      ),
      categoriaVeiculo: json['categoriaVeiculo'] as String? ?? '',
      alunoId: (json['alunoId'] as num?)?.toInt() ?? 0,
      alunoNome: json['alunoNome'] as String? ?? alunoNome ?? '',
      instrutorId: (json['instrutorId'] as num?)?.toInt() ?? 0,
      instrutorNome: json['instrutorNome'] as String? ?? instrutorNome ?? '',
      valor: (json['valorPagamento'] as num?)?.toDouble() ?? valor ?? 0,
      status: _status(json['status']),
      local: '',
    );
  }

  static StatusAula _status(Object? valor) {
    for (final status in StatusAula.values) {
      if (status.valorApi == valor) return status;
    }
    throw const RegraAulaException(
      'A API devolveu um status de aula inválido.',
    );
  }

  static Disponibilidade _disponibilidade(Map<String, dynamic> json) =>
      Disponibilidade(
        id: (json['id'] as num).toInt(),
        instrutorId: (json['instrutorId'] as num?)?.toInt() ?? 0,
        diasSemana: _diasApi.indexOf(json['diasSemana'] as String? ?? '') + 1,
        horario: _minutos(json['horario'] as String?),
        horaFim: _minutos(json['horaFim'] as String?),
        ativo: json['ativo'] != false,
      );

  /// "09:30:00" (`LocalTime`) em minutos desde 00:00.
  static int _minutos(String? texto) {
    final partes = (texto ?? '00:00').split(':');
    return int.parse(partes[0]) * 60 +
        (partes.length > 1 ? int.parse(partes[1]) : 0);
  }

  static String _doisDigitos(int valor) => valor.toString().padLeft(2, '0');

  static String _horaApi(int minutos) =>
      '${_doisDigitos(minutos ~/ 60)}:${_doisDigitos(minutos % 60)}';

  static String _dataApi(DateTime data) =>
      '${data.year}-${_doisDigitos(data.month)}-${_doisDigitos(data.day)}';
}
