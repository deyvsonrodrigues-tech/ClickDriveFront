import 'package:flutter/material.dart';

import '../../aulas/views/widgets/aulas_widgets.dart';
import '../models/simulado.dart';
import '../services/simulado_service_local.dart';
import '../view_models/simulados_view_model.dart';
import 'realizar_simulado_screen.dart';
import 'resultado_simulado_screen.dart';

/// RF10/RF11 - Início dos simulados e histórico de resultados.
class SimuladosScreen extends StatefulWidget {
  const SimuladosScreen({
    super.key,
    required this.service,
    required this.alunoId,
  });

  final SimuladoServiceLocal service;
  final int alunoId;

  @override
  State<SimuladosScreen> createState() => _SimuladosScreenState();
}

class _SimuladosScreenState extends State<SimuladosScreen> {
  late final _viewModel = SimuladosViewModel(
    service: widget.service,
    alunoId: widget.alunoId,
  );

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _iniciar() async {
    final simulado = _viewModel.iniciar();
    if (simulado == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RealizarSimuladoScreen(service: widget.service, simulado: simulado),
      ),
    );
    if (mounted) _viewModel.atualizar();
  }

  void _abrirResultado(Simulado simulado) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultadoSimuladoScreen(simulado: simulado),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final historico = _viewModel.historico;
      final tema = Theme.of(context);
      return AulasPagina(
        titulo: 'Simulados',
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              'Treine para a prova teórica',
              style: tema.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Cada simulado sorteia ${SimuladoServiceLocal.questoesPorSimulado} '
              'questões do banco. Você é aprovado com pelo menos '
              '${SimuladoServiceLocal.acertosParaAprovar} acertos (70%).',
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _iniciar,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Iniciar simulado'),
            ),
            if (_viewModel.erro != null) ...[
              const SizedBox(height: 16),
              AvisoAulas(texto: _viewModel.erro!, erro: true),
            ],
            const SizedBox(height: 24),
            Text('Meus resultados', style: tema.textTheme.titleLarge),
            const SizedBox(height: 8),
            if (historico.isEmpty)
              const AvisoAulas(
                texto: 'Você ainda não fez nenhum simulado. Comece agora e acompanhe sua evolução aqui.',
              )
            else ...[
              Text(
                '${historico.length} simulado(s) • ${_viewModel.aprovacoes} aprovação(ões)',
              ),
              const SizedBox(height: 8),
              for (final simulado in historico)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Icon(
                      simulado.aprovado!
                          ? Icons.verified_outlined
                          : Icons.highlight_off,
                      color: simulado.aprovado!
                          ? tema.colorScheme.primary
                          : tema.colorScheme.error,
                    ),
                    title: Text(
                      '${simulado.pontuacao} de ${simulado.total} acertos • '
                      '${simulado.aprovado! ? 'Aprovado' : 'Reprovado'}',
                    ),
                    subtitle: Text(
                      '${dataAula(simulado.dataRealizacao!)} às '
                      '${horaAula(simulado.dataRealizacao!)}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _abrirResultado(simulado),
                  ),
                ),
            ],
          ],
        ),
      );
    },
  );
}
