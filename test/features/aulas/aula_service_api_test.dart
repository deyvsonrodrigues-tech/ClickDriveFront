import 'dart:convert';

import 'package:clickdrive_front/features/academico/services/api/cliente_api.dart';
import 'package:clickdrive_front/features/aulas/models/aula.dart';
import 'package:clickdrive_front/features/aulas/models/disponibilidade.dart';
import 'package:clickdrive_front/features/aulas/services/api/aula_service_api.dart';
import 'package:clickdrive_front/features/aulas/services/regra_aula_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Requisição recebida pelo servidor simulado.
class Pedido {
  Pedido(this.metodo, this.url, this.corpo);

  final String metodo;
  final Uri url;
  final dynamic corpo;

  String get caminho => url.path;
  @override
  String toString() => '$metodo $caminho';
}

http.Response json(Object? corpo, [int status = 200]) => http.Response.bytes(
  utf8.encode(corpo == null ? '' : jsonEncode(corpo)),
  status,
  headers: {'content-type': 'application/json'},
);

/// Página do Spring (`Page<AulaResponseDTO>`), sem nomes nem valores.
Map<String, dynamic> pagina(List<Map<String, dynamic>> itens) => {
  'content': itens,
  'totalElements': itens.length,
  'totalPages': 1,
  'number': 0,
};

Map<String, dynamic> aulaDto(
  int id,
  String data,
  String horario,
  String status, {
  int alunoId = 1,
  int instrutorId = 10,
}) => {
  'id': id,
  'data': data,
  'horario': horario,
  'categoriaVeiculo': 'B',
  'alunoId': alunoId,
  'instrutorId': instrutorId,
  'status': status,
};

void main() {
  // Segunda-feira, 07/12/2026, 08:00.
  final agora = DateTime(2026, 12, 7, 8);
  const aluno = SessaoAulas(perfil: PerfilAulas.aluno, usuarioId: 1);
  const instrutor = SessaoAulas(perfil: PerfilAulas.instrutor, usuarioId: 10);

  late List<Pedido> pedidos;
  late List<Map<String, dynamic>> aulas;
  late List<Map<String, dynamic>> disponibilidades;
  late bool aprovado;
  late String categoria;

  AulaServiceApi criar({
    http.Response? Function(Pedido pedido)? extra,
    DateTime? instante,
  }) {
    final api = ClienteApiAcademico(
      baseUrl: 'http://api',
      client: MockClient((request) async {
        final pedido = Pedido(
          request.method,
          request.url,
          request.body.isEmpty ? null : jsonDecode(request.body),
        );
        pedidos.add(pedido);
        final especial = extra?.call(pedido);
        if (especial != null) return especial;
        final c = pedido.caminho;
        if (c == '/instrutores/10/profissional') {
          return json({
            'instrutorId': 10,
            'nome': 'Carlos Eduardo',
            'categoria': categoria,
            'valorHora': 95.0,
            'aprovado': aprovado,
          });
        }
        if (c == '/alunos/1') {
          return json({'usuarioId': 1, 'nome': 'Mariana Silva'});
        }
        if (c == '/aulas/aluno/1') {
          return json(pagina([...aulas.where((a) => a['alunoId'] == 1)]));
        }
        if (c == '/aulas/instrutor/10') {
          return json(pagina([...aulas.where((a) => a['instrutorId'] == 10)]));
        }
        if (c == '/instrutores/10/disponibilidades' && pedido.metodo == 'GET') {
          return json({
            '_embedded': {
              'disponibilidadeInstrutorResponseDTOList': disponibilidades,
            },
          });
        }
        final porId = RegExp(r'^/aulas/(\d+)$').firstMatch(c);
        if (porId != null) {
          final id = int.parse(porId.group(1)!);
          return json(aulas.firstWhere((a) => a['id'] == id));
        }
        if (pedido.metodo == 'PATCH' ||
            pedido.metodo == 'PUT' ||
            pedido.metodo == 'DELETE') {
          return json(null, 204);
        }
        if (pedido.metodo == 'POST') return json({'id': 1}, 201);
        return json({'message': 'rota inesperada: $c'}, 404);
      }),
    );
    return AulaServiceApi(api, relogio: () => instante ?? agora);
  }

  setUp(() {
    pedidos = [];
    aprovado = true;
    categoria = 'B';
    aulas = [
      aulaDto(1, '2026-12-08', '09:00:00', 'SOLICITADA'),
      aulaDto(2, '2026-12-01', '14:00:00', 'CONCLUIDA'),
      aulaDto(3, '2026-12-08', '15:00:00', 'CONFIRMADA', alunoId: 2),
      aulaDto(4, '2026-12-08', '10:00:00', 'CANCELADA', alunoId: 2),
    ];
    disponibilidades = [
      {
        'id': 7,
        'instrutorId': 10,
        'diasSemana': 'TUESDAY',
        'horario': '08:00:00',
        'horaFim': '12:00:00',
        'ativo': true,
      },
      {
        'id': 8,
        'instrutorId': 10,
        'diasSemana': 'MONDAY',
        'horario': '14:00:00',
        'horaFim': '16:00:00',
        'ativo': true,
      },
    ];
  });

  test('contrato: 1 dia de antecedência e sem campos locais', () {
    final service = criar();
    expect(service.antecedenciaCancelamento, const Duration(days: 1));
    expect(service.registraDetalhesLocais, isFalse);
  });

  group('leitura', () {
    test(
      'aluno lê /aulas/aluno (sem cache) e completa nomes e valor',
      () async {
        final lista = await criar().listarAulas(aluno);

        expect(lista.map((a) => a.id), [1, 2]);
        expect(lista.first.inicio, DateTime(2026, 12, 8, 9));
        expect(lista.first.instrutorNome, 'Carlos Eduardo');
        expect(lista.first.alunoNome, 'Mariana Silva');
        expect(lista.first.valor, 95);
        expect(lista.last.status, StatusAula.concluida);
        expect(
          pedidos.map((p) => p.caminho),
          isNot(contains('/alunos/1/aulas/historico')),
        );
        // Nomes ficam em cache: uma consulta por pessoa.
        expect(
          pedidos.where((p) => p.caminho == '/instrutores/10/profissional'),
          hasLength(1),
        );
      },
    );

    test('instrutor só abre aula própria', () async {
      aulas.add(
        aulaDto(9, '2026-12-09', '10:00:00', 'SOLICITADA', instrutorId: 20),
      );
      final service = criar();
      expect((await service.buscarAula(3, instrutor)).id, 3);
      await expectLater(
        service.buscarAula(9, instrutor),
        throwsA(
          isA<RegraAulaException>().having(
            (e) => e.mensagem,
            'mensagem',
            'Aula não encontrada para este perfil.',
          ),
        ),
      );
    });

    test('aluno abre os detalhes por /alunos/{id}/aulas/{aulaId}', () async {
      final service = criar(
        extra: (p) => p.caminho == '/alunos/1/aulas/1'
            ? json({
                ...aulaDto(1, '2026-12-08', '09:00:00', 'SOLICITADA'),
                'alunoNome': 'Mariana Silva',
                'instrutorNome': 'Carlos Eduardo',
                'valorPagamento': 95.0,
              })
            : null,
      );
      final aula = await service.buscarAula(1, aluno);
      expect(aula.instrutorNome, 'Carlos Eduardo');
      expect(aula.valor, 95);
      expect(aula.local, isEmpty);
    });

    test('disponibilidades HAL viram dia da semana e minutos', () async {
      final lista = await criar().listarDisponibilidades(10);
      expect(lista.map((d) => d.id), [8, 7]); // segunda antes de terça
      expect(lista.first.diasSemana, DateTime.monday);
      expect(lista.first.horario, 14 * 60);
      expect(lista.last.horaFim, 12 * 60);
    });
  });

  group('RF06 - horários livres', () {
    test('exclui ocupados do instrutor e do aluno; cancelada libera', () async {
      final livres = await criar().horariosLivres(
        10,
        DateTime(2026, 12, 8),
        aluno,
      );
      // Terça 08-12: 09h ocupada (aula 1); 10h cancelada fica livre.
      expect(livres.map((h) => h.hour), [8, 10, 11]);
    });

    test('ignora horários que já passaram', () async {
      final livres = await criar(instante: DateTime(2026, 12, 7, 14, 30))
          .horariosLivres(10, DateTime(2026, 12, 7), aluno);
      expect(livres.map((h) => h.hour), [15]);
    });

    test('instrutor não aprovado não tem agenda', () async {
      aprovado = false;
      await expectLater(
        criar().horariosLivres(10, DateTime(2026, 12, 8), aluno),
        throwsA(isA<RegraAulaException>()),
      );
    });
  });

  group('RF07 - solicitação', () {
    test('envia o AulaAlunoRequestDTO e devolve a aula criada', () async {
      final service = criar(
        extra: (p) => p.metodo == 'POST' && p.caminho == '/alunos/1/aulas'
            ? json({
                ...aulaDto(11, '2026-12-08', '10:00:00', 'SOLICITADA'),
                'instrutorNome': 'Carlos Eduardo',
                'valorPagamento': 95.0,
              }, 201)
            : null,
      );
      final aula = await service.solicitar(
        sessao: aluno,
        instrutorId: 10,
        inicio: DateTime(2026, 12, 8, 10),
        categoriaVeiculo: 'B',
        local: 'ignorado pela API',
      );

      final post = pedidos.singleWhere((p) => p.metodo == 'POST');
      expect(post.corpo, {
        'instrutorId': 10,
        'data': '2026-12-08',
        'horario': '10:00',
        'categoriaVeiculo': 'B',
      });
      expect(aula.id, 11);
      expect(aula.status, StatusAula.solicitada);
    });

    test('bloqueia horário ocupado e categoria incompatível', () async {
      final service = criar();
      await expectLater(
        service.solicitar(
          sessao: aluno,
          instrutorId: 10,
          inicio: DateTime(2026, 12, 8, 9),
          categoriaVeiculo: 'B',
        ),
        throwsA(
          isA<RegraAulaException>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('não está mais disponível'),
          ),
        ),
      );
      await expectLater(
        service.solicitar(
          sessao: aluno,
          instrutorId: 10,
          inicio: DateTime(2026, 12, 8, 10),
          categoriaVeiculo: 'A',
        ),
        throwsA(isA<RegraAulaException>()),
      );
      expect(pedidos.where((p) => p.metodo == 'POST'), isEmpty);
    });

    test('perfil instrutor não solicita', () async {
      await expectLater(
        criar().solicitar(
          sessao: instrutor,
          instrutorId: 10,
          inicio: DateTime(2026, 12, 8, 10),
          categoriaVeiculo: 'B',
        ),
        throwsA(isA<RegraAulaException>()),
      );
    });
  });

  group('RF19, RF13 e conclusão', () {
    http.Response? detalheAluno(Pedido p) {
      final m = RegExp(r'^/alunos/1/aulas/(\d+)$').firstMatch(p.caminho);
      if (m == null || p.metodo != 'GET') return null;
      return json(aulas.firstWhere((a) => a['id'] == int.parse(m.group(1)!)));
    }

    test(
      'aluno cancela com 1 dia de antecedência pela rota do aluno',
      () async {
        aulas.add(aulaDto(12, '2026-12-10', '09:00:00', 'CONFIRMADA'));
        await criar(extra: detalheAluno).cancelar(12, aluno);
        expect(pedidos.last.toString(), 'PATCH /alunos/1/aulas/12/cancelar');
      },
    );

    test('aluno não cancela com menos de 1 dia', () async {
      final service = criar(extra: detalheAluno);
      // Aula 1: amanhã às 9h, 25 horas depois de agora (permitido).
      await expectLater(service.cancelar(1, aluno), completes);
      aulas.add(aulaDto(13, '2026-12-07', '20:00:00', 'SOLICITADA'));
      await expectLater(
        service.cancelar(13, aluno),
        throwsA(
          isA<RegraAulaException>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('1 dia (24 horas)'),
          ),
        ),
      );
      expect(
        pedidos.where((p) => p.caminho == '/alunos/1/aulas/13/cancelar'),
        isEmpty,
      );
    });

    test('instrutor aceita e recusa com as rotas de status', () async {
      final service = criar();
      await service.responder(1, instrutor, aceitar: true);
      expect(pedidos.last.toString(), 'PATCH /aulas/1/confirmar');
      await service.responder(1, instrutor, aceitar: false, motivo: 'x');
      expect(pedidos.last.toString(), 'PATCH /aulas/1/cancelar');
      await expectLater(
        service.responder(3, instrutor, aceitar: true),
        throwsA(isA<RegraAulaException>()),
      );
    });

    test('instrutor conclui só depois do início', () async {
      await expectLater(
        criar().concluir(3, instrutor),
        throwsA(isA<RegraAulaException>()),
      );
      expect(pedidos.where((p) => p.metodo == 'PATCH'), isEmpty);

      await criar(instante: DateTime(2026, 12, 8, 16)).concluir(3, instrutor);
      expect(pedidos.last.toString(), 'PATCH /aulas/3/concluir');
    });

    test('mensagem de regra da API chega à tela', () async {
      final service = criar(
        extra: (p) => p.metodo == 'PATCH'
            ? json({
                'status': 400,
                'message':
                    'Só é possível confirmar aulas com status SOLICITADA',
                'details': [],
              }, 400)
            : null,
      );
      await expectLater(
        service.responder(1, instrutor, aceitar: true),
        throwsA(
          isA<RegraAulaException>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('status SOLICITADA'),
          ),
        ),
      );
    });

    test(
      'API fora do ar vira erro com mensagem, sem dados fictícios',
      () async {
        final api = ClienteApiAcademico(
          baseUrl: 'http://api',
          client: MockClient(
            (_) async => throw http.ClientException('offline'),
          ),
        );
        await expectLater(
          AulaServiceApi(api).listarAulas(aluno),
          throwsA(
            isA<RegraAulaException>().having(
              (e) => e.mensagem,
              'mensagem',
              contains('Não foi possível conectar'),
            ),
          ),
        );
      },
    );
  });

  group('RF12 - disponibilidade', () {
    test('cria com DayOfWeek e intervalo e edita com PUT', () async {
      final service = criar();
      await service.salvarDisponibilidade(
        instrutor,
        const Disponibilidade(
          id: 0,
          instrutorId: 10,
          diasSemana: DateTime.wednesday,
          horario: 8 * 60,
          horaFim: 12 * 60 + 30,
        ),
      );
      final post = pedidos.last;
      expect(post.toString(), 'POST /instrutores/10/disponibilidades');
      expect(post.corpo, {
        'diasSemana': 'WEDNESDAY',
        'intervalo': {'horario': '08:00', 'horaFim': '12:30'},
        'ativo': true,
      });

      await service.salvarDisponibilidade(
        instrutor,
        const Disponibilidade(
          id: 8,
          instrutorId: 10,
          diasSemana: DateTime.monday,
          horario: 13 * 60,
          horaFim: 17 * 60,
        ),
      );
      expect(pedidos.last.toString(), 'PUT /instrutores/10/disponibilidades/8');
    });

    test('protege intervalo com aula ativa e recusa sobreposição', () async {
      final service = criar();
      // Terça 08-12 tem a aula 1 (09h, solicitada).
      await expectLater(
        service.removerDisponibilidade(7, instrutor),
        throwsA(
          isA<RegraAulaException>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('possui aula solicitada ou confirmada'),
          ),
        ),
      );
      await expectLater(
        service.salvarDisponibilidade(
          instrutor,
          const Disponibilidade(
            id: 0,
            instrutorId: 10,
            diasSemana: DateTime.monday,
            horario: 15 * 60,
            horaFim: 18 * 60,
          ),
        ),
        throwsA(
          isA<RegraAulaException>().having(
            (e) => e.mensagem,
            'mensagem',
            'Já existe disponibilidade neste intervalo.',
          ),
        ),
      );
      expect(
        pedidos.where((p) => p.metodo != 'GET'),
        isEmpty,
        reason: 'nada é enviado quando a regra impede',
      );

      await service.removerDisponibilidade(8, instrutor);
      expect(
        pedidos.last.toString(),
        'DELETE /instrutores/10/disponibilidades/8',
      );
    });

    test('outro instrutor não altera a disponibilidade', () async {
      await expectLater(
        criar().salvarDisponibilidade(
          instrutor,
          const Disponibilidade(
            id: 0,
            instrutorId: 20,
            diasSemana: 1,
            horario: 480,
            horaFim: 600,
          ),
        ),
        throwsA(isA<RegraAulaException>()),
      );
    });
  });
}
