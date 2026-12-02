import 'package:clickdrive_front/features/usuario/models/candidatura.dart';
import 'package:clickdrive_front/features/usuario/models/perfis.dart';
import 'package:clickdrive_front/features/usuario/models/usuario.dart';
import 'package:clickdrive_front/features/usuario/services/regra_usuario_exception.dart';
import 'package:clickdrive_front/features/usuario/services/usuario_servicos.dart';
import 'package:clickdrive_front/features/usuario/services/usuario_services.dart';

/// Serviços em memória usados só nos testes de ViewModel e de telas.
const aluna = UsuarioSessao(
  id: 7,
  nome: 'Ana Souza',
  email: 'ana@email.com',
  telefone: '62999990000',
  perfis: {PerfilUsuario.aluno},
);

const instrutor = UsuarioSessao(
  id: 10,
  nome: 'Carlos Eduardo',
  email: 'carlos@email.com',
  telefone: '62988880000',
  perfis: {PerfilUsuario.aluno, PerfilUsuario.instrutor},
);

const admin = UsuarioSessao(
  id: 1,
  nome: 'Administração',
  email: 'admin@email.com',
  telefone: '6233330000',
  perfis: {PerfilUsuario.admin},
);

class FakeAutenticacao implements AutenticacaoService {
  final contas = <String, (String, UsuarioSessao)>{
    'ana@email.com': ('segredo1', aluna),
    'carlos@email.com': ('segredo1', instrutor),
    'admin@email.com': ('segredo1', admin),
  };
  NovoCadastro? ultimoCadastro;

  @override
  Future<UsuarioSessao> entrar({
    required String email,
    required String senha,
  }) async {
    final conta = contas[email.trim().toLowerCase()];
    if (conta == null || conta.$1 != senha) {
      throw const RegraUsuarioException('E-mail ou senha incorretos.');
    }
    return conta.$2;
  }

  @override
  Future<UsuarioSessao> cadastrar(NovoCadastro dados) async {
    if (contas.containsKey(dados.email)) {
      throw const RegraUsuarioException('Este e-mail já está cadastrado.');
    }
    ultimoCadastro = dados;
    final usuario = UsuarioSessao(
      id: 50,
      nome: dados.nome,
      email: dados.email,
      telefone: dados.telefone,
      perfis: const {PerfilUsuario.aluno},
    );
    contas[dados.email] = (dados.senha, usuario);
    return usuario;
  }
}

class FakePerfil implements PerfilService {
  UsuarioSessao usuario = instrutor;
  DadosAluno aluno = DadosAluno(
    usuarioId: 7,
    nome: 'Ana Souza',
    email: 'ana@email.com',
    telefone: '62999990000',
    cpf: '52998224725',
    dataNascimento: DateTime(2001, 7, 5),
    cidade: 'Goiânia',
    categoriaPretendida: 'B',
  );
  PerfilProfissional profissional = const PerfilProfissional(
    instrutorId: 10,
    nome: 'Carlos Eduardo',
    credenciamentoDetran: '',
    categoria: 'B',
    valorHora: 0,
    aprovado: true,
  );
  final chamadas = <String>[];

  @override
  Future<UsuarioSessao> buscarUsuario(int usuarioId) async => usuario;

  @override
  Future<UsuarioSessao> atualizarUsuario(
    int usuarioId, {
    required String nome,
    required String email,
    required String telefone,
  }) async {
    chamadas.add('usuario');
    return usuario = usuario.copiarCom(
      nome: nome.trim(),
      email: email.trim(),
      telefone: telefone,
    );
  }

  @override
  Future<DadosAluno> buscarAluno(int alunoId) async => aluno;

  @override
  Future<DadosAluno> atualizarAluno(
    int alunoId, {
    required String cpf,
    required DateTime? dataNascimento,
    required String cidade,
    required String categoriaPretendida,
  }) async {
    chamadas.add('aluno');
    return aluno = DadosAluno(
      usuarioId: alunoId,
      nome: aluno.nome,
      email: aluno.email,
      telefone: aluno.telefone,
      cpf: cpf,
      dataNascimento: dataNascimento,
      cidade: cidade.trim(),
      categoriaPretendida: categoriaPretendida,
    );
  }

  @override
  Future<PerfilProfissional> buscarProfissional(int instrutorId) async =>
      profissional;

  @override
  Future<PerfilProfissional> atualizarProfissional(
    int instrutorId, {
    required String credenciamentoDetran,
    required String categoria,
    required double valorHora,
  }) async {
    chamadas.add('profissional');
    return profissional = PerfilProfissional(
      instrutorId: instrutorId,
      nome: profissional.nome,
      credenciamentoDetran: credenciamentoDetran.trim(),
      categoria: categoria,
      valorHora: valorHora,
      aprovado: true,
    );
  }
}

InstrutorEncontrado instrutorEncontrado(
  int id,
  String nome,
  String categoria,
) => InstrutorEncontrado(
  id: id,
  nome: nome,
  email: '${nome.split(' ').first.toLowerCase()}@email.com',
  telefone: '62977770000',
  cidade: 'Goiânia',
  credenciamentoDetran: 'GO-$id',
  categoria: categoria,
  valorHora: 80.0 + id,
);

class FakeBusca implements BuscaInstrutoresService {
  FakeBusca({this.tamanhoPagina = 2});

  final int tamanhoPagina;
  final instrutores = [
    instrutorEncontrado(10, 'Carlos Eduardo', 'B'),
    instrutorEncontrado(20, 'Ana Beatriz', 'A'),
    instrutorEncontrado(30, 'Bruno Lima', 'B'),
    instrutorEncontrado(40, 'Daniela Reis', 'B'),
  ];
  final consultas = <(String?, String?, int)>[];
  Object? falha;

  @override
  Future<Pagina<InstrutorEncontrado>> buscar({
    String? categoria,
    String? nome,
    int pagina = 0,
  }) async {
    consultas.add((categoria, nome, pagina));
    if (falha != null) throw falha!;
    final termo = (nome ?? '').toLowerCase();
    final filtrados = instrutores
        .where(
          (i) =>
              (categoria == null || i.categoria == categoria) &&
              i.nome.toLowerCase().contains(termo),
        )
        .toList();
    final inicio = pagina * tamanhoPagina;
    return Pagina(
      itens: filtrados.skip(inicio).take(tamanhoPagina).toList(),
      numero: pagina,
      totalPaginas: (filtrados.length / tamanhoPagina).ceil(),
      totalItens: filtrados.length,
    );
  }
}

class FakeAlunosVinculados implements AlunosVinculadosService {
  @override
  Future<List<AlunoVinculado>> listar(int instrutorId) async => [
    AlunoVinculado(
      id: 1,
      nome: 'Mariana Silva',
      email: 'mari@email.com',
      telefone: '62988887777',
      cidade: 'Goiânia',
      categoriaPretendida: 'B',
      aulasPorStatus: const {'CONFIRMADA': 1, 'CONCLUIDA': 2},
      proximaAula: DateTime(2026, 12, 10, 14),
      ultimaAula: DateTime(2026, 11, 20, 9),
    ),
    const AlunoVinculado(
      id: 2,
      nome: 'Pedro Alves',
      email: 'pedro@email.com',
      telefone: '',
      cidade: 'Anápolis',
      categoriaPretendida: 'A',
      aulasPorStatus: {'CANCELADA': 1},
    ),
  ];
}

Candidatura candidatura(
  int id, {
  int usuarioId = 7,
  String nome = 'Ana Souza',
  StatusCandidatura status = StatusCandidatura.pendente,
  String motivo = '',
}) => Candidatura(
  id: id,
  usuarioId: usuarioId,
  usuarioNome: nome,
  status: status,
  categoriaPretendida: 'B',
  documento: 'doc-$id.pdf',
  motivoReprovacao: motivo,
  dataCriacao: DateTime(2026, 11, id),
  dataAtualizacao: DateTime(2026, 11, id),
);

class FakeCandidaturas implements CandidaturaService {
  FakeCandidaturas([List<Candidatura>? iniciais]) : lista = iniciais ?? [];

  List<Candidatura> lista;
  DocumentoAnexo? ultimoDocumento;

  Candidatura _trocar(int id, StatusCandidatura status, [String motivo = '']) {
    final atual = lista.firstWhere(
      (c) => c.id == id,
      orElse: () =>
          throw const RegraUsuarioException('A candidatura não existe.'),
    );
    final nova = Candidatura(
      id: id,
      usuarioId: atual.usuarioId,
      usuarioNome: atual.usuarioNome,
      status: status,
      categoriaPretendida: atual.categoriaPretendida,
      documento: atual.documento,
      motivoReprovacao: motivo,
      dataCriacao: atual.dataCriacao,
      dataAtualizacao: atual.dataAtualizacao,
    );
    lista = [for (final c in lista) c.id == id ? nova : c];
    return nova;
  }

  @override
  Future<List<Candidatura>> listarTodas() async => List.of(lista);

  @override
  Future<List<Candidatura>> doUsuario(int usuarioId) async =>
      lista.where((c) => c.usuarioId == usuarioId).toList().reversed.toList();

  @override
  Future<Candidatura> enviar({
    required UsuarioSessao usuario,
    required String categoriaPretendida,
    required DocumentoAnexo documento,
  }) async {
    ultimoDocumento = documento;
    final nova = candidatura(lista.length + 1, usuarioId: usuario.id);
    lista = [...lista, nova];
    return nova;
  }

  @override
  Future<Candidatura> colocarEmAnalise(int candidaturaId) async =>
      _trocar(candidaturaId, StatusCandidatura.emAnalise);

  @override
  Future<Candidatura> aprovar(int candidaturaId) async =>
      _trocar(candidaturaId, StatusCandidatura.aprovada);

  @override
  Future<Candidatura> reprovar(int candidaturaId, String motivo) async =>
      _trocar(candidaturaId, StatusCandidatura.reprovada, motivo);

  @override
  Uri enderecoDocumento(String documento) =>
      Uri.parse('http://api/api/file/v1/downloadFile/$documento');
}

UsuarioServicos servicosFalsos({
  FakeAutenticacao? autenticacao,
  FakePerfil? perfil,
  FakeBusca? busca,
  FakeCandidaturas? candidaturas,
}) => UsuarioServicos(
  autenticacao: autenticacao ?? FakeAutenticacao(),
  perfil: perfil ?? FakePerfil(),
  buscaInstrutores: busca ?? FakeBusca(),
  alunosVinculados: FakeAlunosVinculados(),
  candidaturas: candidaturas ?? FakeCandidaturas(),
);
