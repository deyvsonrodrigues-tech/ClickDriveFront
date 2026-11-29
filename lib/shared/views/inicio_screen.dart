import 'package:flutter/material.dart';

import '../../features/academico/services/avaliacao_service_local.dart';
import '../../features/academico/services/questao_service_local.dart';
import '../../features/academico/services/simulado_service_local.dart';
import '../../features/academico/views/avaliacoes_screen.dart';
import '../../features/academico/views/banco_questoes_screen.dart';
import '../../features/academico/views/dicas_screen.dart';
import '../../features/academico/views/simulados_screen.dart';
import '../../features/aulas/services/aula_service_local.dart';
import '../../features/aulas/views/agenda_instrutor_screen.dart';
import '../../features/aulas/views/disponibilidade_screen.dart';
import '../../features/aulas/views/historico_aulas_screen.dart';
import '../../features/aulas/views/widgets/aulas_widgets.dart';
import '../view_models/inicio_view_model.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({
    super.key,
    this.service,
    this.questoes,
    this.simulados,
    this.avaliacoes,
  });

  final AulaServiceLocal? service;
  final QuestaoServiceLocal? questoes;
  final SimuladoServiceLocal? simulados;
  final AvaliacaoServiceLocal? avaliacoes;

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  // Instâncias compartilhadas pelas telas durante a demonstração: o banco de
  // questões alimenta os simulados e as avaliações usam as aulas da agenda.
  late final AulaServiceLocal _service = widget.service ?? AulaServiceLocal();
  late final _questoes = widget.questoes ?? QuestaoServiceLocal();
  late final _simulados =
      widget.simulados ?? SimuladoServiceLocal(questoes: _questoes);
  late final _avaliacoes =
      widget.avaliacoes ?? AvaliacaoServiceLocal(aulas: _service);
  final _viewModel = InicioViewModel();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _abrir(Widget tela) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => tela));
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
          const AvisoAulas(
            texto: 'Demonstração com dados fictícios. Escolha um perfil para experimentar. As alterações duram até reiniciar o aplicativo.',
          ),
          const SizedBox(height: 16),
          SegmentedButton<PerfilMenu>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: PerfilMenu.aluno,
                label: Text('Aluno'),
                icon: Icon(Icons.school_outlined),
              ),
              ButtonSegment(
                value: PerfilMenu.instrutor,
                label: Text('Instrutor'),
                icon: Icon(Icons.directions_car_outlined),
              ),
              ButtonSegment(
                value: PerfilMenu.admin,
                label: Text('Admin'),
                icon: Icon(Icons.admin_panel_settings_outlined),
              ),
            ],
            selected: {_viewModel.perfil},
            onSelectionChanged: (perfis) =>
                _viewModel.selecionarPerfil(perfis.single),
          ),
          const SizedBox(height: 24),
          Text(
            _viewModel.saudacao,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (_viewModel.ehAluno) ...[
            _entrada(
              'Agenda do instrutor',
              'Carlos Eduardo • Categoria B',
              Icons.calendar_month_outlined,
              () => _abrir(
                AgendaInstrutorScreen(
                  service: _service,
                  sessao: _viewModel.sessao,
                  instrutorId: 10,
                ),
              ),
            ),
            _entrada(
              'Minhas aulas',
              'Histórico, detalhes e cancelamento',
              Icons.event_note_outlined,
              () => _abrir(
                HistoricoAulasScreen(
                  service: _service,
                  sessao: _viewModel.sessao,
                ),
              ),
            ),
            _entrada(
              'Avaliar aulas',
              'Dê uma nota para as aulas concluídas',
              Icons.star_outline_rounded,
              () => _abrir(
                AvaliacoesScreen(
                  service: _avaliacoes,
                  sessao: _viewModel.sessao,
                ),
              ),
            ),
            _entrada(
              'Simulados',
              'Treine para a prova teórica do DETRAN',
              Icons.quiz_outlined,
              () => _abrir(
                SimuladosScreen(
                  service: _simulados,
                  alunoId: _viewModel.sessao.usuarioId,
                ),
              ),
            ),
          ] else if (_viewModel.ehInstrutor) ...[
            _entrada(
              'Solicitações de aula',
              'Analise, aceite ou recuse solicitações',
              Icons.inbox_outlined,
              () => _abrir(
                HistoricoAulasScreen(
                  service: _service,
                  sessao: _viewModel.sessao,
                ),
              ),
            ),
            _entrada(
              'Disponibilidade',
              'Gerencie seus dias e horários semanais',
              Icons.edit_calendar_outlined,
              () => _abrir(
                DisponibilidadeScreen(
                  service: _service,
                  sessao: _viewModel.sessao,
                ),
              ),
            ),
            _entrada(
              'Avaliações recebidas',
              'Notas e comentários dos alunos',
              Icons.star_outline_rounded,
              () => _abrir(
                AvaliacoesScreen(
                  service: _avaliacoes,
                  sessao: _viewModel.sessao,
                ),
              ),
            ),
          ] else ...[
            _entrada(
              'Banco de questões',
              'Cadastre e edite as questões dos simulados',
              Icons.library_books_outlined,
              () => _abrir(BancoQuestoesScreen(service: _questoes)),
            ),
          ],
          const SizedBox(height: 16),
          _entrada(
            'Dicas de trânsito',
            'Continue aprendendo a cada dia',
            Icons.lightbulb_outline,
            () => _abrir(const DicasScreen()),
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
