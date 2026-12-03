import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/questao.dart';
import '../models/regras.dart';
import '../services/academico_services.dart';
import '../view_models/editar_questao_view_model.dart';

/// O que aconteceu no editor, para a lista reagir.
sealed class ResultadoEdicao {
  const ResultadoEdicao();
}

class QuestaoSalva extends ResultadoEdicao {
  const QuestaoSalva(this.questao, {required this.nova});

  final Questao questao;
  final bool nova;
}

class QuestaoExcluida extends ResultadoEdicao {
  const QuestaoExcluida();
}

/// RF18 - Editor em tela cheia (celular). Retorna um [ResultadoEdicao].
class EditarQuestaoScreen extends StatelessWidget {
  const EditarQuestaoScreen({super.key, required this.service, this.questao});

  final QuestaoService service;
  final Questao? questao;

  @override
  Widget build(BuildContext context) => EditorQuestao(
    service: service,
    questao: questao,
    emPainel: false,
    aoConcluir: (resultado) => Navigator.pop(context, resultado),
  );
}

/// Formulário de questão. Em tela cheia tem rodapé fixo; em painel (telas
/// largas, ao lado da lista) os botões ficam no próprio cartão.
class EditorQuestao extends StatefulWidget {
  const EditorQuestao({
    super.key,
    required this.service,
    required this.aoConcluir,
    this.questao,
    this.emPainel = false,
    this.aoFechar,
  });

  final QuestaoService service;
  final Questao? questao;
  final bool emPainel;
  final ValueChanged<ResultadoEdicao> aoConcluir;
  final VoidCallback? aoFechar;

  @override
  State<EditorQuestao> createState() => _EditorQuestaoState();
}

class _EditorQuestaoState extends State<EditorQuestao> {
  late final _viewModel = EditarQuestaoViewModel(
    service: widget.service,
    questao: widget.questao,
  );
  final _formulario = GlobalKey<FormState>();
  late final _enunciado = TextEditingController(
    text: widget.questao?.enunciado ?? '',
  );
  late final _opcoes = [
    for (var i = 0; i < RegrasQuestao.maximoOpcoes; i++)
      TextEditingController(text: _viewModel.textoInicialOpcao(i)),
  ];

  static const _letras = ['A', 'B', 'C', 'D', 'E'];

  @override
  void dispose() {
    _viewModel.dispose();
    _enunciado.dispose();
    for (final controlador in _opcoes) {
      controlador.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formulario.currentState!.validate()) return;
    final salva = await _viewModel.salvar(
      enunciado: _enunciado.text,
      opcoes: [for (final controlador in _opcoes) controlador.text],
    );
    if (salva != null && mounted) {
      widget.aoConcluir(QuestaoSalva(salva, nova: !_viewModel.editando));
    }
  }

  Future<void> _excluir() async {
    final confirmado = await confirmar(
      context,
      titulo: 'Excluir questão?',
      mensagem: 'A questão deixa de ser sorteada nos próximos simulados. Resultados já registrados não mudam.',
      acao: 'Excluir',
      destrutiva: true,
    );
    if (!confirmado || !mounted) return;
    if (await _viewModel.excluir() && mounted) {
      widget.aoConcluir(const QuestaoExcluida());
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) => _construir(context),
  );

  Widget _construir(BuildContext context) {
    final formulario = Form(
      key: _formulario,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _campos(),
        ),
      ),
    );

    if (widget.emPainel) {
      return Cartao(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.questao == null
                        ? 'Nova questão'
                        : 'Questão #${widget.questao!.id}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (_viewModel.editando)
                  TextButton.icon(
                    onPressed: _excluir,
                    style: TextButton.styleFrom(
                      foregroundColor: AppCores.vermelho700,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    label: const Text('Excluir'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            formulario,
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 10,
              children: [
                if (widget.aoFechar != null)
                  OutlinedButton(
                    onPressed: widget.aoFechar,
                    child: const Text('Descartar'),
                  ),
                FilledButton(
                  onPressed: _viewModel.salvando ? null : _salvar,
                  child: Text(
                    _viewModel.editando
                        ? 'Salvar alterações'
                        : 'Salvar questão',
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return PaginaApp(
      titulo: _viewModel.titulo,
      iconeVoltar: Icons.close_rounded,
      acoes: [
        if (_viewModel.editando)
          BotaoIcone(
            icone: Icons.delete_outline_rounded,
            tooltip: 'Excluir questão',
            cor: AppCores.vermelho700,
            onPressed: _excluir,
          ),
      ],
      rodape: FilledButton(
        onPressed: _viewModel.salvando ? null : _salvar,
        child: _viewModel.salvando
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Salvar questão'),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppMedidas.margemTela,
          12,
          AppMedidas.margemTela,
          24,
        ),
        children: [formulario],
      ),
    );
  }

  List<Widget> _campos() {
    final tema = Theme.of(context);
    return [
      DropdownButtonFormField<String>(
        initialValue: _viewModel.categoria,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Categoria'),
        items: [
          for (final categoria in _viewModel.categorias)
            DropdownMenuItem(value: categoria, child: Text(categoria)),
        ],
        onChanged: (categoria) {
          if (categoria != null) _viewModel.selecionarCategoria(categoria);
        },
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _enunciado,
        maxLength: 500,
        minLines: 2,
        maxLines: 5,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Enunciado',
          alignLabelWithHint: true,
        ),
        validator: EditarQuestaoViewModel.validarEnunciado,
      ),
      const SizedBox(height: 12),
      const Text('Alternativas', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 2),
      Text(
        'Toque no círculo para marcar a correta',
        style: TextStyle(
          fontSize: 12,
          color: tema.colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 10),
      RadioGroup<int>(
        groupValue: _viewModel.indiceCorreta,
        onChanged: (indice) {
          if (indice != null) _viewModel.marcarCorreta(indice);
        },
        child: Column(
          children: [
            for (var i = 0; i < _viewModel.quantidadeOpcoes; i++)
              _Alternativa(
                letra: _letras[i],
                indice: i,
                correta: _viewModel.indiceCorreta == i,
                controlador: _opcoes[i],
              ),
          ],
        ),
      ),
      Row(
        children: [
          if (_viewModel.podeAdicionarOpcao)
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFD8D1CB)),
                ),
                onPressed: _viewModel.adicionarOpcao,
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Adicionar opção'),
              ),
            ),
          if (_viewModel.podeAdicionarOpcao && _viewModel.podeRemoverOpcao)
            const SizedBox(width: 8),
          if (_viewModel.podeRemoverOpcao)
            Expanded(
              child: TextButton.icon(
                onPressed: _viewModel.removerOpcao,
                icon: const Icon(Icons.remove_rounded, size: 20),
                label: const Text('Remover última opção'),
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      const Aviso(
        texto: 'Cada questão tem de 4 a 5 opções e exatamente uma correta.',
      ),
      if (_viewModel.erro != null) ...[
        const SizedBox(height: 12),
        Aviso(texto: _viewModel.erro!, tipo: TipoAviso.erro),
      ],
    ];
  }
}

class _Alternativa extends StatelessWidget {
  const _Alternativa({
    required this.letra,
    required this.indice,
    required this.correta,
    required this.controlador,
  });

  final String letra;
  final int indice;
  final bool correta;
  final TextEditingController controlador;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
      decoration: BoxDecoration(
        color: correta ? const Color(0xFFF3FAF7) : AppCores.superficie,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: correta ? AppCores.verde : AppCores.bordaForte,
          width: correta ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Semantics(
            label: 'Marcar $letra como correta',
            child: Radio<int>(value: indice, activeColor: AppCores.verde),
          ),
          Expanded(
            child: TextFormField(
              controller: controlador,
              decoration: InputDecoration(
                labelText: 'Opção $letra',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              validator: EditarQuestaoViewModel.validarOpcao,
            ),
          ),
          if (correta)
            const Text(
              'Correta',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppCores.verdeTexto,
              ),
            ),
        ],
      ),
    ),
  );
}
