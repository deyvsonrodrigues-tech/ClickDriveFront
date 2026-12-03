import 'package:clickdrive_front/features/aulas/data/aulas_ficticias.dart';
import 'package:clickdrive_front/features/aulas/models/aula.dart';
import 'package:clickdrive_front/features/aulas/services/aula_service_local.dart';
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

  setUp(() => service = AulaServiceLocal(relogio: () => agora));

  group('AgendaInstrutorViewModel', () {
    test('começa amanhã e monta a semana de segunda a domingo', () {
      final viewModel = AgendaInstrutorViewModel(
        service: service,
        sessao: aluno,
        instrutorId: 10,
      );

      expect(viewModel.data, DateTime(2026, 12, 1));
      expect(viewModel.semana.map((d) => d.data.day), [30, 1, 2, 3, 4, 5, 6]);
      expect(viewModel.semana[1].selecionado, isTrue);
      expect(viewModel.horariosLivres, hasLength(10));
    });

    test('troca o dia e remove horários ocupados', () {
      final viewModel = AgendaInstrutorViewModel(
        service: service,
        sessao: aluno,
        instrutorId: 10,
      );
      var notificou = false;
      viewModel.addListener(() => notificou = true);

      viewModel.selecionarData(DateTime(2026, 12, 2, 15, 30));

      expect(notificou, isTrue);
      expect(viewModel.data, DateTime(2026, 12, 2));
      expect(viewModel.horariosLivres.map((h) => h.hour), isNot(contains(9)));
      expect(viewModel.horariosLivres, hasLength(7));
    });

    test('bloqueia o perfil instrutor', () {
      final viewModel = AgendaInstrutorViewModel(
        service: service,
        sessao: instrutor,
        instrutorId: 10,
      );
      expect(viewModel.perfilPermitido, isFalse);
    });
  });

  group('SolicitarAulaViewModel', () {
    SolicitarAulaViewModel criar() => SolicitarAulaViewModel(
      service: service,
      sessao: aluno,
      instrutorId: 10,
      inicio: DateTime(2026, 12, 1, 10),
    );

    test('cria a aula e retorna o id', () {
      final viewModel = criar();
      final id = viewModel.solicitar(local: 'Praça central');

      expect(id, isNotNull);
      expect(service.buscarAula(id!, aluno).status, StatusAula.solicitada);
    });

    test('expõe o erro da regra e libera o botão', () {
      final viewModel = criar();
      final id = viewModel.solicitar(local: '   ');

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
    test('aluno vê todas as aulas e filtra por status e período', () {
      final viewModel = HistoricoAulasViewModel(
        service: service,
        sessao: aluno,
      );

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

    test('instrutor começa filtrando solicitações pendentes', () {
      final viewModel = HistoricoAulasViewModel(
        service: service,
        sessao: instrutor,
      );

      expect(viewModel.titulo, 'Solicitações de aula');
      expect(viewModel.status, StatusAula.solicitada);
      expect(viewModel.aulas.map((a) => a.id), unorderedEquals([1, 5]));
    });
  });

  group('AulaDetalheViewModel', () {
    test('aluno cancela uma aula com antecedência', () {
      final viewModel = AulaDetalheViewModel(
        service: service,
        sessao: aluno,
        aulaId: 1,
      );
      expect(viewModel.podeCancelar, isTrue);
      expect(viewModel.impedimentoCancelamento, isNull);

      viewModel.cancelar();

      expect(viewModel.aula!.status, StatusAula.cancelada);
      expect(viewModel.feedback, contains('Aula cancelada'));
      expect(viewModel.podeCancelar, isFalse);
    });

    test('instrutor aceita e recusa solicitações', () {
      final aceitar = AulaDetalheViewModel(
        service: service,
        sessao: instrutor,
        aulaId: 1,
      );
      expect(aceitar.podeResponder, isTrue);
      aceitar.responder(aceitar: true);
      expect(aceitar.aula!.status, StatusAula.confirmada);
      expect(aceitar.podeResponder, isFalse);

      final recusar = AulaDetalheViewModel(
        service: service,
        sessao: instrutor,
        aulaId: 5,
      );
      recusar.responder(aceitar: false, motivo: 'Carro na revisão');
      expect(recusar.aula!.status, StatusAula.cancelada);
      expect(recusar.aula!.motivoRecusa, 'Carro na revisão');
    });

    test('não mostra aula de outro aluno', () {
      final viewModel = AulaDetalheViewModel(
        service: service,
        sessao: aluno,
        aulaId: 6,
      );
      expect(viewModel.aula, isNull);
      expect(
        viewModel.erroCarregamento,
        'Aula não encontrada para este perfil.',
      );
    });
  });

  group('Disponibilidade', () {
    test('remove intervalo livre e protege intervalo com aula', () {
      final viewModel = DisponibilidadeViewModel(
        service: service,
        sessao: instrutor,
      );
      final terca = viewModel.disponibilidades.firstWhere(
        (d) => d.diasSemana == DateTime.tuesday,
      );
      final quarta = viewModel.disponibilidades.firstWhere(
        (d) => d.diasSemana == DateTime.wednesday,
      );

      expect(viewModel.remover(quarta), isFalse);
      expect(viewModel.erro, contains('possui aula solicitada ou confirmada'));

      expect(viewModel.remover(terca), isTrue);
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

    test('editor salva intervalo novo e recusa sobreposição', () {
      final novo = EditarDisponibilidadeViewModel(
        service: service,
        sessao: instrutor,
      );
      expect(novo.titulo, 'Adicionar horário');
      novo.selecionarDia(DateTime.sunday);
      expect(novo.salvar(inicio: '08:00', fim: '10:00'), isTrue);

      final sobreposto = EditarDisponibilidadeViewModel(
        service: service,
        sessao: instrutor,
      );
      expect(sobreposto.salvar(inicio: '09:00', fim: '10:00'), isFalse);
      expect(sobreposto.erro, 'Já existe disponibilidade neste intervalo.');
    });
  });
}
