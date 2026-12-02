import '../models/questao.dart';
import '../models/regras.dart';
import 'regra_academica_exception.dart';

/// Valida uma questão antes de salvar (localmente ou na API) e devolve os
/// textos das opções já sem espaços nas pontas.
///
/// [categoriaAtual] permite manter uma categoria vinda da API que não esteja
/// entre as [categoriasQuestao].
List<String> validarQuestao({
  required String enunciado,
  required String categoria,
  required List<String> opcoes,
  required int indiceCorreta,
  String? categoriaAtual,
}) {
  final textos = opcoes.map((texto) => texto.trim()).toList();
  if (enunciado.trim().isEmpty) {
    throw const RegraAcademicaException('Informe o enunciado da questão.');
  }
  if (categoria.trim().isEmpty ||
      (!categoriasQuestao.contains(categoria) && categoria != categoriaAtual)) {
    throw const RegraAcademicaException('Escolha uma categoria válida.');
  }
  if (textos.length < RegrasQuestao.minimoOpcoes ||
      textos.length > RegrasQuestao.maximoOpcoes) {
    throw const RegraAcademicaException('A questão deve ter de 4 a 5 opções.');
  }
  if (textos.any((texto) => texto.isEmpty)) {
    throw const RegraAcademicaException('Preencha o texto de todas as opções.');
  }
  if (textos.toSet().length != textos.length) {
    throw const RegraAcademicaException('As opções não podem se repetir.');
  }
  if (indiceCorreta < 0 || indiceCorreta >= textos.length) {
    throw const RegraAcademicaException('Marque exatamente uma opção correta.');
  }
  return textos;
}

/// Valida nota e comentário de uma avaliação.
void validarAvaliacao({required int nota, required String comentario}) {
  if (nota < 1 || nota > 5) {
    throw const RegraAcademicaException(
      'A nota da avaliação deve estar entre 1 e 5.',
    );
  }
  if (comentario.trim().length > RegrasAvaliacao.tamanhoMaximoComentario) {
    throw const RegraAcademicaException(
      'Use até 500 caracteres no comentário.',
    );
  }
}
