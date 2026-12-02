import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/questao.dart';
import '../models/simulado.dart';
import '../services/academico_services.dart';
import '../view_models/realizar_simulado_view_model.dart';
import 'resultado_simulado_screen.dart';

/// RF10 - Realização do simulado em modo de foco, uma questão por vez.
class RealizarSimuladoScreen extends StatefulWidget {
  const RealizarSimuladoScreen({
    super.key,
    required this.service,
    required this.simulado,
    this.aoRefazer,
  });

  final SimuladoService service;
  final Simulado simulado;

  /// Chamado pelo resultado para começar outro simulado.
  final VoidCallback? aoRefazer;

  @override
  State<RealizarSimuladoScreen> createState() => _RealizarSimuladoScreenState();
}

class _RealizarSimuladoScreenState extends State<RealizarSimuladoScreen> {
  late final _viewModel = RealizarSimuladoViewModel(
    service: widget.service,
    simulado: widget.simulado,
  );

  static const _letras = ['A', 'B', 'C', 'D', 'E'];

  static final _compacto = ButtonStyle(
    padding: WidgetStateProperty.all(
      const EdgeInsets.symmetric(horizontal: 12),
    ),
  );

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _sair() async {
    final confirmado = await confirmar(
      context,
      titulo: 'Sair do simulado?',
      mensagem: 'Suas respostas serão descartadas e o simulado não entrará no histórico.',
      acao: 'Sair',
    );
    if (confirmado && mounted) Navigator.pop(context);
  }

  Future<void> _finalizar() async {
    final confirmado = await confirmar(
      context,
      titulo: 'Finalizar simulado?',
      mensagem: 'Depois de finalizar, não é possível alterar as respostas.',
      acao: 'Ver resultado',
    );
    if (!confirmado || !mounted) return;
    final resultado = await _viewModel.finalizar();
    if (resultado == null || !mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ResultadoSimuladoScreen(
          simulado: resultado,
          aoRefazer: widget.aoRefazer,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final questao = _viewModel.questaoAtual;
      final tema = Theme.of(context);
      return PopScope(
        canPop: !_viewModel.iniciado,
        onPopInvokedWithResult: (saiu, _) {
          if (!saiu) _sair();
        },
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppMedidas.larguraMaxima,
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppMedidas.margemTela,
                    12,
                    AppMedidas.margemTela,
                    24,
                  ),
                  children: [
                    Row(
                      children: [
                        BotaoIcone(
                          icone: Icons.close_rounded,
                          tooltip: 'Sair do simulado',
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: _progresso()),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Text(
                      questao.categoria.toUpperCase(),
                      style: tema.textTheme.labelSmall?.copyWith(
                        color: tema.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      questao.enunciado,
                      style: tema.textTheme.titleLarge?.copyWith(
                        fontSize: 21,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 20),
                    for (var i = 0; i < questao.opcoes.length; i++) ...[
                      _Alternativa(
                        letra: _letras[i],
                        opcao: questao.opcoes[i],
                        selecionada:
                            _viewModel.respostaAtual == questao.opcoes[i].id,
                        onTap: () => _viewModel.responder(questao.opcoes[i].id),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (_viewModel.ultima && _viewModel.pendentes > 0) ...[
                      const SizedBox(height: 6),
                      Aviso(
                        texto:
                            'Faltam ${_viewModel.pendentes} questão(ões) sem '
                            'resposta. Toque nas barras do topo para voltar a elas.',
                      ),
                    ],
                    if (_viewModel.erro != null) ...[
                      const SizedBox(height: 12),
                      Aviso(texto: _viewModel.erro!, tipo: TipoAviso.erro),
                    ],
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: RodapeAcoes(
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: _compacto,
                    onPressed: _viewModel.primeira ? null : _viewModel.anterior,
                    icon: const Icon(Icons.chevron_left_rounded),
                    label: const Text('Anterior'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _viewModel.ultima
                      ? FilledButton.icon(
                          style: _compacto,
                          onPressed: _viewModel.podeFinalizar
                              ? _finalizar
                              : null,
                          icon: _viewModel.finalizando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.flag_outlined),
                          label: const Text('Finalizar'),
                        )
                      : FilledButton.icon(
                          style: _compacto,
                          iconAlignment: IconAlignment.end,
                          onPressed: _viewModel.proxima,
                          icon: const Icon(Icons.chevron_right_rounded),
                          label: const Text('Próxima'),
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _progresso() {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            Text(
              'Questão ${_viewModel.indice + 1} de ${_viewModel.total}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(
              '${_viewModel.respondidas} de ${_viewModel.total} respondidas',
              style: TextStyle(
                fontSize: 13,
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            for (var i = 0; i < _viewModel.total; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(child: _segmento(i)),
            ],
          ],
        ),
      ],
    );
  }

  Widget _segmento(int indice) {
    final respondida = _viewModel.respondida(indice);
    final atual = _viewModel.indice == indice;
    final cor = respondida
        ? AppCores.vermelho600
        : atual
        ? AppCores.vermelho200
        : const Color(0xFFE9E4DF);
    return Semantics(
      button: true,
      selected: atual,
      label:
          'Questão ${indice + 1}, ${respondida ? 'respondida' : 'sem resposta'}',
      child: InkWell(
        onTap: () => _viewModel.irPara(indice),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: atual ? 8 : 6,
            decoration: BoxDecoration(
              color: cor,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );
  }
}

class _Alternativa extends StatelessWidget {
  const _Alternativa({
    required this.letra,
    required this.opcao,
    required this.selecionada,
    required this.onTap,
  });

  final String letra;
  final Opcao opcao;
  final bool selecionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final raio = BorderRadius.circular(AppMedidas.raioCartao);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selecionada,
      child: Material(
        color: selecionada ? AppCores.vermelho50 : AppCores.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: BorderSide(
            color: selecionada ? AppCores.vermelho600 : AppCores.bordaForte,
            width: selecionada ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: raio,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selecionada ? AppCores.vermelho600 : null,
                    border: Border.all(
                      color: selecionada
                          ? AppCores.vermelho600
                          : const Color(0xFFD8D1CB),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    letra,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selecionada ? Colors.white : AppCores.textoSuave,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    opcao.texto,
                    style: const TextStyle(fontSize: 15, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
