import 'package:flutter/material.dart';

import '../../../../core/tema.dart';

/// Anel de progresso com texto no centro (ex.: nota do simulado).
class AnelProgresso extends StatelessWidget {
  const AnelProgresso({
    super.key,
    required this.valor,
    required this.rotuloAcessivel,
    this.tamanho = 132,
    this.espessura = 10,
    this.cor = AppCores.vermelho600,
    this.centro,
  });

  /// De 0 a 1.
  final double valor;
  final String rotuloAcessivel;
  final double tamanho;
  final double espessura;
  final Color cor;
  final Widget? centro;

  @override
  Widget build(BuildContext context) => Semantics(
    label: rotuloAcessivel,
    child: ExcludeSemantics(
      child: SizedBox(
        width: tamanho,
        height: tamanho,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: valor,
              strokeWidth: espessura,
              strokeCap: StrokeCap.round,
              color: cor,
              backgroundColor: const Color(0xFFF0EBE6),
            ),
            if (centro != null) Center(child: centro),
          ],
        ),
      ),
    ),
  );
}
