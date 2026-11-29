import 'package:flutter/foundation.dart';

import '../models/categoria_dica.dart';
import '../models/dica.dart';
import '../services/dica_service.dart';

/// Estado e ações da tela de dicas (RF04).
class DicasViewModel extends ChangeNotifier {
  DicasViewModel(this._service);

  final DicaService _service;

  List<CategoriaDica> _categorias = [];
  List<Dica> _dicas = [];
  int? _categoriaSelecionada;
  String _busca = '';
  bool _carregando = false;
  String? _erro;

  // Evita que uma resposta antiga sobrescreva a da categoria selecionada depois
  int _requisicaoAtual = 0;

  List<CategoriaDica> get categorias => _categorias;
  int? get categoriaSelecionada => _categoriaSelecionada;
  String get busca => _busca.trim();
  bool get carregando => _carregando;
  String? get erro => _erro;

  /// Dicas da categoria selecionada, filtradas pela busca.
  List<Dica> get dicas {
    final termo = busca.toLowerCase();
    if (termo.isEmpty) return _dicas;
    return _dicas
        .where(
          (d) =>
              d.titulo.toLowerCase().contains(termo) ||
              d.conteudo.toLowerCase().contains(termo),
        )
        .toList();
  }

  /// Carrega categorias e dicas.
  Future<void> carregar() => _executar(() async {
    final resultados = await Future.wait([
      _service.listarCategorias(),
      _service.listarDicas(categoriaId: _categoriaSelecionada),
    ]);
    _categorias = resultados[0] as List<CategoriaDica>;
    _dicas = resultados[1] as List<Dica>;
  });

  Future<void> selecionarCategoria(int? id) async {
    if (id == _categoriaSelecionada) return;
    _categoriaSelecionada = id;
    await _executar(() async {
      _dicas = await _service.listarDicas(categoriaId: id);
    });
  }

  void buscar(String texto) {
    _busca = texto;
    notifyListeners();
  }

  Future<void> _executar(Future<void> Function() acao) async {
    final requisicao = ++_requisicaoAtual;
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      await acao();
      if (requisicao != _requisicaoAtual) return;
    } catch (_) {
      if (requisicao != _requisicaoAtual) return;
      _erro = 'Não foi possível carregar as dicas.';
    }
    _carregando = false;
    notifyListeners();
  }
}
