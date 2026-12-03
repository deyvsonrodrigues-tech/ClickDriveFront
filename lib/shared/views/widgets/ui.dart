import 'package:flutter/material.dart';

import '../../../core/tema.dart';

/// Estrutura das telas: cabeçalho com botão de voltar, conteúdo centralizado
/// (largura máxima de 720 px) e rodapé fixo opcional para a ação principal.
class PaginaApp extends StatelessWidget {
  const PaginaApp({
    super.key,
    this.titulo,
    required this.child,
    this.rodape,
    this.acoes = const [],
    this.iconeVoltar = Icons.arrow_back_rounded,
    this.tooltipVoltar,
    this.mostrarVoltar = true,
    this.botaoFlutuante,
    this.larguraMaxima = AppMedidas.larguraMaxima,
  });

  final String? titulo;
  final Widget child;
  final Widget? rodape;
  final List<Widget> acoes;
  final IconData iconeVoltar;

  /// Sem valor, usa o texto padrão do sistema para voltar/fechar (o mesmo do
  /// botão de voltar nativo, reconhecido por leitores de tela e testes).
  final String? tooltipVoltar;
  final bool mostrarVoltar;
  final Widget? botaoFlutuante;
  final double larguraMaxima;

  @override
  Widget build(BuildContext context) {
    final podeVoltar = mostrarVoltar && Navigator.of(context).canPop();
    return Scaffold(
      floatingActionButton: botaoFlutuante,
      body: SafeArea(
        bottom: rodape == null,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: larguraMaxima),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (podeVoltar || titulo != null || acoes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppMedidas.margemTela,
                      12,
                      AppMedidas.margemTela,
                      4,
                    ),
                    child: Row(
                      children: [
                        if (podeVoltar) ...[
                          BotaoIcone(
                            icone: iconeVoltar,
                            tooltip:
                                tooltipVoltar ??
                                (iconeVoltar == Icons.close_rounded
                                    ? MaterialLocalizations.of(context)
                                          .closeButtonTooltip
                                    : MaterialLocalizations.of(context)
                                          .backButtonTooltip),
                            onPressed: () => Navigator.maybePop(context),
                          ),
                          const SizedBox(width: 12),
                        ],
                        if (titulo != null)
                          Expanded(
                            child: Text(
                              titulo!,
                              style: Theme.of(context).textTheme.titleLarge,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        else
                          const Spacer(),
                        ...acoes,
                      ],
                    ),
                  ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: rodape == null
          ? null
          : RodapeAcoes(larguraMaxima: larguraMaxima, child: rodape!),
    );
  }
}

/// Barra fixa no rodapé com a ação principal da tela.
class RodapeAcoes extends StatelessWidget {
  const RodapeAcoes({
    super.key,
    required this.child,
    this.larguraMaxima = AppMedidas.larguraMaxima,
  });

  final Widget child;
  final double larguraMaxima;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cores.surface,
        border: Border(top: BorderSide(color: cores.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: larguraMaxima),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppMedidas.margemTela,
                14,
                AppMedidas.margemTela,
                16,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão quadrado de 44 px com ícone, borda clara e dica acessível.
class BotaoIcone extends StatelessWidget {
  const BotaoIcone({
    super.key,
    required this.icone,
    required this.tooltip,
    required this.onPressed,
    this.destaque = false,
    this.cor,
  });

  final IconData icone;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool destaque;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icone, size: 22),
      style: IconButton.styleFrom(
        fixedSize: const Size(44, 44),
        backgroundColor: destaque ? cores.primary : cores.surface,
        foregroundColor: destaque ? cores.onPrimary : (cor ?? cores.onSurface),
        side: destaque ? null : BorderSide(color: cores.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppMedidas.raioControle),
        ),
      ),
    );
  }
}

/// Cartão branco com borda fina e sombra sutil. Com [onTap], fica tocável.
class Cartao extends StatelessWidget {
  const Cartao({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.cor,
    this.corBorda,
    this.sombra = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? cor;
  final Color? corBorda;
  final bool sombra;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final raio = BorderRadius.circular(AppMedidas.raioCartao);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: raio,
        boxShadow: sombra ? AppMedidas.sombraSutil : null,
      ),
      child: Material(
        color: cor ?? cores.surface,
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: BorderSide(color: corBorda ?? cores.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

/// Rótulo de seção em caixa alta.
class RotuloSecao extends StatelessWidget {
  const RotuloSecao(this.texto, {super.key, this.cor});

  final String texto;
  final Color? cor;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      texto.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: cor ?? Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

enum TipoAviso { info, erro, sucesso }

/// Caixa de informação discreta, com ícone e texto.
class Aviso extends StatelessWidget {
  const Aviso({super.key, required this.texto, this.tipo = TipoAviso.info});

  final String texto;
  final TipoAviso tipo;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (fundo, frente, icone) = switch (tipo) {
      TipoAviso.info => (
        AppCores.superficieSuave,
        AppCores.textoMedio,
        Icons.info_outline_rounded,
      ),
      TipoAviso.erro => (
        cores.errorContainer,
        cores.onErrorContainer,
        Icons.error_outline_rounded,
      ),
      TipoAviso.sucesso => (
        AppCores.verdeFundo,
        AppCores.verdeTexto,
        Icons.check_circle_outline_rounded,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: BorderRadius.circular(AppMedidas.raioControle),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, size: 18, color: frente),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                texto,
                style: TextStyle(color: frente, fontSize: 13, height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Estado vazio ou de erro, centralizado, com ação opcional.
class EstadoVazio extends StatelessWidget {
  const EstadoVazio({
    super.key,
    required this.icone,
    required this.titulo,
    this.texto,
    this.acao,
  });

  final IconData icone;
  final String titulo;
  final String? texto;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppCores.vermelho50,
              shape: BoxShape.circle,
            ),
            child: Icon(icone, color: AppCores.vermelho600),
          ),
          const SizedBox(height: 14),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: tema.textTheme.titleMedium,
          ),
          if (texto != null) ...[
            const SizedBox(height: 6),
            Text(
              texto!,
              textAlign: TextAlign.center,
              style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
            ),
          ],
          if (acao != null) ...[const SizedBox(height: 16), acao!],
        ],
      ),
    );
  }
}

/// Selo de status: ponto colorido + texto, em pílula.
class Selo extends StatelessWidget {
  const Selo({
    super.key,
    required this.texto,
    required this.fundo,
    required this.cor,
    this.icone,
  });

  final String texto;
  final Color fundo;
  final Color cor;
  final IconData? icone;

  @override
  Widget build(BuildContext context) => Container(
    height: 26,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: fundo,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icone != null)
          Icon(icone, size: 14, color: cor)
        else
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
          ),
        const SizedBox(width: 6),
        Text(
          texto,
          style: TextStyle(
            color: cor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// Círculo com as iniciais do nome.
class AvatarIniciais extends StatelessWidget {
  const AvatarIniciais({
    super.key,
    required this.nome,
    this.tamanho = 44,
    this.fundo = AppCores.azulFundo,
    this.cor = AppCores.azulTexto,
  });

  final String nome;
  final double tamanho;
  final Color fundo;
  final Color cor;

  String get iniciais {
    final partes = nome.trim().split(RegExp(r'\s+'));
    final primeira = partes.first.isEmpty ? '' : partes.first[0];
    final ultima = partes.length > 1 ? partes.last[0] : '';
    return (primeira + ultima).toUpperCase();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fundo, shape: BoxShape.circle),
      child: Text(
        iniciais,
        style: TextStyle(
          color: cor,
          fontWeight: FontWeight.w700,
          fontSize: tamanho * 0.34,
        ),
      ),
    ),
  );
}

/// Bloco de data (dia da semana, dia e mês) usado nas listas de aulas.
class BlocoData extends StatelessWidget {
  const BlocoData({
    super.key,
    required this.data,
    this.fundo = AppCores.vermelho50,
    this.cor = AppCores.vermelho700,
  });

  final DateTime data;
  final Color fundo;
  final Color cor;

  static const _dias = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];
  static const _meses = [
    'jan',
    'fev',
    'mar',
    'abr',
    'mai',
    'jun',
    'jul',
    'ago',
    'set',
    'out',
    'nov',
    'dez',
  ];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      constraints: const BoxConstraints(minWidth: 52, minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(AppMedidas.raioControle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _dias[data.weekday - 1],
            style: TextStyle(
              color: cor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '${data.day}',
            style: TextStyle(
              color: cor,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          Text(
            _meses[data.month - 1],
            style: TextStyle(
              color: cor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Campo de busca com ícone de lupa.
class CampoBusca extends StatelessWidget {
  const CampoBusca({super.key, required this.dica, required this.onChanged});

  final String dica;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    onChanged: onChanged,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: dica,
      prefixIcon: const Icon(Icons.search_rounded),
      isDense: true,
    ),
  );
}

/// Linha horizontal de filtros em pílula, com rolagem lateral.
class FiltrosPilula<T> extends StatelessWidget {
  const FiltrosPilula({
    super.key,
    required this.opcoes,
    required this.selecionado,
    required this.onSelecionar,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppMedidas.margemTela,
    ),
  });

  /// Valor e rótulo de cada pílula, na ordem de exibição.
  final List<(T, String)> opcoes;
  final T selecionado;
  final ValueChanged<T> onSelecionar;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: padding,
    child: Row(
      children: [
        for (final (valor, rotulo) in opcoes)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(rotulo),
              selected: valor == selecionado,
              onSelected: (_) => onSelecionar(valor),
            ),
          ),
      ],
    ),
  );
}

/// Diálogo de confirmação com ação principal e "Voltar".
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  required String acao,
  bool destrutiva = false,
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
            style: destrutiva
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                  )
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(acao),
          ),
        ],
      ),
    ) ??
    false;
