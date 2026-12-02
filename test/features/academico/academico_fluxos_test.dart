import 'dart:math';

import 'package:clickdrive_front/features/academico/services/academico_servicos.dart';
import 'package:clickdrive_front/features/academico/services/avaliacao_service_local.dart';
import 'package:clickdrive_front/features/academico/services/dica_service_local.dart';
import 'package:clickdrive_front/features/academico/services/questao_service_local.dart';
import 'package:clickdrive_front/features/academico/services/simulado_service_local.dart';
import 'package:clickdrive_front/features/aulas/services/aula_service_local.dart';
import 'package:clickdrive_front/shared/views/inicio_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final agora = DateTime(2026, 11, 30, 7);
  late AulaServiceLocal aulas;
  late QuestaoServiceLocal questoes;
  late SimuladoServiceLocal simulados;
  late AvaliacaoServiceLocal avaliacoes;

  setUp(() {
    aulas = AulaServiceLocal(relogio: () => agora);
    questoes = QuestaoServiceLocal();
    simulados = SimuladoServiceLocal(
      questoes: questoes,
      sorteio: Random(3),
      relogio: () => agora,
    );
    avaliacoes = AvaliacaoServiceLocal(aulas: aulas);
  });

  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: InicioScreen(
          service: aulas,
          academico: AcademicoServicos(
            dicas: const DicaServiceLocal(atraso: Duration.zero),
            questoes: questoes,
            simulados: simulados,
            avaliacoes: avaliacoes,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> mostrar(WidgetTester tester, Finder alvo) async {
    if (alvo.evaluate().isEmpty) {
      // Rola a lista principal da página a partir do topo.
      final rolagem = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(rolagem).position.jumpTo(0);
      await tester.pumpAndSettle();
      if (alvo.evaluate().isEmpty) {
        await tester.scrollUntilVisible(alvo, 200, scrollable: rolagem);
      }
    }
    await tester.ensureVisible(alvo.first);
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await mostrar(tester, alvo);
    await tester.tap(alvo.first);
    await tester.pumpAndSettle();
  }

  Future<void> tocarTexto(WidgetTester tester, String texto) =>
      tocar(tester, find.text(texto));

  testWidgets('aluno faz simulado, vê o resultado e o histórico', (
    tester,
  ) async {
    await abrir(tester);
    await tocarTexto(tester, 'Simulados');
    expect(
      find.textContaining('ainda não fez nenhum simulado'),
      findsOneWidget,
    );

    await tocarTexto(tester, 'Iniciar simulado');
    expect(find.text('Questão 1 de 5'), findsOneWidget);

    // Responde todas com a opção correta, avançando questão a questão.
    final simulado = simulados.buscar(1, 1);
    for (var i = 0; i < 5; i++) {
      final correta = simulado.questoes[i].opcaoCorreta.texto;
      await tocar(tester, find.textContaining(correta));
      if (i < 4) await tocarTexto(tester, 'Próxima');
    }
    await mostrar(tester, find.text('5 de 5 respondidas'));
    expect(find.text('5 de 5 respondidas'), findsOneWidget);

    await tocarTexto(tester, 'Finalizar');
    await tocarTexto(tester, 'Ver resultado');

    expect(find.text('Aprovado'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.textContaining('Você passou do mínimo de 70%'), findsOneWidget);

    await tocarTexto(tester, 'Voltar aos simulados');
    expect(find.text('5 de 5 acertos'), findsOneWidget);
    expect(find.text('Aprovado'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget); // melhor nota
    expect(find.text('Aprovações'), findsOneWidget);
  });

  testWidgets('sair do simulado iniciado pede confirmação', (tester) async {
    await abrir(tester);
    await tocarTexto(tester, 'Simulados');
    await tocarTexto(tester, 'Iniciar simulado');
    final primeira = simulados.buscar(1, 1).questoes.first;
    await tocar(tester, find.textContaining(primeira.opcoes.first.texto));

    await tocar(tester, find.byTooltip('Sair do simulado'));
    expect(find.text('Sair do simulado?'), findsOneWidget);

    await tocarTexto(tester, 'Sair');
    expect(find.text('Iniciar simulado'), findsOneWidget);
    expect(await simulados.historico(1), isEmpty);
  });

  testWidgets('aluno avalia aula concluída e instrutor vê a avaliação', (
    tester,
  ) async {
    await abrir(tester);
    await tocarTexto(tester, 'Avaliar aulas');
    await tocarTexto(tester, 'Avaliar');
    expect(find.text('Como foi sua aula com Carlos?'), findsOneWidget);

    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Enviar avaliação'),
          )
          .onPressed,
      isNull,
    );
    await tocar(tester, find.byTooltip('4 estrelas'));
    expect(find.text('Muito boa'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Explicou tudo com calma');
    await tocarTexto(tester, 'Enviar avaliação');

    expect(find.text('Avaliação enviada. Obrigado!'), findsOneWidget);
    expect(find.text('“Explicou tudo com calma”'), findsOneWidget);
    expect(
      find.text('Nenhuma aula concluída aguardando avaliação.'),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tocarTexto(tester, 'Instrutor');
    await tocarTexto(tester, 'Avaliações recebidas');
    expect(find.text('4,0'), findsOneWidget);
    expect(find.text('Mariana Silva'), findsOneWidget);
  });

  testWidgets('admin cadastra questão que entra no banco dos simulados', (
    tester,
  ) async {
    await abrir(tester);
    await tocarTexto(tester, 'Admin');
    expect(find.text('Simulados'), findsNothing);
    await tocarTexto(tester, 'Banco de questões');
    expect(find.text('12 questões · cada simulado sorteia 5'), findsOneWidget);

    await tocarTexto(tester, 'Nova questão');
    await tocarTexto(tester, 'Salvar questão');
    await mostrar(tester, find.text('Informe o enunciado.'));
    expect(find.text('Informe o enunciado.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enunciado'),
      'O que indica a faixa amarela contínua no centro da via?',
    );
    const textos = [
      'Ultrapassagem permitida',
      'Proibido ultrapassar',
      'Área de estacionamento',
      'Ciclofaixa',
    ];
    for (var i = 0; i < textos.length; i++) {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Opção ${'ABCD'[i]}'),
        textos[i],
      );
    }
    await tocarTexto(tester, 'Salvar questão');
    await mostrar(tester, find.text('Marque exatamente uma opção correta.'));
    expect(find.text('Marque exatamente uma opção correta.'), findsOneWidget);

    await tocar(tester, find.byType(Radio<int>).at(1));
    await tocarTexto(tester, 'Salvar questão');

    expect(find.text('Questão adicionada ao banco.'), findsOneWidget);
    await mostrar(tester, find.text('13 questões · cada simulado sorteia 5'));
    expect(find.text('13 questões · cada simulado sorteia 5'), findsOneWidget);
    expect(questoes.todas.last.opcaoCorreta.texto, 'Proibido ultrapassar');
  });

  testWidgets('resultado permite começar outro simulado', (tester) async {
    await abrir(tester);
    await tocarTexto(tester, 'Simulados');
    await tocarTexto(tester, 'Iniciar simulado');
    final simulado = simulados.buscar(1, 1);
    for (var i = 0; i < 5; i++) {
      await tocar(
        tester,
        find.textContaining(simulado.questoes[i].opcoes.first.texto),
      );
      if (i < 4) await tocarTexto(tester, 'Próxima');
    }
    await tocarTexto(tester, 'Finalizar');
    await tocarTexto(tester, 'Ver resultado');

    await tocarTexto(tester, 'Fazer novo simulado');
    expect(find.text('Questão 1 de 5'), findsOneWidget);
    expect(await simulados.historico(1), hasLength(1));
  });

  testWidgets('admin no computador edita e exclui no painel ao lado da lista', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await abrir(tester);
    await tocarTexto(tester, 'Admin');
    await tocarTexto(tester, 'Banco de questões');

    expect(find.text('Selecione uma questão'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await tocar(tester, find.textContaining('via arterial'));
    expect(find.text('Questão #1'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enunciado'),
      'Velocidade máxima em via arterial sem placa:',
    );
    await tocarTexto(tester, 'Salvar alterações');
    expect(find.textContaining('Questão atualizada'), findsOneWidget);
    expect(
      questoes.buscar(1).enunciado,
      'Velocidade máxima em via arterial sem placa:',
    );
    // A questão salva continua aberta no painel.
    expect(find.text('Questão #1'), findsOneWidget);

    await tocarTexto(tester, 'Excluir');
    await tocar(tester, find.widgetWithText(FilledButton, 'Excluir'));
    expect(find.text('Questão removida.'), findsOneWidget);
    expect(find.text('Selecione uma questão'), findsOneWidget);
    await mostrar(tester, find.text('11 questões · cada simulado sorteia 5'));
    expect(find.text('11 questões · cada simulado sorteia 5'), findsOneWidget);
  });

  testWidgets('telas do Dev 3 cabem em celular estreito com texto ampliado', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    Future<void> voltar() async {
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    await abrir(tester);
    await tocarTexto(tester, 'Dicas de trânsito');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tocar(tester, find.textContaining('Mantenha distância'));
    await voltar();
    await voltar();

    await tocarTexto(tester, 'Avaliar aulas');
    await tocarTexto(tester, 'Avaliar');
    await tocar(tester, find.byTooltip('5 estrelas'));
    await tocarTexto(tester, 'Enviar avaliação');
    // Espera o aviso de confirmação sumir para não cobrir os próximos toques.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await voltar();

    await tocarTexto(tester, 'Simulados');
    await tocarTexto(tester, 'Iniciar simulado');
    final simulado = simulados.buscar(1, 1);
    for (var i = 0; i < 5; i++) {
      await tocar(
        tester,
        find.textContaining(simulado.questoes[i].opcoes.last.texto),
      );
      if (i < 4) await tocarTexto(tester, 'Próxima');
    }
    await tocarTexto(tester, 'Finalizar');
    await tocarTexto(tester, 'Ver resultado');
    await tocarTexto(tester, 'Voltar aos simulados');
    await voltar();

    await tocarTexto(tester, 'Instrutor');
    await tocarTexto(tester, 'Avaliações recebidas');
    await voltar();

    await tocarTexto(tester, 'Admin');
    await tocarTexto(tester, 'Banco de questões');
    await tocar(tester, find.textContaining('via arterial'));
    expect(find.text('Editar questão'), findsOneWidget);
    await tocarTexto(tester, 'Adicionar opção');
    expect(tester.takeException(), isNull);
  });
}
