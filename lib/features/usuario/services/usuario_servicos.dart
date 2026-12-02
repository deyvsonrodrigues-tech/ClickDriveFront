import 'package:http/http.dart' as http;

import '../../academico/services/api/cliente_api.dart';
import 'api/alunos_vinculados_service_api.dart';
import 'api/autenticacao_service_api.dart';
import 'api/busca_instrutores_service_api.dart';
import 'api/candidatura_service_api.dart';
import 'api/perfil_service_api.dart';
import 'usuario_services.dart';

/// Conjunto de serviços do módulo de usuário.
///
/// Usa o mesmo cliente HTTP do módulo acadêmico (`ClienteApiAcademico`): mesmo
/// endereço (`API_BASE_URL`), tempo limite e tradução de erros.
class UsuarioServicos {
  const UsuarioServicos({
    required this.autenticacao,
    required this.perfil,
    required this.buscaInstrutores,
    required this.alunosVinculados,
    required this.candidaturas,
  });

  factory UsuarioServicos.api({http.Client? client, String? baseUrl}) {
    final api = ClienteApiAcademico(client: client, baseUrl: baseUrl);
    return UsuarioServicos(
      autenticacao: AutenticacaoServiceApi(api),
      perfil: PerfilServiceApi(api),
      buscaInstrutores: BuscaInstrutoresServiceApi(api),
      alunosVinculados: AlunosVinculadosServiceApi(api),
      candidaturas: CandidaturaServiceApi(api),
    );
  }

  final AutenticacaoService autenticacao;
  final PerfilService perfil;
  final BuscaInstrutoresService buscaInstrutores;
  final AlunosVinculadosService alunosVinculados;
  final CandidaturaService candidaturas;
}
