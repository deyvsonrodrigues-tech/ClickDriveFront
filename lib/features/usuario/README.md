# Usuário e candidatura — Dev 1

Módulo no padrão MVVM que consome a **clickDriveAPI**. Os modelos seguem os DTOs da API (`UsuarioResponseDTO`, `RegistroUsuarioDTO`, `AlunoResponseDTO`, `InstrutorProfissionalResponseDTO`, `InstrutorBuscaResponseDTO`, `CandidaturaResponseDTO`).

| Requisito | Perfil | Caminho no app |
| --- | --- | --- |
| RF01 Cadastro | Visitante | Login → "Cadastre-se" |
| RF02 Login e logout | Todos | Abertura do app → Login; Início → Sair |
| RF15 Perfil do aluno e do instrutor | Aluno / Instrutor | Início → Meu perfil / Perfil profissional |
| RF05 Buscar instrutores por categoria | Aluno | Início → Buscar instrutores |
| RF14 Alunos vinculados | Instrutor | Início → Meus alunos |
| RF03 Candidatura a instrutor | Aluno | Início → Seja instrutor |
| RF16 Validação de candidaturas | Admin | Início → Validar candidaturas |

## Consumo da API

| Funcionalidade | Rotas usadas |
| --- | --- |
| Cadastro | `POST /usuarios` (e `GET /usuarios` só para explicar e-mail repetido) |
| Login | `POST /login` (formulário) e `GET /usuarios` |
| Perfil | `GET`/`PUT /usuarios/{id}`, `GET`/`PUT /alunos/{id}`, `GET`/`PATCH /instrutores/{id}/profissional` |
| Busca | `GET /alunos/instrutores?categoria=&nome=&page=&size=` |
| Alunos vinculados | `GET /aulas/instrutor/{id}` (todas as páginas) e `GET /alunos/{id}` |
| Candidatura | `GET /candidaturas`, `POST /candidaturas` (multipart: `usuarioId`, `categoriaPretendida`, `file`) |
| Validação | `PATCH /candidaturas/{id}/em-analise`, `/aprovar`, `/reprovar` (`{motivo}`) e `GET /api/file/v1/downloadFile/{arquivo}` |

O endereço é o mesmo do módulo acadêmico: `--dart-define=API_BASE_URL=...` (padrão `http://localhost:8081`, ou `http://10.0.2.2:8081` no emulador Android). O cliente HTTP também é o mesmo (`ClienteApiAcademico`), que ganhou `patch`, `postMultipart` e `postFormulario`, sem mudar o que já existia.

## Como está organizado

- `models/`: `UsuarioSessao` e `PerfilUsuario`; `DadosAluno`, `PerfilProfissional`, `InstrutorEncontrado`, `AlunoVinculado`, `Pagina` e `categoriasCnh`; `Candidatura`, `StatusCandidatura` e `DocumentoAnexo`.
- `services/usuario_services.dart`: contratos que os ViewModels conhecem. `services/api/`: implementações da API. `usuario_servicos.dart`: monta tudo com um cliente HTTP.
- `services/validacao_usuario.dart`: regras de preenchimento, usadas como `validator` dos campos e conferidas de novo pelos services antes do envio.
- `view_models/`: um por tela, sem `material.dart`; `SessaoViewModel` guarda o usuário autenticado.
- `views/`: `AcessoScreen` (login ou menu), login, cadastro, perfil, busca, alunos vinculados, candidatura e validação (lista + detalhe). `views/widgets/`: selo de status, campos de categoria e data, formatação e o seletor de PDF e a abertura do documento (injetáveis nos testes).

## Integração com o restante do app

- `lib/main.dart` abre a `AcessoScreen`: primeiro o login, depois o menu (`InicioScreen`) do usuário.
- `InicioScreen` recebeu parâmetros **opcionais** (`usuario`, `usuarios`, `aoSair`, `aoAtualizarUsuario`). Sem eles, funciona exatamente como antes (é assim que os testes dos Devs 2 e 3 a usam). Com o usuário autenticado:
  - o seletor mostra só os perfis que ele tem na API (o Admin só aparece para quem tem `ADMIN`);
  - as entradas do Dev 1 aparecem em cada perfil, e há o botão Sair;
  - **simulados e avaliações (Dev 3)** passam a usar o id do usuário autenticado quando o módulo acadêmico está na API (`API_ALUNO_ID`/`API_INSTRUTOR_ID` continuam tendo prioridade, se definidos);
  - **agenda, solicitações e histórico de aulas (Dev 2)** continuam com a sessão de demonstração, porque o módulo de aulas é local e seus dados usam os ids 1 e 10.
- Na busca, "Ver agenda e solicitar aula" abre a `AgendaInstrutorScreen` do Dev 2 quando o módulo de aulas conhece o instrutor; senão, a tela explica que a agenda ainda não está integrada à API.

## Regras aplicadas

- **Cadastro:** nome, e-mail válido, telefone com DDD, senha de 6+ caracteres com confirmação, CPF válido, cidade e categoria (A–E) obrigatórios; data de nascimento opcional e no passado (`@Past`). Telefone e CPF vão só com dígitos.
- **Login:** e-mail e senha obrigatórios; sessão só na memória (sair ou fechar descarta).
- **Perfil:** salva só a parte que mudou. Valor da hora-aula maior que zero; o perfil profissional avisa quando está incompleto (a API cria o instrutor aprovado sem credenciamento e com valor 0).
- **Candidatura (UC03):** PDF obrigatório (até 100 MB, limite da API); bloqueada para quem já é instrutor ou tem candidatura pendente, em análise ou aprovada; reprovada permite reenviar. O arquivo vai com nome único (`candidatura-usuario-{id}-{instante}.pdf`), porque a API grava pelo nome enviado e sobrescreveria o documento de outro candidato com o mesmo nome.
- **Validação (UC04):** lista "Abertas" por padrão. Pendente → em análise; pendente ou em análise → aprovada/reprovada; decididas não mudam. Reprovar exige justificativa (até 500 caracteres). Se a API recusar, a lista é recarregada e a tela diz se a candidatura sumiu ou mudou de status.
- **Alunos vinculados (UC10):** só alunos com aula com o instrutor, com contagem por status, próxima aula marcada e última concluída.

## Limitações conhecidas (da API)

- **Sem token/JWT:** a API não tem login REST. O app usa o `POST /login` do painel web (redirecionamento = aceito; página com "E-mail ou senha incorretos" = recusado) e depois lê o usuário em `GET /usuarios`. As demais rotas da API são abertas, então não há como proteger o acesso só pelo app. A especificação pede JWT e senha criptografada; isso depende do backend.
- **Erros 500 sem mensagem** em e-mail repetido, candidatura duplicada e aprovação inválida: o app confere as regras antes e traduz esses 500 em mensagens claras.
- **RF16 "voltar para pendente":** a API não tem essa transição; o app oferece pendente → em análise → aprovada/reprovada.
- **Agenda pela API:** o módulo de aulas (Dev 2) ainda é local; instrutores encontrados na API só abrem agenda se existirem nos dados locais.
- **Flutter Web:** a API responde 403 ao preflight de CORS (conferido em 02/12/2026), então o app no navegador não alcança a API — vale para todos os módulos. Android, emulador e desktop não têm essa restrição.

## Testes

Em `test/features/usuario/`:

- `usuario_api_test.dart`: services com servidor simulado (formatos do Spring/HAL, corpos enviados, multipart, formulário de login sem redirecionamento, tradução dos 500, falta de conexão).
- `validacao_usuario_test.dart`, `usuario_view_models_test.dart`: regras e ViewModels.
- `usuario_fluxos_test.dart`: fluxos pela interface (login, cadastro, perfil profissional, alunos, busca → agenda, candidatura, validação) e layout em 360 px com texto a 130%. `fakes.dart` tem os serviços em memória usados **só** nos testes.
- `integracao_api_real_test.dart`: roteiro completo contra a API real, desligado por padrão:

```bash
flutter test test/features/usuario/integracao_api_real_test.dart --dart-define=API_INTEGRACAO_URL=http://localhost:8081
```

Executado em 02/12/2026 contra a clickDriveAPI local (`deyvsonrodrigues-tech/clickDriveAPI`, revisão 4049171) com banco H2 temporário: aprovado.
