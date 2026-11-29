import 'package:clickdrive_front/features/aulas/data/aulas_ficticias.dart';
import 'package:clickdrive_front/features/aulas/models/aula.dart';
import 'package:clickdrive_front/features/aulas/models/disponibilidade.dart';
import 'package:clickdrive_front/features/aulas/services/aula_service_local.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final segunda = DateTime(2026, 11, 30, 7);
  const aluno = AulasFicticias.aluno;
  const instrutor = AulasFicticias.instrutor;
  const outroAluno = SessaoAulas(perfil: PerfilAulas.aluno, usuarioId: 2);
  const outroInstrutor = SessaoAulas(
    perfil: PerfilAulas.instrutor,
    usuarioId: 20,
  );
  final erroDeRegra = isA<RegraAulaException>();

  Aula solicitar(
    AulaServiceLocal service,
    DateTime inicio, {
    SessaoAulas sessao = aluno,
    int instrutorId = 10,
    String categoria = 'B',
  }) => service.solicitar(
    sessao: sessao,
    instrutorId: instrutorId,
    inicio: inicio,
    categoriaVeiculo: categoria,
    local: 'Praça Central',
  );

  Disponibilidade intervalo({
    int id = 0,
    int dia = 7,
    int inicio = 8 * 60,
    int fim = 12 * 60,
    int instrutorId = 10,
  }) => Disponibilidade(
    id: id,
    instrutorId: instrutorId,
    diasSemana: dia,
    horario: inicio,
    horaFim: fim,
  );

  test('lista e detalhes isolam os registros de cada perfil', () {
    final service = AulaServiceLocal(relogio: () => segunda);
    expect(
      service.listarAulas(aluno).map((aula) => aula.id),
      unorderedEquals([1, 2, 3, 4]),
    );
    expect(
      service.listarAulas(instrutor).map((aula) => aula.id),
      unorderedEquals([1, 2, 3, 4, 5]),
    );
    expect(() => service.buscarAula(5, aluno), throwsA(erroDeRegra));
    expect(() => service.buscarAula(6, instrutor), throwsA(erroDeRegra));
  });

  test('reserva o horário e bloqueia duplicidade e conflito do aluno entre instrutores', () {
    final service = AulaServiceLocal(relogio: () => segunda, aulas: []);
    final inicio = DateTime(2026, 11, 30, 8);
    final aula = solicitar(service, inicio);
    expect(aula.status, StatusAula.solicitada);
    expect(service.horariosLivres(10, inicio, aluno), isNot(contains(inicio)));
    expect(() => solicitar(service, inicio), throwsA(erroDeRegra));
    expect(
      () => solicitar(service, inicio, sessao: outroAluno),
      throwsA(erroDeRegra),
    );
    expect(
      () => solicitar(service, inicio, instrutorId: 20, categoria: 'A'),
      throwsA(erroDeRegra),
    );
    expect(service.listarAulas(aluno), hasLength(1));
  });

  test('impede passado, categoria incompatível, local vazio e horário fora da agenda', () {
    final service = AulaServiceLocal(relogio: () => segunda, aulas: []);
    expect(
      () => solicitar(service, segunda.subtract(const Duration(days: 1))),
      throwsA(erroDeRegra),
    );
    expect(
      () => solicitar(service, DateTime(2026, 11, 30, 8), categoria: 'A'),
      throwsA(erroDeRegra),
    );
    expect(
      () => solicitar(service, DateTime(2026, 11, 30, 18)),
      throwsA(erroDeRegra),
    );
    expect(
      () => service.solicitar(
        sessao: aluno,
        instrutorId: 10,
        inicio: DateTime(2026, 11, 30, 8),
        categoriaVeiculo: 'B',
        local: '  ',
      ),
      throwsA(erroDeRegra),
    );
    expect(service.listarAulas(aluno), isEmpty);
  });

  test(
    'agenda considera a duração inteira e sobreposição parcial de aulas',
    () {
      final service = AulaServiceLocal(
        relogio: () => segunda,
        aulas: [],
        disponibilidades: [
          intervalo(id: 1, dia: 1, inicio: 8 * 60 + 30, fim: 10 * 60),
          intervalo(id: 2, dia: 1, instrutorId: 20),
        ],
      );
      final horarios = service.horariosLivres(10, segunda, aluno);
      expect(horarios, [DateTime(2026, 11, 30, 8, 30)]);
      solicitar(service, horarios.single);
      expect(
        () => solicitar(
          service,
          DateTime(2026, 11, 30, 9),
          instrutorId: 20,
          categoria: 'A',
        ),
        throwsA(erroDeRegra),
      );
    },
  );

  test('cancelamento aceita exatamente 12 horas e libera o horário', () {
    var agora = segunda;
    final service = AulaServiceLocal(relogio: () => agora, aulas: []);
    final inicio = DateTime(2026, 12, 1, 8);
    final aula = solicitar(service, inicio);
    agora = inicio.subtract(const Duration(hours: 12));
    service.cancelar(aula.id, aluno);
    expect(service.buscarAula(aula.id, aluno).status, StatusAula.cancelada);
    expect(service.horariosLivres(10, inicio, aluno), contains(inicio));
    expect(() => service.cancelar(aula.id, aluno), throwsA(erroDeRegra));
  });

  test('cancelamento revalida o prazo no momento da confirmação', () {
    var agora = segunda;
    final service = AulaServiceLocal(relogio: () => agora, aulas: []);
    final inicio = DateTime(2026, 12, 1, 8);
    final aula = solicitar(service, inicio);
    expect(service.impedimentoCancelamento(aula), isNull);
    agora = inicio
        .subtract(const Duration(hours: 12))
        .add(const Duration(seconds: 1));
    expect(() => service.cancelar(aula.id, aluno), throwsA(erroDeRegra));
    expect(service.buscarAula(aula.id, aluno).status, StatusAula.solicitada);
  });

  test('aceite e recusa alteram o histórico sem permitir decisão repetida', () {
    final service = AulaServiceLocal(relogio: () => segunda, aulas: []);
    final aceita = solicitar(service, DateTime(2026, 12, 1, 8));
    service.responder(aceita.id, instrutor, aceitar: true);
    expect(service.buscarAula(aceita.id, aluno).status, StatusAula.confirmada);
    expect(
      () => service.responder(aceita.id, instrutor, aceitar: false),
      throwsA(erroDeRegra),
    );
    final recusada = solicitar(service, DateTime(2026, 12, 1, 10));
    service.responder(
      recusada.id,
      instrutor,
      aceitar: false,
      motivo: '  Indisponível  ',
    );
    expect(service.buscarAula(recusada.id, aluno).status.valorApi, 'CANCELADA');
    expect(service.buscarAula(recusada.id, aluno).motivoRecusa, 'Indisponível');
    expect(
      service.horariosLivres(10, recusada.inicio, aluno),
      contains(recusada.inicio),
    );
  });

  test('aula cancelada pelo aluno não pode ser aceita e outros perfis não a alteram', () {
    final service = AulaServiceLocal(relogio: () => segunda, aulas: []);
    final aula = solicitar(service, DateTime(2026, 12, 1, 8));
    expect(
      () => service.responder(aula.id, outroInstrutor, aceitar: true),
      throwsA(erroDeRegra),
    );
    expect(
      () => service.responder(aula.id, aluno, aceitar: true),
      throwsA(erroDeRegra),
    );
    expect(() => service.cancelar(aula.id, outroAluno), throwsA(erroDeRegra));
    expect(() => service.cancelar(aula.id, instrutor), throwsA(erroDeRegra));
    service.cancelar(aula.id, aluno);
    expect(
      () => service.responder(aula.id, instrutor, aceitar: true),
      throwsA(erroDeRegra),
    );
  });

  test('instrutor não aceita aula passada ou em conflito', () {
    var agora = segunda;
    final service = AulaServiceLocal(relogio: () => agora, aulas: []);
    final aula = solicitar(service, DateTime(2026, 12, 1, 8));
    agora = aula.inicio.add(const Duration(minutes: 1));
    expect(
      () => service.responder(aula.id, instrutor, aceitar: true),
      throwsA(erroDeRegra),
    );
    final comConflito = AulaServiceLocal(
      relogio: () => segunda,
      aulas: [
        aula,
        Aula(
          id: 2,
          inicio: aula.inicio.add(const Duration(minutes: 30)),
          categoriaVeiculo: 'B',
          alunoId: 2,
          alunoNome: 'Rafael',
          instrutorId: 10,
          instrutorNome: 'Carlos',
          valor: 95,
          status: StatusAula.confirmada,
          local: 'Praça',
        ),
      ],
    );
    expect(
      () => comConflito.responder(aula.id, instrutor, aceitar: true),
      throwsA(erroDeRegra),
    );
  });

  test(
    'cadastro, edição e remoção de disponibilidade atualizam a agenda do aluno',
    () {
      final service = AulaServiceLocal(
        relogio: () => segunda,
        aulas: [],
        disponibilidades: [],
      );
      final domingo = DateTime(2026, 12, 6);
      expect(service.horariosLivres(10, domingo, aluno), isEmpty);
      service.salvarDisponibilidade(instrutor, intervalo());
      final criada = service.listarDisponibilidades(10).single;
      expect(service.horariosLivres(10, domingo, aluno), hasLength(4));
      service.salvarDisponibilidade(
        instrutor,
        intervalo(id: criada.id, inicio: 9 * 60),
      );
      expect(service.horariosLivres(10, domingo, aluno).first.hour, 9);
      service.removerDisponibilidade(criada.id, instrutor);
      expect(service.horariosLivres(10, domingo, aluno), isEmpty);
    },
  );

  test('disponibilidade valida duração, dia, sobreposição e perfil', () {
    final service = AulaServiceLocal(
      relogio: () => segunda,
      aulas: [],
      disponibilidades: [],
    );
    expect(
      () =>
          service.salvarDisponibilidade(instrutor, intervalo(fim: 8 * 60 + 30)),
      throwsA(erroDeRegra),
    );
    expect(
      () => service.salvarDisponibilidade(instrutor, intervalo(dia: 8)),
      throwsA(erroDeRegra),
    );
    expect(
      () => service.salvarDisponibilidade(aluno, intervalo()),
      throwsA(erroDeRegra),
    );
    expect(
      () =>
          service.salvarDisponibilidade(instrutor, intervalo(instrutorId: 20)),
      throwsA(erroDeRegra),
    );
    service.salvarDisponibilidade(instrutor, intervalo());
    expect(
      () => service.salvarDisponibilidade(
        instrutor,
        intervalo(inicio: 11 * 60, fim: 13 * 60),
      ),
      throwsA(erroDeRegra),
    );
    service.salvarDisponibilidade(
      instrutor,
      intervalo(inicio: 12 * 60, fim: 13 * 60),
    );
    expect(service.listarDisponibilidades(10), hasLength(2));
  });

  test('não altera nem remove disponibilidade com solicitações ou aulas confirmadas', () {
    final service = AulaServiceLocal(relogio: () => segunda, aulas: []);
    final aula = solicitar(service, DateTime(2026, 12, 1, 8));
    final terca = service
        .listarDisponibilidades(10)
        .firstWhere((item) => item.diasSemana == 2);
    expect(
      () => service.removerDisponibilidade(terca.id, instrutor),
      throwsA(erroDeRegra),
    );
    service.responder(aula.id, instrutor, aceitar: true);
    expect(
      () => service.salvarDisponibilidade(
        instrutor,
        intervalo(id: terca.id, dia: 2),
      ),
      throwsA(erroDeRegra),
    );
    service.cancelar(aula.id, aluno);
    service.removerDisponibilidade(terca.id, instrutor);
    expect(
      service.listarDisponibilidades(10).any((item) => item.id == terca.id),
      isFalse,
    );
  });
}
