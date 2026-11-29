import 'package:flutter/material.dart';

import '../models/aula.dart';
import '../models/disponibilidade.dart';
import '../services/aula_service_local.dart';
import '../widgets/aulas_widgets.dart';

class EditarDisponibilidadeScreen extends StatefulWidget {
  const EditarDisponibilidadeScreen({
    super.key,
    required this.service,
    required this.sessao,
    this.disponibilidade,
  });

  final AulaServiceLocal service;
  final SessaoAulas sessao;
  final Disponibilidade? disponibilidade;

  @override
  State<EditarDisponibilidadeScreen> createState() =>
      _EditarDisponibilidadeScreenState();
}

class _EditarDisponibilidadeScreenState
    extends State<EditarDisponibilidadeScreen> {
  final _formulario = GlobalKey<FormState>();
  late int _dia = widget.disponibilidade?.diasSemana ?? DateTime.monday;
  late final _inicio = TextEditingController(
    text: horarioAula(widget.disponibilidade?.horario ?? 8 * 60),
  );
  late final _fim = TextEditingController(
    text: horarioAula(widget.disponibilidade?.horaFim ?? 12 * 60),
  );
  String? _erro;

  @override
  void dispose() {
    _inicio.dispose();
    _fim.dispose();
    super.dispose();
  }

  int? _minutos(String? texto) {
    if (texto == null ||
        !RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(texto.trim())) {
      return null;
    }
    final partes = texto.trim().split(':');
    return int.parse(partes[0]) * 60 + int.parse(partes[1]);
  }

  void _salvar() {
    if (!_formulario.currentState!.validate()) return;
    try {
      widget.service.salvarDisponibilidade(
        widget.sessao,
        Disponibilidade(
          id: widget.disponibilidade?.id ?? 0,
          instrutorId: widget.sessao.usuarioId,
          diasSemana: _dia,
          horario: _minutos(_inicio.text)!,
          horaFim: _minutos(_fim.text)!,
        ),
      );
      Navigator.pop(context, true);
    } on RegraAulaException catch (erro) {
      setState(() => _erro = erro.mensagem);
    }
  }

  @override
  Widget build(BuildContext context) => AulasPagina(
    titulo: widget.disponibilidade == null
        ? 'Adicionar horário'
        : 'Editar horário',
    child: Form(
      key: _formulario,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const AvisoAulas(
            texto: 'Escolha um dia da semana e um intervalo livre de pelo menos 1 hora. O horário final precisa ser maior que o inicial.',
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<int>(
            initialValue: _dia,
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
              if (dia != null) setState(() => _dia = dia);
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
            validator: (texto) => _minutos(texto) == null
                ? 'Informe um horário válido, como 08:00.'
                : null,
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
            validator: (texto) {
              final fim = _minutos(texto);
              if (fim == null) return 'Informe um horário válido, como 12:00.';
              final inicio = _minutos(_inicio.text);
              if (inicio != null && fim - inicio < 60) {
                return 'O intervalo deve ter pelo menos 1 hora.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Categoria atendida: ${widget.service.instrutor(widget.sessao.usuarioId).categoria}',
          ),
          if (_erro != null) ...[
            const SizedBox(height: 16),
            AvisoAulas(texto: _erro!, erro: true),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _salvar,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Salvar disponibilidade'),
          ),
        ],
      ),
    ),
  );
}
