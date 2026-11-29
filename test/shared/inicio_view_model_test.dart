import 'package:clickdrive_front/features/aulas/data/aulas_ficticias.dart';
import 'package:clickdrive_front/features/aulas/models/aula.dart';
import 'package:clickdrive_front/shared/view_models/inicio_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('alterna o perfil demonstrativo', () {
    final viewModel = InicioViewModel();
    expect(viewModel.ehAluno, isTrue);
    expect(viewModel.sessao, AulasFicticias.aluno);

    viewModel.selecionarPerfil(PerfilAulas.instrutor);

    expect(viewModel.ehAluno, isFalse);
    expect(viewModel.sessao, AulasFicticias.instrutor);
    expect(viewModel.saudacao, 'Olá, Carlos Eduardo');
    viewModel.dispose();
  });
}
