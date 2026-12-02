import '../../../academico/services/api/cliente_api.dart';
import '../../models/perfis.dart';
import '../usuario_services.dart';
import '../validacao_usuario.dart';
import 'conversoes.dart';

/// RF05 - Busca de instrutores aprovados: `GET /alunos/instrutores`, com
/// filtros de categoria e nome e paginação do Spring.
class BuscaInstrutoresServiceApi implements BuscaInstrutoresService {
  BuscaInstrutoresServiceApi(this._api, {this.tamanhoPagina = 10});

  final ClienteApiAcademico _api;
  final int tamanhoPagina;

  @override
  Future<Pagina<InstrutorEncontrado>> buscar({
    String? categoria,
    String? nome,
    int pagina = 0,
  }) async {
    if (categoria != null) {
      ValidacaoUsuario.exigir([ValidacaoUsuario.categoria(categoria)]);
    }
    final termo = nome?.trim() ?? '';
    final json = await _api.get(
      '/alunos/instrutores',
      consulta: {
        'categoria': ?categoria,
        if (termo.isNotEmpty) 'nome': termo,
        'page': '$pagina',
        'size': '$tamanhoPagina',
      },
    );
    return lerPagina(json, InstrutorEncontrado.fromJson);
  }
}
