import 'package:flutter/material.dart';

import '../../../core/formatos.dart';
import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/candidatura.dart';
import '../services/usuario_services.dart';
import '../services/validacao_usuario.dart';
import '../view_models/validacao_candidaturas_view_model.dart';
import 'widgets/usuario_widgets.dart';

/// RF16 - [Admin] Validação de candidaturas a instrutor (UC04).
class ValidacaoCandidaturasScreen extends StatefulWidget {
  const ValidacaoCandidaturasScreen({
    super.key,
    required this.service,
    this.abrirEndereco = abrirNoNavegador,
  });

  final CandidaturaService service;
  final AbrirEndereco abrirEndereco;

  @override
  State<ValidacaoCandidaturasScreen> createState() =>
      _ValidacaoCandidaturasScreenState();
}

class _ValidacaoCandidaturasScreenState
    extends State<ValidacaoCandidaturasScreen> {
  late final _viewModel = ValidacaoCandidaturasViewModel(widget.service);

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

  void _abrir(Candidatura candidatura) {
    _viewModel.limparErroAcao();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CandidaturaDetalheScreen(
          viewModel: _viewModel,
          candidaturaId: candidatura.id,
          abrirEndereco: widget.abrirEndereco,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PaginaApp(
    titulo: 'Candidaturas',
    child: ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        if (_viewModel.carregando) {
          return const Center(child: CircularProgressIndicator());
        }
        if (_viewModel.erro != null) {
          return ErroComNovaTentativa(
            mensagem: _viewModel.erro!,
            onTentar: _viewModel.carregar,
          );
        }
        final candidaturas = _viewModel.candidaturas;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            FiltrosPilula<FiltroCandidaturas>(
              opcoes: [
                for (final filtro in FiltroCandidaturas.values)
                  (
                    filtro,
                    '${filtro.rotulo} (${_viewModel.quantidade(filtro)})',
                  ),
              ],
              selecionado: _viewModel.filtro,
              onSelecionar: _viewModel.filtrar,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _viewModel.carregar,
                child: candidaturas.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          EstadoVazio(
                            icone: Icons.assignment_turned_in_outlined,
                            titulo: 'Nenhuma candidatura neste filtro.',
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppMedidas.margemTela,
                          8,
                          AppMedidas.margemTela,
                          24,
                        ),
                        itemCount: candidaturas.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, indice) => _LinhaCandidatura(
                          candidatura: candidaturas[indice],
                          onTap: () => _abrir(candidaturas[indice]),
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _LinhaCandidatura extends StatelessWidget {
  const _LinhaCandidatura({required this.candidatura, required this.onTap});

  final Candidatura candidatura;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final nome = candidatura.usuarioNome.isEmpty
        ? 'Usuário #${candidatura.usuarioId}'
        : candidatura.usuarioNome;
    return Cartao(
      onTap: onTap,
      child: Row(
        children: [
          AvatarIniciais(nome: nome),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nome, style: tema.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  [
                    'Categoria ${candidatura.categoriaPretendida}',
                    if (candidatura.dataCriacao != null)
                      Formatos.data(candidatura.dataCriacao!),
                  ].join(' • '),
                  style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SeloCandidatura(candidatura.status),
        ],
      ),
    );
  }
}

/// Detalhes da candidatura e decisão do administrador.
class CandidaturaDetalheScreen extends StatelessWidget {
  const CandidaturaDetalheScreen({
    super.key,
    required this.viewModel,
    required this.candidaturaId,
    required this.abrirEndereco,
  });

  final ValidacaoCandidaturasViewModel viewModel;
  final int candidaturaId;
  final AbrirEndereco abrirEndereco;

  Future<void> _abrirDocumento(
    BuildContext context,
    Candidatura candidatura,
  ) async {
    var abriu = false;
    try {
      abriu = await abrirEndereco(viewModel.enderecoDocumento(candidatura));
    } catch (_) {
      abriu = false;
    }
    if (!abriu && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o documento.')),
      );
    }
  }

  Future<void> _emAnalise(BuildContext context, Candidatura c) async {
    final ok = await viewModel.colocarEmAnalise(c);
    if (ok && context.mounted) _avisar(context, 'Candidatura em análise.');
  }

  Future<void> _aprovar(BuildContext context, Candidatura c) async {
    final confirmado = await confirmar(
      context,
      titulo: 'Aprovar candidatura?',
      mensagem:
          '${c.usuarioNome} passará a ter o perfil de instrutor na categoria '
          '${c.categoriaPretendida}.',
      acao: 'Aprovar',
    );
    if (!confirmado || !context.mounted) return;
    final ok = await viewModel.aprovar(c);
    if (ok && context.mounted) _avisar(context, 'Candidatura aprovada.');
  }

  Future<void> _reprovar(BuildContext context, Candidatura c) async {
    final motivo = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _FormularioReprovacao(),
    );
    if (motivo == null || !context.mounted) return;
    final ok = await viewModel.reprovar(c, motivo);
    if (ok && context.mounted) _avisar(context, 'Candidatura reprovada.');
  }

  /// Substitui o aviso anterior, para o resultado da última ação aparecer na
  /// hora (sem esperar a fila de avisos).
  void _avisar(BuildContext context, String texto) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(texto)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final candidatura = viewModel.porId(candidaturaId);
      if (candidatura == null) {
        return const PaginaApp(
          titulo: 'Candidatura',
          child: Center(
            child: EstadoVazio(
              icone: Icons.search_off_rounded,
              titulo: 'A candidatura não existe ou foi removida.',
            ),
          ),
        );
      }
      final ocupado = viewModel.processando != null;
      return PaginaApp(
        titulo: 'Candidatura',
        rodape: candidatura.podeDecidir
            ? _acoes(context, candidatura, ocupado)
            : null,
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
                AvatarIniciais(nome: candidatura.usuarioNome, tamanho: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    candidatura.usuarioNome.isEmpty
                        ? 'Usuário #${candidatura.usuarioId}'
                        : candidatura.usuarioNome,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                SeloCandidatura(candidatura.status),
              ],
            ),
            const SizedBox(height: 16),
            LinhaInfo(
              icone: Icons.badge_outlined,
              rotulo: 'Código do usuário',
              valor: '#${candidatura.usuarioId}',
            ),
            LinhaInfo(
              icone: Icons.directions_car_outlined,
              rotulo: 'Categoria pretendida',
              valor: candidatura.categoriaPretendida,
            ),
            LinhaInfo(
              icone: Icons.event_outlined,
              rotulo: 'Enviada em',
              valor: candidatura.dataCriacao == null
                  ? ''
                  : Formatos.diaHora(candidatura.dataCriacao!),
            ),
            LinhaInfo(
              icone: Icons.update_rounded,
              rotulo: 'Última atualização',
              valor: candidatura.dataAtualizacao == null
                  ? ''
                  : Formatos.diaHora(candidatura.dataAtualizacao!),
            ),
            if (candidatura.status == StatusCandidatura.reprovada)
              LinhaInfo(
                icone: Icons.comment_outlined,
                rotulo: 'Justificativa',
                valor: candidatura.motivoReprovacao,
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: candidatura.documento.isEmpty
                  ? null
                  : () => _abrirDocumento(context, candidatura),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(
                candidatura.documento.isEmpty
                    ? 'Sem documento anexado'
                    : 'Abrir documentação',
              ),
            ),
            if (!candidatura.podeDecidir) ...[
              const SizedBox(height: 16),
              const Aviso(texto: 'Esta candidatura já foi decidida.'),
            ],
            if (viewModel.erroAcao != null) ...[
              const SizedBox(height: 16),
              Aviso(texto: viewModel.erroAcao!, tipo: TipoAviso.erro),
            ],
          ],
        ),
      );
    },
  );

  Widget _acoes(BuildContext context, Candidatura c, bool ocupado) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (c.podeColocarEmAnalise) ...[
        OutlinedButton.icon(
          onPressed: ocupado ? null : () => _emAnalise(context, c),
          icon: const Icon(Icons.manage_search_rounded),
          label: const Text('Colocar em análise'),
        ),
        const SizedBox(height: 10),
      ],
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: ocupado ? null : () => _reprovar(context, c),
              child: const Text('Reprovar'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: ocupado ? null : () => _aprovar(context, c),
              child: ocupado
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Aprovar'),
            ),
          ),
        ],
      ),
    ],
  );
}

/// Painel para escrever a justificativa obrigatória da reprovação.
class _FormularioReprovacao extends StatefulWidget {
  const _FormularioReprovacao();

  @override
  State<_FormularioReprovacao> createState() => _FormularioReprovacaoState();
}

class _FormularioReprovacaoState extends State<_FormularioReprovacao> {
  final _form = GlobalKey<FormState>();
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: Form(
        key: _form,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppMedidas.margemTela,
            0,
            AppMedidas.margemTela,
            20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Reprovar candidatura',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              const Text('O candidato verá esta justificativa.'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _motivo,
                autofocus: true,
                minLines: 3,
                maxLines: 6,
                maxLength: ValidacaoUsuario.tamanhoMaximoMotivo,
                decoration: const InputDecoration(labelText: 'Justificativa'),
                validator: ValidacaoUsuario.motivoReprovacao,
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: () {
                  if (_form.currentState!.validate()) {
                    Navigator.pop(context, _motivo.text.trim());
                  }
                },
                child: const Text('Reprovar'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
