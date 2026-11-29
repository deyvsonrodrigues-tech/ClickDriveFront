import 'dart:math';

import 'package:clickdrive_front/features/academico/models/questao.dart';
import 'package:clickdrive_front/features/academico/services/avaliacao_service_local.dart';
import 'package:clickdrive_front/features/academico/services/questao_service_local.dart';
import 'package:clickdrive_front/features/academico/services/regra_academica_exception.dart';
import 'package:clickdrive_front/features/academico/services/simulado_service_local.dart';
import 'package:clickdrive_front/features/aulas/data/aulas_ficticias.dart';
import 'package:clickdrive_front/features/aulas/models/aula.dart';
import 'package:clickdrive_front/features/aulas/services/aula_service_local.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final erroDeRegra = isA<RegraAcademicaException>();

  group('QuestaoServiceLocal (RF18)', () {
    late QuestaoServiceLocal service;
    setUp(() => service = QuestaoServiceLocal());

    test('banco inicial tem questões válidas com uma correta cada', () {
      final questoes = service.listar();
      expect(questoes.length, greaterThanOrEqualTo(5));
      for (final questao in questoes) {
        expect(questao.opcoes.where((o) => o.correta), hasLength(1));
        expect(questao.opcoes.length, inInclusiveRange(4, 5));
        expect(categoriasQuestao, contains(questao.categoria));
      }
    });

    test('cria, edita e remove questão', () {
      final nova = service.salvar(
        enunciado: '  Qual a cor do semáforo para parar? ',
        categoria: 'Legislação',
        opcoes: ['Verde', 'Amarelo', 'Vermelho', 'Azul', 'Branco'],
        indiceCorreta: 2,
      );
      expect(nova.id, 13);
      expect(nova.enunciado, 'Qual a cor do semáforo para parar?');
      expect(nova.opcaoCorreta.texto, 'Vermelho');

      final editada = service.salvar(
        id: nova.id,
        enunciado: 'Sinal vermelho significa:',
        categoria: 'Legislação',
        opcoes: ['Siga', 'Atenção', 'Pare', 'Acelere'],
        indiceCorreta: 2,
      );
      expect(service.buscar(nova.id).opcoes, hasLength(4));
      expect(editada.enunciado, 'Sinal vermelho significa:');

      service.remover(nova.id);
      expect(() => service.buscar(nova.id), throwsA(erroDeRegra));
    });

    test('valida enunciado, categoria, opções e correta', () {
      Questao salvar({
        String enunciado = 'Pergunta',
        String categoria = 'Legislação',
        List<String> opcoes = const ['A', 'B', 'C', 'D'],
        int correta = 0,
      }) => service.salvar(
        enunciado: enunciado,
        categoria: categoria,
        opcoes: opcoes,
        indiceCorreta: correta,
      );

      expect(() => salvar(enunciado: ' '), throwsA(erroDeRegra));
      expect(() => salvar(categoria: 'Culinária'), throwsA(erroDeRegra));
      expect(() => salvar(opcoes: ['A', 'B', 'C']), throwsA(erroDeRegra));
      expect(
        () => salvar(opcoes: ['A', 'B', 'C', 'D', 'E', 'F']),
        throwsA(erroDeRegra),
      );
      expect(() => salvar(opcoes: ['A', 'B', ' ', 'D']), throwsA(erroDeRegra));
      expect(() => salvar(opcoes: ['A', 'B', 'A', 'D']), throwsA(erroDeRegra));
      expect(() => salvar(correta: -1), throwsA(erroDeRegra));
      expect(() => salvar(correta: 4), throwsA(erroDeRegra));
    });
  });

  group('SimuladoServiceLocal (RF10/RF11)', () {
    late QuestaoServiceLocal questoes;
    late SimuladoServiceLocal service;
    final agora = DateTime(2026, 11, 30, 10);

    setUp(() {
      questoes = QuestaoServiceLocal();
      service = SimuladoServiceLocal(
        questoes: questoes,
        sorteio: Random(1),
        relogio: () => agora,
      );
    });

    Map<int, int> respostas(List<Questao> lista, {required int acertos}) => {
      for (var i = 0; i < lista.length; i++)
        lista[i].id: i < acertos
            ? lista[i].opcaoCorreta.id
            : lista[i].opcoes.firstWhere((o) => !o.correta).id,
    };

    test('sorteia 5 questões distintas sem resultado', () {
      final simulado = service.gerar(1);
      expect(simulado.questoes, hasLength(5));
      expect(simulado.questoes.map((q) => q.id).toSet(), hasLength(5));
      expect(simulado.finalizado, isFalse);
      expect(service.historico(1), isEmpty);
    });

    test('aprova com 4 acertos e reprova com 3', () {
      final aprovado = service.gerar(1);
      final resultado = service.finalizar(
        aprovado.id,
        1,
        respostas(aprovado.questoes, acertos: 4),
      );
      expect(resultado.pontuacao, 4);
      expect(resultado.aprovado, isTrue);
      expect(resultado.dataRealizacao, agora);

      final reprovado = service.gerar(1);
      final outro = service.finalizar(
        reprovado.id,
        1,
        respostas(reprovado.questoes, acertos: 3),
      );
      expect(outro.aprovado, isFalse);
      expect(service.historico(1), hasLength(2));
    });

    test(
      'exige todas as respostas, não finaliza duas vezes e isola alunos',
      () {
        final simulado = service.gerar(1);
        final parciais = respostas(simulado.questoes, acertos: 5)
          ..remove(simulado.questoes.first.id);
        expect(
          () => service.finalizar(simulado.id, 1, parciais),
          throwsA(erroDeRegra),
        );
        expect(
          () => service.finalizar(
            simulado.id,
            2,
            respostas(simulado.questoes, acertos: 5),
          ),
          throwsA(erroDeRegra),
        );

        service.finalizar(
          simulado.id,
          1,
          respostas(simulado.questoes, acertos: 5),
        );
        expect(
          () => service.finalizar(
            simulado.id,
            1,
            respostas(simulado.questoes, acertos: 5),
          ),
          throwsA(erroDeRegra),
        );
        expect(service.historico(2), isEmpty);
      },
    );

    test('edição no banco não altera simulado em andamento', () {
      final simulado = service.gerar(1);
      final questao = simulado.questoes.first;
      questoes.salvar(
        id: questao.id,
        enunciado: 'Enunciado alterado',
        categoria: questao.categoria,
        opcoes: ['1', '2', '3', '4'],
        indiceCorreta: 0,
      );
      expect(simulado.questoes.first.enunciado, questao.enunciado);
    });

    test('recusa gerar com menos de 5 questões no banco', () {
      for (final questao in questoes.listar().skip(4)) {
        questoes.remover(questao.id);
      }
      expect(() => service.gerar(1), throwsA(erroDeRegra));
    });
  });

  group('AvaliacaoServiceLocal (RF09)', () {
    // Aula 3 (aluno 1, instrutor 10) é a concluída dos dados fictícios.
    late AulaServiceLocal aulas;
    late AvaliacaoServiceLocal service;
    const aluno = AulasFicticias.aluno;
    const instrutor = AulasFicticias.instrutor;

    setUp(() {
      aulas = AulaServiceLocal(relogio: () => DateTime(2026, 11, 30, 7));
      service = AvaliacaoServiceLocal(aulas: aulas);
    });

    test('aluno avalia aula concluída e instrutor vê a média', () {
      expect(service.aulasConcluidas(aluno).single.aula.id, 3);
      expect(service.mediaDoInstrutor(instrutor), isNull);

      final avaliacao = service.avaliar(
        sessao: aluno,
        aulaId: 3,
        nota: 4,
        comentario: '  Muito paciente ',
      );

      expect(avaliacao.comentario, 'Muito paciente');
      expect(service.aulasConcluidas(aluno).single.avaliada, isTrue);
      expect(service.mediaDoInstrutor(instrutor), 4);
    });

    test('aplica as regras da avaliação', () {
      expect(
        () => service.avaliar(sessao: aluno, aulaId: 3, nota: 0),
        throwsA(erroDeRegra),
      );
      expect(
        () => service.avaliar(sessao: aluno, aulaId: 3, nota: 6),
        throwsA(erroDeRegra),
      );
      expect(
        () => service.avaliar(
          sessao: aluno,
          aulaId: 3,
          nota: 5,
          comentario: 'x' * 501,
        ),
        throwsA(erroDeRegra),
      );
      // Aula 1 ainda está solicitada; aula 6 é de outro aluno.
      expect(
        () => service.avaliar(sessao: aluno, aulaId: 1, nota: 5),
        throwsA(erroDeRegra),
      );
      expect(
        () => service.avaliar(sessao: aluno, aulaId: 6, nota: 5),
        throwsA(erroDeRegra),
      );
      expect(
        () => service.avaliar(sessao: instrutor, aulaId: 3, nota: 5),
        throwsA(erroDeRegra),
      );

      service.avaliar(sessao: aluno, aulaId: 3, nota: 5);
      expect(
        () => service.avaliar(sessao: aluno, aulaId: 3, nota: 4),
        throwsA(erroDeRegra),
      );
    });

    test('aula cancelada não aparece para avaliação', () {
      const outro = SessaoAulas(perfil: PerfilAulas.aluno, usuarioId: 2);
      expect(service.aulasConcluidas(outro), isEmpty);
    });
  });
}
