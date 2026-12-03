import 'package:flutter/material.dart';

import '../../../core/formatos.dart';
import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/simulado.dart';
import '../models/regras.dart';
import '../services/academico_services.dart';
import '../view_models/simulados_view_model.dart';
import 'realizar_simulado_screen.dart';
import 'resultado_simulado_screen.dart';
import 'widgets/anel_progresso.dart';

/// RF10/RF11 - Início dos simulados e histórico de resultados.
class SimuladosScreen extends StatefulWidget {
  const SimuladosScreen({
    super.key,
    required this.service,
    required this.alunoId,
  });

  final SimuladoService service;
  final int alunoId;

  @override
  State<SimuladosScreen> createState() => _SimuladosScreenState();
}

class _SimuladosScreenState extends State<SimuladosScreen> {
  late final _viewModel = SimuladosViewModel(
    service: widget.service,
    alunoId: widget.alunoId,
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

  Future<void> _iniciar() async {
    final simulado = await _viewModel.iniciar();
    if (simulado == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RealizarSimuladoScreen(
          service: widget.service,
          simulado: simulado,
          aoRefazer: _iniciar,
        ),
      ),
    );
    if (mounted) _viewModel.atualizar();
  }

  void _abrirResultado(Simulado simulado) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ResultadoSimuladoScreen(simulado: simulado, aoRefazer: _iniciar),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PaginaApp(
    titulo: 'Simulados',
    child: ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final tema = Theme.of(context);
        final historico = _viewModel.historico;
        return RefreshIndicator(
          onRefresh: _viewModel.carregar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppMedidas.margemTela,
              12,
              AppMedidas.margemTela,
              32,
            ),
            children: [
              Cartao(
                cor: AppCores.vermelho50,
                corBorda: const Color(0xFFF8DADC),
                sombra: false,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppCores.vermelho600,
                        borderRadius: BorderRadius.circular(
                          AppMedidas.raioControle,
                        ),
                      ),
                      child: const Icon(
                        Icons.school_outlined,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Treine para a prova teórica',
                      style: tema.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Cada simulado sorteia '
                      '${RegrasSimulado.questoesPorSimulado} questões do '
                      'banco. Você é aprovado com pelo menos '
                      '${RegrasSimulado.acertosParaAprovar} acertos (70%).',
                      style: const TextStyle(color: AppCores.textoMedio),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _viewModel.iniciando ? null : _iniciar,
                        icon: _viewModel.iniciando
                            ? const _Carregando()
                            : const Icon(Icons.play_arrow_rounded),
                        label: const Text('Iniciar simulado'),
                      ),
                    ),
                  ],
                ),
              ),
              if (_viewModel.erro != null) ...[
                const SizedBox(height: 12),
                Aviso(texto: _viewModel.erro!, tipo: TipoAviso.erro),
              ],
              const SizedBox(height: 24),
              if (historico.isNotEmpty) ...[
                Row(
                  children: [
                    _Indicador(valor: '${historico.length}', rotulo: 'Feitos'),
                    const SizedBox(width: 12),
                    _Indicador(
                      valor: '${_viewModel.aprovacoes}',
                      rotulo: 'Aprovações',
                    ),
                    const SizedBox(width: 12),
                    _Indicador(
                      valor:
                          '${_viewModel.melhorNota}/${RegrasSimulado.questoesPorSimulado}',
                      rotulo: 'Melhor nota',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
              const RotuloSecao('Meus resultados'),
              const SizedBox(height: 10),
              if (_viewModel.carregando && historico.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (historico.isEmpty)
                const Cartao(
                  sombra: false,
                  child: EstadoVazio(
                    icone: Icons.quiz_outlined,
                    titulo: 'Você ainda não fez nenhum simulado.',
                    texto: 'Comece agora e acompanhe sua evolução aqui.',
                  ),
                )
              else
                Cartao(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < historico.length; i++) ...[
                        if (i > 0) const Divider(indent: 16, endIndent: 16),
                        _LinhaResultado(
                          simulado: historico[i],
                          onTap: () => _abrirResultado(historico[i]),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _Carregando extends StatelessWidget {
  const _Carregando();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 18,
    height: 18,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}

class _Indicador extends StatelessWidget {
  const _Indicador({required this.valor, required this.rotulo});

  final String valor;
  final String rotulo;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Cartao(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            valor,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          Text(
            rotulo,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}

class _LinhaResultado extends StatelessWidget {
  const _LinhaResultado({required this.simulado, required this.onTap});

  final Simulado simulado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final aprovado = simulado.aprovado ?? false;
    final percentual = (simulado.percentual * 100).round();
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            AnelProgresso(
              valor: simulado.percentual,
              rotuloAcessivel: '$percentual% de acertos',
              tamanho: 44,
              espessura: 4,
              cor: aprovado ? AppCores.vermelho600 : AppCores.textoApagado,
              centro: Text(
                '$percentual%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${simulado.pontuacao} de ${simulado.total} acertos',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${Formatos.diaSemana(simulado.dataRealizacao!)} · '
                    '${Formatos.hora(simulado.dataRealizacao!)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            aprovado
                ? const Selo(
                    texto: 'Aprovado',
                    fundo: AppCores.verdeFundo,
                    cor: AppCores.verdeTexto,
                  )
                : const Selo(
                    texto: 'Reprovado',
                    fundo: AppCores.superficieSuave,
                    cor: AppCores.textoMedio,
                  ),
          ],
        ),
      ),
    );
  }
}
