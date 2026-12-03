import 'package:clickdrive_front/features/aulas/data/aulas_ficticias.dart';
import 'package:clickdrive_front/features/aulas/models/aula.dart';
import 'package:clickdrive_front/features/aulas/services/aula_service_local.dart';
import 'package:clickdrive_front/shared/views/inicio_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final agora = DateTime(2026, 11, 30, 7);

  Future<void> abrir(WidgetTester tester, AulaServiceLocal service) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E5AA8)),
        ),
        home: InicioScreen(service: service),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> mostrar(WidgetTester tester, Finder alvo) async {
    if (alvo.evaluate().isEmpty) {
      final rolagem = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(rolagem).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(alvo, 200, scrollable: rolagem);
    }
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, String texto) async {
    final alvo = find.text(texto);
    await mostrar(tester, alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> voltar(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  testWidgets(
    'aluno solicita, instrutor aceita e aluno cancela pela navegação normal',
    (tester) async {
      final service = AulaServiceLocal(relogio: () => agora, aulas: []);
      await abrir(tester, service);
      expect(find.text('Disponibilidade'), findsNothing);
      await tocar(tester, 'Agenda do instrutor');
      await tocar(tester, '08:00');
      await tocar(tester, 'Confirmar solicitação');
      await mostrar(tester, find.text('Informe o local de encontro.'));
      expect(find.text('Informe o local de encontro.'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Local de encontro'),
        'Praça Central',
      );
      await tocar(tester, 'Confirmar solicitação');
      expect(
        find.text(
          'Solicitação registrada. Aguarde a confirmação do instrutor.',
        ),
        findsOneWidget,
      );
      final id = service.listarAulas(AulasFicticias.aluno).single.id;
      await voltar(tester);
      expect(find.text('08:00'), findsNothing);
      await voltar(tester);
      await tocar(tester, 'Instrutor');
      expect(find.text('Minhas aulas'), findsNothing);
      await tocar(tester, 'Solicitações de aula');
      await tocar(tester, 'Mariana Silva');
      await tocar(tester, 'Aceitar aula');
      await tocar(tester, 'Voltar');
      expect(
        service.buscarAula(id, AulasFicticias.aluno).status,
        StatusAula.solicitada,
      );
      await tocar(tester, 'Aceitar aula');
      await tocar(tester, 'Confirmar aceite');
      expect(
        service.buscarAula(id, AulasFicticias.aluno).status,
        StatusAula.confirmada,
      );
      await voltar(tester);
      expect(find.textContaining('Nenhuma aula encontrada'), findsOneWidget);
      await voltar(tester);
      await tocar(tester, 'Aluno');
      await tocar(tester, 'Minhas aulas');
      await tocar(tester, 'Carlos Eduardo');
      await tocar(tester, 'Cancelar aula');
      await tocar(tester, 'Confirmar cancelamento');
      expect(
        service.buscarAula(id, AulasFicticias.aluno).status,
        StatusAula.cancelada,
      );
      await voltar(tester);
      await voltar(tester);
      await tocar(tester, 'Agenda do instrutor');
      expect(find.text('08:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('instrutor recusa com justificativa e aluno consulta o retorno', (
    tester,
  ) async {
    final service = AulaServiceLocal(relogio: () => agora, aulas: []);
    final aula = service.solicitar(
      sessao: AulasFicticias.aluno,
      instrutorId: 10,
      inicio: DateTime(2026, 12, 1, 8),
      categoriaVeiculo: 'B',
      local: 'Praça',
    );
    await abrir(tester, service);
    await tocar(tester, 'Instrutor');
    await tocar(tester, 'Solicitações de aula');
    await tocar(tester, 'Mariana Silva');
    await tocar(tester, 'Recusar aula');
    await tester.enterText(find.byType(TextField), 'Compromisso no horário');
    await tocar(tester, 'Confirmar recusa');
    expect(
      service.buscarAula(aula.id, AulasFicticias.aluno).status,
      StatusAula.cancelada,
    );
    await voltar(tester);
    await voltar(tester);
    await tocar(tester, 'Aluno');
    await tocar(tester, 'Minhas aulas');
    await tocar(tester, 'Carlos Eduardo');
    await mostrar(tester, find.text('Compromisso no horário'));
    expect(find.text('Compromisso no horário'), findsOneWidget);
    expect(find.text('Cancelar aula'), findsNothing);
  });

  testWidgets('histórico filtra status e bloqueia cancelamento fora do prazo', (
    tester,
  ) async {
    final service = AulaServiceLocal(relogio: () => agora, aulas: []);
    service.solicitar(
      sessao: AulasFicticias.aluno,
      instrutorId: 10,
      inicio: DateTime(2026, 11, 30, 8),
      categoriaVeiculo: 'B',
      local: 'Praça',
    );
    await abrir(tester, service);
    await tocar(tester, 'Minhas aulas');
    await tocar(tester, 'Concluída');
    expect(find.textContaining('Nenhuma aula encontrada'), findsOneWidget);
    await tocar(tester, 'Todas');
    await tocar(tester, 'Carlos Eduardo');
    await mostrar(tester, find.textContaining('Cancelamento indisponível'));
    expect(find.textContaining('Cancelamento indisponível'), findsOneWidget);
    final botao = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Cancelar aula'),
    );
    expect(botao.onPressed, isNull);
  });

  testWidgets('disponibilidade valida, cadastra, edita e remove pelo menu', (
    tester,
  ) async {
    final service = AulaServiceLocal(
      relogio: () => agora,
      aulas: [],
      disponibilidades: [],
    );
    await abrir(tester, service);
    await tocar(tester, 'Instrutor');
    await tocar(tester, 'Disponibilidade');
    await tocar(tester, 'Adicionar horário');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Horário final'),
      '07:00',
    );
    await tocar(tester, 'Salvar disponibilidade');
    expect(
      find.text('O intervalo deve ter pelo menos 1 hora.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Horário final'),
      '10:00',
    );
    await tocar(tester, 'Salvar disponibilidade');
    expect(find.text('08:00 às 10:00 • Categoria B'), findsOneWidget);
    await tocar(tester, 'Editar');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Horário inicial'),
      '09:00',
    );
    await tocar(tester, 'Salvar disponibilidade');
    expect(find.text('09:00 às 10:00 • Categoria B'), findsOneWidget);
    await tocar(tester, 'Remover');
    await tocar(tester, 'Remover horário');
    expect(service.listarDisponibilidades(10), isEmpty);
    expect(find.textContaining('Você ainda não tem horários'), findsOneWidget);
    await voltar(tester);
    expect(find.text('ClickDrive'), findsOneWidget);
  });

  testWidgets(
    'menu mantém dicas acessíveis e layout cabe em tela estreita com texto ampliado',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await abrir(tester, AulaServiceLocal(relogio: () => agora));
      await tocar(tester, 'Dicas de trânsito');
      expect(find.text('Buscar dica'), findsOneWidget);
      await voltar(tester);
      await tocar(tester, 'Agenda do instrutor');
      await tocar(tester, '08:00');
      expect(tester.takeException(), isNull);
      await voltar(tester);
      await voltar(tester);
      await tocar(tester, 'Instrutor');
      await tocar(tester, 'Disponibilidade');
      await tocar(tester, 'Adicionar horário');
      expect(tester.takeException(), isNull);
    },
  );
}
