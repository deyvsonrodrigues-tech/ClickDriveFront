import '../data/dicas_ficticias.dart';
import '../models/categoria_dica.dart';
import '../models/dica.dart';
import 'dica_service.dart';

/// Fonte local das dicas, com atraso simulado de rede.
class DicaServiceLocal implements DicaService {
  const DicaServiceLocal({this.atraso = const Duration(milliseconds: 300)});

  /// Simula o tempo de resposta do servidor.
  final Duration atraso;

  @override
  Future<List<CategoriaDica>> listarCategorias() async {
    await Future<void>.delayed(atraso);
    return List.of(DicasFicticias.categorias);
  }

  @override
  Future<List<Dica>> listarDicas({int? categoriaId}) async {
    await Future<void>.delayed(atraso);
    return DicasFicticias.dicas
        .where((d) => categoriaId == null || d.categoriaId == categoriaId)
        .toList();
  }
}
