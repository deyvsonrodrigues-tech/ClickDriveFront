import 'package:flutter/material.dart';

import '../../aulas/models/aula.dart';
import '../../aulas/views/widgets/aulas_widgets.dart';
import '../services/avaliacao_service_local.dart';
import '../view_models/avaliacoes_view_model.dart';
import 'avaliar_aula_screen.dart';
import 'widgets/estrelas.dart';

/// RF09 - Aluno avalia aulas concluídas; instrutor consulta as avaliações.
class AvaliacoesScreen extends StatefulWidget {
  const AvaliacoesScreen({
    super.key,
    required this.service,
    required this.sessao,
  });

  final AvaliacaoServiceLocal service;
  final SessaoAulas sessao;

  @override
  State<AvaliacoesScreen> createState() => _AvaliacoesScreenState();
}

class _AvaliacoesScreenState extends State<AvaliacoesScreen> {
  late final _viewModel = AvaliacoesViewModel(
    service: widget.service,
    sessao: widget.sessao,
  );

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _avaliar(Aula aula) async {
    final enviada = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AvaliarAulaScreen(
          service: widget.service,
          sessao: widget.sessao,
          aula: aula,
        ),
      ),
    );
    if (!mounted) return;
    _viewModel.atualizar();
    if (enviada == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Avaliação enviada. Obrigado!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final tema = Theme.of(context);
      final pendentes = _viewModel.pendentes;
      final avaliadas = _viewModel.avaliadas;
      return AulasPagina(
        titulo: _viewModel.titulo,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (_viewModel.ehAluno) ...[
              Text(
                'Como foram suas aulas?',
                style: tema.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Avalie cada aula concluída com uma nota de 1 a 5. A avaliação ajuda o instrutor e não pode ser alterada depois.',
              ),
              const SizedBox(height: 16),
              Text('Aguardando avaliação', style: tema.textTheme.titleLarge),
              const SizedBox(height: 8),
              if (pendentes.isEmpty)
                const AvisoAulas(
                  texto: 'Nenhuma aula concluída aguardando avaliação.',
                ),
              for (final item in pendentes)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.aula.instrutorNome,
                          style: tema.textTheme.titleMedium,
                        ),
                        Text(
                          '${dataAula(item.aula.inicio)} • ${horaAula(item.aula.inicio)} • Categoria ${item.aula.categoriaVeiculo}',
                        ),
                        const SizedBox(height: 8),
                        FilledButton.tonalIcon(
                          onPressed: () => _avaliar(item.aula),
                          icon: const Icon(Icons.star_outline_rounded),
                          label: const Text('Avaliar aula'),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              Text('Já avaliadas', style: tema.textTheme.titleLarge),
              const SizedBox(height: 8),
            ] else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Média das avaliações',
                        style: tema.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _viewModel.mediaTexto,
                        style: tema.textTheme.headlineMedium,
                      ),
                      if (_viewModel.media != null)
                        EstrelasNota(nota: _viewModel.media!.round()),
                      const SizedBox(height: 8),
                      Text(
                        '${avaliadas.length} avaliação(ões) • ${pendentes.length} aula(s) concluída(s) sem avaliação',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (avaliadas.isEmpty)
              AvisoAulas(
                texto: _viewModel.ehAluno
                    ? 'Você ainda não avaliou nenhuma aula.'
                    : 'Nenhuma avaliação recebida até agora.',
              ),
            for (final item in avaliadas)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _viewModel.ehAluno
                            ? item.aula.instrutorNome
                            : item.aula.alunoNome,
                        style: tema.textTheme.titleMedium,
                      ),
                      Text(
                        '${dataAula(item.aula.inicio)} • ${horaAula(item.aula.inicio)}',
                      ),
                      const SizedBox(height: 8),
                      EstrelasNota(nota: item.avaliacao!.nota),
                      if (item.avaliacao!.comentario.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('“${item.avaliacao!.comentario}”'),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
