import 'dart:math';

import 'package:clickdrive_front/features/academico/models/questao.dart';
import 'package:clickdrive_front/features/academico/services/avaliacao_service_local.dart';
import 'package:clickdrive_front/features/academico/services/questao_service_local.dart';
import 'package:clickdrive_front/features/academico/services/simulado_service_local.dart';
import 'package:clickdrive_front/features/academico/view_models/avaliacoes_view_model.dart';
import 'package:clickdrive_front/features/academico/view_models/avaliar_aula_view_model.dart';
import 'package:clickdrive_front/features/academico/view_models/banco_questoes_view_model.dart';
import 'package:clickdrive_front/features/academico/view_models/editar_questao_view_model.dart';
import 'package:clickdrive_front/features/academico/view_models/realizar_simulado_view_model.dart';
import 'package:clickdrive_front/features/academico/view_models/resultado_simulado_view_model.dart';
import 'package:clickdrive_front/features/academico/view_models/simulados_view_model.dart';
import 'package:clickdrive_front/features/aulas/data/aulas_ficticias.dart';
import 'package:clickdrive_front/features/aulas/services/aula_service_local.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late QuestaoServiceLocal questoes;
  late SimuladoServiceLocal simulados;

  setUp(() {
    questoes = QuestaoServiceLocal();
    simulados = SimuladoServiceLocal(questoes: questoes, sorteio: Random(7));
  });

  group('Simulado', () {
    test('responde, navega, finaliza e mostra resultado', () async {
      final hub = SimuladosViewModel(service: simulados, alunoId: 1);
      final simulado = (await hub.iniciar())!;
      expect(hub.iniciando, isFalse);
      final viewModel = RealizarSimuladoViewModel(
        service: simulados,
        simulado: simulado,
      );

      expect(viewModel.indice, 0);
      expect(viewModel.primeira, isTrue);
      expect(viewModel.podeFinalizar, isFalse);
      expect(viewModel.iniciado, isFalse);

      // Acerta as 3 primeiras e erra as 2 últimas.
      for (var i = 0; i < viewModel.total; i++) {
        viewModel.irPara(i);
        final questao = viewModel.questaoAtual;
        viewModel.responder(
          i < 3
              ? questao.opcaoCorreta.id
              : questao.opcoes.firstWhere((o) => !o.correta).id,
        );
      }
      expect(viewModel.ultima, isTrue);
      expect(viewModel.progresso, 1);
      expect(viewModel.podeFinalizar, isTrue);

      final finalizado = viewModel.finalizar();
      expect(viewModel.finalizando, isTrue);
      final resultado = ResultadoSimuladoViewModel((await finalizado)!);
      expect(resultado.acertos, 3);
      expect(resultado.situacao, 'Reprovado');
      expect(resultado.percentual, '60%');
      expect(resultado.correcoes.where((c) => c.acertou), hasLength(3));
      expect(resultado.correcoes.last.escolhida, isNotNull);

      await hub.carregar();
      expect(hub.historico, hasLength(1));
      expect(hub.aprovacoes, 0);
    });

    test('hub mostra erro quando o banco é insuficiente', () async {
      for (final questao in questoes.todas.skip(3)) {
        await questoes.remover(questao.id);
      }
      final hub = SimuladosViewModel(service: simulados, alunoId: 1);
      expect(await hub.iniciar(), isNull);
      expect(hub.erro, contains('não tem questões suficientes'));
    });
  });

  group('Avaliação', () {
    late AvaliacaoServiceLocal avaliacoes;

    setUp(() {
      final aulas = AulaServiceLocal(relogio: () => DateTime(2026, 11, 30, 7));
      avaliacoes = AvaliacaoServiceLocal(aulas: aulas);
    });

    test('aluno avalia e a aula sai das pendentes', () async {
      final lista = AvaliacoesViewModel(
        service: avaliacoes,
        sessao: AulasFicticias.aluno,
      );
      expect(lista.titulo, 'Avaliar aulas');
      final carregando = lista.carregar();
      expect(lista.carregando, isTrue);
      await carregando;
      final aula = lista.pendentes.single.aula;

      final avaliar = AvaliarAulaViewModel(
        service: avaliacoes,
        sessao: AulasFicticias.aluno,
        aula: aula,
      );
      expect(avaliar.podeEnviar, isFalse);
      expect(await avaliar.enviar(''), isFalse);
      expect(avaliar.erro, 'A nota da avaliação deve estar entre 1 e 5.');

      avaliar.selecionarNota(5);
      expect(avaliar.rotuloNota, 'Excelente');
      expect(avaliar.erro, isNull);
      expect(await avaliar.enviar('Ótima aula'), isTrue);

      await lista.atualizar();
      expect(lista.pendentes, isEmpty);
      expect(lista.avaliadas.single.avaliacao!.nota, 5);

      final instrutor = AvaliacoesViewModel(
        service: avaliacoes,
        sessao: AulasFicticias.instrutor,
      );
      await instrutor.carregar();
      expect(instrutor.titulo, 'Avaliações recebidas');
      expect(instrutor.mediaTexto, '5,0');
    });
  });

  group('Banco de questões', () {
    test('filtra por categoria e busca', () async {
      final viewModel = BancoQuestoesViewModel(service: questoes);
      await viewModel.carregar();
      viewModel.filtrarCategoria('Primeiros socorros');
      expect(viewModel.questoes, hasLength(2));

      viewModel.buscar('capacete');
      expect(viewModel.questoes.single.id, 10);

      viewModel.filtrarCategoria(null);
      viewModel.buscar('');
      expect(viewModel.questoes, hasLength(viewModel.totalNoBanco));
    });

    test('editor controla opções e marcação da correta', () async {
      final viewModel = EditarQuestaoViewModel(service: questoes);
      expect(viewModel.titulo, 'Nova questão');
      expect(viewModel.quantidadeOpcoes, 4);
      expect(viewModel.indiceCorreta, -1);

      viewModel.adicionarOpcao();
      viewModel.marcarCorreta(4);
      expect(viewModel.podeAdicionarOpcao, isFalse);

      // Remover a opção marcada desfaz a marcação.
      viewModel.removerOpcao();
      expect(viewModel.indiceCorreta, -1);
      expect(viewModel.podeRemoverOpcao, isFalse);

      expect(
        await viewModel.salvar(
          enunciado: 'Pergunta',
          opcoes: ['A', 'B', 'C', 'D', ''],
        ),
        isNull,
      );
      expect(viewModel.erro, 'Marque exatamente uma opção correta.');

      viewModel.marcarCorreta(1);
      viewModel.selecionarCategoria('Meio ambiente');
      final salva = viewModel.salvar(
        enunciado: 'Pergunta',
        opcoes: ['A', 'B', 'C', 'D', ''],
      );
      expect(viewModel.salvando, isTrue);
      expect(await salva, isNotNull);
      expect(viewModel.salvando, isFalse);
      expect(questoes.todas.last.categoria, 'Meio ambiente');
    });

    test('editor carrega questão existente', () {
      final questao = questoes.buscar(1);
      final viewModel = EditarQuestaoViewModel(
        service: questoes,
        questao: questao,
      );
      expect(viewModel.titulo, 'Editar questão');
      expect(viewModel.indiceCorreta, 2);
      expect(viewModel.textoInicialOpcao(2), '60 km/h');
      expect(viewModel.textoInicialOpcao(4), '');
    });

    test('editor mantém categoria vinda da API fora da lista', () async {
      final externa = await questoes.salvar(
        enunciado: 'Pergunta antiga',
        categoria: 'Legislação',
        opcoes: ['A', 'B', 'C', 'D'],
        indiceCorreta: 0,
      );
      final viewModel = EditarQuestaoViewModel(
        service: questoes,
        questao: externa.copiaComCategoria('Sinalização'),
      );
      expect(viewModel.categorias, contains('Sinalização'));
      expect(viewModel.categoria, 'Sinalização');
    });
  });

  group('Novos dados de tela', () {
    test('hub calcula a melhor nota', () async {
      final hub = SimuladosViewModel(service: simulados, alunoId: 1);
      expect(hub.melhorNota, isNull);
      final simulado = (await hub.iniciar())!;
      await simulados.finalizar(simulado.id, 1, {
        for (final q in simulado.questoes) q.id: q.opcaoCorreta.id,
      });
      await hub.carregar();
      expect(hub.melhorNota, 5);
      final resultado = ResultadoSimuladoViewModel(hub.historico.single);
      expect(resultado.erros, 0);
      expect(resultado.mensagem, contains('Você passou'));
    });

    test('banco controla a questão aberta no painel', () async {
      final viewModel = BancoQuestoesViewModel(service: questoes);
      await viewModel.carregar();
      expect(viewModel.editorAberto, isFalse);
      expect(viewModel.quantidade('Legislação'), 6);

      viewModel.novaQuestao();
      expect(viewModel.criando, isTrue);

      viewModel.selecionar(questoes.buscar(2));
      expect(viewModel.criando, isFalse);
      expect(viewModel.selecionada!.id, 2);

      // Depois de salvar, a seleção aponta para a versão nova.
      await questoes.salvar(
        id: 2,
        enunciado: 'Novo enunciado',
        categoria: 'Legislação',
        opcoes: ['A', 'B', 'C', 'D'],
        indiceCorreta: 0,
      );
      await viewModel.atualizar(idSalvo: 2);
      expect(viewModel.selecionada!.enunciado, 'Novo enunciado');

      expect(await viewModel.remover(questoes.buscar(2)), isTrue);
      expect(viewModel.selecionada, isNull);
      expect(viewModel.totalNoBanco, 11);
    });

    test('editor exclui a questão em edição', () async {
      final nova = EditarQuestaoViewModel(service: questoes);
      expect(await nova.excluir(), isFalse);

      final existente = EditarQuestaoViewModel(
        service: questoes,
        questao: questoes.buscar(3),
      );
      expect(await existente.excluir(), isTrue);
      expect(questoes.todas.any((q) => q.id == 3), isFalse);
    });

    test('ViewModel descartado ignora resposta que chega depois', () async {
      final hub = SimuladosViewModel(service: simulados, alunoId: 1);
      final carregando = hub.carregar();
      hub.dispose();
      await carregando; // não lança "used after being disposed"
      expect(hub.descartado, isTrue);
    });
  });
}

extension on Questao {
  Questao copiaComCategoria(String categoria) => Questao(
    id: id,
    enunciado: enunciado,
    categoria: categoria,
    opcoes: opcoes,
  );
}
