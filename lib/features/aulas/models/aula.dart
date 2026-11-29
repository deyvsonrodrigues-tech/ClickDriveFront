enum StatusAula {
  solicitada('SOLICITADA', 'Solicitada'),
  confirmada('CONFIRMADA', 'Confirmada'),
  concluida('CONCLUIDA', 'Concluída'),
  cancelada('CANCELADA', 'Cancelada');

  const StatusAula(this.valorApi, this.rotulo);

  final String valorApi;
  final String rotulo;

  bool get ativa => this == solicitada || this == confirmada;
}

enum PerfilAulas { aluno, instrutor }

class SessaoAulas {
  const SessaoAulas({required this.perfil, required this.usuarioId});

  final PerfilAulas perfil;
  final int usuarioId;
}

class InstrutorAgenda {
  const InstrutorAgenda({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.valorHora,
    this.aprovado = true,
  });

  final int id;
  final String nome;
  final String categoria;
  final double valorHora;
  final bool aprovado;
}

class Aula {
  const Aula({
    required this.id,
    required this.inicio,
    required this.categoriaVeiculo,
    required this.alunoId,
    required this.alunoNome,
    required this.instrutorId,
    required this.instrutorNome,
    required this.valor,
    required this.status,
    required this.local,
    this.observacoes = '',
    this.motivoRecusa = '',
  });

  final int id;
  final DateTime inicio;
  final String categoriaVeiculo;
  final int alunoId;
  final String alunoNome;
  final int instrutorId;
  final String instrutorNome;
  final double valor;
  final StatusAula status;
  final String local;
  final String observacoes;
  final String motivoRecusa;

  Aula comStatus(StatusAula novoStatus, {String motivoRecusa = ''}) => Aula(
    id: id,
    inicio: inicio,
    categoriaVeiculo: categoriaVeiculo,
    alunoId: alunoId,
    alunoNome: alunoNome,
    instrutorId: instrutorId,
    instrutorNome: instrutorNome,
    valor: valor,
    status: novoStatus,
    local: local,
    observacoes: observacoes,
    motivoRecusa: motivoRecusa,
  );
}
