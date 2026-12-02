import 'package:flutter/material.dart';

import '../../../../core/formatos.dart';
import '../../../../core/tema.dart';
import '../../../../shared/views/widgets/ui.dart';
import '../../models/dica.dart';

/// Dica em destaque, com fundo vermelho suave e trecho do conteúdo.
class DicaDestaque extends StatelessWidget {
  const DicaDestaque({super.key, required this.dica, required this.onTap});

  final Dica dica;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Cartao(
      cor: AppCores.vermelho50,
      corBorda: const Color(0xFFF8DADC),
      sombra: false,
      padding: const EdgeInsets.all(20),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'DESTAQUE${dica.categoriaNome == null ? '' : ' · ${dica.categoriaNome!.toUpperCase()}'}',
                  overflow: TextOverflow.ellipsis,
                  style: tema.textTheme.labelSmall?.copyWith(
                    color: AppCores.vermelho700,
                  ),
                ),
              ),
              if (dica.dataPublicacao != null)
                Text(
                  Formatos.diaMes(dica.dataPublicacao!),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppCores.vermelho700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            dica.titulo,
            style: tema.textTheme.titleLarge?.copyWith(fontSize: 19),
          ),
          const SizedBox(height: 8),
          Text(
            dica.conteudo,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppCores.textoMedio),
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Text(
                'Ler dica',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppCores.vermelho700,
                ),
              ),
              SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppCores.vermelho700,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Linha compacta de dica para listas: categoria, título e data.
class DicaLinha extends StatelessWidget {
  const DicaLinha({super.key, required this.dica, required this.onTap});

  final Dica dica;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (dica.categoriaNome != null)
                    Text(
                      dica.categoriaNome!.toUpperCase(),
                      style: tema.textTheme.labelSmall?.copyWith(
                        fontSize: 11,
                        color: tema.colorScheme.primary,
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    dica.titulo,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            if (dica.dataPublicacao != null) ...[
              const SizedBox(width: 12),
              Text(
                Formatos.diaMes(dica.dataPublicacao!),
                style: TextStyle(
                  fontSize: 12,
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
