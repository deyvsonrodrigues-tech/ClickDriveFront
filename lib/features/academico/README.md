# Acadêmico, avaliações e banco de questões — Dev 3

Implementação local (sem HTTP), no padrão MVVM do projeto. Os dados ficam em memória e voltam ao estado inicial quando o app reinicia. Os modelos seguem os DTOs da clickDriveAPI (`QuestaoResponseDTO`, `OpcaoResponseDTO`, `SimuladoResponseDTO`, `AvaliacaoResponseDTO`, `DicaResponseDTO`) para facilitar a integração.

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

- `lib/shared/views/inicio_screen.dart` cria uma única instância de cada service: o banco de questões do Admin alimenta os simulados do aluno, e as avaliações usam as aulas de `AulaServiceLocal` (módulo de aulas). Assim, o que um perfil faz aparece para o outro sem reiniciar o app.
- O menu ganhou o perfil demonstrativo **Admin** (não é autenticação).
- As telas usam o novo design (proposta de UI aprovada) com os componentes compartilhados de `lib/shared/views/widgets/ui.dart`.
- Avaliar aula abre como painel inferior (bottom sheet) sobre a lista.
- Simulado em modo de foco: barras de progresso tocáveis para pular entre questões, alternativas com letras e rodapé Anterior/Próxima. O resultado tem anel de acertos e revisão que já abre as questões erradas; "Fazer novo simulado" sorteia outro direto.
- Banco de questões: no celular o editor abre em tela cheia; a partir de 960 px de largura, lista e editor ficam lado a lado.

## Limitações conhecidas

- Nos dados fictícios só a aula #3 da Mariana está concluída. O app ainda não tem como o instrutor marcar uma aula como concluída (a API já tem `PATCH /aulas/{id}/concluir`); isso cabe ao módulo de aulas.
- Sem integração HTTP: para integrar, crie services que chamem `/questoes`, `/simulados/gerar/{alunoId}`, `/simulados/finalizar` e `/avaliacoes`, mantendo as assinaturas usadas pelos ViewModels.
- A API envia o campo `correta` das opções ao gerar o simulado; ao integrar, a correção deve continuar no servidor.

## Organização

- `models/`: `Dica`, `CategoriaDica`, `Questao`, `Opcao`, `Simulado`, `Avaliacao`.
- `data/`: dicas e banco inicial de 12 questões.
- `services/`: regras locais (`QuestaoServiceLocal`, `SimuladoServiceLocal`, `AvaliacaoServiceLocal`, `DicaServiceLocal`) e `RegraAcademicaException`.
- `view_models/`: um por tela, sem dependência de widgets.
- `views/` e `views/widgets/`: telas e componentes (dica em destaque/linha, estrelas, anel de progresso), no novo design e usando os componentes de `lib/shared/views/widgets/ui.dart`.
- Testes em `test/features/academico/`: regras dos services, ViewModels e fluxos completos pela interface (aluno faz simulado; aluno avalia e instrutor vê; admin cadastra questão).
