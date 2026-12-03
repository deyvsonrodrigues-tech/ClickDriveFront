import 'package:flutter/material.dart';

import '../../../core/formatos.dart';
import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../../aulas/models/aula.dart';
import '../services/academico_services.dart';
import '../view_models/avaliacoes_view_model.dart';
import 'avaliar_aula_screen.dart';
import 'widgets/estrelas.dart';

/// RF09 - Aluno avalia aulas concluídas; instrutor consulta as avaliações.
class AvaliacoesScreen extends StatefulWidget {
  const AvaliacoesScreen({
    super.key,
    required this.service,
    required this.sessao,
  });

  final AvaliacaoService service;
  final SessaoAulas sessao;

  @override
  State<AvaliacoesScreen> createState() => _AvaliacoesScreenState();
}

class _AvaliacoesScreenState extends State<AvaliacoesScreen> {
  late final _viewModel = AvaliacoesViewModel(
    service: widget.service,
    sessao: widget.sessao,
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

  Future<void> _avaliar(Aula aula) async {
    final enviada = await mostrarAvaliarAula(
      context,
      service: widget.service,
      sessao: widget.sessao,
      aula: aula,
    );
    if (!mounted) return;
    if (enviada) {
      _viewModel.atualizar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Avaliação enviada. Obrigado!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => PaginaApp(
    titulo: _viewModel.titulo,
    child: ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        if (_viewModel.carregando && _viewModel.erro == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (_viewModel.erro != null) {
          return Center(
            child: EstadoVazio(
              icone: Icons.cloud_off_rounded,
              titulo: _viewModel.erro!,
              acao: FilledButton.icon(
                onPressed: _viewModel.carregar,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tentar novamente'),
              ),
            ),
          );
        }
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
            children: _viewModel.ehAluno ? _aluno() : _instrutor(),
          ),
        );
      },
    ),
  );

  List<Widget> _aluno() {
    final pendentes = _viewModel.pendentes;
    final avaliadas = _viewModel.avaliadas;
    return [
      Text(
        'Avalie cada aula concluída com uma nota de 1 a 5. Sua opinião ajuda o instrutor.',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 20),
      const RotuloSecao('Aguardando avaliação'),
      const SizedBox(height: 10),
      if (pendentes.isEmpty)
        const Aviso(texto: 'Nenhuma aula concluída aguardando avaliação.'),
      for (final item in pendentes) ...[
        Cartao(
          child: Row(
            children: [
              BlocoData(data: item.aula.inicio),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.aula.instrutorNome,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${Formatos.hora(item.aula.inicio)} · Categoria ${item.aula.categoriaVeiculo}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.tonal(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(88, 44),
                  backgroundColor: AppCores.vermelho50,
                  foregroundColor: AppCores.vermelho700,
                ),
                onPressed: () => _avaliar(item.aula),
                child: const Text('Avaliar'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
      const SizedBox(height: 16),
      const RotuloSecao('Já avaliadas'),
      const SizedBox(height: 10),
      if (avaliadas.isEmpty)
        const Aviso(texto: 'Você ainda não avaliou nenhuma aula.')
      else
        _listaAvaliadas(avaliadas, mostrarAluno: false),
    ];
  }

  List<Widget> _instrutor() {
    final avaliadas = _viewModel.avaliadas;
    final media = _viewModel.media;
    return [
      Cartao(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const RotuloSecao('Média das avaliações'),
                  const SizedBox(height: 6),
                  Text(
                    _viewModel.mediaTexto,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  if (media != null) ...[
                    const SizedBox(height: 4),
                    EstrelasNota(nota: media.round(), tamanho: 20),
                  ],
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${avaliadas.length}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  avaliadas.length == 1 ? 'avaliação' : 'avaliações',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_viewModel.pendentes.length} sem avaliação',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const RotuloSecao('Comentários dos alunos'),
      const SizedBox(height: 10),
      if (avaliadas.isEmpty)
        const Cartao(
          sombra: false,
          child: EstadoVazio(
            icone: Icons.star_outline_rounded,
            titulo: 'Nenhuma avaliação recebida até agora.',
            texto: 'As notas aparecem aqui quando os alunos avaliarem as aulas concluídas.',
          ),
        )
      else
        _listaAvaliadas(avaliadas, mostrarAluno: true),
    ];
  }

  Widget _listaAvaliadas(
    List<AulaAvaliavel> itens, {
    required bool mostrarAluno,
  }) => Cartao(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (var i = 0; i < itens.length; i++) ...[
          if (i > 0) const Divider(indent: 16, endIndent: 16),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AvatarIniciais(
                  nome: mostrarAluno
                      ? itens[i].aula.alunoNome
                      : itens[i].aula.instrutorNome,
                  tamanho: 40,
                  fundo: mostrarAluno
                      ? AppCores.vermelho100
                      : AppCores.azulFundo,
                  cor: mostrarAluno ? AppCores.vermelho700 : AppCores.azulTexto,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              mostrarAluno
                                  ? itens[i].aula.alunoNome
                                  : itens[i].aula.instrutorNome,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          EstrelasNota(nota: itens[i].avaliacao!.nota),
                        ],
                      ),
                      Text(
                        Formatos.diaHora(itens[i].aula.inicio),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (itens[i].avaliacao!.comentario.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          '“${itens[i].avaliacao!.comentario}”',
                          style: const TextStyle(color: AppCores.textoMedio),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
