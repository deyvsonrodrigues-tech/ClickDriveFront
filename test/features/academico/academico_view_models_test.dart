import 'dart:math';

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
    test('responde, navega, finaliza e mostra resultado', () {
      final hub = SimuladosViewModel(service: simulados, alunoId: 1);
      final simulado = hub.iniciar()!;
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

      final resultado = ResultadoSimuladoViewModel(viewModel.finalizar()!);
      expect(resultado.acertos, 3);
      expect(resultado.situacao, 'Reprovado');
      expect(resultado.percentual, '60%');
      expect(resultado.correcoes.where((c) => c.acertou), hasLength(3));
      expect(resultado.correcoes.last.escolhida, isNotNull);

      expect(hub.historico, hasLength(1));
      expect(hub.aprovacoes, 0);
    });

    test('hub mostra erro quando o banco é insuficiente', () {
      for (final questao in questoes.listar().skip(3)) {
        questoes.remover(questao.id);
      }
      final hub = SimuladosViewModel(service: simulados, alunoId: 1);
      expect(hub.iniciar(), isNull);
      expect(hub.erro, contains('não tem questões suficientes'));
    });
  });

  group('Avaliação', () {
    late AvaliacaoServiceLocal avaliacoes;

    setUp(() {
      final aulas = AulaServiceLocal(relogio: () => DateTime(2026, 11, 30, 7));
      avaliacoes = AvaliacaoServiceLocal(aulas: aulas);
    });

    test('aluno avalia e a aula sai das pendentes', () {
      final lista = AvaliacoesViewModel(
        service: avaliacoes,
        sessao: AulasFicticias.aluno,
      );
      expect(lista.titulo, 'Avaliar aulas');
      final aula = lista.pendentes.single.aula;

      final avaliar = AvaliarAulaViewModel(
        service: avaliacoes,
        sessao: AulasFicticias.aluno,
        aula: aula,
      );
      expect(avaliar.podeEnviar, isFalse);
      expect(avaliar.enviar(''), isFalse);
      expect(avaliar.erro, 'A nota da avaliação deve estar entre 1 e 5.');

      avaliar.selecionarNota(5);
      expect(avaliar.rotuloNota, 'Excelente');
      expect(avaliar.erro, isNull);
      expect(avaliar.enviar('Ótima aula'), isTrue);

      expect(lista.pendentes, isEmpty);
      expect(lista.avaliadas.single.avaliacao!.nota, 5);

      final instrutor = AvaliacoesViewModel(
        service: avaliacoes,
        sessao: AulasFicticias.instrutor,
      );
      expect(instrutor.titulo, 'Avaliações recebidas');
      expect(instrutor.mediaTexto, '5,0');
    });
  });

  group('Banco de questões', () {
    test('filtra por categoria e busca', () {
      final viewModel = BancoQuestoesViewModel(service: questoes);
      viewModel.filtrarCategoria('Primeiros socorros');
      expect(viewModel.questoes, hasLength(2));

      viewModel.buscar('capacete');
      expect(viewModel.questoes.single.id, 10);

      viewModel.filtrarCategoria(null);
      viewModel.buscar('');
      expect(viewModel.questoes, hasLength(viewModel.totalNoBanco));
    });

    test('editor controla opções e marcação da correta', () {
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
        viewModel.salvar(
          enunciado: 'Pergunta',
          opcoes: ['A', 'B', 'C', 'D', ''],
        ),
        isNull,
      );
      expect(viewModel.erro, 'Marque exatamente uma opção correta.');

      viewModel.marcarCorreta(1);
      viewModel.selecionarCategoria('Meio ambiente');
      expect(
        viewModel.salvar(
          enunciado: 'Pergunta',
          opcoes: ['A', 'B', 'C', 'D', ''],
        ),
        isNotNull,
      );
      expect(questoes.listar().last.categoria, 'Meio ambiente');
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
  });

  group('Novos dados de tela', () {
    test('hub calcula a melhor nota', () {
      final hub = SimuladosViewModel(service: simulados, alunoId: 1);
      expect(hub.melhorNota, isNull);
      final simulado = hub.iniciar()!;
      simulados.finalizar(simulado.id, 1, {
        for (final q in simulado.questoes) q.id: q.opcaoCorreta.id,
      });
      expect(hub.melhorNota, 5);
      final resultado = ResultadoSimuladoViewModel(hub.historico.single);
      expect(resultado.erros, 0);
      expect(resultado.mensagem, contains('Você passou'));
    });

    test('banco controla a questão aberta no painel', () {
      final viewModel = BancoQuestoesViewModel(service: questoes);
      expect(viewModel.editorAberto, isFalse);
      expect(viewModel.quantidade('Legislação'), 6);

      viewModel.novaQuestao();
      expect(viewModel.criando, isTrue);

      viewModel.selecionar(questoes.buscar(2));
      expect(viewModel.criando, isFalse);
      expect(viewModel.selecionada!.id, 2);

      // Depois de salvar, a seleção aponta para a versão nova.
      questoes.salvar(
        id: 2,
        enunciado: 'Novo enunciado',
        categoria: 'Legislação',
        opcoes: ['A', 'B', 'C', 'D'],
        indiceCorreta: 0,
      );
      viewModel.atualizar(idSalvo: 2);
      expect(viewModel.selecionada!.enunciado, 'Novo enunciado');

      expect(viewModel.remover(questoes.buscar(2)), isTrue);
      expect(viewModel.selecionada, isNull);
    });

    test('editor exclui a questão em edição', () {
      final nova = EditarQuestaoViewModel(service: questoes);
      expect(nova.excluir(), isFalse);

      final existente = EditarQuestaoViewModel(
        service: questoes,
        questao: questoes.buscar(3),
      );
      expect(existente.excluir(), isTrue);
      expect(questoes.listar().any((q) => q.id == 3), isFalse);
    });
  });
}
