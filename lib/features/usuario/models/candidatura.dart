/// Status da candidatura (`StatusCandidatura` da API).
enum StatusCandidatura {
  pendente('PENDENTE', 'Pendente'),
  emAnalise('EM_ANALISE', 'Em análise'),
  aprovada('APROVADA', 'Aprovada'),
  reprovada('REPROVADA', 'Reprovada');

  const StatusCandidatura(this.valorApi, this.rotulo);

  final String valorApi;
  final String rotulo;

  /// Ainda aguardando decisão do administrador.
  bool get aberta => this == pendente || this == emAnalise;

  /// Impede uma nova candidatura do mesmo usuário (regra da API e UC03).
  bool get bloqueiaNova => aberta || this == aprovada;

  static StatusCandidatura daApi(Object? valor) => values.firstWhere(
    (status) => status.valorApi == valor,
    orElse: () => pendente,
  );
}

/// Candidatura a instrutor (`CandidaturaResponseDTO`).
class Candidatura {
  const Candidatura({
    required this.id,
    required this.usuarioId,
    required this.usuarioNome,
    required this.status,
    required this.categoriaPretendida,
    required this.documento,
    required this.motivoReprovacao,
    this.dataCriacao,
    this.dataAtualizacao,
  });

  factory Candidatura.fromJson(Map<String, dynamic> json) => Candidatura(
    id: (json['id'] as num).toInt(),
    usuarioId: (json['usuarioId'] as num?)?.toInt() ?? 0,
    usuarioNome: json['usuarioNome'] as String? ?? '',
    status: StatusCandidatura.daApi(json['status']),
    categoriaPretendida: json['categoriaPretendida'] as String? ?? '',
    documento: json['urlDocumentoPdf'] as String? ?? '',
    motivoReprovacao: json['motivoReprovacao'] as String? ?? '',
    dataCriacao: DateTime.tryParse(json['dataCriacao'] as String? ?? ''),
    dataAtualizacao: DateTime.tryParse(
      json['dataAtualizacao'] as String? ?? '',
    ),
  );

  final int id;
  final int usuarioId;
  final String usuarioNome;
  final StatusCandidatura status;
  final String categoriaPretendida;

  /// Nome do arquivo guardado pela API (baixado em `/api/file/v1`).
  final String documento;
  final String motivoReprovacao;
  final DateTime? dataCriacao;
  final DateTime? dataAtualizacao;

  /// Transições aceitas pela tela do administrador (UC04).
  bool get podeColocarEmAnalise => status == StatusCandidatura.pendente;
  bool get podeDecidir => status.aberta;
}

/// Arquivo escolhido para anexar à candidatura.
class DocumentoAnexo {
  const DocumentoAnexo({required this.nome, required this.bytes});

  final String nome;
  final List<int> bytes;

  int get tamanho => bytes.length;
}
