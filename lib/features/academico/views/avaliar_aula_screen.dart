import 'package:flutter/material.dart';

import '../../../core/formatos.dart';
import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../../aulas/models/aula.dart';
import '../models/regras.dart';
import '../services/academico_services.dart';
import '../view_models/avaliar_aula_view_model.dart';
import 'widgets/estrelas.dart';

/// Abre o painel de avaliação. Retorna true se a avaliação foi enviada.
Future<bool> mostrarAvaliarAula(
  BuildContext context, {
  required AvaliacaoService service,
  required SessaoAulas sessao,
  required Aula aula,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) =>
          AvaliarAulaSheet(service: service, sessao: sessao, aula: aula),
    ) ??
    false;

/// RF09 - Painel com nota de 1 a 5 e comentário opcional.
class AvaliarAulaSheet extends StatefulWidget {
  const AvaliarAulaSheet({
    super.key,
    required this.service,
    required this.sessao,
    required this.aula,
  });

  final AvaliacaoService service;
  final SessaoAulas sessao;
  final Aula aula;

  @override
  State<AvaliarAulaSheet> createState() => _AvaliarAulaSheetState();
}

class _AvaliarAulaSheetState extends State<AvaliarAulaSheet> {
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

  Future<void> _enviar() async {
    final enviada = await _viewModel.enviar(_comentario.text);
    if (enviada && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    final tema = Theme.of(context);
    final primeiroNome = aula.instrutorNome.split(' ').first;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: AvatarIniciais(nome: aula.instrutorNome, tamanho: 56),
              ),
              const SizedBox(height: 14),
              Text(
                'Como foi sua aula com $primeiroNome?',
                textAlign: TextAlign.center,
                style: tema.textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                '${Formatos.diaHora(aula.inicio)} · Categoria ${aula.categoriaVeiculo}',
                textAlign: TextAlign.center,
                style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              SeletorEstrelas(
                nota: _viewModel.nota,
                onSelecionar: _viewModel.selecionarNota,
              ),
              Text(
                _viewModel.rotuloNota,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppCores.textoMedio,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _comentario,
                maxLength: RegrasAvaliacao.tamanhoMaximoComentario,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Comentário (opcional)',
                  hintText: 'Conte o que foi bom ou o que pode melhorar',
                  alignLabelWithHint: true,
                ),
              ),
              if (_viewModel.erro != null) ...[
                const SizedBox(height: 8),
                Aviso(texto: _viewModel.erro!, tipo: TipoAviso.erro),
              ],
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _viewModel.podeEnviar ? _enviar : null,
                child: _viewModel.enviando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Enviar avaliação'),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Agora não'),
              ),
              const SizedBox(height: 4),
              Text(
                'A avaliação não pode ser alterada depois de enviada.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
