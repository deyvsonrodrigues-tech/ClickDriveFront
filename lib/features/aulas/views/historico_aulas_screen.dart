import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../services/aula_service.dart';
import '../view_models/historico_aulas_view_model.dart';
import 'aula_detalhe_screen.dart';
import 'widgets/aulas_widgets.dart';

class HistoricoAulasScreen extends StatefulWidget {
  const HistoricoAulasScreen({
    super.key,
    required this.service,
    required this.sessao,
  });

  final AulaService service;
  final SessaoAulas sessao;

  @override
  State<HistoricoAulasScreen> createState() => _HistoricoAulasScreenState();
}

class _HistoricoAulasScreenState extends State<HistoricoAulasScreen> {
  late final _viewModel = HistoricoAulasViewModel(
    service: widget.service,
    sessao: widget.sessao,
  );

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

  Future<void> _filtrarPeriodo() async {
    final agora = _viewModel.agora;
    final atual = _viewModel.periodo;
    final periodo = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(agora.year + 2, 12, 31),
      initialDateRange: atual == null
          ? null
          : DateTimeRange(start: atual.inicio, end: atual.fim),
      helpText: 'Filtrar aulas por período',
      cancelText: 'Voltar',
      confirmText: 'Aplicar',
      saveText: 'Aplicar',
      fieldStartLabelText: 'Data inicial',
      fieldEndLabelText: 'Data final',
    );
    if (periodo != null && mounted) {
      _viewModel.filtrarPeriodo(PeriodoAulas(periodo.start, periodo.end));
    }
  }

  Future<void> _abrirAula(Aula aula) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AulaDetalheScreen(
          service: widget.service,
          sessao: widget.sessao,
          aulaId: aula.id,
        ),
      ),
    );
    if (mounted) _viewModel.atualizar();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final aulas = _viewModel.aulas;
      final periodo = _viewModel.periodo;
      return AulasPagina(
        titulo: _viewModel.titulo,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                _viewModel.descricao,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _filtro(null, 'Todas'),
                  for (final status in StatusAula.values)
                    _filtro(status, status.rotulo),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _filtrarPeriodo,
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      periodo == null
                          ? 'Filtrar período'
                          : '${dataAula(periodo.inicio)} a ${dataAula(periodo.fim)}',
                    ),
                  ),
                  if (periodo != null)
                    TextButton(
                      onPressed: () => _viewModel.filtrarPeriodo(null),
                      child: const Text('Limpar período'),
                    ),
                  Text('${aulas.length} aula(s)'),
                ],
              ),
            ),
            Expanded(
              child:
                  (_viewModel.carregando && !_viewModel.carregou) ||
                      (_viewModel.erro != null && !_viewModel.carregando)
                  ? EstadoAulas(
                      erro: _viewModel.carregando ? null : _viewModel.erro,
                      aoTentarNovamente: _viewModel.carregar,
                    )
                  : aulas.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [
                        AvisoAulas(
                          texto: 'Nenhuma aula encontrada para estes filtros. Selecione outro status ou período.',
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: aulas.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, indice) => AulaCard(
                        aula: aulas[indice],
                        perfil: widget.sessao.perfil,
                        onTap: () => _abrirAula(aulas[indice]),
                      ),
                    ),
            ),
          ],
        ),
      );
    },
  );

  Widget _filtro(StatusAula? status, String rotulo) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(rotulo),
      selected: _viewModel.status == status,
      onSelected: (_) => _viewModel.filtrarStatus(status),
    ),
  );
}
