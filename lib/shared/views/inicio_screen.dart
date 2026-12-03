import 'package:flutter/material.dart';

import '../../features/academico/services/academico_servicos.dart';
import '../../features/academico/services/api/academico_api_config.dart';
import '../../features/academico/services/api/cliente_api.dart';
import '../../features/academico/views/avaliacoes_screen.dart';
import '../../features/academico/views/banco_questoes_screen.dart';
import '../../features/academico/views/dicas_screen.dart';
import '../../features/academico/views/simulados_screen.dart';
import '../../features/aulas/models/aula.dart';
import '../../features/aulas/services/api/aula_service_api.dart';
import '../../features/aulas/services/aula_service.dart';
import '../../features/aulas/services/aula_service_local.dart';
import '../../features/aulas/services/aula_service_memoria.dart';
import '../../features/aulas/views/agenda_instrutor_screen.dart';
import '../../features/aulas/views/disponibilidade_screen.dart';
import '../../features/aulas/views/historico_aulas_screen.dart';
import '../../features/aulas/views/widgets/aulas_widgets.dart';
import '../../features/usuario/models/usuario.dart';
import '../../features/usuario/services/usuario_servicos.dart';
import '../../features/usuario/views/alunos_vinculados_screen.dart';
import '../../features/usuario/views/busca_instrutores_screen.dart';
import '../../features/usuario/views/candidatura_screen.dart';
import '../../features/usuario/views/perfil_screen.dart';
import '../../features/usuario/views/validacao_candidaturas_screen.dart';
import '../view_models/inicio_view_model.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({
    super.key,
    this.service,
    this.aulas,
    this.academico,
    this.usuario,
    this.usuarios,
    this.aoSair,
    this.aoAtualizarUsuario,
  });

  /// Dados locais de aulas (testes e demonstração). Sem ele, o usuário
  /// autenticado usa a clickDriveAPI.
  final AulaServiceLocal? service;

  /// Serviço de aulas já pronto (testes). Tem prioridade sobre [service].
  final AulaService? aulas;

  /// Serviços do módulo acadêmico. Sem eles, vêm da configuração (API por
  /// padrão); se só [service] for informado (testes e demonstrações), usam
  /// os dados locais ligados a essas aulas.
  final AcademicoServicos? academico;

  /// Usuário autenticado (RF02). Sem ele, o menu funciona como antes, com os
  /// três perfis de demonstração e sem as telas do módulo de usuário.
  final UsuarioSessao? usuario;

  /// Serviços do módulo de usuário (perfil, busca, candidaturas...).
  final UsuarioServicos? usuarios;

  final VoidCallback? aoSair;
  final ValueChanged<UsuarioSessao>? aoAtualizarUsuario;

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  // Instâncias compartilhadas pelas telas durante a demonstração: o banco de
  // questões alimenta os simulados e as avaliações usam as aulas da agenda.
  late final AulaServiceLocal _service =
      widget.service ??
      switch (widget.aulas) {
        final AulaServiceMemoria memoria => memoria.local,
        _ => AulaServiceLocal(),
      };

  /// Aulas e agenda (Dev 2) pela API quando há usuário autenticado e nenhum
  /// serviço local foi informado; senão, dados locais de demonstração.
  late final AulaService _aulas =
      widget.aulas ??
      (widget.usuario != null &&
              widget.service == null &&
              AcademicoApiConfig.usarApi
          ? AulaServiceApi(ClienteApiAcademico())
          : AulaServiceMemoria(_service));
  late final bool _aulasPelaApi = _aulas is! AulaServiceMemoria;
  late final AcademicoServicos _academico =
      widget.academico ??
      (widget.service != null
          ? AcademicoServicos.local(aulas: _service)
          : AcademicoServicos.criar(aulas: _service));
  late final _viewModel = InicioViewModel(usuario: widget.usuario);

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _abrir(Widget tela) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => tela));
  }

  void _usuarioAtualizado(UsuarioSessao usuario) {
    _viewModel.atualizarUsuario(usuario);
    widget.aoAtualizarUsuario?.call(usuario);
  }

  Future<void> _sair() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text('Você voltará para a tela de login.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirmado == true) widget.aoSair?.call();
  }

  /// Simulados e avaliações pela API usam o usuário autenticado; no modo
  /// local (ou nos testes) continuam com a sessão de demonstração.
  SessaoAulas get _sessaoAcademica =>
      widget.academico == null &&
          widget.service == null &&
          AcademicoApiConfig.usarApi
      ? _viewModel.sessaoApi
      : _viewModel.sessao;

  /// Sessão das telas de aulas: o usuário autenticado (API) ou a sessão de
  /// demonstração dos dados locais.
  SessaoAulas get _sessaoAulas =>
      _aulasPelaApi ? _viewModel.sessaoApi : _viewModel.sessao;

  /// Pela API, todo instrutor aprovado tem agenda. Nos dados locais, só os
  /// instrutores fictícios.
  bool _temAgenda(int instrutorId) {
    final aulas = _aulas;
    if (aulas is! AulaServiceMemoria) return true;
    try {
      aulas.local.instrutor(instrutorId);
      return true;
    } catch (_) {
      return false;
    }
  }

  static const _segmentos = {
    PerfilMenu.aluno: ('Aluno', Icons.school_outlined),
    PerfilMenu.instrutor: ('Instrutor', Icons.directions_car_outlined),
    PerfilMenu.admin: ('Admin', Icons.admin_panel_settings_outlined),
  };

  /// Entradas do Dev 1 (usuário e candidatura), só com usuário autenticado.
  List<Widget> _entradasUsuario() {
    final usuario = _viewModel.usuario;
    final servicos = widget.usuarios;
    if (usuario == null || servicos == null) return const [];
    if (_viewModel.ehAluno) {
      return [
        _entrada(
          'Buscar instrutores',
          'Encontre instrutores aprovados por categoria',
          Icons.person_search_outlined,
          () => _abrir(
            BuscaInstrutoresScreen(
              service: servicos.buscaInstrutores,
              agendaDisponivel: _temAgenda,
              abrirAgenda: (instrutor) => _abrir(
                AgendaInstrutorScreen(
                  service: _aulas,
                  sessao: _sessaoAulas,
                  instrutorId: instrutor.id,
                ),
              ),
            ),
          ),
        ),
        _entrada(
          'Meu perfil',
          'Dados de contato e de aluno',
          Icons.account_circle_outlined,
          () => _abrir(
            PerfilScreen(
              service: servicos.perfil,
              usuario: usuario,
              perfil: PerfilUsuario.aluno,
              aoAtualizarUsuario: _usuarioAtualizado,
            ),
          ),
        ),
        if (!usuario.tem(PerfilUsuario.instrutor))
          _entrada(
            'Seja instrutor',
            'Envie ou acompanhe sua candidatura',
            Icons.workspace_premium_outlined,
            () => _abrir(
              CandidaturaScreen(
                service: servicos.candidaturas,
                usuario: usuario,
              ),
            ),
          ),
      ];
    }
    if (_viewModel.ehInstrutor) {
      return [
        _entrada(
          'Perfil profissional',
          'Valor da hora, credenciamento e categoria',
          Icons.badge_outlined,
          () => _abrir(
            PerfilScreen(
              service: servicos.perfil,
              usuario: usuario,
              perfil: PerfilUsuario.instrutor,
              aoAtualizarUsuario: _usuarioAtualizado,
            ),
          ),
        ),
        _entrada(
          'Meus alunos',
          'Alunos vinculados às suas aulas',
          Icons.groups_outlined,
          () => _abrir(
            AlunosVinculadosScreen(
              service: servicos.alunosVinculados,
              instrutorId: usuario.id,
            ),
          ),
        ),
      ];
    }
    return [
      _entrada(
        'Validar candidaturas',
        'Analise, aprove ou reprove instrutores',
        Icons.assignment_ind_outlined,
        () =>
            _abrir(ValidacaoCandidaturasScreen(service: servicos.candidaturas)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) => AulasPagina(
      titulo: 'ClickDrive',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            'Sua próxima conquista começa aqui',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          if (_viewModel.usuario == null)
            const AvisoAulas(
              texto: 'Demonstração com dados fictícios. Escolha um perfil para experimentar. As alterações duram até reiniciar o aplicativo.',
            )
          else if (!_aulasPelaApi)
            const AvisoAulas(
              texto: 'Agenda, solicitações e histórico de aulas usam dados locais de demonstração, que duram até reiniciar o aplicativo.',
            ),
          if (_viewModel.perfisDisponiveis.length > 1) ...[
            const SizedBox(height: 16),
            SegmentedButton<PerfilMenu>(
              showSelectedIcon: false,
              segments: [
                for (final perfil in _viewModel.perfisDisponiveis)
                  ButtonSegment(
                    value: perfil,
                    label: Text(_segmentos[perfil]!.$1),
                    icon: Icon(_segmentos[perfil]!.$2),
                  ),
              ],
              selected: {_viewModel.perfil},
              onSelectionChanged: (perfis) =>
                  _viewModel.selecionarPerfil(perfis.single),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  _viewModel.saudacao,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (widget.aoSair != null)
                TextButton.icon(
                  onPressed: _sair,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sair'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ..._entradasUsuario(),
          if (_viewModel.ehAluno) ...[
            // Exemplo fixo só nos dados locais; com a API, a agenda é aberta
            // a partir de "Buscar instrutores".
            if (!_aulasPelaApi)
              _entrada(
                'Agenda do instrutor',
                'Carlos Eduardo • Categoria B',
                Icons.calendar_month_outlined,
                () => _abrir(
                  AgendaInstrutorScreen(
                    service: _aulas,
                    sessao: _sessaoAulas,
                    instrutorId: 10,
                  ),
                ),
              ),
            _entrada(
              'Minhas aulas',
              'Histórico, detalhes e cancelamento',
              Icons.event_note_outlined,
              () => _abrir(
                HistoricoAulasScreen(service: _aulas, sessao: _sessaoAulas),
              ),
            ),
            _entrada(
              'Avaliar aulas',
              'Dê uma nota para as aulas concluídas',
              Icons.star_outline_rounded,
              () => _abrir(
                AvaliacoesScreen(
                  service: _academico.avaliacoes,
                  sessao: _sessaoAcademica,
                ),
              ),
            ),
            _entrada(
              'Simulados',
              'Treine para a prova teórica do DETRAN',
              Icons.quiz_outlined,
              () => _abrir(
                SimuladosScreen(
                  service: _academico.simulados,
                  alunoId: _sessaoAcademica.usuarioId,
                ),
              ),
            ),
          ] else if (_viewModel.ehInstrutor) ...[
            _entrada(
              'Solicitações de aula',
              'Analise, aceite ou recuse solicitações',
              Icons.inbox_outlined,
              () => _abrir(
                HistoricoAulasScreen(service: _aulas, sessao: _sessaoAulas),
              ),
            ),
            _entrada(
              'Disponibilidade',
              'Gerencie seus dias e horários semanais',
              Icons.edit_calendar_outlined,
              () => _abrir(
                DisponibilidadeScreen(service: _aulas, sessao: _sessaoAulas),
              ),
            ),
            _entrada(
              'Avaliações recebidas',
              'Notas e comentários dos alunos',
              Icons.star_outline_rounded,
              () => _abrir(
                AvaliacoesScreen(
                  service: _academico.avaliacoes,
                  sessao: _sessaoAcademica,
                ),
              ),
            ),
          ] else ...[
            _entrada(
              'Banco de questões',
              'Cadastre e edite as questões dos simulados',
              Icons.library_books_outlined,
              () => _abrir(BancoQuestoesScreen(service: _academico.questoes)),
            ),
          ],
          const SizedBox(height: 16),
          _entrada(
            'Dicas de trânsito',
            'Continue aprendendo a cada dia',
            Icons.lightbulb_outline,
            () => _abrir(DicasScreen(service: _academico.dicas)),
          ),
        ],
      ),
    ),
  );

  Widget _entrada(
    String titulo,
    String subtitulo,
    IconData icone,
    VoidCallback acao,
  ) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Icon(icone, color: Theme.of(context).colorScheme.primary),
      title: Text(titulo),
      subtitle: Text(subtitulo),
      trailing: const Icon(Icons.chevron_right),
      onTap: acao,
    ),
  );
}
