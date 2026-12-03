import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../services/aula_service.dart';
import '../view_models/agenda_instrutor_view_model.dart';
import 'aula_detalhe_screen.dart';
import 'solicitar_aula_screen.dart';
import 'widgets/aulas_widgets.dart';

class AgendaInstrutorScreen extends StatefulWidget {
  const AgendaInstrutorScreen({
    super.key,
    required this.service,
    required this.sessao,
    required this.instrutorId,
  });

  final AulaService service;
  final SessaoAulas sessao;
  final int instrutorId;

  @override
  State<AgendaInstrutorScreen> createState() => _AgendaInstrutorScreenState();
}

class _AgendaInstrutorScreenState extends State<AgendaInstrutorScreen> {
  late final _viewModel = AgendaInstrutorViewModel(
    service: widget.service,
    sessao: widget.sessao,
    instrutorId: widget.instrutorId,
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

  Future<void> _solicitar(DateTime inicio) async {
    final id = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => SolicitarAulaScreen(
          service: widget.service,
          sessao: widget.sessao,
          instrutorId: widget.instrutorId,
          inicio: inicio,
        ),
      ),
    );
    if (!mounted) return;
    _viewModel.atualizar();
    if (id == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AulaDetalheScreen(
          service: widget.service,
          sessao: widget.sessao,
          aulaId: id,
        ),
      ),
    );
    if (mounted) _viewModel.atualizar();
  }

  Future<void> _escolherData() async {
    final hoje = _viewModel.hoje;
    final data = _viewModel.data;
    final escolhida = await showDatePicker(
      context: context,
      initialDate: data.isBefore(hoje) ? hoje : data,
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 365)),
      helpText: 'Escolha a data da aula',
      cancelText: 'Voltar',
      confirmText: 'Selecionar',
    );
    if (escolhida != null && mounted) _viewModel.selecionarData(escolhida);
  }

  @override
  Widget build(BuildContext context) {
    if (!_viewModel.perfilPermitido) {
      return const AulasPagina(
        titulo: 'Agenda',
        child: AvisoAulas(
          texto: 'A consulta para agendamento está disponível no perfil Aluno.',
        ),
      );
    }
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final instrutor = _viewModel.instrutor;
        if (instrutor == null) {
          return AulasPagina(
            titulo: 'Agenda do instrutor',
            child: EstadoAulas(
              erro: _viewModel.carregando ? null : _viewModel.erro,
              aoTentarNovamente: _viewModel.carregar,
            ),
          );
        }
        final horarios = _viewModel.horariosLivres;
        return AulasPagina(
          titulo: 'Agenda do instrutor',
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.directions_car_outlined, size: 32),
                      const SizedBox(height: 8),
                      Text(
                        instrutor.nome,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        'Instrutor aprovado • Categoria ${instrutor.categoria}',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${valorAula(instrutor.valorHora)} por aula • 1 hora',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Escolha um dia e horário',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _escolherData,
                icon: const Icon(Icons.calendar_month),
                label: Text(dataAula(_viewModel.data)),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final dia in _viewModel.semana)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            '${diasSemana[dia.data.weekday - 1].substring(0, 3)}\n${dia.data.day}',
                            textAlign: TextAlign.center,
                          ),
                          selected: dia.selecionado,
                          onSelected: dia.habilitado
                              ? (_) => _viewModel.selecionarData(dia.data)
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (_viewModel.carregando)
                const Center(child: CircularProgressIndicator())
              else if (_viewModel.erro != null) ...[
                AvisoAulas(texto: _viewModel.erro!, erro: true),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _viewModel.carregar,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Tentar novamente'),
                  ),
                ),
              ] else if (horarios.isEmpty)
                const AvisoAulas(
                  texto: 'Nenhum horário livre neste dia. Escolha outra data para consultar a agenda.',
                )
              else ...[
                Text(
                  '${horarios.length} horários livres',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final horario in horarios)
                      OutlinedButton(
                        onPressed: () => _solicitar(horario),
                        child: Text(horaAula(horario)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              const AvisoAulas(
                texto: 'Selecione um horário para revisar a solicitação. A aula será reservada e ficará aguardando a confirmação do instrutor.',
              ),
            ],
          ),
        );
      },
    );
  }
}
