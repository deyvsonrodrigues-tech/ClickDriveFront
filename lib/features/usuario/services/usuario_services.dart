import '../models/candidatura.dart';
import '../models/perfis.dart';
import '../models/usuario.dart';

/// Dados do formulário de cadastro (`RegistroUsuarioDTO`).
class NovoCadastro {
  const NovoCadastro({
    required this.nome,
    required this.email,
    required this.senha,
    required this.telefone,
    required this.cpf,
    required this.cidade,
    required this.categoriaPretendida,
    this.dataNascimento,
  });

  final String nome;
  final String email;
  final String senha;
  final String telefone;
  final String cpf;
  final String cidade;
  final String categoriaPretendida;
  final DateTime? dataNascimento;
}

/// RF01/RF02 - Cadastro, entrada e saída.
abstract interface class AutenticacaoService {
  Future<UsuarioSessao> entrar({required String email, required String senha});

  Future<UsuarioSessao> cadastrar(NovoCadastro dados);
}

/// RF15 - Perfil do aluno e do instrutor.
abstract interface class PerfilService {
  Future<UsuarioSessao> buscarUsuario(int usuarioId);

  Future<UsuarioSessao> atualizarUsuario(
    int usuarioId, {
    required String nome,
    required String email,
    required String telefone,
  });

  Future<DadosAluno> buscarAluno(int alunoId);

  Future<DadosAluno> atualizarAluno(
    int alunoId, {
    required String cpf,
    required DateTime? dataNascimento,
    required String cidade,
    required String categoriaPretendida,
  });

  Future<PerfilProfissional> buscarProfissional(int instrutorId);

  Future<PerfilProfissional> atualizarProfissional(
    int instrutorId, {
    required String credenciamentoDetran,
    required String categoria,
    required double valorHora,
  });
}

/// RF05 - Busca de instrutores aprovados.
abstract interface class BuscaInstrutoresService {
  Future<Pagina<InstrutorEncontrado>> buscar({
    String? categoria,
    String? nome,
    int pagina = 0,
  });
}

/// RF14 - Alunos vinculados às aulas do instrutor.
abstract interface class AlunosVinculadosService {
  Future<List<AlunoVinculado>> listar(int instrutorId);
}

/// RF03/RF16 - Candidatura a instrutor e validação pelo administrador.
abstract interface class CandidaturaService {
  Future<List<Candidatura>> listarTodas();

  /// Candidaturas do usuário, da mais recente para a mais antiga.
  Future<List<Candidatura>> doUsuario(int usuarioId);

  Future<Candidatura> enviar({
    required UsuarioSessao usuario,
    required String categoriaPretendida,
    required DocumentoAnexo documento,
  });

  Future<Candidatura> colocarEmAnalise(int candidaturaId);

  Future<Candidatura> aprovar(int candidaturaId);

  Future<Candidatura> reprovar(int candidaturaId, String motivo);

  /// Endereço para baixar o documento anexado.
  Uri enderecoDocumento(String documento);
}
