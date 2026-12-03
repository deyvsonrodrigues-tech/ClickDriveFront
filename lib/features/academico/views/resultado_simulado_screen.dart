import 'package:flutter/material.dart';

import '../../../core/formatos.dart';
import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/simulado.dart';
import '../view_models/resultado_simulado_view_model.dart';
import 'widgets/anel_progresso.dart';

/// RF11 - Resultado, pontuação, situação e revisão das questões.
class ResultadoSimuladoScreen extends StatelessWidget {
  ResultadoSimuladoScreen({
    super.key,
    required Simulado simulado,
    this.aoRefazer,
  }) : viewModel = ResultadoSimuladoViewModel(simulado);

  final ResultadoSimuladoViewModel viewModel;

  /// Começa outro simulado; sem ele, o botão "Fazer novo simulado" some.
  final VoidCallback? aoRefazer;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final data = viewModel.data;
    return PaginaApp(
      iconeVoltar: Icons.close_rounded,
      rodape: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (aoRefazer != null) ...[
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                aoRefazer!();
              },
              child: const Text('Fazer novo simulado'),
            ),
            const SizedBox(height: 4),
          ],
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Voltar aos simulados'),
          ),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppMedidas.margemTela,
          8,
          AppMedidas.margemTela,
          24,
        ),
        children: [
          Center(
            child: AnelProgresso(
              valor: viewModel.fracao,
              rotuloAcessivel:
                  '${viewModel.acertos} de ${viewModel.total} acertos, ${viewModel.percentual}',
              cor: viewModel.aprovado
                  ? AppCores.vermelho600
                  : AppCores.textoApagado,
              centro: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${viewModel.acertos}/${viewModel.total}',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                    ),
                  ),
                  Text(
                    viewModel.percentual,
                    style: TextStyle(
                      fontSize: 12,
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            viewModel.situacao,
            textAlign: TextAlign.center,
            style: tema.textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            viewModel.mensagem,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppCores.textoMedio),
          ),
          if (data != null) ...[
            const SizedBox(height: 4),
            Text(
              'Realizado em ${Formatos.diaSemana(data)} · ${Formatos.hora(data)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _Contador(
                  valor: viewModel.acertos,
                  rotulo: 'Acertos',
                  acerto: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Contador(
                  valor: viewModel.erros,
                  rotulo: viewModel.erros == 1 ? 'Erro' : 'Erros',
                  acerto: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const RotuloSecao('Revisão'),
          const SizedBox(height: 10),
          Cartao(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final correcao in viewModel.correcoes) ...[
                  if (correcao.numero > 1) const Divider(),
                  _ItemRevisao(correcao: correcao),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MarcaAcerto extends StatelessWidget {
  const _MarcaAcerto({required this.acerto, this.tamanho = 28});

  final bool acerto;
  final double tamanho;

  @override
  Widget build(BuildContext context) => Container(
    width: tamanho,
    height: tamanho,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: acerto ? AppCores.verdeFundo : AppCores.vermelho100,
    ),
    child: Icon(
      acerto ? Icons.check_rounded : Icons.close_rounded,
      size: tamanho * 0.58,
      color: acerto ? AppCores.verdeTexto : AppCores.vermelho700,
    ),
  );
}

class _Contador extends StatelessWidget {
  const _Contador({
    required this.valor,
    required this.rotulo,
    required this.acerto,
  });

  final int valor;
  final String rotulo;
  final bool acerto;

  @override
  Widget build(BuildContext context) => Cartao(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      children: [
        _MarcaAcerto(acerto: acerto),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$valor',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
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
      ],
    ),
  );
}

/// Questão da revisão: as erradas já vêm abertas com a resposta certa.
class _ItemRevisao extends StatefulWidget {
  const _ItemRevisao({required this.correcao});

  final CorrecaoQuestao correcao;

  @override
  State<_ItemRevisao> createState() => _ItemRevisaoState();
}

class _ItemRevisaoState extends State<_ItemRevisao> {
  late bool _aberto = !widget.correcao.acertou;

  @override
  Widget build(BuildContext context) {
    final c = widget.correcao;
    final tema = Theme.of(context);
    return Container(
      color: c.acertou ? null : const Color(0xFFFFFBFA),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _aberto = !_aberto),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  _MarcaAcerto(acerto: c.acertou, tamanho: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Questão ${c.numero} • ${c.questao.categoria}',
                      style: TextStyle(
                        fontWeight: c.acertou
                            ? FontWeight.w500
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    _aberto
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: tema.colorScheme.onSurfaceVariant,
                    semanticLabel: _aberto ? 'Recolher' : 'Expandir',
                  ),
                ],
              ),
            ),
          ),
          if (_aberto)
            Padding(
              padding: const EdgeInsets.fromLTRB(54, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.questao.enunciado,
                    style: const TextStyle(color: AppCores.textoMedio),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sua resposta: ${c.escolhida?.texto ?? '—'}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.acertou
                          ? AppCores.verdeTexto
                          : AppCores.vermelho700,
                    ),
                  ),
                  if (!c.acertou) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Resposta correta: ${c.correta.texto}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppCores.verdeTexto,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
