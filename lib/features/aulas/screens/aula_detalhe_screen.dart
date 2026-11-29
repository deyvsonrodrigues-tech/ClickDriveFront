import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../services/aula_service_local.dart';
import '../widgets/aulas_widgets.dart';

class AulaDetalheScreen extends StatefulWidget {
  const AulaDetalheScreen({
    super.key,
    required this.service,
    required this.sessao,
    required this.aulaId,
  });

  final AulaServiceLocal service;
  final SessaoAulas sessao;
  final int aulaId;

  @override
  State<AulaDetalheScreen> createState() => _AulaDetalheScreenState();
}

class _AulaDetalheScreenState extends State<AulaDetalheScreen> {
  String? _erro;
  String? _feedback;
  bool _ocupado = false;

  void _executar(VoidCallback acao, String feedback) {
    try {
      acao();
      setState(() {
        _erro = null;
        _feedback = feedback;
      });
    } on RegraAulaException catch (erro) {
      setState(() {
        _erro = erro.mensagem;
        _feedback = null;
      });
    }
  }

  Future<void> _cancelar() async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    final confirmado = await confirmarAcaoAula(
      context,
      titulo: 'Cancelar aula?',
      mensagem: 'O horário será liberado na agenda. Esta ação exige pelo menos 12 horas de antecedência.',
      acao: 'Confirmar cancelamento',
    );
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (confirmado) {
      _executar(
        () => widget.service.cancelar(widget.aulaId, widget.sessao),
        'Aula cancelada. O horário voltou a ficar disponível.',
      );
    }
  }

  Future<void> _responder(bool aceitar) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    String? motivo;
    bool confirmado;
    if (aceitar) {
      confirmado = await confirmarAcaoAula(
        context,
        titulo: 'Aceitar solicitação?',
        mensagem: 'A aula será confirmada e aparecerá atualizada em Minhas aulas para o aluno.',
        acao: 'Confirmar aceite',
      );
    } else {
      motivo = await showDialog<String>(
        context: context,
        builder: (_) => const _RecusaDialog(),
      );
      confirmado = motivo != null;
    }
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (confirmado) {
      _executar(
        () => widget.service.responder(
          widget.aulaId,
          widget.sessao,
          aceitar: aceitar,
          motivo: motivo ?? '',
        ),
        aceitar ? 'Aula confirmada. O aluno já pode consultar a atualização.' : 'Solicitação recusada. A aula foi cancelada e o horário liberado.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Aula aula;
    try {
      aula = widget.service.buscarAula(widget.aulaId, widget.sessao);
    } on RegraAulaException catch (erro) {
      return AulasPagina(
        titulo: 'Detalhes da aula',
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AvisoAulas(texto: erro.mensagem, erro: true),
        ),
      );
    }
    final aluno = widget.sessao.perfil == PerfilAulas.aluno;
    final impedimento = widget.service.impedimentoCancelamento(aula);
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
          if (_feedback != null) AvisoAulas(texto: _feedback!),
          if (_erro != null) AvisoAulas(texto: _erro!, erro: true),
          if (aula.status == StatusAula.solicitada && aluno)
            const AvisoAulas(
              texto:
                  'Solicitação registrada. Aguarde a confirmação do instrutor.',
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
          if (aluno && aula.status.ativa) ...[
            AvisoAulas(
              texto: impedimento ?? 'Cancelamento permitido com pelo menos 12 horas de antecedência.',
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: impedimento != null || _ocupado ? null : _cancelar,
              icon: const Icon(Icons.event_busy_outlined),
              label: const Text('Cancelar aula'),
            ),
          ],
          if (!aluno && aula.status == StatusAula.solicitada) ...[
            FilledButton.icon(
              onPressed: _ocupado ? null : () => _responder(true),
              icon: const Icon(Icons.check),
              label: const Text('Aceitar aula'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _ocupado ? null : () => _responder(false),
              icon: const Icon(Icons.close),
              label: const Text('Recusar aula'),
            ),
          ],
        ],
      ),
    );
  }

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
