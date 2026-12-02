import '../../academico/services/regra_academica_exception.dart';

/// Violação de uma regra do módulo de usuário (validação antes do envio).
class RegraUsuarioException implements Exception {
  const RegraUsuarioException(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}

/// Mensagem para a tela: a da regra ou da API (o `ErroApi` do cliente HTTP
/// compartilhado é uma `RegraAcademicaException`), senão [padrao].
String mensagemDoErroUsuario(Object erro, String padrao) => switch (erro) {
  RegraUsuarioException(:final mensagem) => mensagem,
  RegraAcademicaException(:final mensagem) => mensagem,
  _ => padrao,
};
