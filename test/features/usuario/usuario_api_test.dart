import 'dart:convert';

import 'package:clickdrive_front/features/academico/services/api/cliente_api.dart';
import 'package:clickdrive_front/features/usuario/models/candidatura.dart';
import 'package:clickdrive_front/features/usuario/models/usuario.dart';
import 'package:clickdrive_front/features/usuario/services/api/alunos_vinculados_service_api.dart';
import 'package:clickdrive_front/features/usuario/services/api/autenticacao_service_api.dart';
import 'package:clickdrive_front/features/usuario/services/api/busca_instrutores_service_api.dart';
import 'package:clickdrive_front/features/usuario/services/api/candidatura_service_api.dart';
import 'package:clickdrive_front/features/usuario/services/api/perfil_service_api.dart';
import 'package:clickdrive_front/features/usuario/services/regra_usuario_exception.dart';
import 'package:clickdrive_front/features/usuario/services/usuario_services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Requisição recebida pelo servidor simulado.
class Pedido {
  Pedido(this.request) : corpo = utf8.decode(request.bodyBytes);

  final http.Request request;
  final String corpo;

  String get metodo => request.method;
  String get caminho => request.url.path;
  Map<String, String> get consulta => request.url.queryParameters;
  dynamic get json => jsonDecode(corpo);
}

http.Response json(Object corpo, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(corpo)),
  status,
  headers: {'content-type': 'application/json'},
);

http.Response html(String corpo, [int status = 200]) => http.Response.bytes(
  utf8.encode(corpo),
  status,
  headers: {'content-type': 'text/html; charset=utf-8'},
);

/// Erro padrão do Spring para exceções sem tratamento (sem mensagem útil).
http.Response erro500() =>
    json({'status': 500, 'error': 'Internal Server Error', 'path': '/x'}, 500);

(ClienteApiAcademico, List<Pedido>) cliente(
  http.Response Function(Pedido pedido) rotas,
) {
  final pedidos = <Pedido>[];
  final api = ClienteApiAcademico(
    baseUrl: 'http://api',
    client: MockClient((request) async {
      final pedido = Pedido(request);
      pedidos.add(pedido);
      return rotas(pedido);
    }),
  );
  return (api, pedidos);
}

Map<String, dynamic> usuarioJson({
  int id = 7,
  String email = 'ana@email.com',
  List<String> perfis = const ['ALUNO'],
}) => {
  'id': id,
  'nome': 'Ana Souza',
  'email': email,
  'telefone': '62999990000',
  'perfis': perfis,
};

Map<String, dynamic> candidaturaJson(
  int id, {
  int usuarioId = 7,
  String status = 'PENDENTE',
  String criada = '2026-11-20T10:00:00',
}) => {
  'id': id,
  'usuarioId': usuarioId,
  'usuarioNome': 'Ana Souza',
  'status': status,
  'categoriaPretendida': 'B',
  'urlDocumentoPdf': 'doc $id.pdf',
  'motivoReprovacao': null,
  'dataCriacao': criada,
  'dataAtualizacao': criada,
};

void main() {
  group('AutenticacaoServiceApi.entrar', () {
    test(
      'aceita o redirecionamento do POST /login e carrega o usuário',
      () async {
        final (api, pedidos) = cliente((pedido) {
          if (pedido.caminho == '/login') {
            return http.Response('', 302, headers: {'location': '/usuarios'});
          }
          return json([
            usuarioJson(id: 3, email: 'outro@email.com'),
            usuarioJson(perfis: ['ALUNO', 'INSTRUTOR']),
          ]);
        });

        final usuario = await AutenticacaoServiceApi(api)
            .entrar(email: ' ANA@email.com ', senha: 'segredo1');

        expect(usuario.id, 7);
        expect(usuario.perfis, {PerfilUsuario.aluno, PerfilUsuario.instrutor});
        final login = pedidos.first;
        expect(login.metodo, 'POST');
        expect(
          login.request.headers['content-type'],
          startsWith('application/x-www-form-urlencoded'),
        );
        expect(login.request.bodyFields, {
          'email': 'ANA@email.com',
          'senha': 'segredo1',
        });
        expect(login.request.followRedirects, isFalse);
        expect(pedidos.last.caminho, '/usuarios');
      },
    );

    test('recusa quando a API devolve a página de login com erro', () async {
      final (api, pedidos) = cliente(
        (_) => html('<div class="alert">E-mail ou senha incorretos.</div>'),
      );

      await expectLater(
        AutenticacaoServiceApi(api).entrar(email: 'a@b.com', senha: 'x'),
        throwsA(
          isA<RegraUsuarioException>().having(
            (e) => e.mensagem,
            'mensagem',
            'E-mail ou senha incorretos.',
          ),
        ),
      );
      expect(pedidos, hasLength(1));
    });

    test('aceita quando o navegador já seguiu o redirecionamento', () async {
      final (api, _) = cliente(
        (pedido) => pedido.caminho == '/login'
            ? json([usuarioJson()])
            : json([usuarioJson()]),
      );
      final usuario = await AutenticacaoServiceApi(api)
          .entrar(email: 'ana@email.com', senha: 'segredo1');
      expect(usuario.nome, 'Ana Souza');
    });

    test('valida os campos antes de chamar a API', () async {
      final (api, pedidos) = cliente((_) => json([]));
      await expectLater(
        AutenticacaoServiceApi(api).entrar(email: 'invalido', senha: ''),
        throwsA(isA<RegraUsuarioException>()),
      );
      expect(pedidos, isEmpty);
    });

    test('erro 500 no login vira ErroApi com explicação', () async {
      final (api, _) = cliente((_) => erro500());
      await expectLater(
        AutenticacaoServiceApi(api).entrar(email: 'a@b.com', senha: '123456'),
        throwsA(isA<ErroApi>().having((e) => e.statusCode, 'status', 500)),
      );
    });

    test('sem conexão informa que a API está fora do ar', () async {
      final api = ClienteApiAcademico(
        baseUrl: 'http://api',
        client: MockClient((_) => throw http.ClientException('recusado')),
      );
      await expectLater(
        AutenticacaoServiceApi(api).entrar(email: 'a@b.com', senha: '123456'),
        throwsA(isA<ErroApi>().having((e) => e.semConexao, 'semConexao', true)),
      );
    });
  });

  group('AutenticacaoServiceApi.cadastrar', () {
    const dados = NovoCadastro(
      nome: 'Ana Souza',
      email: 'ana@email.com',
      senha: 'segredo1',
      telefone: '(62) 99999-0000',
      cpf: '529.982.247-25',
      cidade: ' Goiânia ',
      categoriaPretendida: 'B',
      dataNascimento: null,
    );

    test('envia o RegistroUsuarioDTO normalizado', () async {
      final (api, pedidos) = cliente((_) => json(usuarioJson(), 201));
      final usuario = await AutenticacaoServiceApi(api).cadastrar(
        NovoCadastro(
          nome: dados.nome,
          email: dados.email,
          senha: dados.senha,
          telefone: dados.telefone,
          cpf: dados.cpf,
          cidade: dados.cidade,
          categoriaPretendida: 'B',
          dataNascimento: DateTime(2001, 7, 5),
        ),
      );
      expect(usuario.id, 7);
      expect(pedidos.single.caminho, '/usuarios');
      expect(pedidos.single.json, {
        'nome': 'Ana Souza',
        'email': 'ana@email.com',
        'senha': 'segredo1',
        'telefone': '62999990000',
        'cpf': '52998224725',
        'dataNascimento': '2001-07-05',
        'cidade': 'Goiânia',
        'categoriaPretendida': 'B',
      });
    });

    test('e-mail repetido (500 na API) vira mensagem clara', () async {
      final (api, _) = cliente(
        (pedido) => pedido.metodo == 'POST'
            ? erro500()
            : json([usuarioJson(email: 'ANA@email.com')]),
      );
      await expectLater(
        AutenticacaoServiceApi(api).cadastrar(dados),
        throwsA(
          isA<RegraUsuarioException>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('já está cadastrado'),
          ),
        ),
      );
    });

    test('CPF inválido nem chega à API', () async {
      final (api, pedidos) = cliente((_) => json(usuarioJson()));
      await expectLater(
        AutenticacaoServiceApi(api).cadastrar(
          NovoCadastro(
            nome: dados.nome,
            email: dados.email,
            senha: dados.senha,
            telefone: dados.telefone,
            cpf: '111.111.111-11',
            cidade: dados.cidade,
            categoriaPretendida: 'B',
          ),
        ),
        throwsA(isA<RegraUsuarioException>()),
      );
      expect(pedidos, isEmpty);
    });
  });

  group('PerfilServiceApi', () {
    test(
      'atualiza contato, aluno e dados profissionais com os DTOs da API',
      () async {
        final (api, pedidos) = cliente((pedido) {
          return switch (pedido.caminho) {
            '/usuarios/7' => json(usuarioJson()),
            '/alunos/7' => json({
              'usuarioId': 7,
              'nome': 'Ana Souza',
              'cpf': '52998224725',
              'dataNascimento': '2001-07-05',
              'cidade': 'Goiânia',
              'categoriaPretendida': 'B',
            }),
            _ => json({
              'instrutorId': 7,
              'credenciamentoDetran': 'GO-123',
              'categoria': 'B',
              'valorHora': 95.5,
              'aprovado': true,
              '_links': {},
            }),
          };
        });
        final service = PerfilServiceApi(api);

        await service.atualizarUsuario(
          7,
          nome: 'Ana Souza',
          email: 'ana@email.com',
          telefone: '(62) 99999-0000',
        );
        final aluno = await service.atualizarAluno(
          7,
          cpf: '529.982.247-25',
          dataNascimento: DateTime(2001, 7, 5),
          cidade: 'Goiânia',
          categoriaPretendida: 'B',
        );
        final profissional = await service.atualizarProfissional(
          7,
          credenciamentoDetran: ' GO-123 ',
          categoria: 'B',
          valorHora: 95.5,
        );

        expect(pedidos[0].metodo, 'PUT');
        expect(pedidos[0].json['telefone'], '62999990000');
        expect(pedidos[1].metodo, 'PUT');
        expect(pedidos[1].json, {
          'cpf': '52998224725',
          'dataNascimento': '2001-07-05',
          'cidade': 'Goiânia',
          'categoriaPretendida': 'B',
        });
        expect(aluno.dataNascimento, DateTime(2001, 7, 5));
        expect(pedidos[2].metodo, 'PATCH');
        expect(pedidos[2].caminho, '/instrutores/7/profissional');
        expect(pedidos[2].json, {
          'credenciamentoDetran': 'GO-123',
          'categoria': 'B',
          'valorHora': {'valor': 95.5},
        });
        expect(profissional.valorHora, 95.5);
        expect(profissional.incompleto, isFalse);
      },
    );

    test('conta sem dados de aluno (404) recebe mensagem própria', () async {
      final (api, _) = cliente((_) => http.Response('', 404));
      await expectLater(
        PerfilServiceApi(api).buscarAluno(1),
        throwsA(isA<RegraUsuarioException>()),
      );
    });
  });

  group('BuscaInstrutoresServiceApi', () {
    test('envia filtros e lê a página HAL do Spring', () async {
      final (api, pedidos) = cliente(
        (_) => json({
          '_embedded': {
            'instrutorBuscaResponseDTOList': [
              {
                'usuarioId': 10,
                'nome': 'Carlos Eduardo',
                'categoria': 'B',
                'valorHora': 95,
                'cidade': 'Goiânia',
                'aprovado': true,
              },
            ],
          },
          'page': {
            'size': 10,
            'totalElements': 11,
            'totalPages': 2,
            'number': 0,
          },
        }),
      );

      final pagina = await BuscaInstrutoresServiceApi(api)
          .buscar(categoria: 'B', nome: '  car ');

      expect(pedidos.single.caminho, '/alunos/instrutores');
      expect(pedidos.single.consulta, {
        'categoria': 'B',
        'nome': 'car',
        'page': '0',
        'size': '10',
      });
      expect(pagina.itens.single.nome, 'Carlos Eduardo');
      expect(pagina.totalItens, 11);
      expect(pagina.temProxima, isTrue);
    });

    test('sem resultados a API omite _embedded', () async {
      final (api, pedidos) = cliente(
        (_) => json({
          'page': {
            'size': 10,
            'totalElements': 0,
            'totalPages': 0,
            'number': 0,
          },
        }),
      );
      final pagina = await BuscaInstrutoresServiceApi(api).buscar();
      expect(pagina.itens, isEmpty);
      expect(pagina.temProxima, isFalse);
      expect(pedidos.single.consulta.containsKey('categoria'), isFalse);
    });
  });

  group('AlunosVinculadosServiceApi', () {
    test('junta as aulas de todas as páginas por aluno', () async {
      Map<String, dynamic> aula(int alunoId, String data, String status) => {
        'id': 1,
        'data': data,
        'horario': '14:00:00',
        'alunoId': alunoId,
        'instrutorId': 10,
        'status': status,
      };
      final (api, pedidos) = cliente((pedido) {
        if (pedido.caminho == '/aulas/instrutor/10') {
          final pagina = pedido.consulta['page'];
          return json({
            'content': pagina == '0'
                ? [
                    aula(1, '2026-11-01', 'CONCLUIDA'),
                    aula(2, '2026-12-10', 'CONFIRMADA'),
                  ]
                : [
                    aula(1, '2026-12-05', 'SOLICITADA'),
                    aula(1, '2026-12-20', 'CONFIRMADA'),
                  ],
            'number': int.parse(pagina!),
            'totalPages': 2,
            'totalElements': 4,
          });
        }
        if (pedido.caminho == '/alunos/2') return http.Response('', 404);
        return json({
          'usuarioId': 1,
          'nome': 'Mariana Silva',
          'email': 'mari@email.com',
          'telefone': '62988887777',
          'cidade': 'Goiânia',
          'categoriaPretendida': 'B',
        });
      });

      final alunos = await AlunosVinculadosServiceApi(
        api,
        relogio: () => DateTime(2026, 12, 2),
      ).listar(10);

      expect(pedidos.where((p) => p.caminho.startsWith('/aulas')).length, 2);
      expect(alunos.map((a) => a.nome), ['Aluno #2', 'Mariana Silva']);
      final mariana = alunos.last;
      expect(mariana.totalAulas, 3);
      expect(mariana.quantidade('CONFIRMADA'), 1);
      expect(mariana.proximaAula, DateTime(2026, 12, 5, 14));
      expect(mariana.ultimaAula, DateTime(2026, 11, 1, 14));
    });
  });

  group('CandidaturaServiceApi', () {
    const usuario = UsuarioSessao(
      id: 7,
      nome: 'Ana Souza',
      email: 'ana@email.com',
      telefone: '',
      perfis: {PerfilUsuario.aluno},
    );
    final pdf = DocumentoAnexo(
      nome: 'Meus Docs.PDF',
      bytes: utf8.encode('%PDF'),
    );

    test('envia multipart com nome de arquivo único', () async {
      final (api, pedidos) = cliente((pedido) {
        if (pedido.metodo == 'GET') {
          return json([candidaturaJson(1, status: 'REPROVADA')]);
        }
        return json(candidaturaJson(2), 201);
      });

      final nova = await CandidaturaServiceApi(
        api,
        relogio: () => DateTime.fromMillisecondsSinceEpoch(1700),
      ).enviar(usuario: usuario, categoriaPretendida: 'B', documento: pdf);

      expect(nova.status, StatusCandidatura.pendente);
      final envio = pedidos.last;
      expect(envio.caminho, '/candidaturas');
      expect(
        envio.request.headers['content-type'],
        startsWith('multipart/form-data'),
      );
      expect(envio.corpo, contains('name="usuarioId"\r\n\r\n7'));
      expect(envio.corpo, contains('name="categoriaPretendida"\r\n\r\nB'));
      expect(
        envio.corpo,
        contains('name="file"; filename="candidatura-usuario-7-1700.pdf"'),
      );
      expect(envio.corpo, contains('%PDF'));
    });

    test('bloqueia nova candidatura com outra em andamento', () async {
      final (api, pedidos) = cliente(
        (_) => json([
          candidaturaJson(1, status: 'EM_ANALISE'),
          candidaturaJson(2, usuarioId: 99),
        ]),
      );
      await expectLater(
        CandidaturaServiceApi(api)
            .enviar(usuario: usuario, categoriaPretendida: 'B', documento: pdf),
        throwsA(
          isA<RegraUsuarioException>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('em análise'),
          ),
        ),
      );
      expect(pedidos.where((p) => p.metodo == 'POST'), isEmpty);
    });

    test('exige PDF', () async {
      final (api, pedidos) = cliente((_) => json([]));
      await expectLater(
        CandidaturaServiceApi(api).enviar(
          usuario: usuario,
          categoriaPretendida: 'B',
          documento: const DocumentoAnexo(nome: 'foto.png', bytes: [1]),
        ),
        throwsA(isA<RegraUsuarioException>()),
      );
      expect(pedidos, isEmpty);
    });

    test('lista do usuário vem da mais recente para a mais antiga', () async {
      final (api, _) = cliente(
        (_) => json([
          candidaturaJson(1, criada: '2026-10-01T10:00:00'),
          candidaturaJson(3, usuarioId: 8),
          candidaturaJson(2, criada: '2026-11-25T10:00:00'),
        ]),
      );
      final minhas = await CandidaturaServiceApi(api).doUsuario(7);
      expect(minhas.map((c) => c.id), [2, 1]);
    });

    test('reprova com motivo no corpo do PATCH', () async {
      final (api, pedidos) = cliente(
        (_) => json(candidaturaJson(4, status: 'REPROVADA')),
      );
      final reprovada = await CandidaturaServiceApi(api)
          .reprovar(4, '  Documento ilegível ');
      expect(reprovada.status, StatusCandidatura.reprovada);
      expect(pedidos.single.metodo, 'PATCH');
      expect(pedidos.single.caminho, '/candidaturas/4/reprovar');
      expect(pedidos.single.json, {'motivo': 'Documento ilegível'});
    });

    test('500 ao aprovar explica a situação atual da candidatura', () async {
      final (api, _) = cliente(
        (pedido) => pedido.metodo == 'PATCH'
            ? erro500()
            : json([candidaturaJson(4, status: 'APROVADA')]),
      );
      await expectLater(
        CandidaturaServiceApi(api).aprovar(4),
        throwsA(
          isA<ErroApi>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('"Aprovada"'),
          ),
        ),
      );
    });

    test('500 ao aprovar candidatura removida (UC04, exceção II)', () async {
      final (api, _) = cliente(
        (pedido) => pedido.metodo == 'PATCH' ? erro500() : json([]),
      );
      await expectLater(
        CandidaturaServiceApi(api).aprovar(4),
        throwsA(
          isA<ErroApi>().having(
            (e) => e.mensagem,
            'mensagem',
            'A candidatura não existe ou foi removida.',
          ),
        ),
      );
    });

    test('monta o endereço de download do documento', () {
      final (api, _) = cliente((_) => json([]));
      expect(
        CandidaturaServiceApi(api).enderecoDocumento('doc 4.pdf').toString(),
        'http://api/api/file/v1/downloadFile/doc%204.pdf',
      );
    });
  });
}
