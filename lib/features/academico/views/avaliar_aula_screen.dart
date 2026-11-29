import 'package:flutter/material.dart';

import '../../aulas/models/aula.dart';
import '../../aulas/views/widgets/aulas_widgets.dart';
import '../services/avaliacao_service_local.dart';
import '../view_models/avaliar_aula_view_model.dart';
import 'widgets/estrelas.dart';

/// RF09 - Formulário de avaliação de uma aula concluída.
class AvaliarAulaScreen extends StatefulWidget {
  const AvaliarAulaScreen({
    super.key,
    required this.service,
    required this.sessao,
    required this.aula,
  });

  final AvaliacaoServiceLocal service;
  final SessaoAulas sessao;
  final Aula aula;

  @override
  State<AvaliarAulaScreen> createState() => _AvaliarAulaScreenState();
}

class _AvaliarAulaScreenState extends State<AvaliarAulaScreen> {
  late final _viewModel = AvaliarAulaViewModel(
    service: widget.service,
    sessao: widget.sessao,
    aula: widget.aula,
  );
  final _comentario = TextEditingController();

  @override
  void dispose() {
    _viewModel.dispose();
    _comentario.dispose();
    super.dispose();
  }

  void _enviar() {
    if (_viewModel.enviar(_comentario.text)) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    final tema = Theme.of(context);
    return AulasPagina(
      titulo: 'Avaliar aula',
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(aula.instrutorNome, style: tema.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      '${dataAula(aula.inicio)} às ${horaAula(aula.inicio)} • Categoria ${aula.categoriaVeiculo}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Qual nota você dá para esta aula?',
              textAlign: TextAlign.center,
              style: tema.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SeletorEstrelas(
              nota: _viewModel.nota,
              onSelecionar: _viewModel.selecionarNota,
            ),
            Text(
              _viewModel.rotuloNota,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _comentario,
              maxLength: AvaliacaoServiceLocal.tamanhoMaximoComentario,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Comentário (opcional)',
                hintText: 'Conte o que foi bom ou o que pode melhorar',
                border: OutlineInputBorder(),
              ),
            ),
            if (_viewModel.erro != null) ...[
              const SizedBox(height: 8),
              AvisoAulas(texto: _viewModel.erro!, erro: true),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _viewModel.podeEnviar ? _enviar : null,
              icon: const Icon(Icons.send_outlined),
              label: const Text('Enviar avaliação'),
            ),
          ],
        ),
      ),
    );
  }
}
