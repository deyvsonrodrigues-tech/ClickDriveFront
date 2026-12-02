import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/usuario.dart';
import '../services/usuario_services.dart';
import '../services/validacao_usuario.dart';
import '../view_models/login_view_model.dart';
import 'cadastro_screen.dart';

/// RF02 - Entrada no aplicativo com e-mail e senha.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.service, required this.aoEntrar});

  final AutenticacaoService service;
  final ValueChanged<UsuarioSessao> aoEntrar;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final _viewModel = LoginViewModel(widget.service);
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _senhaVisivel = false;

  @override
  void dispose() {
    _viewModel.dispose();
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final usuario = await _viewModel.entrar(
      email: _email.text,
      senha: _senha.text,
    );
    if (usuario != null && mounted) widget.aoEntrar(usuario);
  }

  Future<void> _criarConta() async {
    final email = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CadastroScreen(service: widget.service),
      ),
    );
    if (email == null || !mounted) return;
    _email.text = email;
    _senha.clear();
    _viewModel.limparErro();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cadastro realizado. Entre com seu e-mail e senha.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return PaginaApp(
      mostrarVoltar: false,
      larguraMaxima: 480,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppMedidas.margemTela,
              32,
              AppMedidas.margemTela,
              24,
            ),
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppCores.vermelho50,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.directions_car_filled_rounded,
                    color: AppCores.vermelho600,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'ClickDrive',
                textAlign: TextAlign.center,
                style: tema.textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Entre para acompanhar suas aulas',
                textAlign: TextAlign.center,
                style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 28),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'E-mail'),
                validator: ValidacaoUsuario.email,
                onChanged: (_) => _viewModel.limparErro(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _senha,
                obscureText: !_senhaVisivel,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: 'Senha',
                  suffixIcon: IconButton(
                    tooltip: _senhaVisivel ? 'Ocultar senha' : 'Mostrar senha',
                    icon: Icon(
                      _senhaVisivel
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _senhaVisivel = !_senhaVisivel),
                  ),
                ),
                validator: (valor) =>
                    ValidacaoUsuario.obrigatorio(valor, 'a senha'),
                onChanged: (_) => _viewModel.limparErro(),
                onFieldSubmitted: (_) => _entrar(),
              ),
              if (_viewModel.erro != null) ...[
                const SizedBox(height: 16),
                Aviso(texto: _viewModel.erro!, tipo: TipoAviso.erro),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _viewModel.enviando ? null : _entrar,
                child: _viewModel.enviando
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Entrar'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _viewModel.enviando ? null : _criarConta,
                child: const Text('Ainda não tem conta? Cadastre-se'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
