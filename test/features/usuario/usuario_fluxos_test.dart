import 'dart:convert';

import 'package:clickdrive_front/core/tema.dart';
import 'package:clickdrive_front/features/aulas/services/aula_service_memoria.dart';
import 'package:clickdrive_front/features/aulas/views/agenda_instrutor_screen.dart';
import 'package:clickdrive_front/features/usuario/models/candidatura.dart';
import 'package:clickdrive_front/features/usuario/views/acesso_screen.dart';
import 'package:clickdrive_front/features/usuario/views/alunos_vinculados_screen.dart';
import 'package:clickdrive_front/features/usuario/views/busca_instrutores_screen.dart';
import 'package:clickdrive_front/features/usuario/views/candidatura_screen.dart';
import 'package:clickdrive_front/features/usuario/views/perfil_screen.dart';
import 'package:clickdrive_front/features/usuario/models/usuario.dart';
import 'package:clickdrive_front/features/usuario/views/validacao_candidaturas_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

Future<void> abrir(WidgetTester tester, Widget tela) async {
  tester.view
    ..physicalSize = const Size(900, 1800)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: AppTema.claro, home: tela));
  await tester.pumpAndSettle();
}

Future<void> entrar(WidgetTester tester, String email) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'E-mail'), email);
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Senha'),
    'segredo1',
  );
  await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
  await tester.pumpAndSettle();
}

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

Future<void> escolherCategoria(WidgetTester tester, String categoria) async {
  await tocar(tester, find.byType(DropdownButtonFormField<String>));
  await tester.tap(find.text('Categoria $categoria').last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('login recusado, entrada do aluno e saída', (tester) async {
    await abrir(
      tester,
      AcessoScreen(servicos: servicosFalsos(), aulas: AulaServiceMemoria()),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o e-mail.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'E-mail'),
      'ana@email.com',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), 'x');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);

    await entrar(tester, 'ana@email.com');
    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(find.text('Buscar instrutores'), findsOneWidget);
    expect(find.text('Meu perfil'), findsOneWidget);
    expect(find.text('Seja instrutor'), findsOneWidget);
    // Só tem o perfil de aluno: sem seletor de perfil nem telas de admin.
    expect(find.byType(SegmentedButton<Object>), findsNothing);
    expect(find.text('Validar candidaturas'), findsNothing);
    expect(find.text('Banco de questões'), findsNothing);

    await tocar(tester, find.widgetWithText(TextButton, 'Sair'));
    await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);
  });

  testWidgets('cadastro valida campos e volta ao login preenchido', (
    tester,
  ) async {
    final autenticacao = FakeAutenticacao();
    await abrir(
      tester,
      AcessoScreen(
        servicos: servicosFalsos(autenticacao: autenticacao),
        aulas: AulaServiceMemoria(),
      ),
    );
    await tocar(tester, find.text('Ainda não tem conta? Cadastre-se'));

    await tester.tap(find.widgetWithText(FilledButton, 'Cadastrar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o nome.'), findsOneWidget);
    expect(find.text('Informe o CPF.'), findsOneWidget);
    expect(find.text('Escolha a categoria.'), findsOneWidget);

    Future<void> preencher(String rotulo, String valor) =>
        tester.enterText(find.widgetWithText(TextFormField, rotulo), valor);
    await preencher('Nome completo', 'João Kevin');
    await preencher('E-mail', 'joao@email.com');
    await preencher('Telefone com DDD', '(62) 99999-0000');
    await preencher('Senha', 'segredo1');
    await preencher('Confirmar senha', 'segredo2');
    await preencher('CPF', '529.982.247-25');
    await preencher('Cidade', 'Goiânia');
    await escolherCategoria(tester, 'B');
    await tester.tap(find.widgetWithText(FilledButton, 'Cadastrar'));
    await tester.pumpAndSettle();
    expect(find.text('As senhas não conferem.'), findsOneWidget);

    await preencher('Confirmar senha', 'segredo1');
    await tester.tap(find.widgetWithText(FilledButton, 'Cadastrar'));
    await tester.pumpAndSettle();

    expect(autenticacao.ultimoCadastro?.categoriaPretendida, 'B');
    expect(
      find.text('Cadastro realizado. Entre com seu e-mail e senha.'),
      findsOneWidget,
    );
    expect(find.text('joao@email.com'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Senha'),
      'segredo1',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, João'), findsOneWidget);
  });

  testWidgets('instrutor completa o perfil e vê os alunos vinculados', (
    tester,
  ) async {
    final perfil = FakePerfil();
    await abrir(
      tester,
      AcessoScreen(
        servicos: servicosFalsos(perfil: perfil),
        aulas: AulaServiceMemoria(),
      ),
    );
    await entrar(tester, 'carlos@email.com');

    // Aluno e instrutor: o seletor mostra só esses dois perfis.
    expect(find.text('Admin'), findsNothing);
    await tester.tap(find.text('Instrutor'));
    await tester.pumpAndSettle();

    await tocar(tester, find.text('Perfil profissional'));
    expect(find.textContaining('Complete o credenciamento'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Credenciamento DETRAN'),
      'GO-555',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor da hora-aula (R\$)'),
      '0',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar alterações'));
    await tester.pumpAndSettle();
    expect(
      find.text('O valor da hora-aula precisa ser maior que zero.'),
      findsOneWidget,
    );
    expect(perfil.chamadas, isEmpty);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor da hora-aula (R\$)'),
      '110,00',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar alterações'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil atualizado.'), findsOneWidget);
    expect(perfil.profissional.credenciamentoDetran, 'GO-555');
    expect(perfil.profissional.valorHora, 110);
    expect(find.textContaining('Complete o credenciamento'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Meus alunos'));
    expect(find.text('Mariana Silva'), findsOneWidget);
    expect(find.text('Pedro Alves'), findsOneWidget);
    await tester.tap(find.text('Mariana Silva'));
    await tester.pumpAndSettle();
    expect(find.text('Concluídas: 2'), findsOneWidget);
    expect(find.text('(62) 98888-7777'), findsOneWidget);
  });

  testWidgets('aluno busca instrutor e abre a agenda do módulo de aulas', (
    tester,
  ) async {
    await abrir(
      tester,
      AcessoScreen(servicos: servicosFalsos(), aulas: AulaServiceMemoria()),
    );
    await entrar(tester, 'ana@email.com');
    await tocar(tester, find.text('Buscar instrutores'));

    expect(find.text('4 INSTRUTORES ENCONTRADOS'), findsOneWidget);
    expect(find.text('Carlos Eduardo'), findsOneWidget);
    await tocar(tester, find.text('Carregar mais'));
    expect(find.text('Daniela Reis'), findsOneWidget);

    await tester.tap(find.text('Categoria A'));
    await tester.pumpAndSettle();
    expect(find.text('Carlos Eduardo'), findsNothing);
    expect(find.text('1 INSTRUTOR ENCONTRADO'), findsOneWidget);

    await tester.tap(find.text('Todas'));
    await tester.pumpAndSettle();
    // Instrutor que o módulo de aulas (dados locais) não conhece.
    await tocar(tester, find.text('Carregar mais'));
    await tester.tap(find.text('Bruno Lima'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ainda não está disponível'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Carlos Eduardo'));
    await tester.pumpAndSettle();
    expect(find.text('GO-10'), findsOneWidget);
    await tester.tap(find.text('Ver agenda e solicitar aula'));
    await tester.pumpAndSettle();
    expect(find.byType(AgendaInstrutorScreen), findsOneWidget);
  });

  testWidgets('candidatura com PDF e acompanhamento do status', (tester) async {
    final service = FakeCandidaturas();
    var escolhas = 0;
    await abrir(
      tester,
      CandidaturaScreen(
        service: service,
        usuario: aluna,
        escolherDocumento: () async {
          escolhas++;
          return escolhas == 1
              ? const DocumentoAnexo(nome: 'foto.png', bytes: [1])
              : DocumentoAnexo(
                  nome: 'documentos.pdf',
                  bytes: utf8.encode('%PDF'),
                );
        },
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Enviar candidatura'));
    await tester.pumpAndSettle();
    expect(find.text('Escolha a categoria.'), findsOneWidget);

    await escolherCategoria(tester, 'B');
    await tocar(tester, find.text('Anexar documentação (PDF)'));
    expect(find.text('A documentação precisa estar em PDF.'), findsOneWidget);
    await tocar(tester, find.text('Anexar documentação (PDF)'));
    expect(find.text('documentos.pdf'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Enviar candidatura'));
    await tester.pumpAndSettle();

    expect(service.ultimoDocumento?.nome, 'documentos.pdf');
    expect(find.textContaining('Candidatura enviada'), findsOneWidget);
    expect(find.text('Pendente'), findsOneWidget);
    expect(find.textContaining('Aguarde a análise'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Enviar candidatura'),
      findsNothing,
    );
  });

  testWidgets('admin analisa, reprova com justificativa e abre o documento', (
    tester,
  ) async {
    final service = FakeCandidaturas([
      candidatura(1),
      candidatura(2, nome: 'Bruno Lima', status: StatusCandidatura.aprovada),
    ]);
    final abertos = <Uri>[];
    await abrir(
      tester,
      ValidacaoCandidaturasScreen(
        service: service,
        abrirEndereco: (endereco) async {
          abertos.add(endereco);
          return true;
        },
      ),
    );

    expect(find.text('Ana Souza'), findsOneWidget);
    expect(
      find.text('Bruno Lima'),
      findsNothing,
    ); // aprovada: fora de "Abertas"

    await tester.tap(find.text('Ana Souza'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir documentação'));
    await tester.pumpAndSettle();
    expect(abertos.single.path, endsWith('/doc-1.pdf'));

    await tester.tap(find.text('Colocar em análise'));
    await tester.pumpAndSettle();
    expect(find.text('Em análise'), findsWidgets);
    expect(find.text('Colocar em análise'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Reprovar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Reprovar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe a justificativa da reprovação.'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Justificativa'),
      'Documento ilegível',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Reprovar'));
    await tester.pumpAndSettle();

    expect(find.text('Candidatura reprovada.'), findsOneWidget);
    expect(find.text('Documento ilegível'), findsOneWidget);
    expect(find.text('Esta candidatura já foi decidida.'), findsOneWidget);
    expect(service.lista.first.status, StatusCandidatura.reprovada);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma candidatura neste filtro.'), findsOneWidget);
  });

  testWidgets('admin aprova candidatura pelo menu', (tester) async {
    final service = FakeCandidaturas([candidatura(1)]);
    await abrir(
      tester,
      AcessoScreen(
        servicos: servicosFalsos(candidaturas: service),
        aulas: AulaServiceMemoria(),
      ),
    );
    await entrar(tester, 'admin@email.com');
    expect(find.text('Olá, Administração'), findsOneWidget);
    expect(find.text('Banco de questões'), findsOneWidget);

    await tocar(tester, find.text('Validar candidaturas'));
    await tester.tap(find.text('Ana Souza'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Aprovar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Aprovar').last);
    await tester.pumpAndSettle();

    expect(find.text('Candidatura aprovada.'), findsOneWidget);
    expect(service.lista.single.status, StatusCandidatura.aprovada);
  });

  testWidgets('telas do Dev 1 cabem em celular estreito com texto ampliado', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final servicos = servicosFalsos();
    final telas = <Widget>[
      AcessoScreen(servicos: servicos, aulas: AulaServiceMemoria()),
      PerfilScreen(
        service: FakePerfil()..usuario = aluna,
        usuario: aluna,
        perfil: PerfilUsuario.aluno,
      ),
      PerfilScreen(
        service: FakePerfil(),
        usuario: instrutor,
        perfil: PerfilUsuario.instrutor,
      ),
      BuscaInstrutoresScreen(service: FakeBusca()),
      AlunosVinculadosScreen(service: FakeAlunosVinculados(), instrutorId: 10),
      CandidaturaScreen(
        service: FakeCandidaturas([
          candidatura(
            1,
            status: StatusCandidatura.reprovada,
            motivo: 'Ilegível',
          ),
        ]),
        usuario: aluna,
      ),
      ValidacaoCandidaturasScreen(service: FakeCandidaturas([candidatura(1)])),
    ];
    for (final tela in telas) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTema.claro,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(1.3),
            ),
            child: tela,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${tela.runtimeType}');
    }
  });
}
