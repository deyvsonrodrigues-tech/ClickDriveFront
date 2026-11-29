import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../services/aula_service_local.dart';
import '../widgets/aulas_widgets.dart';
import 'aula_detalhe_screen.dart';
import 'solicitar_aula_screen.dart';

class AgendaInstrutorScreen extends StatefulWidget {
  const AgendaInstrutorScreen({
    super.key,
    required this.service,
    required this.sessao,
    required this.instrutorId,
  });

  final AulaServiceLocal service;
  final SessaoAulas sessao;
  final int instrutorId;

  @override
  State<AgendaInstrutorScreen> createState() => _AgendaInstrutorScreenState();
}

class _AgendaInstrutorScreenState extends State<AgendaInstrutorScreen> {
  late DateTime _data = DateUtils.dateOnly(
    widget.service.agora.add(const Duration(days: 1)),
  );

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
    setState(() {});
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
    if (mounted) setState(() {});
  }

  Future<void> _escolherData() async {
    final hoje = DateUtils.dateOnly(widget.service.agora);
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data.isBefore(hoje) ? hoje : _data,
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 365)),
      helpText: 'Escolha a data da aula',
      cancelText: 'Voltar',
      confirmText: 'Selecionar',
    );
    if (escolhida != null && mounted) setState(() => _data = escolhida);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sessao.perfil != PerfilAulas.aluno) {
      return const AulasPagina(
        titulo: 'Agenda',
        child: AvisoAulas(
          texto: 'A consulta para agendamento está disponível no perfil Aluno.',
        ),
      );
    }
    final instrutor = widget.service.instrutor(widget.instrutorId);
    final horarios = widget.service.horariosLivres(
      instrutor.id,
      _data,
      widget.sessao,
    );
    final hoje = DateUtils.dateOnly(widget.service.agora);
    final inicioSemana = _data.subtract(Duration(days: _data.weekday - 1));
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
                  Text('Instrutor aprovado • Categoria ${instrutor.categoria}'),
                  const SizedBox(height: 8),
                  Text('${valorAula(instrutor.valorHora)} por aula • 1 hora'),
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
            label: Text(dataAula(_data)),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var indice = 0; indice < 7; indice++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        '${diasSemana[indice].substring(0, 3)}\n${inicioSemana.add(Duration(days: indice)).day}',
                        textAlign: TextAlign.center,
                      ),
                      selected: _data.weekday == indice + 1,
                      onSelected:
                          inicioSemana
                              .add(Duration(days: indice))
                              .isBefore(hoje)
                          ? null
                          : (_) => setState(
                              () => _data = inicioSemana.add(
                                Duration(days: indice),
                              ),
                            ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (horarios.isEmpty)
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
  }
}
