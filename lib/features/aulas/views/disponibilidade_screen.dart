import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../models/disponibilidade.dart';
import '../services/aula_service.dart';
import '../view_models/disponibilidade_view_model.dart';
import 'editar_disponibilidade_screen.dart';
import 'widgets/aulas_widgets.dart';

class DisponibilidadeScreen extends StatefulWidget {
  const DisponibilidadeScreen({
    super.key,
    required this.service,
    required this.sessao,
  });

  final AulaService service;
  final SessaoAulas sessao;

  @override
  State<DisponibilidadeScreen> createState() => _DisponibilidadeScreenState();
}

class _DisponibilidadeScreenState extends State<DisponibilidadeScreen> {
  late final _viewModel = DisponibilidadeViewModel(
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

  Future<void> _editar([Disponibilidade? disponibilidade]) async {
    final salvo = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditarDisponibilidadeScreen(
          service: widget.service,
          sessao: widget.sessao,
          disponibilidade: disponibilidade,
          categoria: _viewModel.carregou ? _viewModel.categoria : '',
        ),
      ),
    );
    if (!mounted) return;
    _viewModel.atualizar();
    if (salvo == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Disponibilidade salva. A agenda do aluno foi atualizada.',
          ),
        ),
      );
    }
  }

  Future<void> _remover(Disponibilidade disponibilidade) async {
    final confirmado = await confirmarAcaoAula(
      context,
      titulo: 'Remover disponibilidade?',
      mensagem:
          '${diasSemana[disponibilidade.diasSemana - 1]}, ${horarioAula(disponibilidade.horario)} às ${horarioAula(disponibilidade.horaFim)}. O intervalo semanal deixará de aparecer na agenda.',
      acao: 'Remover horário',
    );
    if (!confirmado || !mounted) return;
    if (await _viewModel.remover(disponibilidade) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Disponibilidade removida.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_viewModel.perfilPermitido) {
      return const AulasPagina(
        titulo: 'Disponibilidade',
        child: AvisoAulas(
          texto: 'Esta área está disponível no perfil Instrutor.',
        ),
      );
    }
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        if (!_viewModel.carregou) {
          return AulasPagina(
            titulo: 'Disponibilidade',
            child: EstadoAulas(
              erro: _viewModel.carregando ? null : _viewModel.erro,
              aoTentarNovamente: _viewModel.carregar,
            ),
          );
        }
        final disponibilidades = _viewModel.disponibilidades;
        return AulasPagina(
          titulo: 'Disponibilidade',
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Minha semana',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Os horários se repetem toda semana. Cada aula ocupa 1 hora.',
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _editar(),
                icon: const Icon(Icons.add),
                label: const Text('Adicionar horário'),
              ),
              const SizedBox(height: 16),
              if (_viewModel.erro != null) ...[
                AvisoAulas(texto: _viewModel.erro!, erro: true),
                const SizedBox(height: 16),
              ],
              if (disponibilidades.isEmpty)
                const AvisoAulas(
                  texto: 'Você ainda não tem horários disponíveis. Adicione um intervalo para receber solicitações.',
                ),
              for (final disponibilidade in disponibilidades)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          diasSemana[disponibilidade.diasSemana - 1],
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${horarioAula(disponibilidade.horario)} às ${horarioAula(disponibilidade.horaFim)} • Categoria ${_viewModel.categoria}',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton.icon(
                              onPressed: () => _editar(disponibilidade),
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Editar'),
                            ),
                            TextButton.icon(
                              onPressed: () => _remover(disponibilidade),
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Remover'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              const AvisoAulas(
                texto: 'Intervalos com aulas solicitadas ou confirmadas ficam protegidos contra edição e remoção.',
              ),
            ],
          ),
        );
      },
    );
  }
}
