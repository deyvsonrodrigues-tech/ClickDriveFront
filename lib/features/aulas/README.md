# Aulas e agenda — Dev 2

As telas usam a interface `AulaService`, com duas implementações:

- `AulaServiceApi` (`services/api/`): consome a clickDriveAPI. É a fonte usada no fluxo normal, depois do login do Dev 1, quando `ACADEMICO_FONTE` não é `local`.
- `AulaServiceMemoria`: envolve o `AulaServiceLocal` (dados fictícios em memória). É usada no modo de demonstração do menu, com `--dart-define=ACADEMICO_FONTE=local`, e nos testes.

O texto abaixo da seção "Integração com a API" registra a entrega original, que era apenas local.

## Integração com a API

Contratos conferidos no código da [deyvsonrodrigues-tech/clickDriveAPI, revisão 594089c](https://github.com/deyvsonrodrigues-tech/clickDriveAPI/tree/594089c835197193e30af7a7276ad68fdec6a194) e exercitados contra essa API rodando localmente (H2 em memória, porta 8081).

| Operação | Endpoint |
| --- | --- |
| Aulas do aluno / do instrutor | `GET /aulas/aluno/{id}`, `GET /aulas/instrutor/{id}` (`size=500`) |
| Detalhe (aluno) | `GET /alunos/{alunoId}/aulas/{id}` |
| Detalhe (instrutor) | `GET /aulas/{id}`, com conferência de que a aula é do instrutor |
| Dados do instrutor (nome, categoria, valor da hora, aprovação) | `GET /instrutores/{id}/profissional` |
| Nome do aluno | `GET /alunos/{id}` |
| Disponibilidades | `GET /instrutores/{id}/disponibilidades`, `POST`, `PUT /{dispId}`, `DELETE /{dispId}` |
| Solicitar aula (RF07) | `POST /alunos/{alunoId}/aulas` com `instrutorId`, `data`, `horario`, `categoriaVeiculo` |
| Cancelar aula (RF19) | `PATCH /alunos/{alunoId}/aulas/{id}/cancelar` |
| Aceitar / recusar (RF13) | `PATCH /aulas/{id}/confirmar`, `PATCH /aulas/{id}/cancelar` |
| Concluir aula (libera a avaliação do RF09) | `PATCH /aulas/{id}/concluir` |

Decisões e divergências na integração:

- `GET /alunos/{id}/aulas/historico` e `GET /instrutores/{id}/agenda/semana` não são usados: a API guarda as respostas em cache e não limpa o cache quando o status da aula muda. Foi confirmado que o histórico continuava `SOLICITADA` depois do aceite. As listas usam `/aulas/aluno/{id}` e `/aulas/instrutor/{id}`, que não têm cache.
- Os horários livres são calculados no aplicativo: blocos de 1 hora dentro de cada disponibilidade ativa, depois do horário atual e sem sobrepor aulas ativas do instrutor ou do aluno. A API não tem endpoint de horários livres.
- O cancelamento pela API exige 1 dia (24 horas) de antecedência, regra do `AlunoAulaService`. O aplicativo mostra esse prazo. A UC07 fala em 12 horas, regra mantida apenas nos dados locais. A divergência precisa ser decidida pela equipe.
- A API não tem local de encontro, observações nem justificativa de recusa. Com a API, esses campos não aparecem e a recusa só pede confirmação.
- A proteção da UC09 (não editar ou remover disponibilidade com aula futura solicitada ou confirmada) e a checagem de sobreposição são feitas no aplicativo antes da chamada, porque a API não protege a remoção.
- A ação "Concluir aula" foi adicionada para o instrutor, depois do início da aula, porque a avaliação do RF09 só aceita aulas concluídas.
- O ID usado nas chamadas é o do usuário logado (`@MapsId`: id do aluno = id do instrutor = id do usuário).

Testes:

- `test/features/aulas/aula_service_api_test.dart`: contratos HTTP com `MockClient` (caminhos, corpos, erros, regras).
- `test/integracao/clickdrive_fluxos_api_real_test.dart`: fluxos entre módulos contra a API real. É ignorado por padrão; para rodar, suba a API e execute `flutter test --dart-define=API_INTEGRACAO_URL=http://localhost:8081 test/integracao`. Ele cria dados, então use somente uma base de teste.

## Evidência e rastreabilidade

A atribuição vem do [README do frontend](https://github.com/pedroh-1/ClickDriveFront/blob/5fc9ea5/README.md), seção **DEV 2 — Aulas e Agenda — João Kevin**, linhas 93–98. Os protótipos confirmam conteúdo e sequência; não foram usados como prova de autoria. A consulta às issues do frontend e dos dois repositórios de backend não retornou issues. Não foi encontrado outro backlog versionado nem `AGENTS.md` aplicável.

| Fluxo confirmado | Requisito / rastreabilidade | Caso de uso | Caminho no aplicativo |
| --- | --- | --- | --- |
| Agenda do instrutor | RF06 / REQ-006 | UC06, parte da agenda | Início → Aluno → Agenda do instrutor |
| Solicitação de agendamento | RF07 / REQ-007 | UC07 | Agenda → horário livre → Solicitar aula → detalhes |
| Histórico e cancelamento | RF08, RF19 / REQ-008, REQ-019 | UC10, UC07 | Início → Aluno → Minhas aulas → detalhes |
| Gerenciar disponibilidade | RF12 / REQ-012 | UC09 | Início → Instrutor → Disponibilidade → Adicionar horário / Editar / Remover |
| Aceitar ou recusar aulas | RF13 / REQ-013 | UC08 | Início → Instrutor → Solicitações de aula → detalhes → Aceitar / Recusar |

O PDF [`docs/modelo_de_negocios.pdf`](../../../docs/modelo_de_negocios.pdf) é a Especificação de Requisitos de Software, versão 1.0. Foram consultadas as seções 3.1, 5.1, 5.2, 7.1 e 8: páginas físicas 10–11, 24–30, 38–40 e 62–66; protótipos das figuras 37–40 nas páginas físicas 69–71. O documento original permanece intacto.

Antes da implementação, o frontend continha apenas Dicas, com `StatefulWidget`/`setState`, serviços locais, `Navigator`/`MaterialPageRoute`, Material e tema claro/escuro baseado em `0xFF1E5AA8`. Esses padrões foram mantidos, incluindo margens de 16 px e largura máxima de 720 px. O destino `lib/features/aulas/` segue a divisão prevista no README, sem mover o trabalho dos demais desenvolvedores. A única mudança no código existente é o ponto inicial em `lib/main.dart`.

## Contratos consultados e decisões

Backend consultado somente pelo GitHub, sem alterações:

- [pedroh-1/clickDriveAPI, revisão 81a8189](https://github.com/pedroh-1/clickDriveAPI/tree/81a8189673472346f5b62f043685959ceb0660c3), do mesmo proprietário do frontend: `AulaModel`, `DisponibModel`, `StatusAulaModel`, DTOs e serviço de aulas.
- [deyvsonrodrigues-tech/clickDriveAPI, revisão 594089c](https://github.com/deyvsonrodrigues-tech/clickDriveAPI/tree/594089c835197193e30af7a7276ad68fdec6a194), da mesma equipe identificada no README, com contratos adicionais: `AulaAlunoRequestDTO`, `AulaAlunoResponseDTO`, `AgendaSemanaResponseDTO`, `AgendaDiaResponseDTO`, `DisponibilidadeInstrutorRequestDTO`, `DisponibilidadeInstrutorResponseDTO`, `IntervaloHorarioVO`, `AlunoAulaService` e `InstrutorGestaoService`.

| Divergência | Decisão nesta demonstração |
| --- | --- |
| UC07 especifica antecedência mínima de 12 horas; `AlunoAulaService` usa `minusDays(1)` (24 horas). | Seguir UC07/RF19: permitir exatamente 12 horas e bloquear abaixo disso, revalidando ao confirmar. Alinhar a regra com o backend antes de integrar. |
| UC08 e protótipos falam em “recusada”; o enum possui apenas `SOLICITADA`, `CONFIRMADA`, `CONCLUIDA`, `CANCELADA`. | Recusar resulta em `CANCELADA`, conforme `AulaService.alterarStatusAula`. A justificativa local aparece nos detalhes. Não foi inventado um status de API. |
| Modelo lógico tem disponibilidade por data/status; entidade e DTOs usam `diasSemana`, `horario`, `horaFim`, `ativo`. | Disponibilidade semanal recorrente e ativa, com data concreta na agenda de consulta. Categoria vem do instrutor. |
| UC07/UC08 pedem local, observações e justificativa, ausentes nos DTOs de aula. | Guardar esses campos apenas no modelo local da demonstração. Nenhuma serialização ou contrato HTTP foi criado. |
| Modelo lógico inclui fim da aula e vínculo à disponibilidade; `AulaModel` só tem data, horário inicial, categoria, aluno, instrutor e status. Protótipos exibem durações variadas. | Convenção explícita de 1 hora para demonstração, mostrada na interface. O campo Dart `inicio` reúne data e horário. Intervalos inteiros precisam caber na disponibilidade. |
| UC09 exige proteção de aulas confirmadas; o serviço recente verifica sobreposição de disponibilidades, mas não protege aulas na remoção. | Bloquear edição/remoção de todo intervalo com aula futura solicitada ou confirmada. Também bloquear novos intervalos sobre aulas existentes e sobreposição de intervalos. |
| UC07/UC08 mencionam notificações e autenticação; o frontend ainda não possui essas funcionalidades. | Feedback visual local e dados compartilhados entre as duas entradas demonstrativas. Sem envio de notificações nem criação de login fictício. |

O serviço valida vínculos por perfil e ID em consultas de aulas e ações. O seletor do menu é exclusivamente demonstrativo, sem representar autenticação. O futuro fluxo de busca do Dev 1 pode abrir `AgendaInstrutorScreen` com o ID do instrutor; a entrada atual usa Carlos Eduardo como exemplo aprovado. RF05, RF09, RF14 e módulos financeiros não foram implementados.

## Organização e validação

- `data/`: sessões, instrutores e registros fictícios com datas relativas ao dia de execução.
- `models/`: aula, estados, sessão demonstrativa e disponibilidade.
- `services/`: regras locais e relógio injetável para testar prazos.
- `view_models/`: estado e ações de cada tela (MVVM), sem dependência de widgets.
- `views/`: agenda, solicitação, histórico/solicitações, detalhes, disponibilidade e editor.
- `views/widgets/`: estrutura de página, avisos, cards, estados e formatação.
- `lib/shared/views/inicio_screen.dart` e `lib/shared/view_models/inicio_view_model.dart`: menu mínimo com entradas por perfil e acesso preservado a Dicas.
- `test/features/aulas/`: regras de conflito, prazo, isolamento, transições, ViewModels e fluxos de navegação.

Verificação inicial, antes das alterações: `flutter analyze` sem problemas e os 9 testes existentes aprovados.

Verificação final em 29/11/2026, Flutter 3.47.4 / Dart 3.13.3:

- Formatação limitada aos 15 arquivos Dart novos/alterados.
- `flutter analyze`: nenhum problema.
- `flutter test`: 26 testes aprovados, sendo 9 existentes, 12 novos testes de regras e 5 novos testes de widgets.
- Nos testes de widgets, os fluxos partem do menu normal e exercitam avanço/retorno, solicitação com validação, aceite, recusa com justificativa, atualização entre perfis, cancelamento, filtros de status, CRUD de disponibilidade e preservação do acesso a Dicas. Um cenário usa 360 × 800 e escala de texto 1,3. Isso é execução automatizada de widgets, não uma verificação manual em dispositivo.
- `flutter build web`: concluído, com saída em `build/web`; o dry run de Wasm também passou.
- `flutter devices`: Windows, Chrome e Edge disponíveis. O servidor de desenvolvimento iniciou em `127.0.0.1:7357`, mas a automação do Chrome falhou com `Browser attachment requires a network policy. Update the Codex desktop app to the latest version and retry.` Portanto, o percurso manual no navegador/dispositivo permanece pendente por limitação do ambiente. O servidor foi encerrado após a verificação.
- A primeira execução após a implementação apontou 7 avisos de estilo e falhas dos novos testes ao localizar controles fora da área renderizada. Foram corrigidos os blocos condicionais e a rolagem dos testes; essas falhas não existiam no baseline. As verificações finais passaram.
- O sandbox inicialmente bloqueou o cache do SDK, downloads das ferramentas de PDF e o lock do Git ao restaurar arquivos gerados. As mesmas ações foram concluídas com permissão ampliada, sem alterações em dependências/configurações do aplicativo.

O filtro por período e seus seletores de data foram conferidos no código, mas não percorridos manualmente em dispositivo. As divergências de contrato da tabela acima precisam ser conciliadas antes de uma futura integração, que está fora deste escopo.

Para repetir: `flutter analyze`, `flutter test` e `flutter run -d chrome`. No menu, solicite uma aula como Aluno, volte ao início, selecione Instrutor e aceite ou recuse a mesma aula. Ao voltar para Aluno → Minhas aulas, a decisão estará refletida. Para validar disponibilidade, cadastre um intervalo livre, confira a agenda do aluno, edite e remova; intervalos ocupados devem mostrar o bloqueio.
