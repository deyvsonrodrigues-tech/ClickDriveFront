import 'package:flutter/foundation.dart';

import '../../features/aulas/data/aulas_ficticias.dart';
import '../../features/aulas/models/aula.dart';
import '../../features/usuario/models/usuario.dart';

/// Perfis do menu.
enum PerfilMenu { aluno, instrutor, admin }

/// Menu inicial: perfil escolhido.
///
/// Sem [usuario] (testes e demonstração dos módulos), os três perfis ficam
/// disponíveis como antes. Com o usuário autenticado, só os perfis que ele
/// tem na API aparecem e a saudação usa o nome dele.
class InicioViewModel extends ChangeNotifier {
  InicioViewModel({this._usuario}) {
    _perfil = perfisDisponiveis.first;
  }

  UsuarioSessao? _usuario;
  late PerfilMenu _perfil;

  UsuarioSessao? get usuario => _usuario;
  PerfilMenu get perfil => _perfil;
  bool get ehAluno => _perfil == PerfilMenu.aluno;
  bool get ehInstrutor => _perfil == PerfilMenu.instrutor;
  bool get ehAdmin => _perfil == PerfilMenu.admin;

  List<PerfilMenu> get perfisDisponiveis {
    final usuario = _usuario;
    if (usuario == null) return PerfilMenu.values;
    final perfis = [
      if (usuario.tem(PerfilUsuario.aluno)) PerfilMenu.aluno,
      if (usuario.tem(PerfilUsuario.instrutor)) PerfilMenu.instrutor,
      if (usuario.tem(PerfilUsuario.admin)) PerfilMenu.admin,
    ];
    return perfis.isEmpty ? const [PerfilMenu.aluno] : perfis;
  }

  /// Sessão usada pelas telas de aulas (dados locais de demonstração).
  SessaoAulas get sessao =>
      ehInstrutor ? AulasFicticias.instrutor : AulasFicticias.aluno;

  /// Sessão das telas que consomem a API (simulados e avaliações): o usuário
  /// autenticado, quando houver; senão, a sessão de demonstração.
  SessaoAulas get sessaoApi {
    final usuario = _usuario;
    if (usuario == null) return sessao;
    return SessaoAulas(
      perfil: ehInstrutor ? PerfilAulas.instrutor : PerfilAulas.aluno,
      usuarioId: usuario.id,
    );
  }

  String get saudacao {
    final usuario = _usuario;
    if (usuario != null) return 'Olá, ${usuario.primeiroNome}';
    return switch (_perfil) {
      PerfilMenu.aluno => 'Olá, ${AulasFicticias.nomeAluno}',
      PerfilMenu.instrutor => 'Olá, Carlos Eduardo',
      PerfilMenu.admin => 'Olá, Administrador',
    };
  }

  void selecionarPerfil(PerfilMenu perfil) {
    if (!perfisDisponiveis.contains(perfil)) return;
    _perfil = perfil;
    notifyListeners();
  }

  /// Dados de contato alterados no perfil.
  void atualizarUsuario(UsuarioSessao usuario) {
    _usuario = usuario;
    notifyListeners();
  }
}
