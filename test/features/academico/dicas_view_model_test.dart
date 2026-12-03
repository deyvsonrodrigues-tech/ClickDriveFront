import 'package:clickdrive_front/features/academico/models/categoria_dica.dart';
import 'package:clickdrive_front/features/academico/models/dica.dart';
import 'package:clickdrive_front/features/academico/services/dica_service.dart';
import 'package:clickdrive_front/features/academico/services/dica_service_local.dart';
import 'package:clickdrive_front/features/academico/view_models/dicas_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _ServicoComFalha implements DicaService {
  @override
  Future<List<CategoriaDica>> listarCategorias() async => throw Exception();

  @override
  Future<List<Dica>> listarDicas({int? categoriaId}) async => throw Exception();
}

void main() {
  late DicasViewModel viewModel;
  late int notificacoes;

  setUp(() {
    viewModel = DicasViewModel(const DicaServiceLocal(atraso: Duration.zero));
    notificacoes = 0;
    viewModel.addListener(() => notificacoes++);
  });

  tearDown(() => viewModel.dispose());

  test('carrega categorias e dicas', () async {
    final carregando = viewModel.carregar();
    expect(viewModel.carregando, isTrue);
    await carregando;

    expect(viewModel.carregando, isFalse);
    expect(viewModel.erro, isNull);
    expect(viewModel.categorias, hasLength(4));
    expect(viewModel.dicas, hasLength(6));
    expect(notificacoes, 2);
  });

  test('filtra por categoria e por busca', () async {
    await viewModel.carregar();

    await viewModel.selecionarCategoria(2);
    expect(viewModel.categoriaSelecionada, 2);
    expect(viewModel.dicas.every((d) => d.categoriaId == 2), isTrue);
    expect(viewModel.dicas, hasLength(2));

    viewModel.buscar('  CELULAR ');
    expect(viewModel.busca, 'CELULAR');
    expect(viewModel.dicas.single.titulo, contains('Celular'));
  });

  test('expõe mensagem de erro quando o serviço falha', () async {
    final comFalha = DicasViewModel(_ServicoComFalha());
    await comFalha.carregar();

    expect(comFalha.carregando, isFalse);
    expect(comFalha.erro, 'Não foi possível carregar as dicas.');
    comFalha.dispose();
  });
}
