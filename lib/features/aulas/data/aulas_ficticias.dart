import '../models/aula.dart';
import '../models/disponibilidade.dart';

class AulasFicticias {
  static const aluno = SessaoAulas(perfil: PerfilAulas.aluno, usuarioId: 1);
  static const instrutor = SessaoAulas(
    perfil: PerfilAulas.instrutor,
    usuarioId: 10,
  );
  static const nomeAluno = 'Mariana Silva';
  static const instrutores = [
    InstrutorAgenda(
      id: 10,
      nome: 'Carlos Eduardo',
      categoria: 'B',
      valorHora: 95,
    ),
    InstrutorAgenda(id: 20, nome: 'Ana Beatriz', categoria: 'A', valorHora: 85),
  ];

  static List<Disponibilidade> disponibilidades() => [
    for (final instrutor in instrutores)
      for (var dia = 1; dia <= 6; dia++)
        Disponibilidade(
          id: instrutor.id * 10 + dia,
          instrutorId: instrutor.id,
          diasSemana: dia,
          horario: 8 * 60,
          horaFim: 18 * 60,
        ),
  ];

  static List<Aula> aulas(DateTime agora) {
    final hoje = DateTime(agora.year, agora.month, agora.day);
    var proximoDia = hoje.add(const Duration(days: 2));
    while (proximoDia.weekday == DateTime.sunday) {
      proximoDia = proximoDia.add(const Duration(days: 1));
    }

    Aula exemplo(
      int id,
      DateTime inicio,
      StatusAula status, {
      int alunoId = 1,
      String alunoNome = nomeAluno,
      InstrutorAgenda instrutor = const InstrutorAgenda(
        id: 10,
        nome: 'Carlos Eduardo',
        categoria: 'B',
        valorHora: 95,
      ),
    }) => Aula(
      id: id,
      inicio: inicio,
      categoriaVeiculo: instrutor.categoria,
      alunoId: alunoId,
      alunoNome: alunoNome,
      instrutorId: instrutor.id,
      instrutorNome: instrutor.nome,
      valor: instrutor.valorHora,
      status: status,
      local: 'Entrada principal da Praça Central',
    );

    return [
      exemplo(
        1,
        proximoDia.add(const Duration(hours: 9)),
        StatusAula.solicitada,
      ),
      exemplo(
        2,
        proximoDia.add(const Duration(hours: 11)),
        StatusAula.confirmada,
      ),
      exemplo(
        3,
        hoje.subtract(const Duration(days: 3)).add(const Duration(hours: 14)),
        StatusAula.concluida,
      ),
      exemplo(
        4,
        hoje.subtract(const Duration(days: 5)).add(const Duration(hours: 10)),
        StatusAula.cancelada,
      ),
      exemplo(
        5,
        proximoDia.add(const Duration(hours: 15)),
        StatusAula.solicitada,
        alunoId: 2,
        alunoNome: 'Rafael Costa',
      ),
      exemplo(
        6,
        proximoDia.add(const Duration(hours: 16)),
        StatusAula.confirmada,
        alunoId: 3,
        alunoNome: 'Luiza Santos',
        instrutor: instrutores[1],
      ),
    ];
  }
}
