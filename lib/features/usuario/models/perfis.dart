/// Categorias de habilitação usadas nos cadastros e na busca (CNH).
const categoriasCnh = ['A', 'B', 'C', 'D', 'E'];

DateTime? _data(Object? valor) =>
    valor is String ? DateTime.tryParse(valor) : null;

String _texto(Object? valor) => valor is String ? valor : '';

/// Dados de aluno (`AlunoResponseDTO`, `GET /alunos/{id}`).
class DadosAluno {
  const DadosAluno({
    required this.usuarioId,
    required this.nome,
    required this.email,
    required this.telefone,
    required this.cpf,
    required this.dataNascimento,
    required this.cidade,
    required this.categoriaPretendida,
  });

  factory DadosAluno.fromJson(Map<String, dynamic> json) => DadosAluno(
    usuarioId: (json['usuarioId'] as num).toInt(),
    nome: _texto(json['nome']),
    email: _texto(json['email']),
    telefone: _texto(json['telefone']),
    cpf: _texto(json['cpf']),
    dataNascimento: _data(json['dataNascimento']),
    cidade: _texto(json['cidade']),
    categoriaPretendida: _texto(json['categoriaPretendida']),
  );

  final int usuarioId;
  final String nome;
  final String email;
  final String telefone;
  final String cpf;
  final DateTime? dataNascimento;
  final String cidade;
  final String categoriaPretendida;
}

/// Perfil profissional do instrutor (`InstrutorProfissionalResponseDTO`).
class PerfilProfissional {
  const PerfilProfissional({
    required this.instrutorId,
    required this.nome,
    required this.credenciamentoDetran,
    required this.categoria,
    required this.valorHora,
    required this.aprovado,
  });

  factory PerfilProfissional.fromJson(Map<String, dynamic> json) =>
      PerfilProfissional(
        instrutorId: (json['instrutorId'] as num).toInt(),
        nome: _texto(json['nome']),
        credenciamentoDetran: _texto(json['credenciamentoDetran']),
        categoria: _texto(json['categoria']),
        valorHora: (json['valorHora'] as num?)?.toDouble() ?? 0,
        aprovado: json['aprovado'] == true,
      );

  final int instrutorId;
  final String nome;
  final String credenciamentoDetran;
  final String categoria;
  final double valorHora;
  final bool aprovado;

  /// Depois da aprovação a API cria o instrutor sem credenciamento e com
  /// valor zero; o instrutor precisa completar o perfil.
  bool get incompleto => credenciamentoDetran.trim().isEmpty || valorHora <= 0;
}

/// Instrutor aprovado na busca (`InstrutorBuscaResponseDTO`).
class InstrutorEncontrado {
  const InstrutorEncontrado({
    required this.id,
    required this.nome,
    required this.email,
    required this.telefone,
    required this.cidade,
    required this.credenciamentoDetran,
    required this.categoria,
    required this.valorHora,
  });

  factory InstrutorEncontrado.fromJson(Map<String, dynamic> json) =>
      InstrutorEncontrado(
        id: (json['usuarioId'] as num).toInt(),
        nome: _texto(json['nome']),
        email: _texto(json['email']),
        telefone: _texto(json['telefone']),
        cidade: _texto(json['cidade']),
        credenciamentoDetran: _texto(json['credenciamentoDetran']),
        categoria: _texto(json['categoria']),
        valorHora: (json['valorHora'] as num?)?.toDouble() ?? 0,
      );

  final int id;
  final String nome;
  final String email;
  final String telefone;
  final String cidade;
  final String credenciamentoDetran;
  final String categoria;
  final double valorHora;
}

/// Uma página de resultados da API.
class Pagina<T> {
  const Pagina({
    required this.itens,
    required this.numero,
    required this.totalPaginas,
    required this.totalItens,
  });

  final List<T> itens;
  final int numero;
  final int totalPaginas;
  final int totalItens;

  bool get temProxima => numero + 1 < totalPaginas;
}

/// Aluno com aulas marcadas com o instrutor (RF14).
class AlunoVinculado {
  const AlunoVinculado({
    required this.id,
    required this.nome,
    required this.email,
    required this.telefone,
    required this.cidade,
    required this.categoriaPretendida,
    required this.aulasPorStatus,
    this.proximaAula,
    this.ultimaAula,
  });

  final int id;
  final String nome;
  final String email;
  final String telefone;
  final String cidade;
  final String categoriaPretendida;

  /// Quantidade de aulas por status da API (`SOLICITADA`, `CONFIRMADA`...).
  final Map<String, int> aulasPorStatus;

  /// Próxima aula solicitada ou confirmada, se houver.
  final DateTime? proximaAula;

  /// Aula mais recente já realizada (concluída).
  final DateTime? ultimaAula;

  int get totalAulas => aulasPorStatus.values.fold(0, (a, b) => a + b);
  int quantidade(String status) => aulasPorStatus[status] ?? 0;
}
