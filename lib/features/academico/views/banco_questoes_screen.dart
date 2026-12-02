import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/questao.dart';
import '../models/regras.dart';
import '../services/academico_services.dart';
import '../view_models/banco_questoes_view_model.dart';
import 'editar_questao_screen.dart';

/// RF18 - Banco de questões dos simulados (perfil Admin).
///
/// No celular o editor abre em tela cheia; a partir de 960 px de largura ele
/// fica num painel ao lado da lista.
class BancoQuestoesScreen extends StatefulWidget {
  const BancoQuestoesScreen({super.key, required this.service});

  final QuestaoService service;

  static const larguraPainel = 960.0;

  @override
  State<BancoQuestoesScreen> createState() => _BancoQuestoesScreenState();
}

class _BancoQuestoesScreenState extends State<BancoQuestoesScreen> {
  late final _viewModel = BancoQuestoesViewModel(service: widget.service);

  bool get _largo =>
      MediaQuery.sizeOf(context).width >= BancoQuestoesScreen.larguraPainel;

  @override
  void initState() {
    super.initState();
    _viewModel.carregar();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _avisar(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  void _tratarResultado(ResultadoEdicao? resultado) {
    switch (resultado) {
      case QuestaoSalva(:final questao, :final nova):
        _viewModel.atualizar(idSalvo: _largo ? questao.id : null);
        _avisar(
          nova ? 'Questão adicionada ao banco.' : 'Questão atualizada. Os próximos simulados já usam a nova versão.',
        );
      case QuestaoExcluida():
        _viewModel.atualizar();
        _avisar('Questão removida.');
      case null:
        _viewModel.atualizar();
    }
  }

  Future<void> _abrir([Questao? questao]) async {
    if (_largo) {
      questao == null
          ? _viewModel.novaQuestao()
          : _viewModel.selecionar(questao);
      return;
    }
    final resultado = await Navigator.of(context).push<ResultadoEdicao>(
      MaterialPageRoute(
        builder: (_) =>
            EditarQuestaoScreen(service: widget.service, questao: questao),
      ),
    );
    if (mounted) _tratarResultado(resultado);
  }

  Future<void> _remover(Questao questao) async {
    final confirmado = await confirmar(
      context,
      titulo: 'Remover questão?',
      mensagem: 'A questão deixa de ser sorteada nos próximos simulados. Resultados já registrados não mudam.',
      acao: 'Remover',
      destrutiva: true,
    );
    if (!confirmado || !mounted) return;
    if (await _viewModel.remover(questao) && mounted) {
      _avisar('Questão removida.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final largo = _largo;
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => PaginaApp(
        titulo: 'Banco de questões',
        larguraMaxima: largo ? 1240 : AppMedidas.larguraMaxima,
        acoes: [
          if (largo)
            FilledButton.icon(
              onPressed: () => _abrir(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nova questão'),
            ),
        ],
        botaoFlutuante: largo
            ? null
            : FloatingActionButton.extended(
                onPressed: () => _abrir(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Nova questão'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppMedidas.raioCartao),
                ),
              ),
        child: largo
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: _lista(largo: true)),
                  Expanded(
                    flex: 2,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        0,
                        12,
                        AppMedidas.margemTela,
                        24,
                      ),
                      child: _painel(),
                    ),
                  ),
                ],
              )
            : _lista(largo: false),
      ),
    );
  }

  Widget _painel() {
    if (!_viewModel.editorAberto) {
      return const Cartao(
        sombra: false,
        child: EstadoVazio(
          icone: Icons.edit_note_rounded,
          titulo: 'Selecione uma questão',
          texto: 'Escolha uma questão na lista para editar, ou crie uma nova.',
        ),
      );
    }
    final questao = _viewModel.selecionada;
    return EditorQuestao(
      key: ValueKey(questao?.id ?? 'nova'),
      service: widget.service,
      questao: questao,
      emPainel: true,
      aoConcluir: _tratarResultado,
      aoFechar: _viewModel.fecharEditor,
    );
  }

  Widget _lista({required bool largo}) {
    final tema = Theme.of(context);
    final questoes = _viewModel.questoes;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppMedidas.margemTela,
        8,
        largo ? 24 : AppMedidas.margemTela,
        largo ? 24 : 96,
      ),
      children: [
        Text(
          '${_viewModel.totalNoBanco} questões · cada simulado sorteia '
          '${RegrasSimulado.questoesPorSimulado}',
          style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        CampoBusca(dica: 'Buscar no enunciado', onChanged: _viewModel.buscar),
        const SizedBox(height: 12),
        FiltrosPilula<String?>(
          padding: EdgeInsets.zero,
          opcoes: [
            (null, 'Todas  ${_viewModel.totalNoBanco}'),
            for (final categoria in categoriasQuestao)
              (categoria, '$categoria  ${_viewModel.quantidade(categoria)}'),
          ],
          selecionado: _viewModel.categoria,
          onSelecionar: _viewModel.filtrarCategoria,
        ),
        if (!_viewModel.carregando &&
            _viewModel.erro == null &&
            _viewModel.totalNoBanco < RegrasSimulado.questoesPorSimulado) ...[
          const SizedBox(height: 12),
          const Aviso(
            texto: 'Com menos de 5 questões no banco, os alunos não conseguem iniciar simulados.',
            tipo: TipoAviso.erro,
          ),
        ],
        if (_viewModel.erro != null) ...[
          const SizedBox(height: 12),
          Aviso(texto: _viewModel.erro!, tipo: TipoAviso.erro),
        ],
        const SizedBox(height: 14),
        if (_viewModel.carregando && _viewModel.totalNoBanco == 0)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_viewModel.erro != null && _viewModel.totalNoBanco == 0)
          Cartao(
            sombra: false,
            child: EstadoVazio(
              icone: Icons.cloud_off_rounded,
              titulo: 'Não foi possível carregar as questões.',
              acao: FilledButton.icon(
                onPressed: _viewModel.carregar,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tentar novamente'),
              ),
            ),
          )
        else if (questoes.isEmpty)
          const Cartao(
            sombra: false,
            child: EstadoVazio(
              icone: Icons.search_off_rounded,
              titulo: 'Nenhuma questão encontrada para estes filtros.',
            ),
          )
        else
          Cartao(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < questoes.length; i++) ...[
                  if (i > 0) const Divider(),
                  _LinhaQuestao(
                    questao: questoes[i],
                    selecionada:
                        largo && _viewModel.selecionada?.id == questoes[i].id,
                    onTap: () => _abrir(questoes[i]),
                    onEditar: () => _abrir(questoes[i]),
                    onRemover: () => _remover(questoes[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _LinhaQuestao extends StatelessWidget {
  const _LinhaQuestao({
    required this.questao,
    required this.selecionada,
    required this.onTap,
    required this.onEditar,
    required this.onRemover,
  });

  final Questao questao;
  final bool selecionada;
  final VoidCallback onTap;
  final VoidCallback onEditar;
  final VoidCallback onRemover;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final destaque = selecionada ? AppCores.vermelho700 : null;
    return Material(
      color: selecionada ? const Color(0xFFFFFBFA) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: selecionada
              ? const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: AppCores.vermelho600, width: 3),
                  ),
                )
              : null,
          padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${questao.id} · ${questao.categoria.toUpperCase()}',
                      style: tema.textTheme.labelSmall?.copyWith(
                        fontSize: 11,
                        color: destaque ?? tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      questao.enunciado,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${questao.opcoes.length} opções · Correta: ${questao.opcaoCorreta.texto}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<VoidCallback>(
                tooltip: 'Mais ações da questão ${questao.id}',
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (acao) => acao(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: onEditar,
                    child: const ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Editar'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: onRemover,
                    child: const ListTile(
                      leading: Icon(Icons.delete_outline_rounded),
                      title: Text('Remover'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
