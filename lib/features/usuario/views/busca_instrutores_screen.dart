import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/perfis.dart';
import '../services/usuario_services.dart';
import '../view_models/busca_instrutores_view_model.dart';
import 'widgets/usuario_widgets.dart';

/// RF05 - Busca de instrutores aprovados por categoria (UC06).
///
/// Ao escolher um instrutor, os detalhes abrem num painel inferior. Quando
/// a agenda dele está disponível no módulo de aulas, [abrirAgenda] leva à
/// tela de agenda (RF06, Dev 2).
class BuscaInstrutoresScreen extends StatefulWidget {
  const BuscaInstrutoresScreen({
    super.key,
    required this.service,
    this.categoriaInicial,
    this.agendaDisponivel,
    this.abrirAgenda,
  });

  final BuscaInstrutoresService service;
  final String? categoriaInicial;
  final bool Function(int instrutorId)? agendaDisponivel;
  final void Function(InstrutorEncontrado instrutor)? abrirAgenda;

  @override
  State<BuscaInstrutoresScreen> createState() => _BuscaInstrutoresScreenState();
}

class _BuscaInstrutoresScreenState extends State<BuscaInstrutoresScreen> {
  late final _viewModel = BuscaInstrutoresViewModel(
    widget.service,
    categoriaInicial: widget.categoriaInicial,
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

  void _detalhar(InstrutorEncontrado instrutor) {
    final temAgenda =
        widget.abrirAgenda != null &&
        (widget.agendaDisponivel?.call(instrutor.id) ?? true);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (contexto) => _DetalheInstrutor(
        instrutor: instrutor,
        onVerAgenda: temAgenda
            ? () {
                Navigator.pop(contexto);
                widget.abrirAgenda!(instrutor);
              }
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PaginaApp(
    titulo: 'Buscar instrutores',
    child: ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppMedidas.margemTela,
              12,
              AppMedidas.margemTela,
              12,
            ),
            child: CampoBusca(
              dica: 'Buscar pelo nome',
              onChanged: _viewModel.buscarNome,
            ),
          ),
          FiltrosPilula<String?>(
            opcoes: [
              (null, 'Todas'),
              for (final categoria in categoriasCnh)
                (categoria, 'Categoria $categoria'),
            ],
            selecionado: _viewModel.categoria,
            onSelecionar: _viewModel.selecionarCategoria,
          ),
          const SizedBox(height: 8),
          Expanded(child: _conteudo()),
        ],
      ),
    ),
  );

  Widget _conteudo() {
    if (_viewModel.carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_viewModel.erro != null && _viewModel.instrutores.isEmpty) {
      return ErroComNovaTentativa(
        mensagem: _viewModel.erro!,
        onTentar: _viewModel.carregar,
      );
    }
    final instrutores = _viewModel.instrutores;
    if (instrutores.isEmpty) {
      final categoria = _viewModel.categoria;
      return RefreshIndicator(
        onRefresh: _viewModel.carregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            EstadoVazio(
              icone: Icons.person_search_outlined,
              titulo: categoria == null
                  ? 'Nenhum instrutor aprovado encontrado.'
                  : 'Nenhum instrutor disponível na categoria $categoria.',
              texto: 'Altere os filtros ou tente novamente mais tarde.',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _viewModel.carregar,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppMedidas.margemTela,
          8,
          AppMedidas.margemTela,
          24,
        ),
        itemCount: instrutores.length + 2,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, indice) {
          if (indice == 0) {
            return RotuloSecao(
              _viewModel.total == 1
                  ? '1 instrutor encontrado'
                  : '${_viewModel.total} instrutores encontrados',
            );
          }
          if (indice == instrutores.length + 1) return _rodapeLista();
          final instrutor = instrutores[indice - 1];
          return _CartaoInstrutor(
            instrutor: instrutor,
            onTap: () => _detalhar(instrutor),
          );
        },
      ),
    );
  }

  Widget _rodapeLista() {
    if (_viewModel.erro != null) {
      return Aviso(texto: _viewModel.erro!, tipo: TipoAviso.erro);
    }
    if (!_viewModel.temMais) return const SizedBox.shrink();
    return OutlinedButton(
      onPressed: _viewModel.carregandoMais ? null : _viewModel.carregarMais,
      child: _viewModel.carregandoMais
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Text('Carregar mais'),
    );
  }
}

class _CartaoInstrutor extends StatelessWidget {
  const _CartaoInstrutor({required this.instrutor, required this.onTap});

  final InstrutorEncontrado instrutor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Cartao(
      onTap: onTap,
      child: Row(
        children: [
          AvatarIniciais(nome: instrutor.nome),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(instrutor.nome, style: tema.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  [
                    'Categoria ${instrutor.categoria}',
                    if (instrutor.cidade.isNotEmpty) instrutor.cidade,
                  ].join(' • '),
                  style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatarMoeda(instrutor.valorHora),
                style: tema.textTheme.titleMedium,
              ),
              Text(
                'por hora',
                style: TextStyle(
                  fontSize: 12,
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetalheInstrutor extends StatelessWidget {
  const _DetalheInstrutor({required this.instrutor, this.onVerAgenda});

  final InstrutorEncontrado instrutor;
  final VoidCallback? onVerAgenda;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppMedidas.margemTela,
        0,
        AppMedidas.margemTela,
        20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AvatarIniciais(nome: instrutor.nome, tamanho: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  instrutor.nome,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinhaInfo(
            icone: Icons.directions_car_outlined,
            rotulo: 'Categoria',
            valor: instrutor.categoria,
          ),
          LinhaInfo(
            icone: Icons.payments_outlined,
            rotulo: 'Valor da hora-aula',
            valor: formatarMoeda(instrutor.valorHora),
          ),
          LinhaInfo(
            icone: Icons.verified_outlined,
            rotulo: 'Credenciamento DETRAN',
            valor: instrutor.credenciamentoDetran,
          ),
          LinhaInfo(
            icone: Icons.location_city_outlined,
            rotulo: 'Cidade',
            valor: instrutor.cidade,
          ),
          LinhaInfo(
            icone: Icons.phone_outlined,
            rotulo: 'Telefone',
            valor: formatarTelefone(instrutor.telefone),
          ),
          LinhaInfo(
            icone: Icons.mail_outline_rounded,
            rotulo: 'E-mail',
            valor: instrutor.email,
          ),
          const SizedBox(height: 16),
          if (onVerAgenda != null)
            FilledButton.icon(
              onPressed: onVerAgenda,
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Ver agenda e solicitar aula'),
            )
          else
            const Aviso(
              texto:
                  'A agenda deste instrutor ainda não está disponível no '
                  'aplicativo: o módulo de aulas usa dados locais de '
                  'demonstração.',
            ),
        ],
      ),
    ),
  );
}
