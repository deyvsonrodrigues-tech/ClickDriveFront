import 'package:flutter/foundation.dart';

import '../models/questao.dart';
import '../models/regras.dart';
import '../services/academico_services.dart';
import 'notificacao_segura.dart';

/// RF18 - Cadastro e edição de uma questão com 4 ou 5 opções.
class EditarQuestaoViewModel extends ChangeNotifier with NotificacaoSegura {
  EditarQuestaoViewModel({required this._service, this.questao})
    : _categoria = questao?.categoria ?? categoriasQuestao.first,
      _quantidade = questao?.opcoes.length ?? RegrasQuestao.minimoOpcoes,
      _indiceCorreta = questao?.opcoes.indexWhere((o) => o.correta) ?? -1;

  final QuestaoService _service;
  final Questao? questao;
  String _categoria;
  int _quantidade;
  int _indiceCorreta;
  String? _erro;
  bool _salvando = false;

  bool get salvando => _salvando;

  /// Categorias do formulário; inclui a da questão, se veio de fora da lista.
  List<String> get categorias => [
    ...categoriasQuestao,
    if (questao != null && !categoriasQuestao.contains(questao!.categoria))
      questao!.categoria,
  ];

  bool get editando => questao != null;
  String get titulo => editando ? 'Editar questão' : 'Nova questão';
  String get categoria => _categoria;
  int get quantidadeOpcoes => _quantidade;
  int get indiceCorreta => _indiceCorreta;
  String? get erro => _erro;
  bool get podeAdicionarOpcao => _quantidade < RegrasQuestao.maximoOpcoes;
  bool get podeRemoverOpcao => _quantidade > RegrasQuestao.minimoOpcoes;

  String textoInicialOpcao(int indice) {
    final opcoes = questao?.opcoes ?? const <Opcao>[];
    return indice < opcoes.length ? opcoes[indice].texto : '';
  }

  void selecionarCategoria(String categoria) {
    _categoria = categoria;
    notificar();
  }

  void marcarCorreta(int indice) {
    _indiceCorreta = indice;
    _erro = null;
    notificar();
  }

  void adicionarOpcao() {
    if (!podeAdicionarOpcao) return;
    _quantidade++;
    notificar();
  }

  /// Remove a última opção; se ela era a correta, a marcação é desfeita.
  void removerOpcao() {
    if (!podeRemoverOpcao) return;
    _quantidade--;
    if (_indiceCorreta >= _quantidade) _indiceCorreta = -1;
    notificar();
  }

  static String? validarEnunciado(String? texto) =>
      texto == null || texto.trim().isEmpty ? 'Informe o enunciado.' : null;

  static String? validarOpcao(String? texto) =>
      texto == null || texto.trim().isEmpty ? 'Preencha esta opção.' : null;

  /// Exclui a questão em edição. Retorna false e expõe [erro] se falhar.
  Future<bool> excluir() async {
    final atual = questao;
    if (atual == null || _salvando) return false;
    final excluida = await _executar<bool>(() async {
      await _service.remover(atual.id);
      return true;
    }, padrao: 'Não foi possível excluir a questão.');
    return excluida ?? false;
  }

  /// Salva a questão. Retorna a questão salva, ou null e expõe [erro].
  Future<Questao?> salvar({
    required String enunciado,
    required List<String> opcoes,
  }) async {
    if (_salvando) return null;
    return _executar(
      () => _service.salvar(
        id: questao?.id ?? 0,
        enunciado: enunciado,
        categoria: _categoria,
        opcoes: opcoes.take(_quantidade).toList(),
        indiceCorreta: _indiceCorreta,
      ),
      padrao: 'Não foi possível salvar a questão.',
    );
  }

  Future<T?> _executar<T>(
    Future<T> Function() acao, {
    required String padrao,
  }) async {
    _salvando = true;
    _erro = null;
    notificar();
    try {
      return await acao();
    } catch (erro) {
      _erro = mensagemDoErro(erro, padrao);
      return null;
    } finally {
      _salvando = false;
      notificar();
    }
  }
}
