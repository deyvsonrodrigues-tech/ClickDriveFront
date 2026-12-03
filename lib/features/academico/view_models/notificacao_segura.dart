import 'package:flutter/foundation.dart';

import '../services/regra_academica_exception.dart';

/// Evita `notifyListeners` depois do `dispose`: uma resposta da API pode
/// chegar quando a tela já foi fechada.
mixin NotificacaoSegura on ChangeNotifier {
  bool _descartado = false;

  bool get descartado => _descartado;

  void notificar() {
    if (!_descartado) notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}

/// Mensagem para a tela: a da regra/API quando houver, senão [padrao].
String mensagemDoErro(Object erro, String padrao) =>
    erro is RegraAcademicaException ? erro.mensagem : padrao;
