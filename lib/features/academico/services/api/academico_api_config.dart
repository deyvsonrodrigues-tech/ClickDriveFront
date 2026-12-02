import 'package:flutter/foundation.dart';

/// Configuração do consumo da clickDriveAPI pelo módulo acadêmico.
///
/// Tudo pode ser ajustado na execução com `--dart-define`:
/// - `ACADEMICO_FONTE=local` usa os dados em memória em vez da API;
/// - `API_BASE_URL=http://192.168.0.10:8081` muda o endereço da API;
/// - `API_ALUNO_ID` e `API_INSTRUTOR_ID` indicam os ids existentes no banco
///   da API enquanto não há login (o menu usa ids de demonstração).
class AcademicoApiConfig {
  AcademicoApiConfig._();

  static const _fonte = String.fromEnvironment(
    'ACADEMICO_FONTE',
    defaultValue: 'api',
  );
  static const _baseUrl = String.fromEnvironment('API_BASE_URL');
  static const _alunoId = int.fromEnvironment('API_ALUNO_ID');
  static const _instrutorId = int.fromEnvironment('API_INSTRUTOR_ID');

  static bool get usarApi => _fonte != 'local';

  static String get baseUrl {
    if (_baseUrl.isNotEmpty) return _baseUrl;
    // No emulador Android, 10.0.2.2 é o localhost da máquina.
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8081'
        : 'http://localhost:8081';
  }

  /// Id do aluno na API (o da sessão, se nenhum for definido).
  static int alunoId(int idSessao) => _alunoId > 0 ? _alunoId : idSessao;

  /// Id do instrutor na API (o da sessão, se nenhum for definido).
  static int instrutorId(int idSessao) =>
      _instrutorId > 0 ? _instrutorId : idSessao;
}
