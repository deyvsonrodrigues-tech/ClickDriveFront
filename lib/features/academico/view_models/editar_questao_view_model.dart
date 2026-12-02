import 'package:flutter/foundation.dart';

import '../models/questao.dart';
import '../services/questao_service_local.dart';
import '../services/regra_academica_exception.dart';

/// RF18 - Cadastro e edição de uma questão com 4 ou 5 opções.
class EditarQuestaoViewModel extends ChangeNotifier {
  EditarQuestaoViewModel({required this._service, this.questao})
    : _categoria = questao?.categoria ?? categoriasQuestao.first,
      _quantidade = questao?.opcoes.length ?? QuestaoServiceLocal.minimoOpcoes,
      _indiceCorreta = questao?.opcoes.indexWhere((o) => o.correta) ?? -1;

  final QuestaoServiceLocal _service;
  final Questao? questao;
  String _categoria;
  int _quantidade;
  int _indiceCorreta;
  String? _erro;

  bool get editando => questao != null;
  String get titulo => editando ? 'Editar questão' : 'Nova questão';
  String get categoria => _categoria;
  int get quantidadeOpcoes => _quantidade;
  int get indiceCorreta => _indiceCorreta;
  String? get erro => _erro;
  bool get podeAdicionarOpcao => _quantidade < QuestaoServiceLocal.maximoOpcoes;
  bool get podeRemoverOpcao => _quantidade > QuestaoServiceLocal.minimoOpcoes;

  String textoInicialOpcao(int indice) {
    final opcoes = questao?.opcoes ?? const <Opcao>[];
    return indice < opcoes.length ? opcoes[indice].texto : '';
  }

  void selecionarCategoria(String categoria) {
    _categoria = categoria;
    notifyListeners();
  }

  void marcarCorreta(int indice) {
    _indiceCorreta = indice;
    _erro = null;
    notifyListeners();
  }

  void adicionarOpcao() {
    if (!podeAdicionarOpcao) return;
    _quantidade++;
    notifyListeners();
  }

  /// Remove a última opção; se ela era a correta, a marcação é desfeita.
  void removerOpcao() {
    if (!podeRemoverOpcao) return;
    _quantidade--;
    if (_indiceCorreta >= _quantidade) _indiceCorreta = -1;
    notifyListeners();
  }

  static String? validarEnunciado(String? texto) =>
      texto == null || texto.trim().isEmpty ? 'Informe o enunciado.' : null;

  static String? validarOpcao(String? texto) =>
      texto == null || texto.trim().isEmpty ? 'Preencha esta opção.' : null;

  /// Exclui a questão em edição. Retorna false e expõe [erro] se falhar.
  bool excluir() {
    final atual = questao;
    if (atual == null) return false;
    try {
      _service.remover(atual.id);
      return true;
    } on RegraAcademicaException catch (erro) {
      _erro = erro.mensagem;
      notifyListeners();
      return false;
    }
  }

  /// Salva a questão. Retorna a questão salva, ou null e expõe [erro].
  Questao? salvar({required String enunciado, required List<String> opcoes}) {
    try {
      return _service.salvar(
        id: questao?.id ?? 0,
        enunciado: enunciado,
        categoria: _categoria,
        opcoes: opcoes.take(_quantidade).toList(),
        indiceCorreta: _indiceCorreta,
      );
    } on RegraAcademicaException catch (erro) {
      _erro = erro.mensagem;
      notifyListeners();
      return null;
    }
  }
}
