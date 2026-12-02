import '../../models/categoria_dica.dart';
import '../../models/dica.dart';
import '../dica_service.dart';
import 'cliente_api.dart';

/// RF04 - Dicas pela API: `GET /dicas/categorias`, `GET /dicas` e
/// `GET /dicas/categoria/{id}`.
class DicaServiceApi implements DicaService {
  DicaServiceApi(this._api);

  final ClienteApiAcademico _api;

  @override
  Future<List<CategoriaDica>> listarCategorias() async {
    final json = await _api.get('/dicas/categorias');
    return itensDaResposta(json).map(CategoriaDica.fromJson).toList();
  }

  @override
  Future<List<Dica>> listarDicas({int? categoriaId}) async {
    final json = await _api.get(
      categoriaId == null ? '/dicas' : '/dicas/categoria/$categoriaId',
    );
    // Mais recentes primeiro: a primeira vira o destaque da tela.
    return itensDaResposta(json).map(Dica.fromJson).toList()..sort((a, b) {
      final da = a.dataPublicacao;
      final db = b.dataPublicacao;
      if (da == null && db == null) return b.id.compareTo(a.id);
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
  }
}
