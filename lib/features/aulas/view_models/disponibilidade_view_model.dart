import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/aula.dart';
import '../models/disponibilidade.dart';
import '../services/aula_service.dart';
import '../services/regra_aula_exception.dart';

/// RF12 - Lista de disponibilidades semanais do instrutor.
class DisponibilidadeViewModel extends ChangeNotifier with NotificacaoSegura {
  DisponibilidadeViewModel({required this._service, required this.sessao});

  final AulaService _service;
  final SessaoAulas sessao;
  List<Disponibilidade> _disponibilidades = const [];
  String _categoria = '';
  bool _carregando = false;
  bool _carregou = false;
  String? _erro;

  bool get perfilPermitido => sessao.perfil == PerfilAulas.instrutor;
  String? get erro => _erro;
  bool get carregando => _carregando;

  /// Se a lista já foi lida ao menos uma vez com sucesso.
  bool get carregou => _carregou;
  String get categoria => _categoria.isEmpty ? 'não informada' : _categoria;
  List<Disponibilidade> get disponibilidades => _disponibilidades;

  Future<void> carregar() async {
    if (!perfilPermitido) return;
    _carregando = true;
    _erro = null;
    notificar();
    try {
      _categoria = (await _service.instrutor(sessao.usuarioId)).categoria;
      _disponibilidades = await _service.listarDisponibilidades(
        sessao.usuarioId,
      );
      _carregou = true;
    } on RegraAulaException catch (erro) {
      _erro = erro.mensagem;
    }
    _carregando = false;
    notificar();
  }

  /// Remove o intervalo. Retorna false e expõe [erro] se houver aula nele.
  Future<bool> remover(Disponibilidade disponibilidade) async {
    try {
      await _service.removerDisponibilidade(disponibilidade.id, sessao);
      _disponibilidades = await _service.listarDisponibilidades(
        sessao.usuarioId,
      );
      _erro = null;
      return true;
    } on RegraAulaException catch (erro) {
      _erro = erro.mensagem;
      return false;
    } finally {
      notificar();
    }
  }

  /// Limpa o erro e recarrega a lista após voltar do editor.
  Future<void> atualizar() => carregar();
}
