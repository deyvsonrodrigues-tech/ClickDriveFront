import 'package:flutter/material.dart';

import '../../../core/formatos.dart';
import '../../../core/tema.dart';
import '../../../shared/views/widgets/ui.dart';
import '../models/perfis.dart';
import '../services/usuario_services.dart';
import '../view_models/alunos_vinculados_view_model.dart';
import 'widgets/usuario_widgets.dart';

/// RF14 - Alunos vinculados às aulas do instrutor (UC10).
class AlunosVinculadosScreen extends StatefulWidget {
  const AlunosVinculadosScreen({
    super.key,
    required this.service,
    required this.instrutorId,
  });

  final AlunosVinculadosService service;
  final int instrutorId;

  @override
  State<AlunosVinculadosScreen> createState() => _AlunosVinculadosScreenState();
}

class _AlunosVinculadosScreenState extends State<AlunosVinculadosScreen> {
  late final _viewModel = AlunosVinculadosViewModel(
    service: widget.service,
    instrutorId: widget.instrutorId,
  );

  static const _rotulosStatus = {
    'SOLICITADA': 'Solicitadas',
    'CONFIRMADA': 'Confirmadas',
    'CONCLUIDA': 'Concluídas',
    'CANCELADA': 'Canceladas',
  };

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

  void _detalhar(AlunoVinculado aluno) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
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
                  AvatarIniciais(nome: aluno.nome, tamanho: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      aluno.nome,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LinhaInfo(
                icone: Icons.phone_outlined,
                rotulo: 'Telefone',
                valor: formatarTelefone(aluno.telefone),
              ),
              LinhaInfo(
                icone: Icons.mail_outline_rounded,
                rotulo: 'E-mail',
                valor: aluno.email,
              ),
              LinhaInfo(
                icone: Icons.location_city_outlined,
                rotulo: 'Cidade',
                valor: aluno.cidade,
              ),
              LinhaInfo(
                icone: Icons.directions_car_outlined,
                rotulo: 'Categoria pretendida',
                valor: aluno.categoriaPretendida,
              ),
              LinhaInfo(
                icone: Icons.event_outlined,
                rotulo: 'Próxima aula',
                valor: aluno.proximaAula == null
                    ? 'Nenhuma aula marcada'
                    : Formatos.diaHora(aluno.proximaAula!),
              ),
              LinhaInfo(
                icone: Icons.history_rounded,
                rotulo: 'Última aula concluída',
                valor: aluno.ultimaAula == null
                    ? 'Nenhuma ainda'
                    : Formatos.diaHora(aluno.ultimaAula!),
              ),
              const SizedBox(height: 12),
              const RotuloSecao('Aulas com você'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final MapEntry(key: status, value: rotulo)
                      in _rotulosStatus.entries)
                    Selo(
                      texto: '$rotulo: ${aluno.quantidade(status)}',
                      fundo: AppCores.superficieSuave,
                      cor: AppCores.textoMedio,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PaginaApp(
    titulo: 'Meus alunos',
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
        if (_viewModel.totalVinculados == 0) {
          return RefreshIndicator(
            onRefresh: _viewModel.carregar,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                EstadoVazio(
                  icone: Icons.groups_outlined,
                  titulo: 'Nenhum aluno vinculado ainda.',
                  texto: 'Os alunos aparecem aqui quando solicitam aulas com você.',
                ),
              ],
            ),
          );
        }
        return Column(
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
                dica: 'Buscar aluno',
                onChanged: _viewModel.buscar,
              ),
            ),
            FiltrosPilula<FiltroAlunos>(
              opcoes: [
                (FiltroAlunos.todos, 'Todos (${_viewModel.totalVinculados})'),
                (
                  FiltroAlunos.comAulaMarcada,
                  'Com aula marcada (${_viewModel.comAulaMarcada})',
                ),
                (FiltroAlunos.semAulaMarcada, 'Sem aula marcada'),
              ],
              selecionado: _viewModel.filtro,
              onSelecionar: _viewModel.filtrar,
            ),
            const SizedBox(height: 8),
            Expanded(child: _lista()),
          ],
        );
      },
    ),
  );

  Widget _lista() {
    final alunos = _viewModel.alunos;
    return RefreshIndicator(
      onRefresh: _viewModel.carregar,
      child: alunos.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                EstadoVazio(
                  icone: Icons.search_off_rounded,
                  titulo: 'Nenhum aluno para os filtros escolhidos.',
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
              itemCount: alunos.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, indice) {
                final aluno = alunos[indice];
                final tema = Theme.of(context);
                return Cartao(
                  onTap: () => _detalhar(aluno),
                  child: Row(
                    children: [
                      AvatarIniciais(nome: aluno.nome),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(aluno.nome, style: tema.textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              aluno.proximaAula == null
                                  ? '${aluno.totalAulas} aula(s) • sem aula marcada'
                                  : '${aluno.totalAulas} aula(s) • próxima: '
                                        '${Formatos.diaHora(aluno.proximaAula!)}',
                              style: TextStyle(
                                color: tema.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
