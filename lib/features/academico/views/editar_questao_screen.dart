import 'package:flutter/material.dart';

import '../../aulas/views/widgets/aulas_widgets.dart';
import '../models/questao.dart';
import '../services/questao_service_local.dart';
import '../view_models/editar_questao_view_model.dart';

/// RF18 - Cadastro e edição de questão.
class EditarQuestaoScreen extends StatefulWidget {
  const EditarQuestaoScreen({super.key, required this.service, this.questao});

  final QuestaoServiceLocal service;
  final Questao? questao;

  @override
  State<EditarQuestaoScreen> createState() => _EditarQuestaoScreenState();
}

class _EditarQuestaoScreenState extends State<EditarQuestaoScreen> {
  late final _viewModel = EditarQuestaoViewModel(
    service: widget.service,
    questao: widget.questao,
  );
  final _formulario = GlobalKey<FormState>();
  late final _enunciado = TextEditingController(
    text: widget.questao?.enunciado ?? '',
  );
  late final _opcoes = [
    for (var i = 0; i < QuestaoServiceLocal.maximoOpcoes; i++)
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

  void _salvar() {
    if (!_formulario.currentState!.validate()) return;
    final salva = _viewModel.salvar(
      enunciado: _enunciado.text,
      opcoes: [for (final controlador in _opcoes) controlador.text],
    );
    if (salva) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AulasPagina(
    titulo: _viewModel.titulo,
    child: Form(
      key: _formulario,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextFormField(
              controller: _enunciado,
              maxLength: 500,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Enunciado',
                border: OutlineInputBorder(),
              ),
              validator: EditarQuestaoViewModel.validarEnunciado,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _viewModel.categoria,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Categoria',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final categoria in categoriasQuestao)
                  DropdownMenuItem(value: categoria, child: Text(categoria)),
              ],
              onChanged: (categoria) {
                if (categoria != null) {
                  _viewModel.selecionarCategoria(categoria);
                }
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Opções — marque a correta',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            RadioGroup<int>(
              groupValue: _viewModel.indiceCorreta,
              onChanged: (indice) {
                if (indice != null) _viewModel.marcarCorreta(indice);
              },
              child: Column(
                children: [
                  for (var i = 0; i < _viewModel.quantidadeOpcoes; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Radio<int>(value: i),
                          Expanded(
                            child: TextFormField(
                              controller: _opcoes[i],
                              decoration: InputDecoration(
                                labelText: 'Opção ${_letras[i]}',
                                border: const OutlineInputBorder(),
                              ),
                              validator: EditarQuestaoViewModel.validarOpcao,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                if (_viewModel.podeAdicionarOpcao)
                  TextButton.icon(
                    onPressed: _viewModel.adicionarOpcao,
                    icon: const Icon(Icons.add),
                    label: const Text('Adicionar opção'),
                  ),
                if (_viewModel.podeRemoverOpcao)
                  TextButton.icon(
                    onPressed: _viewModel.removerOpcao,
                    icon: const Icon(Icons.remove),
                    label: const Text('Remover última opção'),
                  ),
              ],
            ),
            const AvisoAulas(
              texto:
                  'Cada questão tem de 4 a 5 opções e exatamente uma correta.',
            ),
            if (_viewModel.erro != null) ...[
              const SizedBox(height: 16),
              AvisoAulas(texto: _viewModel.erro!, erro: true),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _salvar,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Salvar questão'),
            ),
          ],
        ),
      ),
    ),
  );
}
