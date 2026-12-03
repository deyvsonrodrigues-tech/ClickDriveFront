/// Perfis de acesso da API (`PerfilUsuario`).
enum PerfilUsuario {
  aluno('ALUNO', 'Aluno'),
  instrutor('INSTRUTOR', 'Instrutor'),
  admin('ADMIN', 'Admin');

  const PerfilUsuario(this.valorApi, this.rotulo);

  final String valorApi;
  final String rotulo;

  static PerfilUsuario? daApi(Object? valor) {
    for (final perfil in values) {
      if (perfil.valorApi == valor) return perfil;
    }
    return null;
  }
}

/// Usuário autenticado (`UsuarioResponseDTO`).
///
/// Na API, os ids de aluno e instrutor são o próprio id do usuário
/// (`@MapsId`), então [id] serve para as rotas `/alunos/{id}` e
/// `/instrutores/{id}`.
class UsuarioSessao {
  const UsuarioSessao({
    required this.id,
    required this.nome,
    required this.email,
    required this.telefone,
    required this.perfis,
  });

  factory UsuarioSessao.fromJson(Map<String, dynamic> json) {
    final perfis = {
      for (final valor in (json['perfis'] as List? ?? const []))
        ?PerfilUsuario.daApi(valor),
    };
    return UsuarioSessao(
      id: (json['id'] as num).toInt(),
      nome: json['nome'] as String? ?? '',
      email: json['email'] as String? ?? '',
      telefone: json['telefone'] as String? ?? '',
      // Todo cadastro nasce com perfil de aluno (UC01).
      perfis: perfis.isEmpty ? const {PerfilUsuario.aluno} : perfis,
    );
  }

  final int id;
  final String nome;
  final String email;
  final String telefone;
  final Set<PerfilUsuario> perfis;

  bool tem(PerfilUsuario perfil) => perfis.contains(perfil);

  String get primeiroNome {
    final partes = nome.trim().split(RegExp(r'\s+'));
    return partes.first.isEmpty ? email : partes.first;
  }

  UsuarioSessao copiarCom({String? nome, String? email, String? telefone}) =>
      UsuarioSessao(
        id: id,
        nome: nome ?? this.nome,
        email: email ?? this.email,
        telefone: telefone ?? this.telefone,
        perfis: perfis,
      );
}
