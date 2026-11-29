import 'package:flutter/material.dart';

/// Nota de 1 a 5 exibida em estrelas.
class EstrelasNota extends StatelessWidget {
  const EstrelasNota({super.key, required this.nota, this.tamanho = 20});

  final int nota;
  final double tamanho;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Nota $nota de 5',
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= nota ? Icons.star_rounded : Icons.star_outline_rounded,
              size: tamanho,
              color: i <= nota
                  ? Colors.amber.shade700
                  : Theme.of(context).colorScheme.outline,
            ),
        ],
      ),
    ),
  );
}

/// Seletor de nota com 5 estrelas tocáveis.
class SeletorEstrelas extends StatelessWidget {
  const SeletorEstrelas({
    super.key,
    required this.nota,
    required this.onSelecionar,
  });

  final int nota;
  final ValueChanged<int> onSelecionar;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    children: [
      for (var i = 1; i <= 5; i++)
        IconButton(
          iconSize: 40,
          tooltip: '$i estrela${i > 1 ? 's' : ''}',
          isSelected: i <= nota,
          onPressed: () => onSelecionar(i),
          icon: Icon(
            Icons.star_outline_rounded,
            color: Theme.of(context).colorScheme.outline,
          ),
          selectedIcon: Icon(Icons.star_rounded, color: Colors.amber.shade700),
        ),
    ],
  );
}
