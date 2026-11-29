class Disponibilidade {
  const Disponibilidade({
    required this.id,
    required this.instrutorId,
    required this.diasSemana,
    required this.horario,
    required this.horaFim,
    this.ativo = true,
  });

  final int id;
  final int instrutorId;
  final int diasSemana;
  final int horario;
  final int horaFim;
  final bool ativo;
}
