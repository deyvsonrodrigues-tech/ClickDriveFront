import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../models/disponibilidade.dart';
import '../services/aula_service_local.dart';
import '../widgets/aulas_widgets.dart';
import 'editar_disponibilidade_screen.dart';

class DisponibilidadeScreen extends StatefulWidget {
  const DisponibilidadeScreen({
    super.key,
    required this.service,
    required this.sessao,
  });

  final AulaServiceLocal service;
  final SessaoAulas sessao;

  @override
  State<DisponibilidadeScreen> createState() => _DisponibilidadeScreenState();
}

class _DisponibilidadeScreenState extends State<DisponibilidadeScreen> {
  String? _erro;

  Future<void> _editar([Disponibilidade? disponibilidade]) async {
    final salvo = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditarDisponibilidadeScreen(
          service: widget.service,
          sessao: widget.sessao,
          disponibilidade: disponibilidade,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _erro = null);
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
    try {
      widget.service.removerDisponibilidade(disponibilidade.id, widget.sessao);
      setState(() => _erro = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Disponibilidade removida.')),
      );
    } on RegraAulaException catch (erro) {
      setState(() => _erro = erro.mensagem);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sessao.perfil != PerfilAulas.instrutor) {
      return const AulasPagina(
        titulo: 'Disponibilidade',
        child: AvisoAulas(
          texto: 'Esta área está disponível no perfil Instrutor.',
        ),
      );
    }
    final disponibilidades = widget.service.listarDisponibilidades(
      widget.sessao.usuarioId,
    );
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
            'Os horários se repetem toda semana. Cada aula ocupa 1 hora nesta demonstração.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _editar(),
            icon: const Icon(Icons.add),
            label: const Text('Adicionar horário'),
          ),
          const SizedBox(height: 16),
          if (_erro != null) ...[
            AvisoAulas(texto: _erro!, erro: true),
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
                      '${horarioAula(disponibilidade.horario)} às ${horarioAula(disponibilidade.horaFim)} • Categoria ${widget.service.instrutor(widget.sessao.usuarioId).categoria}',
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
  }
}
