# Acadêmico, avaliações e banco de questões — Dev 3

Módulo no padrão MVVM que consome a **clickDriveAPI** (padrão) ou, opcionalmente, dados locais em memória. Os modelos seguem os DTOs da API (`QuestaoResponseDTO`, `OpcaoResponseDTO`, `SimuladoResponseDTO`, `AvaliacaoResponseDTO`, `DicaResponseDTO`).

## Consumo da API

| Funcionalidade | Rotas usadas |
| --- | --- |
| Dicas | `GET /dicas/categorias`, `GET /dicas`, `GET /dicas/categoria/{id}` |
| Banco de questões | `GET /questoes`, `POST /questoes`, `PUT /questoes/{id}`, `DELETE /questoes/{id}` |
| Simulados | `POST /simulados/gerar/{alunoId}`, `POST /simulados/finalizar`, `GET /simulados` |
| Avaliações | `GET /avaliacoes`, `POST /avaliacoes` e, só leitura, `GET /alunos/{id}/aulas/historico?status=CONCLUIDA`, `GET /aulas/instrutor/{id}`, `GET /alunos/{id}` |

Configuração na execução (`--dart-define`):

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8081 --dart-define=API_ALUNO_ID=1 --dart-define=API_INSTRUTOR_ID=2
```

- `API_BASE_URL`: padrão `http://localhost:8081` (Web/desktop) ou `http://10.0.2.2:8081` (emulador Android).
- `API_ALUNO_ID` e `API_INSTRUTOR_ID`: ids existentes no banco da API, enquanto não há login (o menu usa ids de demonstração 1 e 10).
- `ACADEMICO_FONTE=local`: usa os dados em memória, sem API.

Como está organizado:

- `services/academico_services.dart`: contratos assíncronos (`QuestaoService`, `SimuladoService`, `AvaliacaoService`; Dicas usa `DicaService`). Os ViewModels só conhecem esses contratos.
- `services/api/`: `ClienteApiAcademico` (JSON em UTF-8, tempo limite de 15 s e erros traduzidos: `ErrorResponseDTO`, texto puro, 500 sem mensagem e falta de conexão viram `ErroApi`, com mensagem pronta para a tela) e um service por funcionalidade.
- `services/academico_servicos.dart`: escolhe API ou local. O menu (`InicioScreen`) recebe esse conjunto; nos testes, ao injetar o serviço de aulas, ele usa os dados locais.
- `services/validacao.dart`: regras de questão e avaliação conferidas antes de enviar (a API responde 500 sem mensagem para questão inválida).
- As telas mostram carregamento, erro com "Tentar novamente" e puxar para atualizar; botões ficam bloqueados durante o envio.

O fluxo inteiro foi conferido contra a API real (com banco H2 temporário): dicas, criar/editar/excluir questão, gerar e finalizar simulado, histórico, avaliar aula concluída, recusa de avaliação duplicada, visão do instrutor e API fora do ar.

| Requisito | Perfil | Caminho no app |
| --- | --- | --- |
| RF04 Dicas de trânsito | Todos | Início → Dicas de trânsito |
| RF10 Realizar simulado | Aluno | Início → Simulados → Iniciar simulado |
| RF11 Resultado do simulado | Aluno | Ao finalizar, ou Simulados → Meus resultados |
| RF09 Avaliação de aula | Aluno avalia; Instrutor consulta | Início → Avaliar aulas / Avaliações recebidas |
| RF18 Banco de questões | Admin | Início → Admin → Banco de questões |

## Regras

- **Simulado:** sorteia 5 questões distintas; aprovado com pelo menos 4 acertos (70%), igual ao `SimuladoService` da API. Todas as questões precisam de resposta para finalizar, e o simulado não pode ser finalizado duas vezes. Sair no meio pede confirmação e descarta o simulado. A prova guarda uma cópia das questões, então editar o banco não altera um simulado em andamento.
- **Resultado:** pontuação, percentual, situação e revisão de cada questão com a resposta dada e a correta.
- **Avaliação:** só o aluno da aula avalia, só aulas `CONCLUIDA`, nota de 1 a 5, comentário opcional de até 500 caracteres e uma avaliação por aula (regras do `AvaliacaoService` da API, mais a exigência de aula concluída do RF09). O instrutor vê a média e os comentários.
- **Banco de questões:** de 4 a 5 opções (diagrama de classes), exatamente uma correta, sem opções repetidas, categoria entre as da prova teórica. Com menos de 5 questões no banco o aluno não consegue iniciar simulado, e a tela do Admin avisa isso.

## Integração com o restante do app

- `lib/shared/views/inicio_screen.dart` cria um único `AcademicoServicos`: o banco de questões do Admin alimenta os simulados do aluno. Com a API, as avaliações usam as aulas concluídas da API; no modo local, as de `AulaServiceLocal` (módulo de aulas).
- O menu ganhou o perfil demonstrativo **Admin** (não é autenticação).
- As telas usam o novo design (proposta de UI aprovada) com os componentes compartilhados de `lib/shared/views/widgets/ui.dart`.
- Avaliar aula abre como painel inferior (bottom sheet) sobre a lista.
- Simulado em modo de foco: barras de progresso tocáveis para pular entre questões, alternativas com letras e rodapé Anterior/Próxima. O resultado tem anel de acertos e revisão que já abre as questões erradas; "Fazer novo simulado" sorteia outro direto.
- Banco de questões: no celular o editor abre em tela cheia; a partir de 960 px de largura, lista e editor ficam lado a lado.

## Limitações conhecidas

Da API (fora do módulo acadêmico do app):

- **Simulado:** a API não guarda as respostas nem marca a finalização (a data é a da geração). O app lembra, durante a sessão, as respostas e os simulados finalizados; simulados antigos aparecem no histórico quando têm pontuação, e a revisão deles não mostra "sua resposta". Um simulado finalizado com 0 acertos em outra sessão não é distinguível de um abandonado.
- **Correção:** `POST /simulados/gerar` devolve o campo `correta` das opções ao app. A correção continua no servidor, mas o gabarito trafega para o aluno.
- **Questão usada em simulado** não pode ser excluída (a API responde 500); o app explica isso ao Admin.
- **`POST /simulados/gerar`** gera com menos de 5 questões se o banco tiver menos; o app aceita o total que vier.
- **`POST /aulas`** (módulo de aulas da API) falha com 500 porque não preenche o status; aulas devem ser criadas pelo fluxo do aluno (`POST /alunos/{id}/aulas`).
- **CORS:** a liberação para o Flutter Web depende de `config/CorsConfig.java`, que está no repositório da API local mas ainda **não foi commitado** (o commit "correções, cors!" só trouxe a propriedade).
- **Login:** sem autenticação, os ids do aluno e do instrutor vêm do `--dart-define`.

Do app:

- O módulo de aulas continua local; ele não marca aulas como concluídas, então no modo local só a aula #3 dos dados fictícios pode ser avaliada.

## Organização

- `models/`: `Dica`, `CategoriaDica`, `Questao`, `Opcao`, `Simulado`, `Avaliacao`.
- `data/`: dicas e banco inicial de 12 questões.
- `services/`: contratos, implementações locais (`*ServiceLocal`), `api/` (implementações da API), validação e `RegraAcademicaException`.
- `view_models/`: um por tela, sem dependência de widgets.
- `views/` e `views/widgets/`: telas e componentes (dica em destaque/linha, estrelas, anel de progresso), no novo design e usando os componentes de `lib/shared/views/widgets/ui.dart`.
- Testes em `test/features/academico/`: regras dos services locais, camada de API com servidor simulado (`api_services_test.dart`: formatos de erro, falta de conexão, páginas HAL/Spring, corpos das requisições), ViewModels e fluxos completos pela interface.
