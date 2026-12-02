/// Regras do simulado, iguais às do `SimuladoService` da API.
class RegrasSimulado {
  RegrasSimulado._();

  static const questoesPorSimulado = 5;

  /// 70% de 5, arredondado para cima.
  static const acertosParaAprovar = 4;
}

/// Regras de cadastro de questão (diagrama de classes: 4 a 5 opções).
class RegrasQuestao {
  RegrasQuestao._();

  static const minimoOpcoes = 4;
  static const maximoOpcoes = 5;
}

/// Regras da avaliação de aula.
class RegrasAvaliacao {
  RegrasAvaliacao._();

  static const tamanhoMaximoComentario = 500;
}
