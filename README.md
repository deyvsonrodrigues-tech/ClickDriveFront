# ClickDrive - CNH Facilitada 

**Trabalho Acadêmico de Programação para dispositivos móveis**

**Membros do Grupo:**
* Deyvson Mendes Rodrigues
* João Kevin Dias Santos
* Pedro Henrique Nunes Oliveira

---

## 1. DESCRIÇÃO DO PROBLEMA

A gestão de Centros de Formação de Condutores (Autoescolas) enfrenta desafios significativos devido à fragmentação de processos manuais. A dificuldade em acompanhar o progresso pedagógico dos alunos (aulas e simulados), o controle financeiro impreciso de aulas realizadas e a falta de canais de feedback estruturados comprometem a eficiência operacional e a qualidade do ensino. O **ClickDrive** resolve esses problemas centralizando a jornada do aluno, do instrutor e da administração em uma única plataforma digital.

---

## 2. REQUISITOS E CASOS DE USO

### Requisitos Funcionais (RF):
* | **RF01** | Cadastro de novos usuários | Essencial | Usuário comum | Permitir que uma pessoa se registre na plataforma fornecendo nome, e-mail, senha e telefone. |
* | **RF02** | Autenticação de usuários | Importante | Usuário comum | Permitir que o usuário conecte-se e desconecte-se do sistema de forma segura. |
* | **RF03** | Solicitar candidatura a instrutor | Essencial | Usuário comum | Permitir que um usuário envie documentação e solicite aprovação como instrutor. |
* | **RF04** | Visualização de dicas categorizadas | Essencial | Usuário comum | Permitir que o usuário visualize dicas de trânsito organizadas por categorias. |
* | **RF05** | Buscar instrutores por categoria | Essencial | Aluno | Permitir que o aluno busque instrutores disponíveis por categoria de veículo. |
* | **RF06** | Visualizar agenda de instrutor | Essencial | Aluno | Permitir que o aluno visualize a disponibilidade de um instrutor específico. |
* | **RF07** | Solicitar agendamento de aula | Essencial | Aluno | Permitir que o aluno solicite o agendamento de uma aula prática. |
* | **RF08** | Visualizar histórico de aulas | Essencial | Aluno | Permitir que o aluno visualize o histórico de aulas e respectivos status. |
* | **RF09** | Realizar avaliação de aula | Essencial | Aluno | Permitir que o aluno atribua nota e comentário após a conclusão de uma aula. |
* | **RF10** | Realizar simulados teóricos | Essencial | Aluno | Permitir que o aluno realize simulados de provas teóricas do DETRAN. |
* | **RF11** | Visualizar resultado do simulado | Essencial | Aluno | Permitir que o aluno visualize resultado, pontuação e situação de aprovação no simulado. |
* | **RF12** | Gerenciar disponibilidade | Essencial | Instrutor | Permitir que o instrutor cadastre e altere seus dias e horários disponíveis. |
* | **RF13** | Aceitar ou recusar solicitações de aula | Essencial | Instrutor | Permitir que o instrutor confirme ou recuse solicitações de aula. |
* | **RF14** | Visualizar alunos vinculados | Essencial | Instrutor | Permitir que o instrutor visualize alunos vinculados às suas aulas. |
* | **RF15** | Gerenciar perfil profissional | Essencial | Instrutor | Permitir que o instrutor atualize valor da hora, credenciamento DETRAN e categoria. |
* | **RF16** | Validar candidatura de instrutor | Essencial | Administrador | Permitir que o administrador altere o status da candidatura para pendente, em análise, aprovada ou reprovada. |
* | **RF17** | Processar pagamento de aulas | Essencial | Administrador | Permitir que o sistema processe o pagamento das aulas e gere o registro financeiro. |
* | **RF18** | Gerenciar banco de questões | Essencial | Administrador | Permitir que o administrador insira, edite e remova questões dos simulados. |
* | **RF19** | Cancelar aula com antecedência | Essencial | Aluno | Permitir que o aluno cancele uma aula com até 12 horas de antecedência. |

### Casos de Uso :
<img width="1152" height="797" alt="Captura de tela 2026-06-15 214540" src="https://github.com/user-attachments/assets/75c614b3-c7a4-4cf8-aab9-b175466d6b90" />
<img width="803" height="472" alt="Captura de tela 2026-06-15 214558" src="https://github.com/user-attachments/assets/e85e71d4-ba7e-4e0e-9333-cd74e8008f6d" />
<img width="1153" height="692" alt="Captura de tela 2026-06-15 214612" src="https://github.com/user-attachments/assets/ba53e74b-1eb9-4d22-bd0f-1f95e2ce2332" />


---

## 3. DIAGRAMAS DE CLASSE E MODELAGEM

### 3.1 Diagrama de Classes (Lógica de Negócio)

<img width="1126" height="787" alt="Captura de tela 2026-06-15 214644" src="https://github.com/user-attachments/assets/5c81f500-9213-4bd1-bd4d-61038b49c569" />


### 3.2 DER (Diagrama Entidade Relacionamento)

<img width="800" height="727" alt="image" src="https://github.com/user-attachments/assets/c2b97c1a-1aa2-475e-869c-07386aa24de6" />


---

## 4. EXPLICAÇÃO DA IMPLEMENTAÇÃO

O projeto foi desenvolvido utilizando o ecossistema **Spring Boot**, adotando as seguintes práticas:

*   **Padrão MVC e Layered Architecture:** Separação clara entre Controladores (entrada de dados), Serviços (regras de negócio) e Repositórios (acesso ao banco).
*   **Mapeamento DTO (Data Transfer Object):** Utilização de `records` Java e **MapStruct** para garantir que as entidades de banco de dados não sejam expostas diretamente na API, aumentando a segurança e flexibilidade.
*   **Bean Validation:** Implementação de validações rigorosas (@NotBlank, @NotNull, @Size) para garantir a integridade dos dados recebidos.
*   **Gestão de Estados:** Uso de Enums para controlar ciclos de vida complexos, como o status de pagamentos (PENDENTE, PAGO, ESTORNADO, CANCELADO).
*   **Testes Unitários:** Implementação de testes seguindo o padrão **AAA (Arrange, Act, Assert)** com JUnit e Mockito.

---

## 6. CONCLUSÃO

O ClickDrive atende aos requisitos propostos para a modernização da gestão de autoescolas. A arquitetura robusta permite a escalabilidade do sistema para novas funcionalidades, como um aplicativo mobile para alunos. A implementação de simulados automatizados e o controle financeiro rígido demonstram a aplicação prática de conceitos avançados de engenharia de software e padrões de projeto.

---

# Divisão de Telas — ClickDrive (Flutter)

## 👨‍💻 DEV 1 — Usuário e Candidatura - Deyvson
* **Login e Cadastro** (`RF01`, `RF02`)
* **Perfil do Aluno e Instrutor** (`RF15`)
* **Busca de Instrutores por Categoria** (`RF05`)
* **Alunos Vinculados ao Instrutor** (`RF14`)
* **Candidatura a Instrutor** (`RF03`)
* **[Admin] Validação de Candidaturas** (`RF16`)

---

## 👨‍💻 DEV 2 — Aulas e Agenda - João Kevin
* **Agenda do Instrutor** (`RF06`)
* **Solicitação de Agendamento de Aula** (`RF07`)
* **Histórico e Cancelamento de Aulas** (`RF08`, `RF19`)
* **[Instrutor] Gerenciar Disponibilidade** (`RF12`)
* **[Instrutor] Aceitar ou Recusar Aulas** (`RF13`)

---

## 👨‍💻 DEV 3 — Acadêmico, Avaliações e Financeiro - Pedro
* **Dicas de Trânsito** (`RF04`)
* **Realização de Simulado** (`RF10`)
* **Resultado do Simulado** (`RF11`)
* **Avaliação de Aula** (`RF09`)
* **[Admin] Banco de Questões** (`RF18`)

---

## 📁 Estrutura de Pastas (`lib/`)
```text
lib/
├── core/          # Configuração da API, rotas e tema
├── shared/        # Widgets reutilizáveis e menu principal
└── features/
    ├── usuario/   # Telas e serviços do DEV 1
    ├── aulas/     # Telas e serviços do DEV 2
    └── academico/ # Telas e serviços do DEV 3
```

### Arquitetura MVVM

Cada feature (e o `shared/`) segue o padrão **Model–View–ViewModel**:

```text
features/<feature>/
├── models/        # Model: entidades (ex.: Aula, Dica)
├── data/          # Model: dados fictícios usados enquanto não há API
├── services/      # Model: regras e acesso aos dados (local hoje, API depois)
├── view_models/   # ViewModel: estado da tela e ações (ChangeNotifier)
└── views/         # View: telas que só desenham o estado do ViewModel
    └── widgets/   # View: componentes visuais reutilizados pelas telas
```

Regras:
- A **View** cria o seu ViewModel, escuta com `ListenableBuilder` e repassa os eventos (toques, textos). Navegação, diálogos e `SnackBar` ficam na View.
- O **ViewModel** não importa `material.dart` nem conhece widgets; chama os services, guarda o estado e avisa a View com `notifyListeners()`.
- Os **services** não conhecem a interface. Trocar o service local pelo da API não muda Views nem ViewModels.
- Todo ViewModel tem testes de unidade em `test/features/<feature>/`.

### Identidade visual

A interface segue a proposta de UI aprovada (vermelho suave como destaque, neutros quentes, fonte Plus Jakarta Sans). Use sempre os recursos compartilhados em vez de cores e estilos soltos:

- `lib/core/tema.dart`: paleta (`AppCores`), medidas (`AppMedidas`: raios 12/16, margem 20, largura máxima 720) e o tema global (`AppTema`).
- `lib/core/formatos.dart`: datas e horas em português.
- `lib/shared/views/widgets/ui.dart`: componentes base — `PaginaApp` (cabeçalho com voltar, conteúdo centralizado e rodapé fixo), `Cartao`, `BotaoIcone`, `RotuloSecao`, `Aviso`, `EstadoVazio`, `Selo`, `AvatarIniciais`, `BlocoData`, `CampoBusca`, `FiltrosPilula` e `confirmar(...)`.
- Fonte em `assets/fonts/` (licença SIL OFL em `assets/fonts/OFL.txt`).


### Como executar

Pré-requisitos: Flutter 3.47 (Dart 3.13) e, para o fluxo completo, a [clickDriveAPI](https://github.com/deyvsonrodrigues-tech/clickDriveAPI) rodando (porta padrão 8081).

```bash
flutter pub get
flutter analyze
flutter test
```

Configuração por `--dart-define`:

| Variável | Efeito |
| --- | --- |
| `API_BASE_URL` | Endereço da API. Padrão: `http://10.0.2.2:8081` no emulador Android e `http://localhost:8081` nas outras plataformas. Em celular físico use o IP da máquina na rede local, por exemplo `http://192.168.0.10:8081`. |
| `ACADEMICO_FONTE=local` | Modo de demonstração com dados fictícios em memória, sem API. |
| `API_INTEGRACAO_URL` | Ativa os testes contra a API real (`test/integracao/` e `test/features/usuario/integracao_api_real_test.dart`). Use somente uma base de teste: os testes criam dados. |

APK:

```bash
flutter build apk --debug
flutter build apk --release --dart-define=API_BASE_URL=http://<ip-da-api>:8081
```

O build de release ainda é assinado com a chave de debug (`android/app/build.gradle.kts`). Para publicar, configure uma chave própria fora do repositório.
