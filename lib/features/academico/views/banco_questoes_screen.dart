import 'package:flutter/material.dart';

import '../../aulas/views/widgets/aulas_widgets.dart';
import '../models/questao.dart';
import '../services/questao_service_local.dart';
import '../services/simulado_service_local.dart';
import '../view_models/banco_questoes_view_model.dart';
import 'editar_questao_screen.dart';

/// RF18 - Banco de questões dos simulados (perfil Admin).
class BancoQuestoesScreen extends StatefulWidget {
  const BancoQuestoesScreen({super.key, required this.service});

  final QuestaoServiceLocal service;

  @override
  State<BancoQuestoesScreen> createState() => _BancoQuestoesScreenState();
}

class _BancoQuestoesScreenState extends State<BancoQuestoesScreen> {
  late final _viewModel = BancoQuestoesViewModel(service: widget.service);

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _editar([Questao? questao]) async {
    final salva = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            EditarQuestaoScreen(service: widget.service, questao: questao),
      ),
    );
    if (!mounted) return;
    _viewModel.atualizar();
    if (salva == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            questao == null ? 'Questão adicionada ao banco.' : 'Questão atualizada. Os próximos simulados já usam a nova versão.',
          ),
        ),
      );
    }
  }

  Future<void> _remover(Questao questao) async {
    final confirmado = await confirmarAcaoAula(
      context,
      titulo: 'Remover questão?',
      mensagem: 'A questão deixa de ser sorteada nos próximos simulados. Resultados já registrados não mudam.',
      acao: 'Remover questão',
    );
    if (!confirmado || !mounted) return;
    if (_viewModel.remover(questao)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Questão removida.')));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final tema = Theme.of(context);
      final questoes = _viewModel.questoes;
      return AulasPagina(
        titulo: 'Banco de questões',
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              '${_viewModel.totalNoBanco} questões no banco',
              style: tema.textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _editar(),
              icon: const Icon(Icons.add),
              label: const Text('Nova questão'),
            ),
            if (_viewModel.totalNoBanco <
                SimuladoServiceLocal.questoesPorSimulado) ...[
              const SizedBox(height: 16),
              const AvisoAulas(
                texto: 'Com menos de 5 questões no banco, os alunos não conseguem iniciar simulados.',
                erro: true,
              ),
            ],
            if (_viewModel.erro != null) ...[
              const SizedBox(height: 16),
              AvisoAulas(texto: _viewModel.erro!, erro: true),
            ],
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar no enunciado',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: _viewModel.buscar,
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filtro(null, 'Todas'),
                  for (final categoria in categoriasQuestao)
                    _filtro(categoria, categoria),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (questoes.isEmpty)
              const AvisoAulas(
                texto: 'Nenhuma questão encontrada para estes filtros.',
              ),
            for (final questao in questoes)
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${questao.id} • ${questao.categoria.toUpperCase()}',
                        style: tema.textTheme.labelSmall?.copyWith(
                          color: tema.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        questao.enunciado,
                        style: tema.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${questao.opcoes.length} opções • Correta: ${questao.opcaoCorreta.texto}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.bodySmall,
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(
                            onPressed: () => _editar(questao),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Editar'),
                          ),
                          TextButton.icon(
                            onPressed: () => _remover(questao),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Remover'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _filtro(String? categoria, String rotulo) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(rotulo),
      selected: _viewModel.categoria == categoria,
      onSelected: (_) => _viewModel.filtrarCategoria(categoria),
    ),
  );
}
