import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../services/aula_service_local.dart';
import '../view_models/solicitar_aula_view_model.dart';
import 'widgets/aulas_widgets.dart';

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
  late final _viewModel = SolicitarAulaViewModel(
    service: widget.service,
    sessao: widget.sessao,
    instrutorId: widget.instrutorId,
    inicio: widget.inicio,
  );
  final _formulario = GlobalKey<FormState>();
  final _local = TextEditingController();
  final _observacoes = TextEditingController();

  @override
  void dispose() {
    _viewModel.dispose();
    _local.dispose();
    _observacoes.dispose();
    super.dispose();
  }

  void _enviar() {
    if (_viewModel.enviando || !_formulario.currentState!.validate()) return;
    final id = _viewModel.solicitar(
      local: _local.text,
      observacoes: _observacoes.text,
    );
    if (id != null) Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final instrutor = _viewModel.instrutor;
    return AulasPagina(
      titulo: 'Solicitar aula',
      child: Form(
        key: _formulario,
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) => ListView(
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
                      Text(
                        'Categoria ${instrutor.categoria} • Duração: 1 hora',
                      ),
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
                validator: SolicitarAulaViewModel.validarLocal,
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
              if (_viewModel.erro != null) ...[
                const SizedBox(height: 16),
                AvisoAulas(texto: _viewModel.erro!, erro: true),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _viewModel.enviando ? null : _enviar,
                icon: const Icon(Icons.send_outlined),
                label: const Text('Confirmar solicitação'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
