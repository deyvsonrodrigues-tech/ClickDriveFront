import '../models/perfis.dart';
import 'regra_usuario_exception.dart';

/// Regras de preenchimento do módulo de usuário.
///
/// Cada função devolve a mensagem de erro ou `null` quando o valor é válido,
/// então servem direto como `validator` dos campos. Os services chamam
/// [exigir] antes de enviar, porque a API responde 500 sem mensagem para
/// parte dos dados inválidos.
class ValidacaoUsuario {
  ValidacaoUsuario._();

  /// Mínimo do `RegistroUsuarioDTO` (`@Size(min = 6)`).
  static const tamanhoMinimoSenha = 6;

  /// Limite de upload configurado na API (`spring.servlet.multipart`).
  static const tamanhoMaximoDocumento = 100 * 1024 * 1024;

  static const tamanhoMaximoMotivo = 500;

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String apenasDigitos(String texto) =>
      texto.replaceAll(RegExp(r'\D'), '');

  static String? obrigatorio(String? valor, String campo) =>
      (valor ?? '').trim().isEmpty ? 'Informe $campo.' : null;

  static String? nome(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Informe o nome.';
    if (texto.length < 3) return 'O nome precisa de pelo menos 3 letras.';
    return null;
  }

  static String? email(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Informe o e-mail.';
    if (!_email.hasMatch(texto)) return 'Informe um e-mail válido.';
    return null;
  }

  static String? senha(String? valor) {
    if ((valor ?? '').isEmpty) return 'Informe a senha.';
    if (valor!.length < tamanhoMinimoSenha) {
      return 'A senha precisa de pelo menos $tamanhoMinimoSenha caracteres.';
    }
    return null;
  }

  static String? confirmacaoSenha(String? valor, String senha) {
    if ((valor ?? '').isEmpty) return 'Confirme a senha.';
    if (valor != senha) return 'As senhas não conferem.';
    return null;
  }

  /// Telefone com DDD: 10 ou 11 dígitos.
  static String? telefone(String? valor) {
    final digitos = apenasDigitos(valor ?? '');
    if (digitos.isEmpty) return 'Informe o telefone.';
    if (digitos.length < 10 || digitos.length > 11) {
      return 'Informe o telefone com DDD (10 ou 11 dígitos).';
    }
    return null;
  }

  /// CPF com 11 dígitos e dígitos verificadores corretos.
  static String? cpf(String? valor) {
    final digitos = apenasDigitos(valor ?? '');
    if (digitos.isEmpty) return 'Informe o CPF.';
    if (digitos.length != 11 || RegExp(r'^(\d)\1{10}$').hasMatch(digitos)) {
      return 'Informe um CPF válido.';
    }
    final numeros = digitos.split('').map(int.parse).toList();
    int verificador(int tamanho) {
      var soma = 0;
      for (var i = 0; i < tamanho; i++) {
        soma += numeros[i] * (tamanho + 1 - i);
      }
      final resto = (soma * 10) % 11;
      return resto == 10 ? 0 : resto;
    }

    if (verificador(9) != numeros[9] || verificador(10) != numeros[10]) {
      return 'Informe um CPF válido.';
    }
    return null;
  }

  /// Data de nascimento opcional, mas sempre no passado (`@Past`).
  static String? dataNascimento(DateTime? data, {DateTime? hoje}) {
    if (data == null) return null;
    final agora = hoje ?? DateTime.now();
    if (!data.isBefore(DateTime(agora.year, agora.month, agora.day))) {
      return 'A data de nascimento precisa estar no passado.';
    }
    return null;
  }

  static String? categoria(String? valor) {
    if ((valor ?? '').isEmpty) return 'Escolha a categoria.';
    if (!categoriasCnh.contains(valor)) return 'Categoria inválida.';
    return null;
  }

  static String? credenciamento(String? valor) =>
      obrigatorio(valor, 'o credenciamento DETRAN');

  /// Valor da hora-aula em reais, maior que zero.
  static String? valorHora(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Informe o valor da hora-aula.';
    final numero = lerValor(texto);
    if (numero == null) return 'Informe um valor válido, como 95,00.';
    if (numero <= 0) return 'O valor da hora-aula precisa ser maior que zero.';
    return null;
  }

  /// Aceita "95", "95,50" e "1.250,00".
  static double? lerValor(String texto) {
    final normalizado = texto
        .trim()
        .replaceAll('R\$', '')
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(normalizado);
  }

  static String? motivoReprovacao(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Informe a justificativa da reprovação.';
    if (texto.length > tamanhoMaximoMotivo) {
      return 'A justificativa pode ter até $tamanhoMaximoMotivo caracteres.';
    }
    return null;
  }

  /// Documento da candidatura: obrigatório, em PDF e dentro do limite.
  static String? documento(String? nome, int? tamanho) {
    if (nome == null || tamanho == null) {
      return 'Anexe a documentação em PDF.';
    }
    if (!nome.toLowerCase().endsWith('.pdf')) {
      return 'A documentação precisa estar em PDF.';
    }
    if (tamanho == 0) return 'O arquivo escolhido está vazio.';
    if (tamanho > tamanhoMaximoDocumento) {
      return 'O arquivo passa do limite de 100 MB aceito pela API.';
    }
    return null;
  }

  /// Lança [RegraUsuarioException] com o primeiro erro encontrado.
  static void exigir(List<String?> erros) {
    for (final erro in erros) {
      if (erro != null) throw RegraUsuarioException(erro);
    }
  }
}
