import 'dart:convert';

import 'package:clickdrive_front/features/usuario/models/candidatura.dart';
import 'package:clickdrive_front/features/usuario/models/usuario.dart';
import 'package:clickdrive_front/features/usuario/view_models/alunos_vinculados_view_model.dart';
import 'package:clickdrive_front/features/usuario/view_models/busca_instrutores_view_model.dart';
import 'package:clickdrive_front/features/usuario/view_models/cadastro_view_model.dart';
import 'package:clickdrive_front/features/usuario/view_models/candidatura_view_model.dart';
import 'package:clickdrive_front/features/usuario/view_models/login_view_model.dart';
import 'package:clickdrive_front/features/usuario/view_models/perfil_view_model.dart';
import 'package:clickdrive_front/features/usuario/view_models/sessao_view_model.dart';
import 'package:clickdrive_front/features/usuario/view_models/validacao_candidaturas_view_model.dart';
import 'package:clickdrive_front/shared/view_models/inicio_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  group('Login e cadastro', () {
    test('login devolve o usuário ou a mensagem de erro', () async {
      final viewModel = LoginViewModel(FakeAutenticacao());

      expect(
        await viewModel.entrar(email: 'ana@email.com', senha: 'errada'),
        isNull,
      );
      expect(viewModel.erro, 'E-mail ou senha incorretos.');

      final usuario = await viewModel.entrar(
        email: 'ana@email.com',
        senha: 'segredo1',
      );
      expect(usuario?.id, 7);
      expect(viewModel.erro, isNull);
      expect(viewModel.enviando, isFalse);
      viewModel.dispose();
    });

    test('cadastro envia categoria e data escolhidas', () async {
      final service = FakeAutenticacao();
      final viewModel = CadastroViewModel(service)
        ..escolherCategoria('A')
        ..escolherDataNascimento(DateTime(2000, 1, 2));

      final usuario = await viewModel.cadastrar(
        nome: 'João Kevin',
        email: 'joao@email.com',
        senha: 'segredo1',
        telefone: '62999990000',
        cpf: '52998224725',
        cidade: 'Goiânia',
      );

      expect(usuario?.perfis, {PerfilUsuario.aluno});
      expect(service.ultimoCadastro?.categoriaPretendida, 'A');
      expect(service.ultimoCadastro?.dataNascimento, DateTime(2000, 1, 2));

      final repetido = await viewModel.cadastrar(
        nome: 'João Kevin',
        email: 'joao@email.com',
        senha: 'segredo1',
        telefone: '62999990000',
        cpf: '52998224725',
        cidade: 'Goiânia',
      );
      expect(repetido, isNull);
      expect(viewModel.erro, contains('já está cadastrado'));
      viewModel.dispose();
    });

    test('sessão inicia, atualiza o mesmo usuário e encerra', () {
      final sessao = SessaoViewModel()..iniciar(aluna);
      sessao.atualizar(instrutor); // outro id: ignorado
      expect(sessao.usuario, aluna);
      sessao.atualizar(aluna.copiarCom(nome: 'Ana S.'));
      expect(sessao.usuario?.nome, 'Ana S.');
      sessao.sair();
      expect(sessao.autenticado, isFalse);
      sessao.dispose();
    });
  });

  group('InicioViewModel com usuário autenticado', () {
    test('mostra só os perfis do usuário e usa o id real na API', () {
      final viewModel = InicioViewModel(usuario: instrutor);
      expect(viewModel.perfisDisponiveis, [
        PerfilMenu.aluno,
        PerfilMenu.instrutor,
      ]);
      expect(viewModel.saudacao, 'Olá, Carlos');

      viewModel.selecionarPerfil(PerfilMenu.admin); // não permitido
      expect(viewModel.ehAluno, isTrue);

      viewModel.selecionarPerfil(PerfilMenu.instrutor);
      expect(viewModel.sessaoApi.usuarioId, 10);
      // As telas de aulas seguem com a demonstração local.
      expect(viewModel.sessao.usuarioId, 10);
      viewModel.dispose();
    });

    test('admin começa no perfil Admin', () {
      final viewModel = InicioViewModel(usuario: admin);
      expect(viewModel.perfisDisponiveis, [PerfilMenu.admin]);
      expect(viewModel.ehAdmin, isTrue);
      viewModel.dispose();
    });
  });

  group('PerfilViewModel', () {
    test('instrutor completa o perfil profissional', () async {
      final service = FakePerfil();
      final viewModel = PerfilViewModel(
        service: service,
        usuario: instrutor,
        perfil: PerfilUsuario.instrutor,
      );
      await viewModel.carregar();
      expect(viewModel.profissional?.incompleto, isTrue);
      expect(viewModel.categoria, 'B');

      viewModel.escolherCategoria('C');
      final ok = await viewModel.salvar(
        nome: instrutor.nome,
        email: instrutor.email,
        telefone: '(62) 98888-0000',
        credenciamentoDetran: 'GO-555',
        valorHora: '110,00',
      );

      expect(ok, isTrue);
      // Contato não mudou (mesmos dígitos): só o profissional é enviado.
      expect(service.chamadas, ['profissional']);
      expect(viewModel.profissional?.categoria, 'C');
      expect(viewModel.profissional?.valorHora, 110);
      viewModel.dispose();
    });

    test('valor inválido não chega ao serviço', () async {
      final service = FakePerfil();
      final viewModel = PerfilViewModel(
        service: service,
        usuario: instrutor,
        perfil: PerfilUsuario.instrutor,
      );
      await viewModel.carregar();
      final ok = await viewModel.salvar(
        nome: instrutor.nome,
        email: instrutor.email,
        telefone: instrutor.telefone,
        credenciamentoDetran: 'GO-1',
        valorHora: '0',
      );
      expect(ok, isFalse);
      expect(viewModel.erro, contains('maior que zero'));
      expect(service.chamadas, isEmpty);
      viewModel.dispose();
    });

    test('aluno salva contato e dados de aluno alterados', () async {
      final service = FakePerfil()..usuario = aluna;
      final viewModel = PerfilViewModel(
        service: service,
        usuario: aluna,
        perfil: PerfilUsuario.aluno,
      );
      await viewModel.carregar();
      expect(viewModel.dataNascimento, DateTime(2001, 7, 5));

      final ok = await viewModel.salvar(
        nome: 'Ana Souza Lima',
        email: aluna.email,
        telefone: aluna.telefone,
        cpf: '529.982.247-25',
        cidade: 'Anápolis',
      );
      expect(ok, isTrue);
      expect(service.chamadas, ['usuario', 'aluno']);
      expect(viewModel.usuario.nome, 'Ana Souza Lima');
      expect(viewModel.aluno?.cidade, 'Anápolis');
      viewModel.dispose();
    });
  });

  group('BuscaInstrutoresViewModel', () {
    test('filtra por categoria e carrega mais páginas', () async {
      final service = FakeBusca();
      final viewModel = BuscaInstrutoresViewModel(service);
      await viewModel.carregar();
      expect(viewModel.total, 4);
      expect(viewModel.instrutores, hasLength(2));
      expect(viewModel.temMais, isTrue);

      await viewModel.carregarMais();
      expect(viewModel.instrutores, hasLength(4));
      expect(viewModel.temMais, isFalse);

      viewModel.selecionarCategoria('A');
      await pumpEventQueue();
      expect(viewModel.instrutores.single.nome, 'Ana Beatriz');
      expect(service.consultas.last, ('A', '', 0));
      viewModel.dispose();
    });

    test('busca por nome espera a digitação parar', () async {
      final service = FakeBusca();
      final viewModel = BuscaInstrutoresViewModel(
        service,
        espera: const Duration(milliseconds: 10),
      );
      viewModel
        ..buscarNome('b')
        ..buscarNome('br')
        ..buscarNome('bru');
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(service.consultas, [(null, 'bru', 0)]);
      expect(viewModel.instrutores.single.nome, 'Bruno Lima');
      viewModel.dispose();
    });

    test('erro da API aparece com a mensagem do serviço', () async {
      final service = FakeBusca()..falha = Exception('sem rede');
      final viewModel = BuscaInstrutoresViewModel(service);
      await viewModel.carregar();
      expect(viewModel.erro, 'Não foi possível buscar instrutores.');
      expect(viewModel.instrutores, isEmpty);
      viewModel.dispose();
    });
  });

  test('AlunosVinculadosViewModel filtra e busca', () async {
    final viewModel = AlunosVinculadosViewModel(
      service: FakeAlunosVinculados(),
      instrutorId: 10,
    );
    await viewModel.carregar();
    expect(viewModel.totalVinculados, 2);
    expect(viewModel.comAulaMarcada, 1);

    viewModel.filtrar(FiltroAlunos.semAulaMarcada);
    expect(viewModel.alunos.single.nome, 'Pedro Alves');

    viewModel
      ..filtrar(FiltroAlunos.todos)
      ..buscar('mari');
    expect(viewModel.alunos.single.id, 1);
    viewModel.dispose();
  });

  group('CandidaturaViewModel', () {
    final pdf = DocumentoAnexo(nome: 'docs.pdf', bytes: utf8.encode('%PDF'));

    test('envia com categoria e PDF e passa a bloquear novo envio', () async {
      final service = FakeCandidaturas();
      final viewModel = CandidaturaViewModel(service: service, usuario: aluna);
      await viewModel.carregar();
      expect(viewModel.podeEnviar, isTrue);

      expect(await viewModel.enviar(), isFalse);
      expect(viewModel.erro, 'Escolha a categoria.');

      viewModel
        ..escolherCategoria('B')
        ..anexar(const DocumentoAnexo(nome: 'foto.png', bytes: [1]));
      expect(viewModel.documento, isNull);
      expect(viewModel.erro, contains('PDF'));

      viewModel.anexar(pdf);
      expect(await viewModel.enviar(), isTrue);
      expect(service.ultimoDocumento, pdf);
      expect(viewModel.atual?.status, StatusCandidatura.pendente);
      expect(viewModel.podeEnviar, isFalse);
      expect(viewModel.documento, isNull);
      viewModel.dispose();
    });

    test('reprovada permite reenviar; instrutor não envia', () async {
      final service = FakeCandidaturas([
        candidatura(1, status: StatusCandidatura.reprovada, motivo: 'Ilegível'),
      ]);
      final viewModel = CandidaturaViewModel(service: service, usuario: aluna);
      await viewModel.carregar();
      expect(viewModel.bloqueio, isNull);
      expect(viewModel.podeEnviar, isTrue);
      viewModel.dispose();

      final doInstrutor = CandidaturaViewModel(
        service: service,
        usuario: instrutor,
      );
      await doInstrutor.carregar();
      expect(doInstrutor.podeEnviar, isFalse);
      doInstrutor.dispose();
    });
  });

  group('ValidacaoCandidaturasViewModel', () {
    late FakeCandidaturas service;
    late ValidacaoCandidaturasViewModel viewModel;

    setUp(() async {
      service = FakeCandidaturas([
        candidatura(1),
        candidatura(2, nome: 'Bruno', status: StatusCandidatura.emAnalise),
        candidatura(3, nome: 'Clara', status: StatusCandidatura.aprovada),
      ]);
      viewModel = ValidacaoCandidaturasViewModel(service);
      await viewModel.carregar();
    });

    tearDown(() => viewModel.dispose());

    test('mostra as abertas por padrão e conta cada filtro', () {
      expect(viewModel.candidaturas.map((c) => c.id), [1, 2]);
      expect(viewModel.quantidade(FiltroCandidaturas.todas), 3);
      expect(viewModel.quantidade(FiltroCandidaturas.aprovadas), 1);
      viewModel.filtrar(FiltroCandidaturas.aprovadas);
      expect(viewModel.candidaturas.single.id, 3);
    });

    test('segue as transições do UC04', () async {
      final pendente = viewModel.porId(1)!;
      expect(await viewModel.colocarEmAnalise(pendente), isTrue);
      expect(viewModel.porId(1)!.status, StatusCandidatura.emAnalise);

      // Em análise não volta para análise.
      expect(await viewModel.colocarEmAnalise(viewModel.porId(1)!), isFalse);
      expect(viewModel.erroAcao, isNotNull);

      expect(await viewModel.aprovar(viewModel.porId(1)!), isTrue);
      expect(viewModel.porId(1)!.status, StatusCandidatura.aprovada);

      // Decidida não muda mais.
      expect(await viewModel.reprovar(viewModel.porId(3)!, 'x'), isFalse);
      expect(viewModel.erroAcao, 'Esta candidatura já foi decidida.');
    });

    test('reprovação exige justificativa', () async {
      final emAnalise = viewModel.porId(2)!;
      expect(await viewModel.reprovar(emAnalise, '  '), isFalse);
      expect(viewModel.erroAcao, contains('justificativa'));
      expect(viewModel.porId(2)!.status, StatusCandidatura.emAnalise);

      expect(await viewModel.reprovar(emAnalise, 'Documento ilegível'), isTrue);
      expect(viewModel.porId(2)!.motivoReprovacao, 'Documento ilegível');
      expect(viewModel.erroAcao, isNull);
    });

    test('falha recarrega a lista (candidatura removida)', () async {
      final pendente = viewModel.porId(1)!;
      service.lista = service.lista.where((c) => c.id != 1).toList();
      expect(await viewModel.aprovar(pendente), isFalse);
      expect(viewModel.erroAcao, 'A candidatura não existe.');
      expect(viewModel.porId(1), isNull);
    });
  });
}
