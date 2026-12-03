import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../academico/services/api/cliente_api.dart';
import '../../models/usuario.dart';
import '../regra_usuario_exception.dart';
import '../usuario_services.dart';
import '../validacao_usuario.dart';
import 'conversoes.dart';

/// RF01/RF02 - Cadastro (`POST /usuarios`) e login (`POST /login`).
///
/// A API ainda não emite token: `POST /login` é o formulário do painel web,
/// que confere e-mail e senha e responde com redirecionamento (aceito) ou
/// com a própria página de login contendo o erro (recusado). Depois de
/// aceito, os dados e perfis do usuário vêm de `GET /usuarios`.
class AutenticacaoServiceApi implements AutenticacaoService {
  AutenticacaoServiceApi(this._api);

  final ClienteApiAcademico _api;

  /// Texto que a página de login da API mostra quando recusa a entrada.
  static const _marcadorRecusa = 'E-mail ou senha incorretos';

  @override
  Future<UsuarioSessao> entrar({
    required String email,
    required String senha,
  }) async {
    ValidacaoUsuario.exigir([
      ValidacaoUsuario.email(email),
      ValidacaoUsuario.obrigatorio(senha, 'a senha'),
    ]);
    final resposta = await _api.postFormulario('/login', {
      'email': email.trim(),
      'senha': senha,
    });
    if (!_credenciaisAceitas(resposta)) {
      throw const RegraUsuarioException('E-mail ou senha incorretos.');
    }
    final usuario = await _buscarPorEmail(email);
    if (usuario == null) {
      throw const RegraUsuarioException(
        'Não foi possível carregar os dados da sua conta. Tente novamente.',
      );
    }
    return usuario;
  }

  bool _credenciaisAceitas(http.Response resposta) {
    final status = resposta.statusCode;
    if (status >= 300 && status < 400) {
      final destino = resposta.headers['location'] ?? '';
      return destino.isNotEmpty && !destino.contains('login');
    }
    if (status >= 200 && status < 300) {
      // No navegador o redirecionamento é seguido automaticamente: a
      // resposta já é o destino (aceito) ou a página com o erro (recusado).
      return !utf8.decode(resposta.bodyBytes).contains(_marcadorRecusa);
    }
    if (status >= 500) {
      throw ErroApi(
        'A API encontrou um erro interno ($status) ao validar o login. '
        'Tente novamente.',
        statusCode: status,
      );
    }
    return false;
  }

  Future<UsuarioSessao?> _buscarPorEmail(String email) async {
    final alvo = email.trim().toLowerCase();
    for (final json in itensDaResposta(await _api.get('/usuarios'))) {
      if ((json['email'] as String? ?? '').toLowerCase() == alvo) {
        return UsuarioSessao.fromJson(json);
      }
    }
    return null;
  }

  @override
  Future<UsuarioSessao> cadastrar(NovoCadastro dados) async {
    ValidacaoUsuario.exigir([
      ValidacaoUsuario.nome(dados.nome),
      ValidacaoUsuario.email(dados.email),
      ValidacaoUsuario.telefone(dados.telefone),
      ValidacaoUsuario.senha(dados.senha),
      ValidacaoUsuario.cpf(dados.cpf),
      ValidacaoUsuario.dataNascimento(dados.dataNascimento),
      ValidacaoUsuario.obrigatorio(dados.cidade, 'a cidade'),
      ValidacaoUsuario.categoria(dados.categoriaPretendida),
    ]);
    try {
      final json = await _api.post('/usuarios', {
        'nome': dados.nome.trim(),
        'email': dados.email.trim(),
        'senha': dados.senha,
        'telefone': ValidacaoUsuario.apenasDigitos(dados.telefone),
        'cpf': ValidacaoUsuario.apenasDigitos(dados.cpf),
        'dataNascimento': dados.dataNascimento == null
            ? null
            : dataApi(dados.dataNascimento!),
        'cidade': dados.cidade.trim(),
        'categoriaPretendida': dados.categoriaPretendida,
      });
      return UsuarioSessao.fromJson(json as Map<String, dynamic>);
    } on ErroApi catch (erro) {
      // E-mail repetido vira erro 500 sem mensagem na API.
      if ((erro.statusCode ?? 0) >= 500 && await _emailExiste(dados.email)) {
        throw const RegraUsuarioException(
          'Este e-mail já está cadastrado. Use outro e-mail ou entre com ele.',
        );
      }
      rethrow;
    }
  }

  Future<bool> _emailExiste(String email) async {
    try {
      return await _buscarPorEmail(email) != null;
    } on ErroApi {
      return false;
    }
  }
}
