import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/dica.dart';

class DicaDetalheScreen extends StatelessWidget {
  const DicaDetalheScreen({super.key, required this.dica});

  final Dica dica;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return PaginaApp(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppMedidas.margemTela,
          16,
          AppMedidas.margemTela,
          32,
        ),
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (dica.categoriaNome != null)
                Selo(
                  texto: dica.categoriaNome!,
                  fundo: AppCores.vermelho50,
                  cor: AppCores.vermelho700,
                  icone: Icons.lightbulb_outline_rounded,
                ),
              if (dica.dataFormatada != null)
                Text(
                  'Publicada em ${dica.dataFormatada}',
                  style: TextStyle(
                    fontSize: 13,
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(dica.titulo, style: tema.textTheme.headlineSmall),
          const SizedBox(height: 16),
          SelectableText(
            dica.conteudo,
            style: tema.textTheme.bodyLarge?.copyWith(
              fontSize: 16,
              height: 1.6,
              color: AppCores.textoMedio,
            ),
          ),
        ],
      ),
    );
  }
}
