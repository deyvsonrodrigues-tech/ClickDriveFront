import 'package:flutter/foundation.dart';

import '../../aulas/models/aula.dart';
import '../services/academico_services.dart';
import 'notificacao_segura.dart';

/// RF09 - Nota de 1 a 5 e comentário opcional para uma aula concluída.
class AvaliarAulaViewModel extends ChangeNotifier with NotificacaoSegura {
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

  final AvaliacaoService _service;
  final SessaoAulas sessao;
  final Aula aula;
  int _nota = 0;
  bool _enviando = false;
  String? _erro;

  int get nota => _nota;
  String? get erro => _erro;
  bool get enviando => _enviando;
  bool get podeEnviar => _nota > 0 && !_enviando;
  String get rotuloNota =>
      _nota == 0 ? 'Toque nas estrelas' : rotulosNota[_nota - 1];

  void selecionarNota(int nota) {
    _nota = nota;
    _erro = null;
    notificar();
  }

  /// Registra a avaliação. Retorna false e expõe [erro] se não conseguir.
  Future<bool> enviar(String comentario) async {
    if (_enviando) return false;
    _enviando = true;
    _erro = null;
    notificar();
    try {
      await _service.avaliar(
        sessao: sessao,
        aulaId: aula.id,
        nota: _nota,
        comentario: comentario,
      );
      return true;
    } catch (erro) {
      _erro = mensagemDoErro(erro, 'Não foi possível enviar a avaliação.');
      return false;
    } finally {
      _enviando = false;
      notificar();
    }
  }
}
