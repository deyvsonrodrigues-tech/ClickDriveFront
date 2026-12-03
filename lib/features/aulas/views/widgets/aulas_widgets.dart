import 'package:flutter/material.dart';

import '../../models/aula.dart';

const diasSemana = [
  'Segunda-feira',
  'Terça-feira',
  'Quarta-feira',
  'Quinta-feira',
  'Sexta-feira',
  'Sábado',
  'Domingo',
];

String dataAula(DateTime data) =>
    '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';

String horarioAula(int minutos) =>
    '${(minutos ~/ 60).toString().padLeft(2, '0')}:${(minutos % 60).toString().padLeft(2, '0')}';

String horaAula(DateTime data) => horarioAula(data.hour * 60 + data.minute);

String valorAula(double valor) =>
    'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';

class AulasPagina extends StatelessWidget {
  const AulasPagina({super.key, required this.titulo, required this.child});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(titulo)),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: child,
        ),
      ),
    ),
  );
}

class AvisoAulas extends StatelessWidget {
  const AvisoAulas({super.key, required this.texto, this.erro = false});

  final String texto;
  final bool erro;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: erro ? cores.errorContainer : cores.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          texto,
          style: TextStyle(
            color: erro ? cores.onErrorContainer : cores.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Estado de carregamento ou de falha (API indisponível, regra violada),
/// com a opção de tentar novamente.
class EstadoAulas extends StatelessWidget {
  const EstadoAulas({super.key, this.erro, required this.aoTentarNovamente});

  /// Mensagem de erro; sem ela, mostra o indicador de carregamento.
  final String? erro;
  final VoidCallback aoTentarNovamente;

  @override
  Widget build(BuildContext context) {
    final mensagem = erro;
    if (mensagem == null) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AvisoAulas(texto: mensagem, erro: true),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: aoTentarNovamente,
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar novamente'),
          ),
        ),
      ],
    );
  }
}

class StatusAulaChip extends StatelessWidget {
  const StatusAulaChip({super.key, required this.status});

  final StatusAula status;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (icone, cor, texto) = switch (status) {
      StatusAula.solicitada => (
        Icons.schedule,
        cores.tertiaryContainer,
        cores.onTertiaryContainer,
      ),
      StatusAula.confirmada => (
        Icons.event_available,
        cores.primaryContainer,
        cores.onPrimaryContainer,
      ),
      StatusAula.concluida => (
        Icons.check_circle_outline,
        cores.secondaryContainer,
        cores.onSecondaryContainer,
      ),
      StatusAula.cancelada => (
        Icons.cancel_outlined,
        cores.surfaceContainerHighest,
        cores.onSurfaceVariant,
      ),
    };
    return Chip(
      avatar: Icon(icone, size: 18, color: texto),
      label: Text(status.rotulo, style: TextStyle(color: texto)),
      backgroundColor: cor,
      side: BorderSide.none,
    );
  }
}

class AulaCard extends StatelessWidget {
  const AulaCard({
    super.key,
    required this.aula,
    required this.perfil,
    required this.onTap,
  });

  final Aula aula;
  final PerfilAulas perfil;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Prática • Categoria ${aula.categoriaVeiculo}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                StatusAulaChip(status: aula.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              perfil == PerfilAulas.aluno ? aula.instrutorNome : aula.alunoNome,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text('${dataAula(aula.inicio)} • ${horaAula(aula.inicio)}'),
            const SizedBox(height: 4),
            Text('${valorAula(aula.valor)} • Ver detalhes'),
          ],
        ),
      ),
    ),
  );
}

Future<bool> confirmarAcaoAula(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  required String acao,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Text(mensagem),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(acao),
          ),
        ],
      ),
    ) ??
    false;
