import 'package:flutter/foundation.dart';

import '../../aulas/models/aula.dart';
import '../services/avaliacao_service_local.dart';
import '../services/regra_academica_exception.dart';

/// RF09 - Nota de 1 a 5 e comentário opcional para uma aula concluída.
class AvaliarAulaViewModel extends ChangeNotifier {
  AvaliarAulaViewModel({
    required this._service,
    required this.sessao,
    required this.aula,
  });

  static const rotulosNota = [
    'Ruim',
    'Regular',
    'Boa',
    'Muito boa',
    'Excelente',
  ];

  final AvaliacaoServiceLocal _service;
  final SessaoAulas sessao;
  final Aula aula;
  int _nota = 0;
  String? _erro;

  int get nota => _nota;
  String? get erro => _erro;
  bool get podeEnviar => _nota > 0;
  String get rotuloNota =>
      _nota == 0 ? 'Toque nas estrelas' : rotulosNota[_nota - 1];

  void selecionarNota(int nota) {
    _nota = nota;
    _erro = null;
    notifyListeners();
  }

  /// Registra a avaliação. Retorna false e expõe [erro] se a regra impedir.
  bool enviar(String comentario) {
    try {
      _service.avaliar(
        sessao: sessao,
        aulaId: aula.id,
        nota: _nota,
        comentario: comentario,
      );
      return true;
    } on RegraAcademicaException catch (erro) {
      _erro = erro.mensagem;
      notifyListeners();
      return false;
    }
  }
}
