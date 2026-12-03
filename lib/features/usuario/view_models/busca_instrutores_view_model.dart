import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/perfis.dart';
import '../services/regra_usuario_exception.dart';
import '../services/usuario_services.dart';

/// RF05 - Busca de instrutores aprovados por categoria (e nome).
class BuscaInstrutoresViewModel extends ChangeNotifier with NotificacaoSegura {
  BuscaInstrutoresViewModel(
    this._service, {
    String? categoriaInicial,
    this.espera = const Duration(milliseconds: 400),
  }) : _categoria = categoriasCnh.contains(categoriaInicial)
           ? categoriaInicial
           : null;

  final BuscaInstrutoresService _service;

  /// Pausa da digitação antes de buscar pelo nome.
  final Duration espera;

  String? _categoria;
  String _nome = '';
  List<InstrutorEncontrado> _instrutores = const [];
  int _pagina = 0;
  bool _temMais = false;
  int _total = 0;
  bool _carregando = false;
  bool _carregandoMais = false;
  String? _erro;
  Timer? _temporizador;

  /// Identifica a busca mais recente: respostas antigas são ignoradas.
  int _consulta = 0;

  String? get categoria => _categoria;
  String get nome => _nome;
  List<InstrutorEncontrado> get instrutores => _instrutores;
  bool get temMais => _temMais;
  int get total => _total;
  bool get carregando => _carregando;
  bool get carregandoMais => _carregandoMais;
  String? get erro => _erro;

  Future<void> carregar() async {
    _temporizador?.cancel();
    final consulta = ++_consulta;
    _carregando = true;
    _carregandoMais = false;
    _erro = null;
    notificar();
    try {
      final pagina = await _service.buscar(categoria: _categoria, nome: _nome);
      if (consulta != _consulta) return;
      _instrutores = pagina.itens;
      _pagina = pagina.numero;
      _temMais = pagina.temProxima;
      _total = pagina.totalItens;
    } catch (erro) {
      if (consulta != _consulta) return;
      _instrutores = const [];
      _temMais = false;
      _total = 0;
      _erro = mensagemDoErroUsuario(
        erro,
        'Não foi possível buscar instrutores.',
      );
    }
    _carregando = false;
    notificar();
  }

  Future<void> carregarMais() async {
    if (!_temMais || _carregandoMais || _carregando) return;
    final consulta = _consulta;
    _carregandoMais = true;
    _erro = null;
    notificar();
    try {
      final pagina = await _service.buscar(
        categoria: _categoria,
        nome: _nome,
        pagina: _pagina + 1,
      );
      if (consulta != _consulta) return;
      final vistos = {for (final i in _instrutores) i.id};
      _instrutores = [
        ..._instrutores,
        ...pagina.itens.where((i) => !vistos.contains(i.id)),
      ];
      _pagina = pagina.numero;
      _temMais = pagina.temProxima;
      _total = pagina.totalItens;
    } catch (erro) {
      if (consulta != _consulta) return;
      _erro = mensagemDoErroUsuario(
        erro,
        'Não foi possível carregar mais instrutores.',
      );
    }
    _carregandoMais = false;
    notificar();
  }

  void selecionarCategoria(String? categoria) {
    if (categoria == _categoria) return;
    _categoria = categoria;
    carregar();
  }

  /// Busca pelo nome depois de uma pausa na digitação.
  void buscarNome(String texto) {
    _nome = texto;
    _temporizador?.cancel();
    _temporizador = Timer(espera, carregar);
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }
}
