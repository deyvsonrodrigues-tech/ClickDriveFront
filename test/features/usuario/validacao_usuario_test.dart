import 'package:clickdrive_front/features/usuario/services/validacao_usuario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CPF confere os dígitos verificadores', () {
    expect(ValidacaoUsuario.cpf('529.982.247-25'), isNull);
    expect(ValidacaoUsuario.cpf('52998224725'), isNull);
    expect(ValidacaoUsuario.cpf('529.982.247-24'), isNotNull);
    expect(ValidacaoUsuario.cpf('111.111.111-11'), isNotNull);
    expect(ValidacaoUsuario.cpf('123'), isNotNull);
    expect(ValidacaoUsuario.cpf(''), 'Informe o CPF.');
  });

  test('e-mail, senha e telefone', () {
    expect(ValidacaoUsuario.email('ana@email.com'), isNull);
    expect(ValidacaoUsuario.email('ana@email'), isNotNull);
    expect(ValidacaoUsuario.senha('12345'), contains('6 caracteres'));
    expect(ValidacaoUsuario.senha('123456'), isNull);
    expect(ValidacaoUsuario.confirmacaoSenha('abc', 'abd'), isNotNull);
    expect(ValidacaoUsuario.telefone('(62) 99999-0000'), isNull);
    expect(ValidacaoUsuario.telefone('(62) 3333-0000'), isNull);
    expect(ValidacaoUsuario.telefone('99999-0000'), isNotNull);
  });

  test('data de nascimento é opcional, mas no passado', () {
    final hoje = DateTime(2026, 12, 2);
    expect(ValidacaoUsuario.dataNascimento(null), isNull);
    expect(ValidacaoUsuario.dataNascimento(DateTime(2000), hoje: hoje), isNull);
    expect(ValidacaoUsuario.dataNascimento(hoje, hoje: hoje), isNotNull);
  });

  test('valor da hora-aula aceita formato brasileiro', () {
    expect(ValidacaoUsuario.lerValor('95'), 95);
    expect(ValidacaoUsuario.lerValor('95,50'), 95.5);
    expect(ValidacaoUsuario.lerValor('R\$ 1.250,00'), 1250);
    expect(ValidacaoUsuario.valorHora('0'), isNotNull);
    expect(ValidacaoUsuario.valorHora('abc'), isNotNull);
    expect(ValidacaoUsuario.valorHora('80,00'), isNull);
  });

  test('categoria, justificativa e documento', () {
    expect(ValidacaoUsuario.categoria('B'), isNull);
    expect(ValidacaoUsuario.categoria('Z'), isNotNull);
    expect(ValidacaoUsuario.categoria(null), isNotNull);
    expect(ValidacaoUsuario.motivoReprovacao('  '), isNotNull);
    expect(ValidacaoUsuario.motivoReprovacao('x' * 501), isNotNull);
    expect(ValidacaoUsuario.documento('docs.PDF', 10), isNull);
    expect(ValidacaoUsuario.documento('foto.png', 10), contains('PDF'));
    expect(ValidacaoUsuario.documento('docs.pdf', 0), contains('vazio'));
    expect(
      ValidacaoUsuario.documento(
        'docs.pdf',
        ValidacaoUsuario.tamanhoMaximoDocumento + 1,
      ),
      contains('100 MB'),
    );
    expect(ValidacaoUsuario.documento(null, null), isNotNull);
  });
}
