import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/usuario.dart';
import '../services/usuario_services.dart';
import '../services/validacao_usuario.dart';
import '../view_models/perfil_view_model.dart';
import 'widgets/usuario_widgets.dart';

/// RF15 - Perfil do aluno ou perfil profissional do instrutor.
class PerfilScreen extends StatefulWidget {
  const PerfilScreen({
    super.key,
    required this.service,
    required this.usuario,
    required this.perfil,
    this.aoAtualizarUsuario,
  });

  final PerfilService service;
  final UsuarioSessao usuario;

  /// [PerfilUsuario.aluno] ou [PerfilUsuario.instrutor].
  final PerfilUsuario perfil;

  /// Avisado quando nome, e-mail ou telefone mudam.
  final ValueChanged<UsuarioSessao>? aoAtualizarUsuario;

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  late final _viewModel = PerfilViewModel(
    service: widget.service,
    usuario: widget.usuario,
    perfil: widget.perfil,
  );
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _telefone = TextEditingController();
  final _cpf = TextEditingController();
  final _cidade = TextEditingController();
  final _credenciamento = TextEditingController();
  final _valorHora = TextEditingController();

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    await _viewModel.carregar();
    if (mounted && _viewModel.carregado) _preencher();
  }

  void _preencher() {
    final usuario = _viewModel.usuario;
    _nome.text = usuario.nome;
    _email.text = usuario.email;
    _telefone.text = formatarTelefone(usuario.telefone);
    final aluno = _viewModel.aluno;
    if (aluno != null) {
      _cpf.text = aluno.cpf;
      _cidade.text = aluno.cidade;
    }
    final profissional = _viewModel.profissional;
    if (profissional != null) {
      _credenciamento.text = profissional.credenciamentoDetran;
      _valorHora.text = valorParaCampo(profissional.valorHora);
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    for (final campo in [
      _nome,
      _email,
      _telefone,
      _cpf,
      _cidade,
      _credenciamento,
      _valorHora,
    ]) {
      campo.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final anterior = _viewModel.usuario;
    final ok = await _viewModel.salvar(
      nome: _nome.text,
      email: _email.text,
      telefone: _telefone.text,
      cpf: _cpf.text,
      cidade: _cidade.text,
      credenciamentoDetran: _credenciamento.text,
      valorHora: _valorHora.text,
    );
    if (!ok || !mounted) return;
    if (!identical(anterior, _viewModel.usuario)) {
      widget.aoAtualizarUsuario?.call(_viewModel.usuario);
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Perfil atualizado.')));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) => PaginaApp(
      titulo: _viewModel.ehInstrutor ? 'Perfil profissional' : 'Meu perfil',
      rodape: _viewModel.carregado
          ? FilledButton(
              onPressed: _viewModel.salvando ? null : _salvar,
              child: _viewModel.salvando
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Salvar alterações'),
            )
          : null,
      child: _conteudo(),
    ),
  );

  Widget _conteudo() {
    if (_viewModel.carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!_viewModel.carregado) {
      return ErroComNovaTentativa(
        mensagem: _viewModel.erroCarga ?? 'Não foi possível carregar o perfil.',
        onTentar: _carregar,
      );
    }
    final profissional = _viewModel.profissional;
    return Form(
      key: _form,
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
            Row(
              children: [
                AvatarIniciais(nome: _viewModel.usuario.nome, tamanho: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _viewModel.usuario.nome,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final perfil in _viewModel.usuario.perfis)
                            Selo(
                              texto: perfil.rotulo,
                              fundo: AppCores.superficieSuave,
                              cor: AppCores.textoMedio,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (profissional != null && profissional.incompleto) ...[
              const SizedBox(height: 16),
              const Aviso(
                texto:
                    'Complete o credenciamento DETRAN e o valor da hora-aula '
                    'para aparecer corretamente na busca dos alunos.',
              ),
            ],
            const SizedBox(height: 20),
            const RotuloSecao('Contato'),
            const SizedBox(height: 10),
            _campo(_nome, 'Nome completo', ValidacaoUsuario.nome),
            _campo(
              _email,
              'E-mail',
              ValidacaoUsuario.email,
              teclado: TextInputType.emailAddress,
            ),
            _campo(
              _telefone,
              'Telefone com DDD',
              ValidacaoUsuario.telefone,
              teclado: TextInputType.phone,
            ),
            const SizedBox(height: 6),
            if (_viewModel.ehInstrutor)
              ..._camposProfissionais()
            else
              ..._camposAluno(),
            if (_viewModel.erro != null) ...[
              const SizedBox(height: 16),
              Aviso(texto: _viewModel.erro!, tipo: TipoAviso.erro),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _camposAluno() => [
    const RotuloSecao('Dados do aluno'),
    const SizedBox(height: 10),
    _campo(_cpf, 'CPF', ValidacaoUsuario.cpf, teclado: TextInputType.number),
    _campo(
      _cidade,
      'Cidade',
      (valor) => ValidacaoUsuario.obrigatorio(valor, 'a cidade'),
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
      erro: ValidacaoUsuario.dataNascimento(_viewModel.dataNascimento),
    ),
  ];

  List<Widget> _camposProfissionais() => [
    const RotuloSecao('Dados profissionais'),
    const SizedBox(height: 10),
    _campo(
      _credenciamento,
      'Credenciamento DETRAN',
      ValidacaoUsuario.credenciamento,
    ),
    CampoCategoria(
      rotulo: 'Categoria em que dá aulas',
      valor: _viewModel.categoria,
      onChanged: _viewModel.escolherCategoria,
      validator: ValidacaoUsuario.categoria,
    ),
    const SizedBox(height: 14),
    _campo(
      _valorHora,
      'Valor da hora-aula (R\$)',
      ValidacaoUsuario.valorHora,
      teclado: const TextInputType.numberWithOptions(decimal: true),
      dica: '95,00',
    ),
  ];

  Widget _campo(
    TextEditingController controller,
    String rotulo,
    FormFieldValidator<String> validator, {
    TextInputType? teclado,
    String? dica,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      keyboardType: teclado,
      decoration: InputDecoration(labelText: rotulo, hintText: dica),
      validator: validator,
    ),
  );
}
