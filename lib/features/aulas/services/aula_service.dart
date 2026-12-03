import '../models/aula.dart';
import '../models/disponibilidade.dart';

/// Contrato do módulo de aulas e agenda (Dev 2) usado pelos ViewModels.
///
/// Há duas implementações:
/// - `AulaServiceApi` (`services/api/aula_service_api.dart`): clickDriveAPI,
///   usada pelo aplicativo com usuário autenticado;
/// - `AulaServiceMemoria` (`aula_service_memoria.dart`): dados em memória,
///   usada nos testes e no modo de demonstração explícito (sem login).
///
/// Erros de regra ou de comunicação chegam como `RegraAulaException`, com a
/// mensagem pronta para a tela.
abstract interface class AulaService {
  /// Horário de referência para prazos e horários livres.
  DateTime get agora;

  /// Antecedência mínima exigida para o aluno cancelar uma aula.
  Duration get antecedenciaCancelamento;

  /// Se local de encontro, observações e justificativa da recusa são
  /// registrados. A API não possui esses campos; nela eles não são pedidos
  /// para não dar a impressão de que foram salvos.
  bool get registraDetalhesLocais;

  /// Instrutor aprovado; falha se não existir ou não estiver aprovado.
  Future<InstrutorAgenda> instrutor(int id);

  /// Aulas do aluno ou do instrutor da sessão, das mais recentes às antigas.
  Future<List<Aula>> listarAulas(SessaoAulas sessao);

  /// Uma aula da sessão; falha se pertencer a outro usuário.
  Future<Aula> buscarAula(int id, SessaoAulas sessao);

  /// Disponibilidades semanais ativas do instrutor.
  Future<List<Disponibilidade>> listarDisponibilidades(int instrutorId);

  /// Inícios de aula (1 hora) livres do instrutor na [data].
  Future<List<DateTime>> horariosLivres(
    int instrutorId,
    DateTime data,
    SessaoAulas sessao,
  );

  /// RF07 - Solicitação de aula pelo aluno.
  Future<Aula> solicitar({
    required SessaoAulas sessao,
    required int instrutorId,
    required DateTime inicio,
    required String categoriaVeiculo,
    String local = '',
    String observacoes = '',
  });

  /// Motivo pelo qual o aluno não pode cancelar, ou null se pode.
  String? impedimentoCancelamento(Aula aula);

  /// Motivo pelo qual o instrutor não pode concluir, ou null se pode.
  String? impedimentoConclusao(Aula aula);

  /// RF19 - Cancelamento pelo aluno.
  Future<void> cancelar(int id, SessaoAulas sessao);

  /// RF13 - Aceite ou recusa da solicitação pelo instrutor.
  Future<void> responder(
    int id,
    SessaoAulas sessao, {
    required bool aceitar,
    String motivo = '',
  });

  /// Conclusão da aula confirmada pelo instrutor, depois do horário de
  /// início. A aula concluída passa a poder ser avaliada (RF09).
  Future<void> concluir(int id, SessaoAulas sessao);

  /// RF12 - Cadastra (id 0) ou altera um intervalo de disponibilidade.
  Future<void> salvarDisponibilidade(
    SessaoAulas sessao,
    Disponibilidade disponibilidade,
  );

  /// RF12 - Remove (desativa) um intervalo de disponibilidade.
  Future<void> removerDisponibilidade(int id, SessaoAulas sessao);
}

/// Texto do prazo de cancelamento: "12 horas", "1 dia"...
String descreverAntecedencia(Duration antecedencia) {
  if (antecedencia.inHours % 24 == 0) {
    final dias = antecedencia.inDays;
    return dias == 1 ? '1 dia (24 horas)' : '$dias dias';
  }
  final horas = antecedencia.inHours;
  return horas == 1 ? '1 hora' : '$horas horas';
}

/// Regra comum de cancelamento: só aulas ativas, com a antecedência mínima.
String? impedimentoCancelamentoPadrao(
  Aula aula,
  DateTime agora,
  Duration antecedencia,
) {
  if (!aula.status.ativa) {
    return 'Somente aulas solicitadas ou confirmadas podem ser canceladas.';
  }
  if (aula.inicio.difference(agora) < antecedencia) {
    return 'Cancelamento indisponível: é necessário ter pelo menos '
        '${descreverAntecedencia(antecedencia)} de antecedência.';
  }
  return null;
}

/// Regra comum de conclusão: só aulas confirmadas cujo horário já começou.
String? impedimentoConclusaoPadrao(Aula aula, DateTime agora) {
  if (aula.status != StatusAula.confirmada) {
    return 'Somente aulas confirmadas podem ser concluídas.';
  }
  if (aula.inicio.isAfter(agora)) {
    return 'A aula só pode ser concluída depois do horário de início.';
  }
  return null;
}
