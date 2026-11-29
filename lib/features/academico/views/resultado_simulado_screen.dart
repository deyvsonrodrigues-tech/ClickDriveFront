import 'package:flutter/material.dart';

import '../../aulas/views/widgets/aulas_widgets.dart';
import '../models/simulado.dart';
import '../view_models/resultado_simulado_view_model.dart';

/// RF11 - Resultado, pontuação, situação e revisão das questões.
class ResultadoSimuladoScreen extends StatelessWidget {
  ResultadoSimuladoScreen({super.key, required Simulado simulado})
    : viewModel = ResultadoSimuladoViewModel(simulado);

  final ResultadoSimuladoViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final aprovado = viewModel.aprovado;
    return AulasPagina(
      titulo: 'Resultado do simulado',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            color: aprovado ? cores.primaryContainer : cores.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    aprovado ? Icons.emoji_events_outlined : Icons.replay,
                    size: 48,
                    color: aprovado
                        ? cores.onPrimaryContainer
                        : cores.onErrorContainer,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    viewModel.situacao,
                    style: tema.textTheme.headlineMedium?.copyWith(
                      color: aprovado
                          ? cores.onPrimaryContainer
                          : cores.onErrorContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${viewModel.acertos} de ${viewModel.total} acertos • ${viewModel.percentual}',
                    style: tema.textTheme.titleMedium?.copyWith(
                      color: aprovado
                          ? cores.onPrimaryContainer
                          : cores.onErrorContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          AvisoAulas(texto: viewModel.regra),
          const SizedBox(height: 24),
          Text('Revisão das questões', style: tema.textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final correcao in viewModel.correcoes)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          correcao.acertou ? Icons.check_circle : Icons.cancel,
                          color: correcao.acertou ? cores.primary : cores.error,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Questão ${correcao.numero} • ${correcao.questao.categoria}',
                            style: tema.textTheme.labelLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(correcao.questao.enunciado),
                    const SizedBox(height: 8),
                    Text(
                      'Sua resposta: ${correcao.escolhida?.texto ?? '—'}',
                      style: TextStyle(
                        color: correcao.acertou ? cores.primary : cores.error,
                      ),
                    ),
                    if (!correcao.acertou)
                      Text('Resposta correta: ${correcao.correta.texto}'),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Voltar aos simulados'),
          ),
        ],
      ),
    );
  }
}
