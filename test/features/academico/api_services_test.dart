import 'dart:convert';

import 'package:clickdrive_front/features/academico/services/api/avaliacao_service_api.dart';
import 'package:clickdrive_front/features/academico/services/api/cliente_api.dart';
import 'package:clickdrive_front/features/academico/services/api/dica_service_api.dart';
import 'package:clickdrive_front/features/academico/services/api/questao_service_api.dart';
import 'package:clickdrive_front/features/academico/services/api/simulado_service_api.dart';
import 'package:clickdrive_front/features/academico/services/regra_academica_exception.dart';
import 'package:clickdrive_front/features/aulas/models/aula.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Requisição registrada pelo servidor simulado.
class Pedido {
  Pedido(this.metodo, this.url, this.corpo);

  final String metodo;
  final Uri url;
  final dynamic corpo;

  String get caminho => url.path;
}

http.Response json(Object corpo, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(corpo)),
  status,
  headers: {'content-type': 'application/json'},
);

http.Response texto(String corpo, int status) =>
    http.Response.bytes(utf8.encode(corpo), status);

/// Cliente apontando para um servidor simulado que responde com [rotas].
(ClienteApiAcademico, List<Pedido>) cliente(
  http.Response Function(Pedido pedido) rotas,
) {
  final pedidos = <Pedido>[];
  final api = ClienteApiAcademico(
    baseUrl: 'http://api',
    client: MockClient((request) async {
      final pedido = Pedido(
        request.method,
        request.url,
        request.body.isEmpty ? null : jsonDecode(request.body),
      );
      pedidos.add(pedido);
      return rotas(pedido);
    }),
  );
  return (api, pedidos);
}

Map<String, dynamic> questaoJson(int id, {String categoria = 'Legislação'}) => {
  'id': id,
  'enunciado': 'Questão $id',
  'categoria': categoria,
  'opcoes': [
    for (var i = 1; i <= 4; i++)
      {
        'id': id * 10 + i,
        'texto': 'Opção $i',
        'correta': i == 2,
        'questaoId': id,
      },
  ],
};

void main() {
  final erroApi = isA<ErroApi>();

  group('ClienteApiAcademico', () {
    test('decodifica JSON em UTF-8', () async {
      final (api, pedidos) = cliente((_) => json({'nome': 'Legislação'}));
      final resposta = await api.get('/x', consulta: {'size': '10'});
      expect(resposta['nome'], 'Legislação');
      expect(pedidos.single.url.toString(), 'http://api/x?size=10');
    });

    test('usa a mensagem do ErrorResponseDTO e os detalhes de validação', () {
      final (api, _) = cliente(
        (p) => p.caminho == '/regra'
            ? json({
                'status': 400,
                'message': 'Instrutor ainda nao esta aprovado',
              }, 400)
            : json({
                'status': 400,
                'message': 'Dados invalidos',
                'details': ['nota: deve ser maior que 0'],
              }, 400),
      );
      expect(
        api.get('/regra'),
        throwsA(
          erroApi
              .having(
                (e) => e.mensagem,
                'mensagem',
                'Instrutor ainda nao esta aprovado',
              )
              .having((e) => e.statusCode, 'status', 400),
        ),
      );
      expect(
        api.get('/validacao'),
        throwsA(
          erroApi.having(
            (e) => e.mensagem,
            'mensagem',
            'nota: deve ser maior que 0',
          ),
        ),
      );
    });

    test('aceita mensagem em texto puro (avaliações e simulados)', () {
      final (api, _) = cliente(
        (_) => texto(
          'Esta aula já foi avaliada e não pode receber outra avaliação.',
          400,
        ),
      );
      expect(
        api.post('/avaliacoes', {}),
        throwsA(
          erroApi.having(
            (e) => e.mensagem,
            'mensagem',
            contains('já foi avaliada'),
          ),
        ),
      );
    });

    test('esconde detalhes técnicos de erro 500 e trata 404', () {
      final (api, _) = cliente(
        (p) => p.caminho == '/quebrou'
            ? json({
                'status': 500,
                'error': 'Internal Server Error',
                'message': 'NullPointerException',
              }, 500)
            : texto('', 404),
      );
      expect(
        api.get('/quebrou'),
        throwsA(
          erroApi.having(
            (e) => e.mensagem,
            'mensagem',
            contains('erro interno (500)'),
          ),
        ),
      );
      expect(
        api.get('/sumiu'),
        throwsA(
          erroApi.having(
            (e) => e.mensagem,
            'mensagem',
            'Registro não encontrado na API.',
          ),
        ),
      );
    });

    test(
      'falha de conexão vira mensagem amigável e é uma RegraAcademicaException',
      () {
        final api = ClienteApiAcademico(
          baseUrl: 'http://api',
          client: MockClient(
            (_) async => throw http.ClientException('recusado'),
          ),
        );
        expect(
          api.get('/dicas'),
          throwsA(
            isA<RegraAcademicaException>().having(
              (e) => e.mensagem,
              'mensagem',
              contains(
                'Não foi possível conectar à API do ClickDrive em http://api',
              ),
            ),
          ),
        );
      },
    );

    test('itensDaResposta lê lista, página do Spring e coleção HAL', () {
      expect(
        itensDaResposta([
          {'id': 1},
        ]),
        hasLength(1),
      );
      expect(
        itensDaResposta({
          'content': [
            {'id': 1},
            {'id': 2},
          ],
        }),
        hasLength(2),
      );
      expect(
        itensDaResposta({
          '_embedded': {
            'aulaAlunoResponseDTOList': [
              {'id': 1},
            ],
          },
          'page': {'size': 10},
        }),
        hasLength(1),
      );
      expect(
        itensDaResposta({
          'page': {'totalElements': 0},
        }),
        isEmpty,
      );
      expect(itensDaResposta(null), isEmpty);
    });
  });

  group('DicaServiceApi', () {
    test('lista categorias e dicas, mais recentes primeiro', () async {
      final (api, pedidos) = cliente((p) {
        if (p.caminho == '/dicas/categorias') {
          return json([
            {'id': 1, 'nome': 'Direção defensiva'},
          ]);
        }
        return json([
          {
            'id': 1,
            'titulo': 'Antiga',
            'conteudo': 'a',
            'dataPublicacao': '2026-10-01T08:00:00',
            'categoriaDicaId': 1,
            'categoriaDicaNome': 'Direção defensiva',
          },
          {
            'id': 2,
            'titulo': 'Sem data',
            'conteudo': 'b',
            'dataPublicacao': null,
            'categoriaDicaId': 1,
            'categoriaDicaNome': 'Direção defensiva',
          },
          {
            'id': 3,
            'titulo': 'Nova',
            'conteudo': 'c',
            'dataPublicacao': '2026-11-20T08:00:00.123456',
            'categoriaDicaId': 1,
            'categoriaDicaNome': 'Direção defensiva',
          },
        ]);
      });
      final service = DicaServiceApi(api);

      expect(
        (await service.listarCategorias()).single.nome,
        'Direção defensiva',
      );
      final dicas = await service.listarDicas(categoriaId: 1);
      expect(dicas.map((d) => d.titulo), ['Nova', 'Antiga', 'Sem data']);
      expect(pedidos.last.caminho, '/dicas/categoria/1');

      await service.listarDicas();
      expect(pedidos.last.caminho, '/dicas');
    });
  });

  group('QuestaoServiceApi', () {
    test('lista ordenado por id', () async {
      final (api, _) = cliente((_) => json([questaoJson(3), questaoJson(1)]));
      final questoes = await QuestaoServiceApi(api).listar();
      expect(questoes.map((q) => q.id), [1, 3]);
      expect(questoes.first.opcaoCorreta.texto, 'Opção 2');
    });

    test(
      'cria com POST e edita com PUT no formato do QuestaoRequestDTO',
      () async {
        final (api, pedidos) = cliente(
          (p) => json(
            questaoJson(p.metodo == 'POST' ? 13 : 7),
            p.metodo == 'POST' ? 201 : 200,
          ),
        );
        final service = QuestaoServiceApi(api);

        final nova = await service.salvar(
          enunciado: '  Sinal vermelho significa: ',
          categoria: 'Legislação',
          opcoes: [' Siga', 'Atenção', 'Pare', 'Acelere'],
          indiceCorreta: 2,
        );
        expect(nova.id, 13);
        expect(pedidos.last.metodo, 'POST');
        expect(pedidos.last.caminho, '/questoes');
        expect(pedidos.last.corpo, {
          'enunciado': 'Sinal vermelho significa:',
          'categoria': 'Legislação',
          'opcoes': [
            {'texto': 'Siga', 'correta': false},
            {'texto': 'Atenção', 'correta': false},
            {'texto': 'Pare', 'correta': true},
            {'texto': 'Acelere', 'correta': false},
          ],
        });

        await service.salvar(
          id: 7,
          enunciado: 'Outra',
          categoria: 'Sinalização', // categoria que já vem da API
          opcoes: ['A', 'B', 'C', 'D'],
          indiceCorreta: 0,
        );
        expect(pedidos.last.metodo, 'PUT');
        expect(pedidos.last.caminho, '/questoes/7');
      },
    );

    test('valida antes de enviar (a API responde 500 sem mensagem)', () async {
      final (api, pedidos) = cliente((_) => json({}, 500));
      await expectLater(
        QuestaoServiceApi(api).salvar(
          enunciado: 'Pergunta',
          categoria: 'Legislação',
          opcoes: ['A', 'B', 'C', 'D'],
          indiceCorreta: -1,
        ),
        throwsA(
          isA<RegraAcademicaException>().having(
            (e) => e.mensagem,
            'mensagem',
            'Marque exatamente uma opção correta.',
          ),
        ),
      );
      expect(pedidos, isEmpty);
    });

    test('remover explica a recusa quando a questão já foi usada', () async {
      final (api, pedidos) = cliente(
        (p) => texto('', p.caminho.endsWith('/1') ? 204 : 500),
      );
      final service = QuestaoServiceApi(api);
      await service.remover(1);
      expect(pedidos.single.metodo, 'DELETE');
      await expectLater(
        service.remover(2),
        throwsA(
          erroApi.having(
            (e) => e.mensagem,
            'mensagem',
            contains('já foi usada em simulados'),
          ),
        ),
      );
    });
  });

  group('SimuladoServiceApi', () {
    Map<String, dynamic> simuladoJson(
      int id, {
      int alunoId = 1,
      int pontuacao = 0,
      bool aprovado = false,
      String data = '2026-12-01T10:00:00',
    }) => {
      'id': id,
      'dataRealizacao': data,
      'pontuacao': pontuacao,
      'aprovado': aprovado,
      'alunoId': alunoId,
      'questoes': [for (var q = 1; q <= 5; q++) questaoJson(q)],
    };

    test('gera, finaliza e mantém as respostas para a revisão', () async {
      final (api, pedidos) = cliente((p) {
        if (p.caminho == '/simulados/gerar/1') {
          return json(simuladoJson(9), 201);
        }
        if (p.caminho == '/simulados/finalizar') {
          return json(simuladoJson(9, pontuacao: 4, aprovado: true));
        }
        return json([
          simuladoJson(9, pontuacao: 4, aprovado: true),
          simuladoJson(8, data: '2026-11-30T10:00:00'), // abandonado
          simuladoJson(7, pontuacao: 2, data: '2026-11-29T10:00:00'),
          simuladoJson(6, alunoId: 2, pontuacao: 5, aprovado: true),
        ]);
      });
      final service = SimuladoServiceApi(api);

      final simulado = await service.gerar(1);
      expect(simulado.id, 9);
      expect(simulado.finalizado, isFalse);
      expect(simulado.questoes, hasLength(5));

      final respostas = {
        for (final q in simulado.questoes) q.id: q.opcaoCorreta.id,
      };
      final resultado = await service.finalizar(9, 1, respostas);
      expect(pedidos.last.corpo['simuladoId'], 9);
      expect(pedidos.last.corpo['respostas'], hasLength(5));
      expect(pedidos.last.corpo['respostas'].first, {
        'questaoId': 1,
        'opcaoId': 12,
      });
      expect(resultado.pontuacao, 4);
      expect(resultado.aprovado, isTrue);
      expect(resultado.respostas, respostas);

      final historico = await service.historico(1);
      // Do aluno 1, finalizados: o 9 (nesta sessão) e o 7 (tem pontuação).
      expect(historico.map((s) => s.id), [9, 7]);
      expect(historico.first.respostas, respostas);
      expect(historico.last.respostas, isEmpty);
    });

    test('banco vazio na API vira mensagem clara', () async {
      final (api, _) = cliente((_) => texto('', 400));
      await expectLater(
        SimuladoServiceApi(api).gerar(1),
        throwsA(
          erroApi.having(
            (e) => e.mensagem,
            'mensagem',
            contains('ainda não tem questões'),
          ),
        ),
      );
    });
  });

  group('AvaliacaoServiceApi', () {
    const aluno = SessaoAulas(perfil: PerfilAulas.aluno, usuarioId: 1);
    const instrutor = SessaoAulas(perfil: PerfilAulas.instrutor, usuarioId: 10);

    test(
      'aluno: aulas concluídas de /aulas/aluno (sem cache) com as avaliações',
      () async {
        final (api, pedidos) = cliente((p) {
          if (p.caminho == '/aulas/aluno/1') {
            return json({
              'content': [
                {
                  'id': 3,
                  'data': '2026-11-26',
                  'horario': '14:00:00',
                  'categoriaVeiculo': 'B',
                  'alunoId': 1,
                  'instrutorId': 10,
                  'status': 'CONCLUIDA',
                },
                {
                  'id': 4,
                  'data': '2026-11-28',
                  'horario': '09:30:00',
                  'categoriaVeiculo': 'B',
                  'alunoId': 1,
                  'instrutorId': 10,
                  'status': 'CONCLUIDA',
                },
                {
                  'id': 8,
                  'data': '2026-12-05',
                  'horario': '10:00:00',
                  'categoriaVeiculo': 'B',
                  'alunoId': 1,
                  'instrutorId': 10,
                  'status': 'CONFIRMADA',
                },
              ],
              'totalElements': 3,
            });
          }
          if (p.caminho == '/instrutores/10/profissional') {
            return json({
              'instrutorId': 10,
              'nome': 'Carlos Eduardo',
              'valorHora': 95.0,
            });
          }
          return json([
            {'id': 1, 'nota': 5, 'comentario': 'Ótima', 'aulaId': 3},
            {'id': 2, 'nota': 1, 'comentario': '', 'aulaId': 99},
          ]);
        });

        final itens = await AvaliacaoServiceApi(api).aulasConcluidas(aluno);
        expect(pedidos.first.caminho, '/aulas/aluno/1');
        expect(pedidos.first.url.queryParameters, {'size': '200'});
        expect(
          pedidos.where((p) => p.caminho == '/instrutores/10/profissional'),
          hasLength(1),
        );
        expect(itens.map((i) => i.aula.id), [4, 3]); // mais recente primeiro
        expect(itens.first.avaliada, isFalse);
        expect(itens.last.avaliacao!.comentario, 'Ótima');
        expect(itens.last.aula.instrutorNome, 'Carlos Eduardo');
        expect(itens.first.aula.inicio, DateTime(2026, 11, 28, 9, 30));
      },
    );

    test(
      'instrutor: aulas da página do Spring com nome dos alunos em cache',
      () async {
        final (api, pedidos) = cliente((p) {
          if (p.caminho == '/aulas/instrutor/10') {
            return json({
              'content': [
                {
                  'id': 3,
                  'data': '2026-11-26',
                  'horario': '14:00:00',
                  'categoriaVeiculo': 'B',
                  'alunoId': 1,
                  'instrutorId': 10,
                  'status': 'CONCLUIDA',
                },
                {
                  'id': 5,
                  'data': '2026-11-27',
                  'horario': '10:00:00',
                  'categoriaVeiculo': 'B',
                  'alunoId': 1,
                  'instrutorId': 10,
                  'status': 'CONCLUIDA',
                },
                {
                  'id': 6,
                  'data': '2026-12-03',
                  'horario': '10:00:00',
                  'categoriaVeiculo': 'B',
                  'alunoId': 2,
                  'instrutorId': 10,
                  'status': 'CONFIRMADA',
                },
              ],
            });
          }
          if (p.caminho == '/alunos/1') {
            return json({'usuarioId': 1, 'nome': 'Mariana Silva'});
          }
          return json([
            {'id': 1, 'nota': 4, 'comentario': 'Boa', 'aulaId': 3},
          ]);
        });

        final itens = await AvaliacaoServiceApi(api).aulasConcluidas(instrutor);
        expect(itens, hasLength(2));
        expect(itens.every((i) => i.aula.alunoNome == 'Mariana Silva'), isTrue);
        expect(pedidos.where((p) => p.caminho == '/alunos/1'), hasLength(1));
        expect(itens.firstWhere((i) => i.aula.id == 3).avaliacao!.nota, 4);
      },
    );

    test('avalia com POST no formato do AvaliacaoRequestDTO', () async {
      final (api, pedidos) = cliente(
        (p) => json({
          'id': 7,
          'nota': 4,
          'comentario': 'Boa aula',
          'aulaId': 3,
        }, 201),
      );
      final avaliacao = await AvaliacaoServiceApi(
        api,
      ).avaliar(sessao: aluno, aulaId: 3, nota: 4, comentario: '  Boa aula ');
      expect(avaliacao.id, 7);
      expect(pedidos.single.caminho, '/avaliacoes');
      expect(pedidos.single.corpo, {
        'nota': 4,
        'comentario': 'Boa aula',
        'aulaId': 3,
      });
    });

    test('regras locais barram o envio e erros da API chegam à tela', () async {
      final (api, pedidos) = cliente(
        (_) => texto(
          'Esta aula já foi avaliada e não pode receber outra avaliação.',
          400,
        ),
      );
      final service = AvaliacaoServiceApi(api);
      await expectLater(
        service.avaliar(sessao: instrutor, aulaId: 3, nota: 4),
        throwsA(isA<RegraAcademicaException>()),
      );
      await expectLater(
        service.avaliar(sessao: aluno, aulaId: 3, nota: 0),
        throwsA(isA<RegraAcademicaException>()),
      );
      expect(pedidos, isEmpty);

      await expectLater(
        service.avaliar(sessao: aluno, aulaId: 3, nota: 5),
        throwsA(
          erroApi.having(
            (e) => e.mensagem,
            'mensagem',
            contains('já foi avaliada'),
          ),
        ),
      );
    });
  });
}
