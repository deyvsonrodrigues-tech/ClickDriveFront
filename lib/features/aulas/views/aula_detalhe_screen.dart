import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../services/aula_service.dart';
import '../view_models/aula_detalhe_view_model.dart';
import 'widgets/aulas_widgets.dart';

class AulaDetalheScreen extends StatefulWidget {
  const AulaDetalheScreen({
    super.key,
    required this.service,
    required this.sessao,
    required this.aulaId,
  });

  final AulaService service;
  final SessaoAulas sessao;
  final int aulaId;

  @override
  State<AulaDetalheScreen> createState() => _AulaDetalheScreenState();
}

class _AulaDetalheScreenState extends State<AulaDetalheScreen> {
  late final _viewModel = AulaDetalheViewModel(
    service: widget.service,
    sessao: widget.sessao,
    aulaId: widget.aulaId,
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

  Future<void> _cancelar() async {
    if (_viewModel.ocupado) return;
    _viewModel.definirOcupado(true);
    final confirmado = await confirmarAcaoAula(
      context,
      titulo: 'Cancelar aula?',
      mensagem:
          'O horário será liberado na agenda. Esta ação exige pelo menos ${_viewModel.prazoCancelamento} de antecedência.',
      acao: 'Confirmar cancelamento',
    );
    if (!mounted) return;
    _viewModel.definirOcupado(false);
    if (confirmado) await _viewModel.cancelar();
  }

  Future<void> _responder(bool aceitar) async {
    if (_viewModel.ocupado) return;
    _viewModel.definirOcupado(true);
    String? motivo;
    bool confirmado;
    if (aceitar) {
      confirmado = await confirmarAcaoAula(
        context,
        titulo: 'Aceitar solicitação?',
        mensagem: 'A aula será confirmada e aparecerá atualizada em Minhas aulas para o aluno.',
        acao: 'Confirmar aceite',
      );
    } else if (_viewModel.registraDetalhes) {
      motivo = await showDialog<String>(
        context: context,
        builder: (_) => const _RecusaDialog(),
      );
      confirmado = motivo != null;
    } else {
      confirmado = await confirmarAcaoAula(
        context,
        titulo: 'Recusar solicitação?',
        mensagem: 'A aula será cancelada e o horário liberado.',
        acao: 'Confirmar recusa',
      );
    }
    if (!mounted) return;
    _viewModel.definirOcupado(false);
    if (confirmado) {
      await _viewModel.responder(aceitar: aceitar, motivo: motivo ?? '');
    }
  }

  Future<void> _concluir() async {
    if (_viewModel.ocupado) return;
    _viewModel.definirOcupado(true);
    final confirmado = await confirmarAcaoAula(
      context,
      titulo: 'Concluir aula?',
      mensagem: 'Confirme que a aula foi realizada. Depois disso o aluno poderá avaliá-la.',
      acao: 'Confirmar conclusão',
    );
    if (!mounted) return;
    _viewModel.definirOcupado(false);
    if (confirmado) await _viewModel.concluir();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final aula = _viewModel.aula;
      if (aula == null) {
        return AulasPagina(
          titulo: 'Detalhes da aula',
          child: EstadoAulas(
            erro: _viewModel.carregando ? null : _viewModel.erroCarregamento,
            aoTentarNovamente: _viewModel.carregar,
          ),
        );
      }
      final impedimento = _viewModel.impedimentoCancelamento;
      final impedimentoConclusao = _viewModel.impedimentoConclusao;
      final ocupado = _viewModel.ocupado;
      return AulasPagina(
        titulo: 'Detalhes da aula',
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              'Aula prática #${aula.id}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: StatusAulaChip(status: aula.status),
            ),
            const SizedBox(height: 8),
            if (_viewModel.feedback != null)
              AvisoAulas(texto: _viewModel.feedback!),
            if (_viewModel.erro != null)
              AvisoAulas(texto: _viewModel.erro!, erro: true),
            if (aula.status == StatusAula.solicitada && _viewModel.ehAluno)
              const AvisoAulas(
                texto: 'Solicitação registrada. Aguarde a confirmação do instrutor.',
              ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _campo('Instrutor', aula.instrutorNome),
                    _campo('Aluno', aula.alunoNome),
                    _campo(
                      'Data e horário',
                      '${dataAula(aula.inicio)} às ${horaAula(aula.inicio)}',
                    ),
                    _campo('Categoria', aula.categoriaVeiculo),
                    _campo('Duração', '1 hora'),
                    _campo('Valor da aula', valorAula(aula.valor)),
                    if (aula.local.isNotEmpty)
                      _campo('Local de encontro', aula.local),
                    if (aula.observacoes.isNotEmpty)
                      _campo('Observações', aula.observacoes),
                    if (aula.motivoRecusa.isNotEmpty)
                      _campo('Motivo da recusa', aula.motivoRecusa),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_viewModel.processando) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 16),
            ],
            if (_viewModel.podeCancelar) ...[
              AvisoAulas(
                texto:
                    impedimento ??
                    'Cancelamento permitido com pelo menos ${_viewModel.prazoCancelamento} de antecedência.',
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: impedimento != null || ocupado ? null : _cancelar,
                icon: const Icon(Icons.event_busy_outlined),
                label: const Text('Cancelar aula'),
              ),
            ],
            if (_viewModel.podeResponder) ...[
              FilledButton.icon(
                onPressed: ocupado ? null : () => _responder(true),
                icon: const Icon(Icons.check),
                label: const Text('Aceitar aula'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: ocupado ? null : () => _responder(false),
                icon: const Icon(Icons.close),
                label: const Text('Recusar aula'),
              ),
            ],
            if (_viewModel.podeConcluir) ...[
              if (impedimentoConclusao != null) ...[
                AvisoAulas(texto: impedimentoConclusao),
                const SizedBox(height: 16),
              ],
              FilledButton.icon(
                onPressed: impedimentoConclusao != null || ocupado
                    ? null
                    : _concluir,
                icon: const Icon(Icons.task_alt),
                label: const Text('Concluir aula'),
              ),
            ],
          ],
        ),
      );
    },
  );

  Widget _campo(String rotulo, String valor) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(valor, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}

class _RecusaDialog extends StatefulWidget {
  const _RecusaDialog();

  @override
  State<_RecusaDialog> createState() => _RecusaDialogState();
}

class _RecusaDialogState extends State<_RecusaDialog> {
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Recusar solicitação?'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'A aula será cancelada e o horário liberado. Você pode deixar uma justificativa para o aluno.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _motivo,
            maxLength: 300,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Justificativa (opcional)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Voltar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _motivo.text.trim()),
        child: const Text('Confirmar recusa'),
      ),
    ],
  );
}
