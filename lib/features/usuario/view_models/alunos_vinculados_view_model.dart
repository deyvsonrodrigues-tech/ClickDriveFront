import 'package:flutter/foundation.dart';

import '../../academico/view_models/notificacao_segura.dart';
import '../models/perfis.dart';
import '../services/regra_usuario_exception.dart';
import '../services/usuario_services.dart';

enum FiltroAlunos { todos, comAulaMarcada, semAulaMarcada }

/// RF14 - Alunos vinculados às aulas do instrutor.
class AlunosVinculadosViewModel extends ChangeNotifier with NotificacaoSegura {
  AlunosVinculadosViewModel({
    required this._service,
    required this.instrutorId,
  });

  final AlunosVinculadosService _service;
  final int instrutorId;

  List<AlunoVinculado> _todos = const [];
  bool _carregando = false;
  String? _erro;
  String _busca = '';
  FiltroAlunos _filtro = FiltroAlunos.todos;

  bool get carregando => _carregando;
  String? get erro => _erro;
  String get busca => _busca;
  FiltroAlunos get filtro => _filtro;
  int get totalVinculados => _todos.length;
  int get comAulaMarcada => _todos.where((a) => a.proximaAula != null).length;

  List<AlunoVinculado> get alunos {
    final termo = _busca.trim().toLowerCase();
    return _todos.where((aluno) {
      final passaFiltro = switch (_filtro) {
        FiltroAlunos.todos => true,
        FiltroAlunos.comAulaMarcada => aluno.proximaAula != null,
        FiltroAlunos.semAulaMarcada => aluno.proximaAula == null,
      };
      return passaFiltro &&
          (termo.isEmpty || aluno.nome.toLowerCase().contains(termo));
    }).toList();
  }

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notificar();
    try {
      _todos = await _service.listar(instrutorId);
    } catch (erro) {
      _erro = mensagemDoErroUsuario(
        erro,
        'Não foi possível carregar seus alunos.',
      );
    }
    _carregando = false;
    notificar();
  }

  void buscar(String texto) {
    _busca = texto;
    notificar();
  }

  void filtrar(FiltroAlunos filtro) {
    _filtro = filtro;
    notificar();
  }
}
