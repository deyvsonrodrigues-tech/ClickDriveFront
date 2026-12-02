import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/dica.dart';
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

  void _abrir(Dica dica) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DicaDetalheScreen(dica: dica)),
    );
  }

  @override
  Widget build(BuildContext context) => PaginaApp(
    titulo: 'Dicas de trânsito',
    child: ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppMedidas.margemTela,
              12,
              AppMedidas.margemTela,
              12,
            ),
            child: CampoBusca(
              dica: 'Buscar dica',
              onChanged: _viewModel.buscar,
            ),
          ),
          if (_viewModel.categorias.isNotEmpty)
            FiltrosPilula<int?>(
              opcoes: [
                (null, 'Todas'),
                for (final categoria in _viewModel.categorias)
                  (categoria.id, categoria.nome),
              ],
              selecionado: _viewModel.categoriaSelecionada,
              onSelecionar: _viewModel.selecionarCategoria,
            ),
          const SizedBox(height: 8),
          Expanded(child: _conteudo()),
        ],
      ),
    ),
  );

  Widget _conteudo() {
    if (_viewModel.carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_viewModel.erro != null) {
      return Center(
        child: EstadoVazio(
          icone: Icons.cloud_off_rounded,
          titulo: _viewModel.erro!,
          acao: FilledButton.icon(
            onPressed: _viewModel.carregar,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Tentar novamente'),
          ),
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
            EstadoVazio(
              icone: Icons.lightbulb_outline_rounded,
              titulo: _viewModel.busca.isNotEmpty
                  ? 'Nenhuma dica encontrada para "${_viewModel.busca}".'
                  : 'Nenhuma dica cadastrada nesta categoria.',
            ),
          ],
        ),
      );
    }

    final [destaque, ...demais] = dicas;
    return RefreshIndicator(
      onRefresh: _viewModel.carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppMedidas.margemTela,
          8,
          AppMedidas.margemTela,
          24,
        ),
        children: [
          DicaDestaque(dica: destaque, onTap: () => _abrir(destaque)),
          if (demais.isNotEmpty) ...[
            const SizedBox(height: 16),
            Cartao(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < demais.length; i++) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    DicaLinha(dica: demais[i], onTap: () => _abrir(demais[i])),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
