import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../regra_academica_exception.dart';
import 'academico_api_config.dart';

/// Erro devolvido pela API (ou falta de conexão, com [statusCode] nulo).
class ErroApi extends RegraAcademicaException {
  const ErroApi(super.mensagem, {this.statusCode});

  final int? statusCode;

  bool get semConexao => statusCode == null;
}

/// Cliente HTTP do módulo acadêmico: JSON em UTF-8 e erros já traduzidos em
/// mensagens para a tela.
///
/// A API responde erros de três formas: `ErrorResponseDTO` (campo `message`),
/// texto puro (controllers de avaliação e simulado) ou o erro padrão do
/// Spring, sem mensagem útil (ex.: 500).
class ClienteApiAcademico {
  ClienteApiAcademico({
    http.Client? client,
    String? baseUrl,
    this.limiteTempo = const Duration(seconds: 15),
  }) : _client = client ?? http.Client(),
       baseUrl = baseUrl ?? AcademicoApiConfig.baseUrl;

  final http.Client _client;
  final String baseUrl;
  final Duration limiteTempo;

  static const _cabecalhos = {
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
  };

  Uri _uri(String caminho, [Map<String, String>? consulta]) =>
      Uri.parse('$baseUrl$caminho').replace(queryParameters: consulta);

  Future<dynamic> get(String caminho, {Map<String, String>? consulta}) =>
      _enviar(() => _client.get(_uri(caminho, consulta), headers: _cabecalhos));

  Future<dynamic> post(String caminho, [Object? corpo]) => _enviar(
    () => _client.post(
      _uri(caminho),
      headers: _cabecalhos,
      body: corpo == null ? null : jsonEncode(corpo),
    ),
  );

  Future<dynamic> put(String caminho, Object corpo) => _enviar(
    () => _client.put(
      _uri(caminho),
      headers: _cabecalhos,
      body: jsonEncode(corpo),
    ),
  );

  Future<void> delete(String caminho) =>
      _enviar(() => _client.delete(_uri(caminho), headers: _cabecalhos));

  Future<dynamic> patch(String caminho, [Object? corpo]) => _enviar(
    () => _client.patch(
      _uri(caminho),
      headers: _cabecalhos,
      body: corpo == null ? null : jsonEncode(corpo),
    ),
  );

  /// `multipart/form-data` com campos de texto e um arquivo (ex.: PDF).
  Future<dynamic> postMultipart(
    String caminho, {
    required Map<String, String> campos,
    required String campoArquivo,
    required List<int> bytes,
    required String nomeArquivo,
  }) => _enviar(() async {
    final requisicao = http.MultipartRequest('POST', _uri(caminho))
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(campos)
      ..files.add(
        http.MultipartFile.fromBytes(
          campoArquivo,
          bytes,
          filename: nomeArquivo,
        ),
      );
    return http.Response.fromStream(await _client.send(requisicao));
  });

  /// Envia um formulário (`application/x-www-form-urlencoded`) sem seguir
  /// redirecionamentos e devolve a resposta crua: quem chama interpreta o
  /// status e o destino. Só a falta de conexão vira [ErroApi].
  Future<http.Response> postFormulario(
    String caminho,
    Map<String, String> campos,
  ) => _transmitir(() async {
    final requisicao = http.Request('POST', _uri(caminho))
      ..followRedirects = false
      ..headers['Accept'] = 'text/html,application/json'
      ..bodyFields = campos;
    return http.Response.fromStream(await _client.send(requisicao));
  });

  Future<http.Response> _transmitir(
    Future<http.Response> Function() requisicao,
  ) async {
    try {
      return await requisicao().timeout(limiteTempo);
    } on TimeoutException {
      throw const ErroApi(
        'A API demorou demais para responder. Tente novamente.',
      );
    } catch (_) {
      throw ErroApi(
        'Não foi possível conectar à API do ClickDrive em $baseUrl. '
        'Verifique se ela está rodando.',
      );
    }
  }

  Future<dynamic> _enviar(Future<http.Response> Function() requisicao) async {
    final resposta = await _transmitir(requisicao);

    final corpo = utf8.decode(resposta.bodyBytes);
    if (resposta.statusCode >= 200 && resposta.statusCode < 300) {
      if (corpo.trim().isEmpty) return null;
      try {
        return jsonDecode(corpo);
      } on FormatException {
        return corpo;
      }
    }
    throw ErroApi(
      _mensagemDeErro(resposta.statusCode, corpo),
      statusCode: resposta.statusCode,
    );
  }

  static String _mensagemDeErro(int status, String corpo) {
    final texto = corpo.trim();
    if (texto.isNotEmpty) {
      try {
        final json = jsonDecode(texto);
        if (json is Map<String, dynamic>) {
          final detalhes = json['details'];
          if (detalhes is List && detalhes.isNotEmpty) {
            return detalhes.join('\n');
          }
          final mensagem = json['message'];
          if (mensagem is String &&
              mensagem.trim().isNotEmpty &&
              status < 500) {
            return mensagem;
          }
        }
      } on FormatException {
        // Texto puro: a própria mensagem da regra de negócio.
        if (status < 500 && texto.length <= 300) return texto;
      }
    }
    if (status == 404) return 'Registro não encontrado na API.';
    if (status >= 500) {
      return 'A API encontrou um erro interno ($status). '
          'Confira os dados e tente novamente.';
    }
    return 'A API recusou a operação ($status).';
  }
}

/// Lista de itens de uma resposta que pode ser lista simples, página do
/// Spring (`content`) ou coleção HAL do Spring HATEOAS (`_embedded`).
List<Map<String, dynamic>> itensDaResposta(dynamic json) {
  if (json is List) return json.cast<Map<String, dynamic>>();
  if (json is Map<String, dynamic>) {
    final conteudo = json['content'];
    if (conteudo is List) return conteudo.cast<Map<String, dynamic>>();
    final embutidos = json['_embedded'];
    if (embutidos is Map<String, dynamic>) {
      for (final valor in embutidos.values) {
        if (valor is List) return valor.cast<Map<String, dynamic>>();
      }
    }
  }
  return const [];
}
