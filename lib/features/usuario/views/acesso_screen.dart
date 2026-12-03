import 'package:flutter/material.dart';

import '../../../shared/views/inicio_screen.dart';
import '../../aulas/services/aula_service.dart';
import '../services/usuario_servicos.dart';
import '../view_models/sessao_view_model.dart';
import 'login_screen.dart';

/// Entrada do aplicativo (RF02): mostra o login enquanto não há sessão e o
/// menu inicial do usuário autenticado. Sair volta para o login.
class AcessoScreen extends StatefulWidget {
  const AcessoScreen({super.key, this.servicos, this.aulas});

  /// Serviços do módulo de usuário; sem eles, usa a API configurada.
  final UsuarioServicos? servicos;

  /// Serviço de aulas (testes); sem ele, o menu usa a API configurada.
  final AulaService? aulas;

  @override
  State<AcessoScreen> createState() => _AcessoScreenState();
}

class _AcessoScreenState extends State<AcessoScreen> {
  late final _servicos = widget.servicos ?? UsuarioServicos.api();
  final _sessao = SessaoViewModel();

  @override
  void dispose() {
    _sessao.dispose();
    super.dispose();
  }

  void _sair() {
    Navigator.of(context).popUntil((rota) => rota.isFirst);
    _sessao.sair();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _sessao,
    builder: (context, _) {
      final usuario = _sessao.usuario;
      if (usuario == null) {
        return LoginScreen(
          service: _servicos.autenticacao,
          aoEntrar: _sessao.iniciar,
        );
      }
      return InicioScreen(
        // Um novo login começa com o menu (e os dados locais) do zero.
        key: ValueKey(usuario.id),
        usuario: usuario,
        usuarios: _servicos,
        aulas: widget.aulas,
        aoSair: _sair,
        aoAtualizarUsuario: _sessao.atualizar,
      );
    },
  );
}
