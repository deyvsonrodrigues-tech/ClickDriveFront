import 'package:flutter/material.dart';

import '../services/dica_service.dart';
import '../services/dica_service_local.dart';
import '../view_models/dicas_view_model.dart';
import 'dica_detalhe_screen.dart';
import 'widgets/dica_card.dart';

/// RF04 - Visualização de dicas de trânsito organizadas por categoria.
class DicasScreen extends StatefulWidget {
  const DicasScreen({super.key, this.service = const DicaServiceLocal()});

  final DicaService service;

  @override
  State<DicasScreen> createState() => _DicasScreenState();
}

class _DicasScreenState extends State<DicasScreen> {
  late final _viewModel = DicasViewModel(widget.service);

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dicas de trânsito')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Buscar dica',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: _viewModel.buscar,
                    ),
                  ),
                  _buildCategorias(),
                  const SizedBox(height: 4),
                  Expanded(child: _buildConteudo()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategorias() {
    if (_viewModel.categorias.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _chip(null, 'Todas'),
          for (final categoria in _viewModel.categorias)
            _chip(categoria.id, categoria.nome),
        ],
      ),
    );
  }

  Widget _chip(int? id, String rotulo) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(rotulo),
        selected: _viewModel.categoriaSelecionada == id,
        onSelected: (_) => _viewModel.selecionarCategoria(id),
      ),
    );
  }

  Widget _buildConteudo() {
    if (_viewModel.carregando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_viewModel.erro != null) {
      return _Mensagem(
        icone: Icons.cloud_off,
        texto: _viewModel.erro!,
        acao: FilledButton.icon(
          onPressed: _viewModel.carregar,
          icon: const Icon(Icons.refresh),
          label: const Text('Tentar novamente'),
        ),
      );
    }

    final dicas = _viewModel.dicas;
    if (dicas.isEmpty) {
      return RefreshIndicator(
        onRefresh: _viewModel.carregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 48),
            _Mensagem(
              icone: Icons.lightbulb_outline,
              texto: _viewModel.busca.isNotEmpty
                  ? 'Nenhuma dica encontrada para "${_viewModel.busca}".'
                  : 'Nenhuma dica cadastrada nesta categoria.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _viewModel.carregar,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: dicas.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final dica = dicas[index];
          return DicaCard(
            dica: dica,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => DicaDetalheScreen(dica: dica)),
            ),
          );
        },
      ),
    );
  }
}

class _Mensagem extends StatelessWidget {
  const _Mensagem({required this.icone, required this.texto, this.acao});

  final IconData icone;
  final String texto;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 48, color: cores.outline),
            const SizedBox(height: 12),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: TextStyle(color: cores.onSurfaceVariant),
            ),
            if (acao != null) ...[const SizedBox(height: 16), acao!],
          ],
        ),
      ),
    );
  }
}
