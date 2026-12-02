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
  Questao? _selecionada;
  bool _criando = false;

  String? get categoria => _categoria;
  String? get erro => _erro;
  int get totalNoBanco => _service.listar().length;

  /// Questões de cada categoria (para os filtros).
  int quantidade(String categoria) =>
      _service.listar().where((q) => q.categoria == categoria).length;

  /// Em telas largas, a questão aberta no painel ao lado da lista.
  Questao? get selecionada => _selecionada;
  bool get criando => _criando;
  bool get editorAberto => _criando || _selecionada != null;

  void selecionar(Questao questao) {
    _selecionada = questao;
    _criando = false;
    notifyListeners();
  }

  void novaQuestao() {
    _selecionada = null;
    _criando = true;
    notifyListeners();
  }

  void fecharEditor() {
    _selecionada = null;
    _criando = false;
    notifyListeners();
  }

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
      if (_selecionada?.id == questao.id) _selecionada = null;
      _erro = null;
      return true;
    } on RegraAcademicaException catch (erro) {
      _erro = erro.mensagem;
      return false;
    } finally {
      notifyListeners();
    }
  }

  /// Recarrega após voltar do editor; a seleção passa a apontar para a
  /// versão salva da questão (ou some, se foi excluída).
  void atualizar({int? idSalvo}) {
    _erro = null;
    final id = idSalvo ?? _selecionada?.id;
    _criando = false;
    _selecionada = null;
    if (id != null) {
      for (final questao in _service.listar()) {
        if (questao.id == id) _selecionada = questao;
      }
    }
    notifyListeners();
  }
}
