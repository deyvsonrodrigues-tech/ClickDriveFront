import 'package:flutter/material.dart';

import '../../../core/formatos.dart';
import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/candidatura.dart';
import '../models/usuario.dart';
import '../services/usuario_services.dart';
import '../view_models/candidatura_view_model.dart';
import 'widgets/usuario_widgets.dart';

/// RF03 - Candidatura a instrutor (UC03): acompanha a candidatura atual e,
/// quando permitido, envia uma nova com a documentação em PDF.
class CandidaturaScreen extends StatefulWidget {
  const CandidaturaScreen({
    super.key,
    required this.service,
    required this.usuario,
    this.escolherDocumento = escolherPdf,
  });

  final CandidaturaService service;
  final UsuarioSessao usuario;
  final EscolherDocumento escolherDocumento;

  @override
  State<CandidaturaScreen> createState() => _CandidaturaScreenState();
}

class _CandidaturaScreenState extends State<CandidaturaScreen> {
  late final _viewModel = CandidaturaViewModel(
    service: widget.service,
    usuario: widget.usuario,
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

  Future<void> _anexar() async {
    try {
      _viewModel.anexar(await widget.escolherDocumento());
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o arquivo.')),
      );
    }
  }

  Future<void> _enviar() async {
    final ok = await _viewModel.enviar();
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Candidatura enviada. Ela já está na fila de análise.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) {
      final mostrarFormulario =
          !_viewModel.carregando &&
          _viewModel.erroCarga == null &&
          _viewModel.podeEnviar;
      return PaginaApp(
        titulo: 'Seja instrutor',
        rodape: mostrarFormulario
            ? FilledButton(
                onPressed: _viewModel.enviando ? null : _enviar,
                child: _viewModel.enviando
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Enviar candidatura'),
              )
            : null,
        child: _conteudo(mostrarFormulario),
      );
    },
  );

  Widget _conteudo(bool mostrarFormulario) {
    if (_viewModel.carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_viewModel.erroCarga != null) {
      return ErroComNovaTentativa(
        mensagem: _viewModel.erroCarga!,
        onTentar: _viewModel.carregar,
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
          24,
        ),
        children: [
          if (_viewModel.jaEhInstrutor)
            const Aviso(
              tipo: TipoAviso.sucesso,
              texto:
                  'Sua conta já tem perfil de instrutor. Use o perfil '
                  'Instrutor no início para gerenciar seus dados.',
            )
          else if (_viewModel.bloqueio case final bloqueio?)
            _AvisoBloqueio(candidatura: bloqueio),
          if (_viewModel.atual case final atual?) ...[
            const SizedBox(height: 16),
            const RotuloSecao('Sua candidatura mais recente'),
            const SizedBox(height: 8),
            _CartaoCandidatura(candidatura: atual),
          ],
          if (mostrarFormulario) ..._formulario(),
        ],
      ),
    );
  }

  List<Widget> _formulario() {
    final documento = _viewModel.documento;
    return [
      const SizedBox(height: 20),
      const RotuloSecao('Nova candidatura'),
      const SizedBox(height: 8),
      Text(
        'Escolha a categoria em que pretende dar aulas e anexe a '
        'documentação exigida em um único arquivo PDF. O administrador '
        'analisa e o resultado aparece nesta tela.',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 16),
      CampoCategoria(
        rotulo: 'Categoria pretendida',
        valor: _viewModel.categoria,
        onChanged: _viewModel.escolherCategoria,
      ),
      const SizedBox(height: 14),
      Cartao(
        sombra: false,
        child: Row(
          children: [
            const Icon(Icons.picture_as_pdf_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: documento == null
                  ? const Text('Nenhum documento anexado')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(documento.nome, overflow: TextOverflow.ellipsis),
                        Text(
                          formatarTamanho(documento.tamanho),
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
            ),
            if (documento != null)
              IconButton(
                tooltip: 'Remover documento',
                onPressed: _viewModel.enviando
                    ? null
                    : _viewModel.removerDocumento,
                icon: const Icon(Icons.close_rounded),
              ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _viewModel.enviando ? null : _anexar,
        icon: const Icon(Icons.attach_file_rounded),
        label: Text(
          documento == null ? 'Anexar documentação (PDF)' : 'Trocar arquivo',
        ),
      ),
      if (_viewModel.erro != null) ...[
        const SizedBox(height: 16),
        Aviso(texto: _viewModel.erro!, tipo: TipoAviso.erro),
      ],
    ];
  }
}

class _AvisoBloqueio extends StatelessWidget {
  const _AvisoBloqueio({required this.candidatura});

  final Candidatura candidatura;

  @override
  Widget build(BuildContext context) => Aviso(
    tipo: candidatura.status == StatusCandidatura.aprovada
        ? TipoAviso.sucesso
        : TipoAviso.info,
    texto: switch (candidatura.status) {
      StatusCandidatura.aprovada =>
        'Sua candidatura foi aprovada. Entre novamente para acessar o '
            'perfil de instrutor.',
      _ =>
        'Você já tem uma candidatura ${candidatura.status.rotulo.toLowerCase()}. '
            'Aguarde a análise do administrador antes de enviar outra.',
    },
  );
}

class _CartaoCandidatura extends StatelessWidget {
  const _CartaoCandidatura({required this.candidatura});

  final Candidatura candidatura;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final atualizada = candidatura.dataAtualizacao ?? candidatura.dataCriacao;
    return Cartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Categoria ${candidatura.categoriaPretendida}',
                  style: tema.textTheme.titleMedium,
                ),
              ),
              SeloCandidatura(candidatura.status),
            ],
          ),
          if (candidatura.dataCriacao != null) ...[
            const SizedBox(height: 6),
            Text(
              'Enviada em ${Formatos.data(candidatura.dataCriacao!)}'
              '${atualizada != null && atualizada != candidatura.dataCriacao ? ' • atualizada em ${Formatos.data(atualizada)}' : ''}',
              style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
            ),
          ],
          if (candidatura.status == StatusCandidatura.reprovada &&
              candidatura.motivoReprovacao.isNotEmpty) ...[
            const SizedBox(height: 12),
            Aviso(
              tipo: TipoAviso.erro,
              texto: 'Motivo da reprovação: ${candidatura.motivoReprovacao}',
            ),
          ],
        ],
      ),
    );
  }
}
