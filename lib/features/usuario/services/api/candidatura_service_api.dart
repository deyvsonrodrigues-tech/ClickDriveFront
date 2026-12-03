import '../../../academico/services/api/cliente_api.dart';
import '../../models/candidatura.dart';
import '../../models/usuario.dart';
import '../regra_usuario_exception.dart';
import '../usuario_services.dart';
import '../validacao_usuario.dart';

/// RF03/RF16 - Candidaturas pela API (`/candidaturas`) e download do
/// documento (`GET /api/file/v1/downloadFile/{arquivo}`).
///
/// A API devolve 500 sem mensagem quando recusa uma regra (candidatura
/// duplicada, usuário que já é instrutor, aprovação de candidatura já
/// decidida ou inexistente). Por isso as regras são conferidas aqui antes do
/// envio e os erros 500 ganham uma explicação.
class CandidaturaServiceApi implements CandidaturaService {
  CandidaturaServiceApi(this._api, {DateTime Function()? relogio})
    : _relogio = relogio ?? DateTime.now;

  final ClienteApiAcademico _api;
  final DateTime Function() _relogio;

  @override
  Future<List<Candidatura>> listarTodas() async => [
    for (final json in itensDaResposta(await _api.get('/candidaturas')))
      Candidatura.fromJson(json),
  ]..sort(_maisRecentesPrimeiro);

  @override
  Future<List<Candidatura>> doUsuario(int usuarioId) async => [
    for (final candidatura in await listarTodas())
      if (candidatura.usuarioId == usuarioId) candidatura,
  ];

  static int _maisRecentesPrimeiro(Candidatura a, Candidatura b) {
    final da = a.dataCriacao;
    final db = b.dataCriacao;
    if (da == null || db == null) return b.id.compareTo(a.id);
    return db.compareTo(da);
  }

  @override
  Future<Candidatura> enviar({
    required UsuarioSessao usuario,
    required String categoriaPretendida,
    required DocumentoAnexo documento,
  }) async {
    ValidacaoUsuario.exigir([
      ValidacaoUsuario.categoria(categoriaPretendida),
      ValidacaoUsuario.documento(documento.nome, documento.tamanho),
    ]);
    if (usuario.tem(PerfilUsuario.instrutor)) {
      throw const RegraUsuarioException(
        'Sua conta já possui perfil de instrutor.',
      );
    }
    final existentes = await doUsuario(usuario.id);
    for (final candidatura in existentes) {
      if (candidatura.status.bloqueiaNova) {
        throw RegraUsuarioException(
          candidatura.status == StatusCandidatura.aprovada
              ? 'Sua candidatura já foi aprovada.'
              : 'Você já tem uma candidatura ${candidatura.status.rotulo.toLowerCase()}. '
                    'Acompanhe a análise antes de enviar outra.',
        );
      }
    }
    try {
      final json = await _api.postMultipart(
        '/candidaturas',
        campos: {
          'usuarioId': '${usuario.id}',
          'categoriaPretendida': categoriaPretendida,
        },
        campoArquivo: 'file',
        bytes: documento.bytes,
        nomeArquivo: _nomeUnico(usuario.id),
      );
      return Candidatura.fromJson(json as Map<String, dynamic>);
    } on ErroApi catch (erro) {
      if ((erro.statusCode ?? 0) >= 500) {
        throw ErroApi(
          'A API não registrou a candidatura. Verifique se já existe uma '
          'candidatura em andamento para sua conta e tente novamente.',
          statusCode: erro.statusCode,
        );
      }
      rethrow;
    }
  }

  /// A API grava o arquivo com o nome enviado e sobrescreve um arquivo de
  /// mesmo nome; um nome único por usuário e envio evita que o documento de
  /// um candidato substitua o de outro.
  String _nomeUnico(int usuarioId) =>
      'candidatura-usuario-$usuarioId-${_relogio().millisecondsSinceEpoch}.pdf';

  @override
  Future<Candidatura> colocarEmAnalise(int candidaturaId) => _decidir(
    candidaturaId,
    () => _api.patch('/candidaturas/$candidaturaId/em-analise'),
  );

  @override
  Future<Candidatura> aprovar(int candidaturaId) => _decidir(
    candidaturaId,
    () => _api.patch('/candidaturas/$candidaturaId/aprovar'),
  );

  @override
  Future<Candidatura> reprovar(int candidaturaId, String motivo) {
    ValidacaoUsuario.exigir([ValidacaoUsuario.motivoReprovacao(motivo)]);
    return _decidir(
      candidaturaId,
      () => _api.patch('/candidaturas/$candidaturaId/reprovar', {
        'motivo': motivo.trim(),
      }),
    );
  }

  Future<Candidatura> _decidir(
    int candidaturaId,
    Future<dynamic> Function() requisicao,
  ) async {
    try {
      return Candidatura.fromJson(await requisicao() as Map<String, dynamic>);
    } on ErroApi catch (erro) {
      if ((erro.statusCode ?? 0) < 500) rethrow;
      // UC04, exceção II: a candidatura pode ter sido removida ou decidida.
      final Candidatura? atual;
      try {
        atual = await _buscar(candidaturaId);
      } on ErroApi {
        throw erro;
      }
      if (atual == null) {
        throw ErroApi(
          'A candidatura não existe ou foi removida.',
          statusCode: erro.statusCode,
        );
      }
      throw ErroApi(
        'A API não alterou a candidatura, que agora está '
        '"${atual.status.rotulo}". Atualize a lista e confira.',
        statusCode: erro.statusCode,
      );
    }
  }

  Future<Candidatura?> _buscar(int candidaturaId) async {
    for (final candidatura in await listarTodas()) {
      if (candidatura.id == candidaturaId) return candidatura;
    }
    return null;
  }

  @override
  Uri enderecoDocumento(String documento) => Uri.parse(
    '${_api.baseUrl}/api/file/v1/downloadFile/${Uri.encodeComponent(documento)}',
  );
}
