import 'package:clickdrive_front/features/aulas/data/aulas_ficticias.dart';
import 'package:clickdrive_front/features/aulas/models/aula.dart';
import 'package:clickdrive_front/features/aulas/services/aula_service_local.dart';
import 'package:clickdrive_front/features/aulas/services/aula_service_memoria.dart';
import 'package:clickdrive_front/features/aulas/view_models/agenda_instrutor_view_model.dart';
import 'package:clickdrive_front/features/aulas/view_models/aula_detalhe_view_model.dart';
import 'package:clickdrive_front/features/aulas/view_models/disponibilidade_view_model.dart';
import 'package:clickdrive_front/features/aulas/view_models/editar_disponibilidade_view_model.dart';
import 'package:clickdrive_front/features/aulas/view_models/historico_aulas_view_model.dart';
import 'package:clickdrive_front/features/aulas/view_models/solicitar_aula_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Segunda-feira; os dados fictícios ficam na quarta (02/12) e no passado.
  final agora = DateTime(2026, 11, 30, 7);
  const aluno = AulasFicticias.aluno;
  const instrutor = AulasFicticias.instrutor;
  late AulaServiceLocal service;
  late AulaServiceMemoria memoria;

  setUp(() {
    service = AulaServiceLocal(relogio: () => agora);
    memoria = AulaServiceMemoria(service);
  });

  group('AgendaInstrutorViewModel', () {
    test('começa amanhã e monta a semana de segunda a domingo', () async {
      final viewModel = AgendaInstrutorViewModel(
        service: memoria,
        sessao: aluno,
        instrutorId: 10,
      );
      await viewModel.carregar();

      expect(viewModel.data, DateTime(2026, 12, 1));
      expect(viewModel.semana.map((d) => d.data.day), [30, 1, 2, 3, 4, 5, 6]);
      expect(viewModel.semana[1].selecionado, isTrue);
      expect(viewModel.horariosLivres, hasLength(10));
      expect(viewModel.instrutor!.nome, 'Carlos Eduardo');
      expect(viewModel.carregando, isFalse);
    });

    test('troca o dia e remove horários ocupados', () async {
      final viewModel = AgendaInstrutorViewModel(
        service: memoria,
        sessao: aluno,
        instrutorId: 10,
      );
      var notificou = false;
      viewModel.addListener(() => notificou = true);

      await viewModel.selecionarData(DateTime(2026, 12, 2, 15, 30));

      expect(notificou, isTrue);
      expect(viewModel.data, DateTime(2026, 12, 2));
      expect(viewModel.horariosLivres.map((h) => h.hour), isNot(contains(9)));
      expect(viewModel.horariosLivres, hasLength(7));
    });

    test('bloqueia o perfil instrutor', () {
      final viewModel = AgendaInstrutorViewModel(
        service: memoria,
        sessao: instrutor,
        instrutorId: 10,
      );
      expect(viewModel.perfilPermitido, isFalse);
    });

    test('expõe o erro de instrutor inexistente', () async {
      final viewModel = AgendaInstrutorViewModel(
        service: memoria,
        sessao: aluno,
        instrutorId: 999,
      );
      await viewModel.carregar();

      expect(viewModel.instrutor, isNull);
      expect(viewModel.erro, 'Instrutor indisponível.');
      expect(viewModel.horariosLivres, isEmpty);
    });
  });

  group('SolicitarAulaViewModel', () {
    SolicitarAulaViewModel criar() => SolicitarAulaViewModel(
      service: memoria,
      sessao: aluno,
      instrutorId: 10,
      inicio: DateTime(2026, 12, 1, 10),
    );

    test('cria a aula e retorna o id', () async {
      final viewModel = criar();
      await viewModel.carregar();
      expect(viewModel.pedeDetalhes, isTrue);
      expect(viewModel.prazoCancelamento, '12 horas');

      final id = await viewModel.solicitar(local: 'Praça central');

      expect(id, isNotNull);
      expect(service.buscarAula(id!, aluno).status, StatusAula.solicitada);
    });

    test('expõe o erro da regra e libera o botão', () async {
      final viewModel = criar();
      final id = await viewModel.solicitar(local: '   ');

      expect(id, isNull);
      expect(
        viewModel.erro,
        'Informe um local válido e revise as observações.',
      );
      expect(viewModel.enviando, isFalse);
    });

    test('valida o local no formulário', () {
      expect(SolicitarAulaViewModel.validarLocal(''), isNotNull);
      expect(SolicitarAulaViewModel.validarLocal('Rua A'), isNull);
    });
  });

  group('HistoricoAulasViewModel', () {
    test('aluno vê todas as aulas e filtra por status e período', () async {
      final viewModel = HistoricoAulasViewModel(
        service: memoria,
        sessao: aluno,
      );
      expect(viewModel.carregou, isFalse);
      await viewModel.carregar();

      expect(viewModel.carregou, isTrue);
      expect(viewModel.titulo, 'Minhas aulas');
      expect(viewModel.aulas, hasLength(4));

      viewModel.filtrarStatus(StatusAula.concluida);
      expect(viewModel.aulas.single.id, 3);

      viewModel.filtrarStatus(null);
      viewModel.filtrarPeriodo(
        PeriodoAulas(DateTime(2026, 11, 25), DateTime(2026, 11, 28)),
      );
      expect(viewModel.aulas.map((a) => a.id), unorderedEquals([3, 4]));
    });

    test('instrutor começa filtrando solicitações pendentes', () async {
      final viewModel = HistoricoAulasViewModel(
        service: memoria,
        sessao: instrutor,
      );
      await viewModel.carregar();

      expect(viewModel.titulo, 'Solicitações de aula');
      expect(viewModel.status, StatusAula.solicitada);
      expect(viewModel.aulas.map((a) => a.id), unorderedEquals([1, 5]));
    });
  });

  group('AulaDetalheViewModel', () {
    test('aluno cancela uma aula com antecedência', () async {
      final viewModel = AulaDetalheViewModel(
        service: memoria,
        sessao: aluno,
        aulaId: 1,
      );
      await viewModel.carregar();
      expect(viewModel.podeCancelar, isTrue);
      expect(viewModel.impedimentoCancelamento, isNull);

      await viewModel.cancelar();

      expect(viewModel.aula!.status, StatusAula.cancelada);
      expect(viewModel.feedback, contains('Aula cancelada'));
      expect(viewModel.podeCancelar, isFalse);
      expect(viewModel.ocupado, isFalse);
    });

    test('instrutor aceita e recusa solicitações', () async {
      final aceitar = AulaDetalheViewModel(
        service: memoria,
        sessao: instrutor,
        aulaId: 1,
      );
      await aceitar.carregar();
      expect(aceitar.podeResponder, isTrue);
      await aceitar.responder(aceitar: true);
      expect(aceitar.aula!.status, StatusAula.confirmada);
      expect(aceitar.podeResponder, isFalse);

      final recusar = AulaDetalheViewModel(
        service: memoria,
        sessao: instrutor,
        aulaId: 5,
      );
      await recusar.carregar();
      await recusar.responder(aceitar: false, motivo: 'Carro na revisão');
      expect(recusar.aula!.status, StatusAula.cancelada);
      expect(recusar.aula!.motivoRecusa, 'Carro na revisão');
    });

    test('instrutor só conclui aula confirmada depois do início', () async {
      // Aula 2 (confirmada) é na quarta (02/12) às 11h.
      var instante = agora;
      final relogio = AulaServiceMemoria(
        AulaServiceLocal(relogio: () => instante),
      );
      final antes = AulaDetalheViewModel(
        service: relogio,
        sessao: instrutor,
        aulaId: 2,
      );
      await antes.carregar();
      expect(antes.podeConcluir, isTrue);
      expect(antes.impedimentoConclusao, contains('depois do horário'));
      await antes.concluir();
      expect(antes.erro, contains('depois do horário'));
      expect(antes.aula!.status, StatusAula.confirmada);

      instante = DateTime(2026, 12, 2, 12, 30);
      final viewModel = AulaDetalheViewModel(
        service: relogio,
        sessao: instrutor,
        aulaId: 2,
      );
      await viewModel.carregar();
      expect(viewModel.impedimentoConclusao, isNull);
      await viewModel.concluir();
      expect(viewModel.aula!.status, StatusAula.concluida);
      expect(viewModel.feedback, contains('avaliá-la'));
      expect(viewModel.podeConcluir, isFalse);
    });

    test('não mostra aula de outro aluno', () async {
      final viewModel = AulaDetalheViewModel(
        service: memoria,
        sessao: aluno,
        aulaId: 6,
      );
      await viewModel.carregar();
      expect(viewModel.aula, isNull);
      expect(
        viewModel.erroCarregamento,
        'Aula não encontrada para este perfil.',
      );
    });
  });

  group('Disponibilidade', () {
    test('remove intervalo livre e protege intervalo com aula', () async {
      final viewModel = DisponibilidadeViewModel(
        service: memoria,
        sessao: instrutor,
      );
      await viewModel.carregar();
      expect(viewModel.carregou, isTrue);
      expect(viewModel.categoria, 'B');
      final terca = viewModel.disponibilidades.firstWhere(
        (d) => d.diasSemana == DateTime.tuesday,
      );
      final quarta = viewModel.disponibilidades.firstWhere(
        (d) => d.diasSemana == DateTime.wednesday,
      );

      expect(await viewModel.remover(quarta), isFalse);
      expect(viewModel.erro, contains('possui aula solicitada ou confirmada'));

      expect(await viewModel.remover(terca), isTrue);
      expect(viewModel.erro, isNull);
      expect(viewModel.disponibilidades, hasLength(5));
    });

    test('editor converte e valida horários', () {
      expect(EditarDisponibilidadeViewModel.minutos('08:30'), 510);
      expect(EditarDisponibilidadeViewModel.minutos('25:00'), isNull);
      expect(EditarDisponibilidadeViewModel.validarInicio('8h'), isNotNull);
      expect(
        EditarDisponibilidadeViewModel.validarFim('08:30', '08:00'),
        'O intervalo deve ter pelo menos 1 hora.',
      );
      expect(
        EditarDisponibilidadeViewModel.validarFim('10:00', '08:00'),
        isNull,
      );
    });

    test('editor salva intervalo novo e recusa sobreposição', () async {
      final novo = EditarDisponibilidadeViewModel(
        service: memoria,
        sessao: instrutor,
      );
      await novo.carregar();
      expect(novo.categoria, 'B');
      expect(novo.titulo, 'Adicionar horário');
      novo.selecionarDia(DateTime.sunday);
      expect(await novo.salvar(inicio: '08:00', fim: '10:00'), isTrue);

      final sobreposto = EditarDisponibilidadeViewModel(
        service: memoria,
        sessao: instrutor,
      );
      expect(await sobreposto.salvar(inicio: '09:00', fim: '10:00'), isFalse);
      expect(sobreposto.erro, 'Já existe disponibilidade neste intervalo.');
      expect(sobreposto.salvando, isFalse);
    });
  });
}
