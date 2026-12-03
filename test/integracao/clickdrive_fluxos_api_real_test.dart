import 'dart:convert';

import 'package:clickdrive_front/features/academico/services/academico_servicos.dart';
import 'package:clickdrive_front/features/academico/services/api/cliente_api.dart';
import 'package:clickdrive_front/features/aulas/models/aula.dart';
import 'package:clickdrive_front/features/aulas/models/disponibilidade.dart';
import 'package:clickdrive_front/features/aulas/services/api/aula_service_api.dart';
import 'package:clickdrive_front/features/aulas/services/regra_aula_exception.dart';
import 'package:clickdrive_front/features/usuario/models/candidatura.dart';
import 'package:clickdrive_front/features/usuario/models/usuario.dart';
import 'package:clickdrive_front/features/usuario/services/usuario_servicos.dart';
import 'package:clickdrive_front/features/usuario/services/usuario_services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fluxos de negócio entre os três módulos contra a clickDriveAPI real.
///
/// Fica desligado na suíte normal. Para rodar, suba a API com um banco
/// isolado (por exemplo, H2 em memória) e informe o endereço:
///
/// ```bash
/// flutter test test/integracao/clickdrive_fluxos_api_real_test.dart \
///   --dart-define=API_INTEGRACAO_URL=http://localhost:8081
/// ```
///
/// Usa os mesmos serviços do aplicativo (Dev 1, Dev 2 e Dev 3), com contas e
/// e-mails únicos. A conclusão da aula exige que o horário de início já
/// tenha passado, então o teste marca uma aula para daqui a ~1 minuto e
/// espera esse horário (até 3 minutos).
const _url = String.fromEnvironment('API_INTEGRACAO_URL');

void main() {
  final marca = DateTime.now().millisecondsSinceEpoch;

  NovoCadastro cadastro(String nome, String email) => NovoCadastro(
    nome: nome,
    email: email,
    senha: 'segredo1',
    telefone: '(62) 99999-0000',
    cpf: '529.982.247-25',
    cidade: 'Goiânia',
    categoriaPretendida: 'B',
    dataNascimento: DateTime(2000, 5, 10),
  );

  DateTime dia(DateTime data) => DateTime(data.year, data.month, data.day);

  test(
    'fluxos A (aluno), B (instrutor), C (admin), D (simulado) e E (persistência)',
    () async {
      final usuarios = UsuarioServicos.api(baseUrl: _url);
      final academico = AcademicoServicos.api(baseUrl: _url);
      final aulas = AulaServiceApi(ClienteApiAcademico(baseUrl: _url));
      final auth = usuarios.autenticacao;

      // ---------------------------------------------------- Fluxo B (início)
      // Cadastro → login → candidatura com PDF.
      final emailInstrutor = 'instrutor.fluxo$marca@teste.com';
      final candidato = await auth.cadastrar(
        cadastro('Instrutor Fluxo $marca', emailInstrutor),
      );
      final candidatoLogado = await auth.entrar(
        email: emailInstrutor,
        senha: 'segredo1',
      );
      expect(candidatoLogado.tem(PerfilUsuario.instrutor), isFalse);
      final candidatura = await usuarios.candidaturas.enviar(
        usuario: candidatoLogado,
        categoriaPretendida: 'B',
        documento: DocumentoAnexo(
          nome: 'cnh.pdf',
          bytes: utf8.encode('%PDF-1.4 fluxo $marca'),
        ),
      );
      expect(candidatura.status, StatusCandidatura.pendente);

      // ------------------------------------------------------------ Fluxo C
      // Validação administrativa (RF16). A API não exige login de admin.
      await usuarios.candidaturas.colocarEmAnalise(candidatura.id);
      final aprovada = await usuarios.candidaturas.aprovar(candidatura.id);
      expect(aprovada.status, StatusCandidatura.aprovada);

      // ---------------------------------------------------- Fluxo B (resto)
      final instrutor = await auth.entrar(
        email: emailInstrutor,
        senha: 'segredo1',
      );
      expect(instrutor.id, candidato.id);
      expect(instrutor.tem(PerfilUsuario.instrutor), isTrue);
      await usuarios.perfil.atualizarProfissional(
        instrutor.id,
        credenciamentoDetran: 'GO-F$marca',
        categoria: 'B',
        valorHora: 90,
      );
      final sessaoInstrutor = SessaoAulas(
        perfil: PerfilAulas.instrutor,
        usuarioId: instrutor.id,
      );

      // Disponibilidades (RF12): daqui a 3 e 4 dias, das 08h às 12h.
      final agora = DateTime.now();
      final emTresDias = dia(agora.add(const Duration(days: 3)));
      final emQuatroDias = dia(agora.add(const Duration(days: 4)));
      for (final data in [emTresDias, emQuatroDias]) {
        await aulas.salvarDisponibilidade(
          sessaoInstrutor,
          Disponibilidade(
            id: 0,
            instrutorId: instrutor.id,
            diasSemana: data.weekday,
            horario: 8 * 60,
            horaFim: 12 * 60,
          ),
        );
      }
      // Janela de hoje começando daqui a ~1 minuto, para a aula concluída.
      final inicioHoje = DateTime(
        agora.year,
        agora.month,
        agora.day,
        agora.hour,
        agora.minute,
      ).add(const Duration(minutes: 2));
      final minutoHoje = inicioHoje.hour * 60 + inicioHoje.minute;
      final cabeHoje =
          dia(inicioHoje) == dia(agora) && minutoHoje + 60 < 24 * 60;
      if (cabeHoje) {
        await aulas.salvarDisponibilidade(
          sessaoInstrutor,
          Disponibilidade(
            id: 0,
            instrutorId: instrutor.id,
            diasSemana: agora.weekday,
            horario: minutoHoje,
            horaFim: minutoHoje + 60,
          ),
        );
      }
      final disponibilidades = await aulas.listarDisponibilidades(instrutor.id);
      expect(disponibilidades.length, cabeHoje ? 3 : 2);
      // Sobreposição é recusada antes de chegar à API.
      await expectLater(
        aulas.salvarDisponibilidade(
          sessaoInstrutor,
          Disponibilidade(
            id: 0,
            instrutorId: instrutor.id,
            diasSemana: emTresDias.weekday,
            horario: 9 * 60,
            horaFim: 10 * 60,
          ),
        ),
        throwsA(isA<RegraAulaException>()),
      );

      // ------------------------------------------------------------ Fluxo A
      final emailAluno = 'aluno.fluxo$marca@teste.com';
      final cadastroAluno = await auth.cadastrar(
        cadastro('Aluna Fluxo $marca', emailAluno),
      );
      final aluno = await auth.entrar(email: emailAluno, senha: 'segredo1');
      expect(aluno.id, cadastroAluno.id);
      expect((await usuarios.perfil.buscarAluno(aluno.id)).cidade, 'Goiânia');
      final sessaoAluno = SessaoAulas(
        perfil: PerfilAulas.aluno,
        usuarioId: aluno.id,
      );

      // Busca (Dev 1) → o id encontrado abre a agenda (Dev 2).
      final busca = await usuarios.buscaInstrutores.buscar(
        categoria: 'B',
        nome: 'Instrutor Fluxo $marca',
      );
      final encontrado = busca.itens.singleWhere((i) => i.id == instrutor.id);
      final agenda = await aulas.instrutor(encontrado.id);
      expect(agenda.nome, 'Instrutor Fluxo $marca');
      expect(agenda.categoria, 'B');
      final livres = await aulas.horariosLivres(
        encontrado.id,
        emTresDias,
        sessaoAluno,
      );
      expect(livres.map((h) => h.hour), [8, 9, 10, 11]);

      // RF07 → RF13 recusa → aluno vê CANCELADA e o horário volta.
      final recusada = await aulas.solicitar(
        sessao: sessaoAluno,
        instrutorId: encontrado.id,
        inicio: emTresDias.add(const Duration(hours: 8)),
        categoriaVeiculo: agenda.categoria,
      );
      expect(recusada.status, StatusAula.solicitada);
      expect(
        (await aulas.horariosLivres(
          encontrado.id,
          emTresDias,
          sessaoAluno,
        )).map((h) => h.hour),
        [9, 10, 11],
      );
      final pendentes = await aulas.listarAulas(sessaoInstrutor);
      expect(pendentes.single.id, recusada.id);
      expect(pendentes.single.alunoNome, 'Aluna Fluxo $marca');
      await aulas.responder(recusada.id, sessaoInstrutor, aceitar: false);
      expect(
        (await aulas.buscarAula(recusada.id, sessaoAluno)).status,
        StatusAula.cancelada,
      );
      expect(
        (await aulas.listarAulas(sessaoAluno))
            .singleWhere((a) => a.id == recusada.id)
            .status,
        StatusAula.cancelada,
      );
      expect(
        (await aulas.horariosLivres(
          encontrado.id,
          emTresDias,
          sessaoAluno,
        )).map((h) => h.hour),
        [8, 9, 10, 11],
      );

      // RF19 - cancelamento pelo aluno com antecedência.
      final cancelada = await aulas.solicitar(
        sessao: sessaoAluno,
        instrutorId: encontrado.id,
        inicio: emTresDias.add(const Duration(hours: 9)),
        categoriaVeiculo: 'B',
      );
      await aulas.cancelar(cancelada.id, sessaoAluno);
      expect(
        (await aulas.buscarAula(cancelada.id, sessaoAluno)).status,
        StatusAula.cancelada,
      );

      // RF12 - intervalo com aula ativa fica protegido.
      final protegida = await aulas.solicitar(
        sessao: sessaoAluno,
        instrutorId: encontrado.id,
        inicio: emQuatroDias.add(const Duration(hours: 10)),
        categoriaVeiculo: 'B',
      );
      final janelaQuatro = (await aulas.listarDisponibilidades(instrutor.id))
          .singleWhere((d) => d.diasSemana == emQuatroDias.weekday);
      await expectLater(
        aulas.removerDisponibilidade(janelaQuatro.id, sessaoInstrutor),
        throwsA(isA<RegraAulaException>()),
      );
      await aulas.responder(protegida.id, sessaoInstrutor, aceitar: false);
      await aulas.removerDisponibilidade(janelaQuatro.id, sessaoInstrutor);
      expect(
        (await aulas.listarDisponibilidades(instrutor.id))
            .where((d) => d.id == janelaQuatro.id),
        isEmpty,
      );

      // Isolamento: o instrutor não abre aula de outro instrutor e o aluno
      // não abre pela rota dele uma aula que não é sua.
      await expectLater(
        aulas.buscarAula(
          recusada.id,
          SessaoAulas(perfil: PerfilAulas.aluno, usuarioId: instrutor.id),
        ),
        throwsA(isA<RegraAulaException>()),
      );

      // RF13 aceite → RF14 vínculo → conclusão → RF09 avaliação (Dev 3).
      if (cabeHoje) {
        // Lê as avaliações antes da conclusão: a API guarda o histórico em
        // cache; o app precisa enxergar a aula concluída mesmo assim.
        expect(
          await academico.avaliacoes.aulasConcluidas(sessaoAluno),
          isEmpty,
        );
        final aulaHoje = await aulas.solicitar(
          sessao: sessaoAluno,
          instrutorId: encontrado.id,
          inicio: inicioHoje,
          categoriaVeiculo: 'B',
        );
        await aulas.responder(aulaHoje.id, sessaoInstrutor, aceitar: true);
        expect(
          (await aulas.listarAulas(sessaoAluno))
              .singleWhere((a) => a.id == aulaHoje.id)
              .status,
          StatusAula.confirmada,
        );
        final vinculados = await usuarios.alunosVinculados.listar(instrutor.id);
        expect(vinculados.map((a) => a.id), contains(aluno.id));

        final antes = await aulas.buscarAula(aulaHoje.id, sessaoInstrutor);
        expect(aulas.impedimentoConclusao(antes), isNotNull);
        while (DateTime.now().isBefore(
          inicioHoje.add(const Duration(seconds: 2)),
        )) {
          await Future<void>.delayed(const Duration(seconds: 5));
        }
        await aulas.concluir(aulaHoje.id, sessaoInstrutor);
        expect(
          (await aulas.buscarAula(aulaHoje.id, sessaoAluno)).status,
          StatusAula.concluida,
        );

        final avaliaveis = await academico.avaliacoes.aulasConcluidas(
          sessaoAluno,
        );
        expect(avaliaveis.single.aula.id, aulaHoje.id);
        expect(avaliaveis.single.avaliada, isFalse);
        await academico.avaliacoes.avaliar(
          sessao: sessaoAluno,
          aulaId: aulaHoje.id,
          nota: 5,
          comentario: 'Aula excelente $marca',
        );
        final recebidas = await academico.avaliacoes.aulasConcluidas(
          sessaoInstrutor,
        );
        expect(recebidas.single.avaliacao!.nota, 5);
        expect(recebidas.single.aula.alunoNome, 'Aluna Fluxo $marca');
        await expectLater(
          academico.avaliacoes.avaliar(
            sessao: sessaoAluno,
            aulaId: aulaHoje.id,
            nota: 4,
          ),
          throwsA(isA<ErroApi>()),
        );
      } else {
        markTestSkipped(
          'Sem janela de 1 hora até a meia-noite: conclusão e avaliação '
          'não exercitadas nesta execução.',
        );
      }

      // ---------------------------------------------- Fluxo C (questões) e D
      final questao = await academico.questoes.salvar(
        enunciado: 'Fluxo $marca: qual a cor do semáforo para parar?',
        categoria: 'Legislação',
        opcoes: ['Vermelho', 'Verde', 'Amarelo', 'Azul'],
        indiceCorreta: 0,
      );
      expect(
        (await academico.questoes.listar()).map((q) => q.id),
        contains(questao.id),
      );
      final simulado = await academico.simulados.gerar(aluno.id);
      expect(simulado.questoes, isNotEmpty);
      final respostas = {
        for (final q in simulado.questoes)
          q.id: (q.opcoes.where((o) => o.correta).firstOrNull ?? q.opcoes.first)
              .id,
      };
      final resultado = await academico.simulados.finalizar(
        simulado.id,
        aluno.id,
        respostas,
      );
      expect(resultado.finalizado, isTrue);
      expect(resultado.pontuacao, isNotNull);
      final historico = await academico.simulados.historico(aluno.id);
      expect(historico.map((s) => s.id), contains(simulado.id));
      final temporaria = await academico.questoes.salvar(
        enunciado: 'Fluxo $marca: questão temporária',
        categoria: 'Legislação',
        opcoes: ['A', 'B', 'C', 'D'],
        indiceCorreta: 1,
      );
      await academico.questoes.remover(temporaria.id);
      expect(
        (await academico.questoes.listar()).map((q) => q.id),
        isNot(contains(temporaria.id)),
      );

      // ------------------------------------------------------------ Fluxo E
      // Novas instâncias dos serviços (sem estado em memória) leem o que foi
      // gravado no backend.
      final outraSessao = AulaServiceApi(ClienteApiAcademico(baseUrl: _url));
      final relidas = await outraSessao.listarAulas(sessaoAluno);
      expect(
        relidas.map((a) => a.id),
        containsAll([recusada.id, cancelada.id, protegida.id]),
      );
      expect(
        (await outraSessao.listarDisponibilidades(instrutor.id)).length,
        cabeHoje ? 2 : 1,
      );
      final relogado = await UsuarioServicos.api(baseUrl: _url).autenticacao
          .entrar(email: emailInstrutor, senha: 'segredo1');
      expect(relogado.tem(PerfilUsuario.instrutor), isTrue);
      final simuladosRelidos = await AcademicoServicos.api(baseUrl: _url)
          .simulados
          .historico(aluno.id);
      expect(simuladosRelidos.map((s) => s.id), contains(simulado.id));
    },
    skip: _url.isEmpty
        ? 'Defina API_INTEGRACAO_URL para rodar contra a API real.'
        : false,
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
