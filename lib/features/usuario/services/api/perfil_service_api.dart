import '../../../academico/services/api/cliente_api.dart';
import '../../models/perfis.dart';
import '../../models/usuario.dart';
import '../regra_usuario_exception.dart';
import '../usuario_services.dart';
import '../validacao_usuario.dart';
import 'conversoes.dart';

/// RF15 - Perfil pela API:
/// - dados de contato: `GET`/`PUT /usuarios/{id}`;
/// - dados de aluno: `GET`/`PUT /alunos/{id}`;
/// - dados profissionais: `GET`/`PATCH /instrutores/{id}/profissional`.
class PerfilServiceApi implements PerfilService {
  PerfilServiceApi(this._api);

  final ClienteApiAcademico _api;

  @override
  Future<UsuarioSessao> buscarUsuario(int usuarioId) async =>
      UsuarioSessao.fromJson(
        await _api.get('/usuarios/$usuarioId') as Map<String, dynamic>,
      );

  @override
  Future<UsuarioSessao> atualizarUsuario(
    int usuarioId, {
    required String nome,
    required String email,
    required String telefone,
  }) async {
    ValidacaoUsuario.exigir([
      ValidacaoUsuario.nome(nome),
      ValidacaoUsuario.email(email),
      ValidacaoUsuario.telefone(telefone),
    ]);
    try {
      final json = await _api.put('/usuarios/$usuarioId', {
        'nome': nome.trim(),
        'email': email.trim(),
        'telefone': ValidacaoUsuario.apenasDigitos(telefone),
      });
      return UsuarioSessao.fromJson(json as Map<String, dynamic>);
    } on ErroApi catch (erro) {
      if ((erro.statusCode ?? 0) >= 500) {
        throw ErroApi(
          'A API não salvou seus dados de contato. Verifique se o e-mail '
          'já não pertence a outra conta.',
          statusCode: erro.statusCode,
        );
      }
      rethrow;
    }
  }

  @override
  Future<DadosAluno> buscarAluno(int alunoId) async {
    try {
      return DadosAluno.fromJson(
        await _api.get('/alunos/$alunoId') as Map<String, dynamic>,
      );
    } on ErroApi catch (erro) {
      if (erro.statusCode == 404) {
        throw const RegraUsuarioException(
          'Esta conta não possui dados de aluno cadastrados.',
        );
      }
      rethrow;
    }
  }

  @override
  Future<DadosAluno> atualizarAluno(
    int alunoId, {
    required String cpf,
    required DateTime? dataNascimento,
    required String cidade,
    required String categoriaPretendida,
  }) async {
    ValidacaoUsuario.exigir([
      ValidacaoUsuario.cpf(cpf),
      ValidacaoUsuario.dataNascimento(dataNascimento),
      ValidacaoUsuario.obrigatorio(cidade, 'a cidade'),
      ValidacaoUsuario.categoria(categoriaPretendida),
    ]);
    final json = await _api.put('/alunos/$alunoId', {
      'cpf': ValidacaoUsuario.apenasDigitos(cpf),
      'dataNascimento': dataNascimento == null ? null : dataApi(dataNascimento),
      'cidade': cidade.trim(),
      'categoriaPretendida': categoriaPretendida,
    });
    return DadosAluno.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<PerfilProfissional> buscarProfissional(int instrutorId) async =>
      PerfilProfissional.fromJson(
        await _api.get('/instrutores/$instrutorId/profissional')
            as Map<String, dynamic>,
      );

  @override
  Future<PerfilProfissional> atualizarProfissional(
    int instrutorId, {
    required String credenciamentoDetran,
    required String categoria,
    required double valorHora,
  }) async {
    ValidacaoUsuario.exigir([
      ValidacaoUsuario.credenciamento(credenciamentoDetran),
      ValidacaoUsuario.categoria(categoria),
      if (valorHora <= 0) 'O valor da hora-aula precisa ser maior que zero.',
    ]);
    final json = await _api.patch('/instrutores/$instrutorId/profissional', {
      'credenciamentoDetran': credenciamentoDetran.trim(),
      'categoria': categoria,
      'valorHora': {'valor': valorHora},
    });
    return PerfilProfissional.fromJson(json as Map<String, dynamic>);
  }
}
