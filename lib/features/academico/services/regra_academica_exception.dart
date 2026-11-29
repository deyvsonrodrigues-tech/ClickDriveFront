/// Violação de uma regra de negócio do módulo acadêmico.
class RegraAcademicaException implements Exception {
  const RegraAcademicaException(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}
