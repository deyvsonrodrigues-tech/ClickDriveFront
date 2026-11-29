import 'package:flutter/foundation.dart';

import '../models/aula.dart';
import '../models/disponibilidade.dart';
import '../services/aula_service_local.dart';

/// RF12 - Lista de disponibilidades semanais do instrutor.
class DisponibilidadeViewModel extends ChangeNotifier {
  DisponibilidadeViewModel({required this._service, required this.sessao});

  final AulaServiceLocal _service;
  final SessaoAulas sessao;
  String? _erro;

  bool get perfilPermitido => sessao.perfil == PerfilAulas.instrutor;
  String? get erro => _erro;
  String get categoria => _service.instrutor(sessao.usuarioId).categoria;

  List<Disponibilidade> get disponibilidades =>
      _service.listarDisponibilidades(sessao.usuarioId);

  /// Remove o intervalo. Retorna false e expõe [erro] se houver aula nele.
  bool remover(Disponibilidade disponibilidade) {
    try {
      _service.removerDisponibilidade(disponibilidade.id, sessao);
      _erro = null;
      return true;
    } on RegraAulaException catch (erro) {
      _erro = erro.mensagem;
      return false;
    } finally {
      notifyListeners();
    }
  }

  /// Limpa o erro e recarrega a lista após voltar do editor.
  void atualizar() {
    _erro = null;
    notifyListeners();
  }
}
