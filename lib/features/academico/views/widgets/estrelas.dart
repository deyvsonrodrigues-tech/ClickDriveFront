import 'package:flutter/material.dart';

import '../../../../core/tema.dart';

/// Nota de 1 a 5 exibida em estrelas.
class EstrelasNota extends StatelessWidget {
  const EstrelasNota({super.key, required this.nota, this.tamanho = 18});

  final int nota;
  final double tamanho;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Nota $nota de 5',
    child: ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                i <= nota ? Icons.star_rounded : Icons.star_outline_rounded,
                size: tamanho,
                color: i <= nota ? AppCores.ambar : const Color(0xFFD8D1CB),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Seletor de nota com 5 estrelas grandes e tocáveis.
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
          icon: const Icon(
            Icons.star_outline_rounded,
            color: Color(0xFFD8D1CB),
          ),
          selectedIcon: const Icon(Icons.star_rounded, color: AppCores.ambar),
        ),
    ],
  );
}
