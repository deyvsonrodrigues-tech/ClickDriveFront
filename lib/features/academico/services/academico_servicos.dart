import 'package:http/http.dart' as http;

import '../../aulas/services/aula_service_local.dart';
import 'academico_services.dart';
import 'api/academico_api_config.dart';
import 'api/avaliacao_service_api.dart';
import 'api/cliente_api.dart';
import 'api/dica_service_api.dart';
import 'api/questao_service_api.dart';
import 'api/simulado_service_api.dart';
import 'avaliacao_service_local.dart';
import 'dica_service.dart';
import 'dica_service_local.dart';
import 'questao_service_local.dart';
import 'simulado_service_local.dart';

/// Conjunto de serviços do módulo acadêmico, todos da mesma fonte.
class AcademicoServicos {
  const AcademicoServicos({
    required this.dicas,
    required this.questoes,
    required this.simulados,
    required this.avaliacoes,
  });

  /// API ou dados locais, conforme `ACADEMICO_FONTE` (padrão: API).
  factory AcademicoServicos.criar({required AulaServiceLocal aulas}) =>
      AcademicoApiConfig.usarApi
      ? AcademicoServicos.api()
      : AcademicoServicos.local(aulas: aulas);

  /// Dados em memória; as avaliações usam as aulas locais do módulo de aulas.
  factory AcademicoServicos.local({required AulaServiceLocal aulas}) {
    final questoes = QuestaoServiceLocal();
    return AcademicoServicos(
      dicas: const DicaServiceLocal(),
      questoes: questoes,
      simulados: SimuladoServiceLocal(questoes: questoes),
      avaliacoes: AvaliacaoServiceLocal(aulas: aulas),
    );
  }

  /// clickDriveAPI, com um único cliente HTTP para o módulo.
  factory AcademicoServicos.api({http.Client? client, String? baseUrl}) {
    final api = ClienteApiAcademico(client: client, baseUrl: baseUrl);
    return AcademicoServicos(
      dicas: DicaServiceApi(api),
      questoes: QuestaoServiceApi(api),
      simulados: SimuladoServiceApi(api),
      avaliacoes: AvaliacaoServiceApi(api),
    );
  }

  final DicaService dicas;
  final QuestaoService questoes;
  final SimuladoService simulados;
  final AvaliacaoService avaliacoes;
}
