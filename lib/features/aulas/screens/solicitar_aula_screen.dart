import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../services/aula_service_local.dart';
import '../widgets/aulas_widgets.dart';

class SolicitarAulaScreen extends StatefulWidget {
  const SolicitarAulaScreen({
    super.key,
    required this.service,
    required this.sessao,
    required this.instrutorId,
    required this.inicio,
  });

  final AulaServiceLocal service;
  final SessaoAulas sessao;
  final int instrutorId;
  final DateTime inicio;

  @override
  State<SolicitarAulaScreen> createState() => _SolicitarAulaScreenState();
}

class _SolicitarAulaScreenState extends State<SolicitarAulaScreen> {
  final _formulario = GlobalKey<FormState>();
  final _local = TextEditingController();
  final _observacoes = TextEditingController();
  String? _erro;
  bool _enviando = false;

  @override
  void dispose() {
    _local.dispose();
    _observacoes.dispose();
    super.dispose();
  }

  void _enviar() {
    if (_enviando || !_formulario.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      final aula = widget.service.solicitar(
        sessao: widget.sessao,
        instrutorId: widget.instrutorId,
        inicio: widget.inicio,
        categoriaVeiculo: widget.service
            .instrutor(widget.instrutorId)
            .categoria,
        local: _local.text,
        observacoes: _observacoes.text,
      );
      Navigator.pop(context, aula.id);
    } on RegraAulaException catch (erro) {
      setState(() {
        _erro = erro.mensagem;
        _enviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final instrutor = widget.service.instrutor(widget.instrutorId);
    return AulasPagina(
      titulo: 'Solicitar aula',
      child: Form(
        key: _formulario,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              'Revise sua aula prática',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      instrutor.nome,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${dataAula(widget.inicio)} • ${horaAula(widget.inicio)}',
                    ),
                    Text('Categoria ${instrutor.categoria} • Duração: 1 hora'),
                    const SizedBox(height: 8),
                    Text('Valor da aula: ${valorAula(instrutor.valorHora)}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _local,
              maxLength: 160,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Local de encontro',
                hintText: 'Endereço ou ponto de referência',
                border: OutlineInputBorder(),
              ),
              validator: (valor) => valor == null || valor.trim().isEmpty
                  ? 'Informe o local de encontro.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _observacoes,
              maxLength: 300,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Observações (opcional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            const AvisoAulas(
              texto: 'A solicitação depende da confirmação do instrutor. Você pode cancelar com pelo menos 12 horas de antecedência. Nenhuma cobrança é realizada nesta demonstração.',
            ),
            if (_erro != null) ...[
              const SizedBox(height: 16),
              AvisoAulas(texto: _erro!, erro: true),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _enviando ? null : _enviar,
              icon: const Icon(Icons.send_outlined),
              label: const Text('Confirmar solicitação'),
            ),
          ],
        ),
      ),
    );
  }
}
