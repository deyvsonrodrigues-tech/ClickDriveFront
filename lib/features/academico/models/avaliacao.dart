/// Espelha o `AvaliacaoResponseDTO` da API.
class Avaliacao {
  const Avaliacao({
    required this.id,
    required this.nota,
    required this.comentario,
    required this.aulaId,
  });

  final int id;

  /// De 1 a 5 estrelas.
  final int nota;
  final String comentario;
  final int aulaId;

  factory Avaliacao.fromJson(Map<String, dynamic> json) => Avaliacao(
    id: (json['id'] as num).toInt(),
    nota: (json['nota'] as num).toInt(),
    comentario: json['comentario'] as String? ?? '',
    aulaId: (json['aulaId'] as num).toInt(),
  );
}
