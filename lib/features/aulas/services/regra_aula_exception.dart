/// Regra do módulo de aulas violada, ou falha da API, com a mensagem pronta
/// para a tela.
class RegraAulaException implements Exception {
  const RegraAulaException(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}
