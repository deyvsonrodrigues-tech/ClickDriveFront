import 'dart:convert';

import 'package:clickdrive_front/features/academico/services/api/cliente_api.dart';
import 'package:clickdrive_front/features/usuario/models/candidatura.dart';
import 'package:clickdrive_front/features/usuario/models/usuario.dart';
import 'package:clickdrive_front/features/usuario/services/regra_usuario_exception.dart';
import 'package:clickdrive_front/features/usuario/services/usuario_servicos.dart';
import 'package:clickdrive_front/features/usuario/services/usuario_services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// Conferência do módulo de usuário contra a clickDriveAPI de verdade.
///
/// Fica desligada na suíte normal. Para rodar, suba a API (de preferência
/// com um banco vazio) e informe o endereço:
///
/// ```bash
/// flutter test test/features/usuario/integracao_api_real_test.dart \
///   --dart-define=API_INTEGRACAO_URL=http://localhost:8081
/// ```
///
/// Cria contas com e-mails únicos, então pode ser repetida no mesmo banco.
const _url = String.fromEnvironment('API_INTEGRACAO_URL');

void main() {
  final marca = DateTime.now().millisecondsSinceEpoch;
  late UsuarioServicos servicos;
  late ClienteApiAcademico api;

  setUpAll(() {
    servicos = UsuarioServicos.api(baseUrl: _url);
    api = ClienteApiAcademico(baseUrl: _url);
  });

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

  test(
    'fluxo completo do Dev 1 na API real',
    () async {
      final auth = servicos.autenticacao;
      final emailAluno = 'aluno$marca@teste.com';
      final emailInstrutor = 'instrutor$marca@teste.com';
      final emailRecusado = 'recusado$marca@teste.com';

      // RF01 - cadastro e e-mail repetido.
      final aluno = await auth.cadastrar(
        cadastro('Ana Integração', emailAluno),
      );
      expect(aluno.perfis, {PerfilUsuario.aluno});
      await expectLater(
        auth.cadastrar(cadastro('Outra', emailAluno)),
        throwsA(isA<RegraUsuarioException>()),
      );
      final candidato = await auth.cadastrar(
        cadastro('Carlos Integração', emailInstrutor),
      );
      final recusado = await auth.cadastrar(
        cadastro('Rui Integração', emailRecusado),
      );

      // RF02 - login recusado e aceito.
      await expectLater(
        auth.entrar(email: emailAluno, senha: 'errada'),
        throwsA(isA<RegraUsuarioException>()),
      );
      final sessao = await auth.entrar(email: emailAluno, senha: 'segredo1');
      expect(sessao.id, aluno.id);

      // RF15 - perfil do aluno.
      final perfil = servicos.perfil;
      final contato = await perfil.atualizarUsuario(
        aluno.id,
        nome: 'Ana Integração Lima',
        email: emailAluno,
        telefone: '(62) 98888-0000',
      );
      expect(contato.nome, 'Ana Integração Lima');
      final dadosAluno = await perfil.atualizarAluno(
        aluno.id,
        cpf: '529.982.247-25',
        dataNascimento: DateTime(2000, 5, 10),
        cidade: 'Anápolis',
        categoriaPretendida: 'A',
      );
      expect(dadosAluno.cidade, 'Anápolis');
      expect((await perfil.buscarAluno(aluno.id)).categoriaPretendida, 'A');

      // RF03 - candidatura com PDF; duplicada é bloqueada.
      final candidaturas = servicos.candidaturas;
      final pdf = DocumentoAnexo(
        nome: 'docs.pdf',
        bytes: utf8.encode('%PDF-1.4 integracao $marca'),
      );
      final enviada = await candidaturas.enviar(
        usuario: candidato,
        categoriaPretendida: 'B',
        documento: pdf,
      );
      expect(enviada.status, StatusCandidatura.pendente);
      await expectLater(
        candidaturas.enviar(
          usuario: candidato,
          categoriaPretendida: 'B',
          documento: pdf,
        ),
        throwsA(isA<RegraUsuarioException>()),
      );
      final documento = await http.get(
        candidaturas.enderecoDocumento(enviada.documento),
      );
      expect(documento.statusCode, 200);
      expect(utf8.decode(documento.bodyBytes), contains('integracao $marca'));

      // RF16 - em análise, aprovar, aprovar de novo (recusado), reprovar.
      expect(
        (await candidaturas.colocarEmAnalise(enviada.id)).status,
        StatusCandidatura.emAnalise,
      );
      expect(
        (await candidaturas.aprovar(enviada.id)).status,
        StatusCandidatura.aprovada,
      );
      await expectLater(
        candidaturas.aprovar(enviada.id),
        throwsA(
          isA<ErroApi>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('Aprovada'),
          ),
        ),
      );
      final outra = await candidaturas.enviar(
        usuario: recusado,
        categoriaPretendida: 'C',
        documento: pdf,
      );
      final reprovada = await candidaturas.reprovar(
        outra.id,
        'Documento ilegível',
      );
      expect(reprovada.status, StatusCandidatura.reprovada);
      expect(reprovada.motivoReprovacao, 'Documento ilegível');

      // Depois da aprovação, o login traz o perfil de instrutor.
      final instrutor = await auth.entrar(
        email: emailInstrutor,
        senha: 'segredo1',
      );
      expect(instrutor.tem(PerfilUsuario.instrutor), isTrue);

      // RF15 - perfil profissional (nasce incompleto após a aprovação).
      expect(
        (await perfil.buscarProfissional(instrutor.id)).incompleto,
        isTrue,
      );
      final profissional = await perfil.atualizarProfissional(
        instrutor.id,
        credenciamentoDetran: 'GO-$marca',
        categoria: 'B',
        valorHora: 97.5,
      );
      expect(profissional.incompleto, isFalse);

      // RF05 - busca por categoria e nome.
      final busca = await servicos.buscaInstrutores.buscar(
        categoria: 'B',
        nome: 'Carlos Integração',
      );
      final achado = busca.itens.firstWhere((i) => i.id == instrutor.id);
      expect(achado.valorHora, 97.5);
      expect(achado.credenciamentoDetran, 'GO-$marca');
      final outraCategoria = await servicos.buscaInstrutores.buscar(
        categoria: 'E',
        nome: 'Carlos Integração',
      );
      expect(outraCategoria.itens.where((i) => i.id == instrutor.id), isEmpty);

      // RF14 - aluno vinculado depois de uma aula pelo fluxo da API.
      final amanha = DateTime.now().add(const Duration(days: 2));
      const dias = [
        'MONDAY',
        'TUESDAY',
        'WEDNESDAY',
        'THURSDAY',
        'FRIDAY',
        'SATURDAY',
        'SUNDAY',
      ];
      await api.post('/instrutores/${instrutor.id}/disponibilidades', {
        'diasSemana': dias[amanha.weekday - 1],
        'intervalo': {'horario': '08:00', 'horaFim': '18:00'},
        'ativo': true,
      });
      final data =
          '${amanha.year}-${amanha.month.toString().padLeft(2, '0')}-'
          '${amanha.day.toString().padLeft(2, '0')}';
      await api.post('/alunos/${aluno.id}/aulas', {
        'instrutorId': instrutor.id,
        'data': data,
        'horario': '10:00',
        'categoriaVeiculo': 'B',
      });
      final vinculados = await servicos.alunosVinculados.listar(instrutor.id);
      final vinculado = vinculados.single;
      expect(vinculado.id, aluno.id);
      expect(vinculado.nome, 'Ana Integração Lima');
      expect(vinculado.cidade, 'Anápolis');
      expect(vinculado.totalAulas, 1);
      expect(vinculado.proximaAula, isNotNull);
    },
    skip: _url.isEmpty
        ? 'Informe --dart-define=API_INTEGRACAO_URL=<endereço da API>'
        : false,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
