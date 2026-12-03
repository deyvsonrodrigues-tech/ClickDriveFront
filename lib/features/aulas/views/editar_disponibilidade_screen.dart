import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../models/disponibilidade.dart';
import '../services/aula_service.dart';
import '../view_models/editar_disponibilidade_view_model.dart';
import 'widgets/aulas_widgets.dart';

class EditarDisponibilidadeScreen extends StatefulWidget {
  const EditarDisponibilidadeScreen({
    super.key,
    required this.service,
    required this.sessao,
    this.disponibilidade,
    this.categoria = '',
  });

  final AulaService service;
  final SessaoAulas sessao;
  final Disponibilidade? disponibilidade;

  /// Categoria atendida, quando a tela anterior já a conhece.
  final String categoria;

  @override
  State<EditarDisponibilidadeScreen> createState() =>
      _EditarDisponibilidadeScreenState();
}

class _EditarDisponibilidadeScreenState
    extends State<EditarDisponibilidadeScreen> {
  late final _viewModel = EditarDisponibilidadeViewModel(
    service: widget.service,
    sessao: widget.sessao,
    disponibilidade: widget.disponibilidade,
    categoria: widget.categoria,
  );
  final _formulario = GlobalKey<FormState>();
  late final _inicio = TextEditingController(
    text: horarioAula(_viewModel.inicioInicial),
  );
  late final _fim = TextEditingController(
    text: horarioAula(_viewModel.fimInicial),
  );

  @override
  void initState() {
    super.initState();
    _viewModel.carregar();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _inicio.dispose();
    _fim.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_viewModel.salvando || !_formulario.currentState!.validate()) return;
    if (await _viewModel.salvar(inicio: _inicio.text, fim: _fim.text) &&
        mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => AulasPagina(
    titulo: _viewModel.titulo,
    child: Form(
      key: _formulario,
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            const AvisoAulas(
              texto: 'Escolha um dia da semana e um intervalo livre de pelo menos 1 hora. O horário final precisa ser maior que o inicial.',
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<int>(
              initialValue: _viewModel.dia,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Dia da semana',
                border: OutlineInputBorder(),
              ),
              items: [
                for (var indice = 0; indice < diasSemana.length; indice++)
                  DropdownMenuItem(
                    value: indice + 1,
                    child: Text(diasSemana[indice]),
                  ),
              ],
              onChanged: (dia) {
                if (dia != null) _viewModel.selecionarDia(dia);
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _inicio,
              keyboardType: TextInputType.datetime,
              decoration: const InputDecoration(
                labelText: 'Horário inicial',
                hintText: '08:00',
                helperText: 'Formato 24 horas: HH:mm',
                border: OutlineInputBorder(),
              ),
              validator: EditarDisponibilidadeViewModel.validarInicio,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _fim,
              keyboardType: TextInputType.datetime,
              decoration: const InputDecoration(
                labelText: 'Horário final',
                hintText: '12:00',
                helperText: 'Formato 24 horas: HH:mm',
                border: OutlineInputBorder(),
              ),
              validator: (texto) => EditarDisponibilidadeViewModel.validarFim(
                texto,
                _inicio.text,
              ),
            ),
            const SizedBox(height: 16),
            Text('Categoria atendida: ${_viewModel.categoria}'),
            if (_viewModel.erro != null) ...[
              const SizedBox(height: 16),
              AvisoAulas(texto: _viewModel.erro!, erro: true),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _viewModel.salvando ? null : _salvar,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Salvar disponibilidade'),
            ),
          ],
        ),
      ),
    ),
  );
}
