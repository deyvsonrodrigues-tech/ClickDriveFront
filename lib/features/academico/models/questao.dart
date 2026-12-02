/// Categorias das questões, conforme a prova teórica do DETRAN.
const categoriasQuestao = [
  'Legislação',
  'Direção defensiva',
  'Primeiros socorros',
  'Meio ambiente',
  'Mecânica básica',
];

/// Espelha o `OpcaoResponseDTO` da API.
class Opcao {
  const Opcao({required this.id, required this.texto, required this.correta});

  final int id;
  final String texto;
  final bool correta;

  factory Opcao.fromJson(Map<String, dynamic> json) => Opcao(
    id: (json['id'] as num).toInt(),
    texto: json['texto'] as String,
    correta: json['correta'] as bool? ?? false,
  );
}

/// Espelha o `QuestaoResponseDTO` da API.
class Questao {
  const Questao({
    required this.id,
    required this.enunciado,
    required this.categoria,
    required this.opcoes,
  });

  final int id;
  final String enunciado;
  final String categoria;
  final List<Opcao> opcoes;

  factory Questao.fromJson(Map<String, dynamic> json) => Questao(
    id: (json['id'] as num).toInt(),
    enunciado: json['enunciado'] as String,
    categoria: json['categoria'] as String? ?? '',
    opcoes: [
      for (final opcao in (json['opcoes'] as List? ?? const []))
        Opcao.fromJson(opcao as Map<String, dynamic>),
    ],
  );

  Opcao get opcaoCorreta => opcoes.firstWhere((opcao) => opcao.correta);

  Opcao? opcao(int? id) {
    for (final opcao in opcoes) {
      if (opcao.id == id) return opcao;
    }
    return null;
  }
}
