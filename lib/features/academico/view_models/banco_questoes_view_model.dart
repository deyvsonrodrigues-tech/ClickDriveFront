import 'package:flutter/foundation.dart';

import '../models/questao.dart';
import '../services/questao_service_local.dart';
import '../services/regra_academica_exception.dart';

/// RF18 - Lista do banco de questões com filtros (perfil Admin).
class BancoQuestoesViewModel extends ChangeNotifier {
  BancoQuestoesViewModel({required this._service});

  final QuestaoServiceLocal _service;
  String? _categoria;
  String _busca = '';
  String? _erro;

  String? get categoria => _categoria;
  String? get erro => _erro;
  int get totalNoBanco => _service.listar().length;

  List<Questao> get questoes {
    final termo = _busca.trim().toLowerCase();
    return _service
        .listar()
        .where(
          (q) =>
              (_categoria == null || q.categoria == _categoria) &&
              (termo.isEmpty || q.enunciado.toLowerCase().contains(termo)),
        )
        .toList();
  }

  void filtrarCategoria(String? categoria) {
    _categoria = categoria;
    notifyListeners();
  }

  void buscar(String texto) {
    _busca = texto;
    notifyListeners();
  }

  bool remover(Questao questao) {
    try {
      _service.remover(questao.id);
      _erro = null;
      return true;
    } on RegraAcademicaException catch (erro) {
      _erro = erro.mensagem;
      return false;
    } finally {
      notifyListeners();
    }
  }

  /// Recarrega após voltar do editor.
  void atualizar() {
    _erro = null;
    notifyListeners();
  }
}
