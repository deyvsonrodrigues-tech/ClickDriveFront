import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../services/usuario_services.dart';
import '../services/validacao_usuario.dart';
import '../view_models/cadastro_view_model.dart';
import 'widgets/usuario_widgets.dart';

/// RF01 - Cadastro de novo usuário (nasce com perfil de aluno).
///
/// Ao concluir, volta para o login devolvendo o e-mail cadastrado.
class CadastroScreen extends StatefulWidget {
  const CadastroScreen({super.key, required this.service});

  final AutenticacaoService service;

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  late final _viewModel = CadastroViewModel(widget.service);
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _telefone = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  final _cpf = TextEditingController();
  final _cidade = TextEditingController();
  bool _tentouEnviar = false;

  @override
  void dispose() {
    _viewModel.dispose();
    for (final campo in [
      _nome,
      _email,
      _telefone,
      _senha,
      _confirmacao,
      _cpf,
      _cidade,
    ]) {
      campo.dispose();
    }
    super.dispose();
  }

  Future<void> _cadastrar() async {
    FocusScope.of(context).unfocus();
    setState(() => _tentouEnviar = true);
    final dataValida =
        ValidacaoUsuario.dataNascimento(_viewModel.dataNascimento) == null;
    if (!_form.currentState!.validate() || !dataValida) return;
    final usuario = await _viewModel.cadastrar(
      nome: _nome.text,
      email: _email.text,
      senha: _senha.text,
      telefone: _telefone.text,
      cpf: _cpf.text,
      cidade: _cidade.text,
    );
    if (usuario != null && mounted) Navigator.of(context).pop(usuario.email);
  }

  Widget _campo(
    TextEditingController controller,
    String rotulo,
    FormFieldValidator<String> validator, {
    TextInputType? teclado,
    bool senha = false,
    List<String>? autofill,
    String? dica,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      keyboardType: teclado,
      obscureText: senha,
      autofillHints: autofill,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: rotulo, hintText: dica),
      validator: validator,
    ),
  );

  @override
  Widget build(BuildContext context) => PaginaApp(
    titulo: 'Criar conta',
    rodape: ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => FilledButton(
        onPressed: _viewModel.enviando ? null : _cadastrar,
        child: _viewModel.enviando
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Cadastrar'),
      ),
    ),
    child: ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Form(
        key: _form,
        autovalidateMode: _tentouEnviar
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        // Coluna (e não ListView) para que todos os campos existam e sejam
        // validados, mesmo os que estão fora da tela.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppMedidas.margemTela,
            12,
            AppMedidas.margemTela,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Aviso(
                texto:
                    'Sua conta começa com o perfil de aluno. Para dar aulas, '
                    'envie depois uma candidatura a instrutor.',
              ),
              const SizedBox(height: 20),
              const RotuloSecao('Dados de acesso'),
              const SizedBox(height: 10),
              _campo(
                _nome,
                'Nome completo',
                ValidacaoUsuario.nome,
                autofill: const [AutofillHints.name],
              ),
              _campo(
                _email,
                'E-mail',
                ValidacaoUsuario.email,
                teclado: TextInputType.emailAddress,
                autofill: const [AutofillHints.email],
              ),
              _campo(
                _telefone,
                'Telefone com DDD',
                ValidacaoUsuario.telefone,
                teclado: TextInputType.phone,
                autofill: const [AutofillHints.telephoneNumber],
                dica: '(62) 99999-0000',
              ),
              _campo(
                _senha,
                'Senha',
                ValidacaoUsuario.senha,
                senha: true,
                autofill: const [AutofillHints.newPassword],
                dica:
                    'Pelo menos ${ValidacaoUsuario.tamanhoMinimoSenha} caracteres',
              ),
              _campo(
                _confirmacao,
                'Confirmar senha',
                (valor) =>
                    ValidacaoUsuario.confirmacaoSenha(valor, _senha.text),
                senha: true,
              ),
              const SizedBox(height: 6),
              const RotuloSecao('Dados do aluno'),
              const SizedBox(height: 10),
              _campo(
                _cpf,
                'CPF',
                ValidacaoUsuario.cpf,
                teclado: TextInputType.number,
                dica: '000.000.000-00',
              ),
              _campo(
                _cidade,
                'Cidade',
                (valor) => ValidacaoUsuario.obrigatorio(valor, 'a cidade'),
                autofill: const [AutofillHints.addressCity],
              ),
              CampoCategoria(
                rotulo: 'Categoria pretendida',
                valor: _viewModel.categoria,
                onChanged: _viewModel.escolherCategoria,
                validator: ValidacaoUsuario.categoria,
              ),
              const SizedBox(height: 14),
              CampoDataNascimento(
                valor: _viewModel.dataNascimento,
                onChanged: _viewModel.escolherDataNascimento,
                erro: _tentouEnviar
                    ? ValidacaoUsuario.dataNascimento(_viewModel.dataNascimento)
                    : null,
              ),
              if (_viewModel.erro != null) ...[
                const SizedBox(height: 16),
                Aviso(texto: _viewModel.erro!, tipo: TipoAviso.erro),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
