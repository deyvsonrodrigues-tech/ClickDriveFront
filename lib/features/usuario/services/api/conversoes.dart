import '../../../academico/services/api/cliente_api.dart';
import '../../models/perfis.dart';

/// Data no formato ISO aceito pela API (`LocalDate`): 2001-07-15.
String dataApi(DateTime data) =>
    '${data.year.toString().padLeft(4, '0')}-'
    '${data.month.toString().padLeft(2, '0')}-'
    '${data.day.toString().padLeft(2, '0')}';

/// Lê uma página da API, que pode vir como `PagedModel` do HATEOAS
/// (`_embedded` + `page`), `Page` do Spring (`content` + `number`/
/// `totalPages`) ou uma lista simples (página única).
Pagina<T> lerPagina<T>(
  dynamic json,
  T Function(Map<String, dynamic> item) converter,
) {
  final itens = itensDaResposta(json).map(converter).toList();
  Map<String, dynamic>? dados;
  if (json is Map<String, dynamic>) {
    final pagina = json['page'];
    dados = pagina is Map<String, dynamic> ? pagina : json;
  }
  int? inteiro(String chave) => (dados?[chave] as num?)?.toInt();
  return Pagina(
    itens: itens,
    numero: inteiro('number') ?? 0,
    totalPaginas: inteiro('totalPages') ?? (itens.isEmpty ? 0 : 1),
    totalItens: inteiro('totalElements') ?? itens.length,
  );
}
