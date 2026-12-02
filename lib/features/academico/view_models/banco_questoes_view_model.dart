import 'package:flutter/foundation.dart';

import '../models/questao.dart';
import '../services/academico_services.dart';
import 'notificacao_segura.dart';

/// RF18 - Lista do banco de questões com filtros (perfil Admin).
class BancoQuestoesViewModel extends ChangeNotifier with NotificacaoSegura {
  BancoQuestoesViewModel({required this._service});

  final QuestaoService _service;
  List<Questao> _todas = const [];
  bool _carregando = false;
  String? _categoria;
  String _busca = '';
  String? _erro;
  Questao? _selecionada;
  bool _criando = false;

  bool get carregando => _carregando;
  String? get categoria => _categoria;
  String? get erro => _erro;
  int get totalNoBanco => _todas.length;

  /// Questões de cada categoria (para os filtros).
  int quantidade(String categoria) =>
      _todas.where((q) => q.categoria == categoria).length;

  List<Questao> get questoes {
    final termo = _busca.trim().toLowerCase();
    return _todas
        .where(
          (q) =>
              (_categoria == null || q.categoria == _categoria) &&
              (termo.isEmpty || q.enunciado.toLowerCase().contains(termo)),
        )
        .toList();
  }

  /// Em telas largas, a questão aberta no painel ao lado da lista.
  Questao? get selecionada => _selecionada;
  bool get criando => _criando;
  bool get editorAberto => _criando || _selecionada != null;

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notificar();
    try {
      _todas = await _service.listar();
    } catch (erro) {
      _erro = mensagemDoErro(erro, 'Não foi possível carregar as questões.');
    }
    _carregando = false;
    notificar();
  }

  void filtrarCategoria(String? categoria) {
    _categoria = categoria;
    notificar();
  }

  void buscar(String texto) {
    _busca = texto;
    notificar();
  }

  void selecionar(Questao questao) {
    _selecionada = questao;
    _criando = false;
    notificar();
  }

  void novaQuestao() {
    _selecionada = null;
    _criando = true;
    notificar();
  }

  void fecharEditor() {
    _selecionada = null;
    _criando = false;
    notificar();
  }

  Future<bool> remover(Questao questao) async {
    try {
      await _service.remover(questao.id);
      _todas = _todas.where((q) => q.id != questao.id).toList();
      if (_selecionada?.id == questao.id) _selecionada = null;
      _erro = null;
      return true;
    } catch (erro) {
      _erro = mensagemDoErro(erro, 'Não foi possível remover a questão.');
      return false;
    } finally {
      notificar();
    }
  }

  /// Recarrega após o editor; a seleção passa a apontar para a versão salva
  /// da questão (ou some, se foi excluída).
  Future<void> atualizar({int? idSalvo}) async {
    final id = idSalvo ?? _selecionada?.id;
    _criando = false;
    _selecionada = null;
    await carregar();
    if (id != null) {
      for (final questao in _todas) {
        if (questao.id == id) _selecionada = questao;
      }
      notificar();
    }
  }
}
