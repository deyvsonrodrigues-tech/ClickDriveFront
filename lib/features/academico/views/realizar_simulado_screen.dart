import 'package:flutter/material.dart';

import '../../aulas/views/widgets/aulas_widgets.dart';
import '../models/simulado.dart';
import '../services/simulado_service_local.dart';
import '../view_models/realizar_simulado_view_model.dart';
import 'resultado_simulado_screen.dart';

/// RF10 - Realização do simulado, uma questão por vez.
class RealizarSimuladoScreen extends StatefulWidget {
  const RealizarSimuladoScreen({
    super.key,
    required this.service,
    required this.simulado,
  });

  final SimuladoServiceLocal service;
  final Simulado simulado;

  @override
  State<RealizarSimuladoScreen> createState() => _RealizarSimuladoScreenState();
}

class _RealizarSimuladoScreenState extends State<RealizarSimuladoScreen> {
  late final _viewModel = RealizarSimuladoViewModel(
    service: widget.service,
    simulado: widget.simulado,
  );

  static const _letras = ['A', 'B', 'C', 'D', 'E'];

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _sair() async {
    final confirmado = await confirmarAcaoAula(
      context,
      titulo: 'Sair do simulado?',
      mensagem: 'Suas respostas serão descartadas e o simulado não entrará no histórico.',
      acao: 'Sair',
    );
    if (confirmado && mounted) Navigator.pop(context);
  }

  Future<void> _finalizar() async {
    final confirmado = await confirmarAcaoAula(
      context,
      titulo: 'Finalizar simulado?',
      mensagem: 'Depois de finalizar, não é possível alterar as respostas.',
      acao: 'Ver resultado',
    );
    if (!confirmado || !mounted) return;
    final resultado = _viewModel.finalizar();
    if (resultado == null) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ResultadoSimuladoScreen(simulado: resultado),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final questao = _viewModel.questaoAtual;
      final tema = Theme.of(context);
      return PopScope(
        canPop: !_viewModel.iniciado,
        onPopInvokedWithResult: (saiu, _) {
          if (!saiu) _sair();
        },
        child: AulasPagina(
          titulo: 'Simulado',
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Questão ${_viewModel.indice + 1} de ${_viewModel.total}',
                style: tema.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: _viewModel.progresso),
              const SizedBox(height: 4),
              Text(
                '${_viewModel.respondidas} de ${_viewModel.total} respondidas',
                style: tema.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _viewModel.total; i++)
                    ChoiceChip(
                      label: Text('${i + 1}'),
                      selected: _viewModel.indice == i,
                      avatar: _viewModel.respondida(i)
                          ? const Icon(Icons.check, size: 16)
                          : null,
                      showCheckmark: false,
                      onSelected: (_) => _viewModel.irPara(i),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                questao.categoria.toUpperCase(),
                style: tema.textTheme.labelSmall?.copyWith(
                  color: tema.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Text(questao.enunciado, style: tema.textTheme.titleLarge),
              const SizedBox(height: 12),
              RadioGroup<int>(
                groupValue: _viewModel.respostaAtual,
                onChanged: (opcaoId) {
                  if (opcaoId != null) _viewModel.responder(opcaoId);
                },
                child: Column(
                  children: [
                    for (var i = 0; i < questao.opcoes.length; i++)
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: RadioListTile<int>(
                          value: questao.opcoes[i].id,
                          title: Text(
                            '${_letras[i]}) ${questao.opcoes[i].texto}',
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (_viewModel.erro != null) ...[
                const SizedBox(height: 16),
                AvisoAulas(texto: _viewModel.erro!, erro: true),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _viewModel.primeira
                          ? null
                          : _viewModel.anterior,
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Anterior'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _viewModel.ultima
                        ? FilledButton.icon(
                            onPressed: _viewModel.podeFinalizar
                                ? _finalizar
                                : null,
                            icon: const Icon(Icons.flag_outlined),
                            label: const Text('Finalizar'),
                          )
                        : FilledButton.icon(
                            onPressed: _viewModel.proxima,
                            icon: const Icon(Icons.chevron_right),
                            label: const Text('Próxima'),
                          ),
                  ),
                ],
              ),
              if (_viewModel.ultima && _viewModel.pendentes > 0) ...[
                const SizedBox(height: 12),
                AvisoAulas(
                  texto:
                      'Faltam ${_viewModel.pendentes} questão(ões) sem resposta. Use os números acima para voltar a elas.',
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
