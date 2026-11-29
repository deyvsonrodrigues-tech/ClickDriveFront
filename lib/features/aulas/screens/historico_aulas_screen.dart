import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../services/aula_service_local.dart';
import '../widgets/aulas_widgets.dart';
import 'aula_detalhe_screen.dart';

class HistoricoAulasScreen extends StatefulWidget {
  const HistoricoAulasScreen({
    super.key,
    required this.service,
    required this.sessao,
  });

  final AulaServiceLocal service;
  final SessaoAulas sessao;

  @override
  State<HistoricoAulasScreen> createState() => _HistoricoAulasScreenState();
}

class _HistoricoAulasScreenState extends State<HistoricoAulasScreen> {
  late StatusAula? _status = widget.sessao.perfil == PerfilAulas.instrutor
      ? StatusAula.solicitada
      : null;
  DateTimeRange? _periodo;

  Future<void> _filtrarPeriodo() async {
    final agora = widget.service.agora;
    final periodo = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(agora.year + 2, 12, 31),
      initialDateRange: _periodo,
      helpText: 'Filtrar aulas por período',
      cancelText: 'Voltar',
      confirmText: 'Aplicar',
      saveText: 'Aplicar',
      fieldStartLabelText: 'Data inicial',
      fieldEndLabelText: 'Data final',
    );
    if (periodo != null && mounted) setState(() => _periodo = periodo);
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
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final aulas = widget.service.listarAulas(widget.sessao).where((aula) {
      final data = DateUtils.dateOnly(aula.inicio);
      return (_status == null || aula.status == _status) &&
          (_periodo == null ||
              !data.isBefore(_periodo!.start) && !data.isAfter(_periodo!.end));
    }).toList();
    final instrutor = widget.sessao.perfil == PerfilAulas.instrutor;
    return AulasPagina(
      titulo: instrutor ? 'Solicitações de aula' : 'Minhas aulas',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              instrutor
                  ? 'Confira os dados antes de aceitar ou recusar.'
                  : 'Acompanhe suas solicitações e seu histórico.',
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
                    _periodo == null
                        ? 'Filtrar período'
                        : '${dataAula(_periodo!.start)} a ${dataAula(_periodo!.end)}',
                  ),
                ),
                if (_periodo != null)
                  TextButton(
                    onPressed: () => setState(() => _periodo = null),
                    child: const Text('Limpar período'),
                  ),
                Text('${aulas.length} aula(s)'),
              ],
            ),
          ),
          Expanded(
            child: aulas.isEmpty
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
  }

  Widget _filtro(StatusAula? status, String rotulo) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(rotulo),
      selected: _status == status,
      onSelected: (_) => setState(() => _status = status),
    ),
  );
}
