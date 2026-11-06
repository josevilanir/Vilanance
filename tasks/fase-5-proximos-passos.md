# Fase 5 — Próximos passos (retomada em contexto limpo)

Escrito em 2026-11-06, ao fim da Fase 5/A. Leia este arquivo, depois `tasks/lessons.md` e a seção
"Fase 5" de `tasks/todo.md`. Plano original aprovado: `C:\Users\vilan\.claude\plans\generic-orbiting-sketch.md`
(fora do repo; o que importa dele está resumido aqui).

## Por que existe esta fase

A promessa do app é *"Todos os seus gastos, em todos os seus bancos, em um lugar só"*. Pela leitura do
código, o app não estava granulado demais: estava **repetido e sem hierarquia**. Os mesmos conceitos
apareciam em 2–3 lugares e o caminho até "ver tudo" passava por decisões que o app podia tomar sozinho.

Decisões do usuário (não reabrir):
- **Lançar à mão (Acompanhados + tetos) e consolidar os bancos ficam com o mesmo peso.** Nenhum vira
  "recurso escondido".
- **O wizard de Recebimento virou escolher arquivo + uma tela de resultado** (feito na Fase A).

Escopo: só **apresentação e fluxo**. `finance_core`, `statement_parser`, schema Drift, tema, T00, T04,
T06 e a tela de Regras **ficam como estão**. Invariantes do `CLAUDE.md` do projeto valem sem exceção.

## Estado atual (2026-11-06)

- **Fases A, B e C prontas e commitadas.** Detalhe em `tasks/todo.md` > "Fase 5".
- Verificação após as correções da revisão da C: `dart test` 180 (`finance_core`) + 26 (`statement_parser`),
  `flutter test` 229, `flutter analyze` limpo. **O app nunca foi aberto num aparelho/emulador por mim**; o usuário testa.
- Árvore limpa em `main`. Sem remote.
- Fase A deixou a tela de recebimento em: `receipt_screen.dart` → `receipt_result.dart` (estado: concilia
  ao abrir, confirma) → `receipt_body.dart` (apresentação). Providers em `receipt_providers.dart`.

## Fase B — Primeira vez e Início

### B1. Onboarding 5 → 3 passos

Hoje (`app/lib/onboarding/presentation/onboarding_screen.dart`, `_steps = 5`):
`WelcomeStep` · `SecurityStep` · `AccountsStep` · `TrackingStep` · `_DoneStep`.

Alvo:
1. **Bem-vindo + proteger o app** — junta `WelcomeStep` e `SecurityStep` (`intro_steps.dart`); a
   biometria vira um interruptor na mesma tela. O texto de boas-vindas hoje fala só do caminho manual
   ("Lance o que você quer controlar. A fatura cuida do resto."): reescrever para falar dos **dois**
   caminhos (receber a fatura/extrato dos bancos e lançar o que quer controlar).
2. **Suas contas** — `AccountsStep`, sem mudança.
3. **Pronto** — `_DoneStep` já tem os dois botões; trocar a ordem/rótulos para peso igual:
   **"Receber fatura ou extrato"** (`StartAction.receive`) e **"Lançar um gasto"** (`StartAction.lancar`),
   mais "Depois".

O `TrackingStep` (`tracking_step.dart`) **sai**: o seed já define quais categorias nascem acompanhadas
(`CategoryRow.tracked`), e tetos/renda se configuram depois em Ajustes (T12).

Ajustar:
- `onboarding_controller.dart` e `onboarding_service.dart`: hoje gravam acompanhamento, tetos e renda
  de referência no passo 4 (R3.1–R3.3, R10.3). Tirar essa parte do `finish` e dos rascunhos
  (`tracked`, `budgets`, `referenceIncomeCents`); **verificar** o que mais lê esses campos antes de apagar.
- Barra de progresso: `_steps` passa a 3; `canContinue` hoje usa `_step != 2` para o passo de contas
  (vira `_step != 1`).
- Testes: `app/test/onboarding/onboarding_screen_test.dart` (passos 2, 3, 4, 5 numerados; o
  "passo 4 grava acompanhamento, teto e renda" deixa de existir) e `onboarding_service_test.dart`.
  `pumpApp` aceita `onboarded: false` para o T01.
- Spec: T01 (§8), R3.1–R3.3 e R10.3 se citarem o onboarding, F01 passo inicial se citar. Atualizar.

### B2. Início reordenado

Hoje (`app/lib/home/presentation/home_screen.dart`): `StagingStrip` · `TrackedBlock` ·
`MonthSummarySection` · `CategoryBreakdown` · `TopMerchants` · `SpendByAccount` (os dois últimos em
`merchants_and_accounts.dart`).

Nova ordem de leitura:
1. Cabeçalho do mês + seletor + modo discreto (`HomeAppBar`/`month_header.dart`, igual).
2. `StagingStrip` (se houver lote).
3. **Total do mês, todos os bancos** (`MonthSummarySection`) com o status R12. A linha "falta a fatura
   de X" (`missingCoverageText`, `coverage_text.dart`) ganha um botão **Receber** ao lado, que abre
   `Routes.receipt` (ou a aba Receber; escolher o que o router já oferece).
4. **Acompanhados** (`TrackedBlock`, igual).
5. **Por conta** (`SpendByAccount`, promovido: é o bloco que mostra vários bancos num lugar só).
6. **Por categoria** (`CategoryBreakdown`), limitado às 5 maiores + "Ver todas" que abre Transações
   (T03) no mês. Hoje lista todas.
7. **"Maiores estabelecimentos" (`TopMerchants`) sai do Início** — continua achável na busca de
   Transações. Apagar o widget e o que só ele usa (`HomeData` pode ter campos só dele: verificar).

**Decidido pelo usuário (2026-11-06):** em `MonthStatus.inProgress` a ordem 3↔4 se inverte (Acompanhados
primeiro); em "Parcial" e "Completo", o total vem primeiro.

Testes: `app/test/home/home_screen_test.dart` (187 linhas; ajustar ordem e o que depende de
"Maiores estabelecimentos"). Spec: T02 (§8).

## Fase C — Receber por banco, Transações e Ajustes

### C1. Aba Receber por banco (`receive_tab_screen.dart`)

Hoje: `ReceiveStartView` (ou `StagingStrip`) + seção "Cobertura" (uma `ListTile` por conta com "Recebido
até DD/MM") + link do Histórico. Alvo: cada linha de conta ganha um botão **Receber** que já chega com a
conta pré-selecionada; o "Escolher arquivo" global continua no topo; ajuda de exportação continua
recolhida; Histórico continua nesta aba.
- "Conta pré-selecionada" exige que `ReceiveActions.pickAndStart` (`receive_actions.dart`) aceite uma
  conta sugerida e que `ReceiveService.start` (`receive_service.dart`) a use no lugar da detecção
  (R4.2) — **verificar** como a conta é decidida hoje (`_identify`, `ReceiveNeedsAccount`) e manter a
  dedução do arquivo como prioridade quando o arquivo disser outra coisa (R5.5). Se virar mais que uma
  mudança pequena, tratar como regra (TDD, `tdd-workflow`) e perguntar ao usuário.
- Testes: `receive_tab_history_test.dart`.

### C2. Transações (`transactions/presentation/list/filter_chips.dart`)

Chips visíveis só **Mês · Conta · Categoria**; **Tipo, Origem e Conciliação** vão para um chip
**"Mais filtros"** (mesma `showChoiceSheet`, sem mudar `transaction_filter.dart`). Etiquetas que exigem
ação ("Aguardando fatura", "Não encontrado") continuam; "Conciliado" continua só como ícone.
Testes: `app/test/transactions/transactions_screen_test.dart`. Spec: T03.

### C3. Ajustes (`settings/presentation/settings_screen.dart`)

- Remover "Histórico de recebimentos" (já está na aba Receber).
- Mover "Renda de referência" para dentro de "Tetos e acompanhamento" (`budgets/presentation/budgets_screen.dart`),
  onde ela é usada (base dos tetos em %). A edição hoje é `_editIncome` em `settings_screen.dart`.
- Agrupar em: *Seus bancos* (Contas) · *Categorias e regras* (Categorias, Regras) · *Controle do mês*
  (Tetos e renda) · *Segurança, Dados, Sobre*.
- Contas (T08, `accounts/presentation/accounts_screen.dart`): a cobertura fica só na aba Receber; T08
  mantém criar/editar/arquivar.
- Testes: `app/test/settings/settings_screen_test.dart` (usa `find.text('Continuar')` nas linhas 130 e
  138 — **conferir se é do fluxo de bloqueio e não do onboarding**), `budgets` e `accounts` se
  citarem os textos movidos. Spec: T07, T08, T12.

## Como trabalhar (processo do projeto)

1. `tasks/lessons.md` primeiro. Lições que pesam aqui: Riverpod 3 (provider derivado não observa
   provider compartilhado com outra tela; o que um callback lê com `ref.read(p).value` precisa de
   `ref.watch(p)` no `build`); mostrar o já lançado com `allCategoriesProvider`/`allAccountsProvider`;
   teste de widget termina em `unmountApp` e usa `settle`, nunca `runAsync` com o banco.
2. Skills ao implementar: `dart-flutter-patterns` (telas/providers), `tdd-workflow` (se mexer em
   serviço), `flutter-dart-code-review` + `/code-review` antes de cada commit, `lesson-record` se o
   usuário corrigir algo.
3. **Commit por subpasso** (B1, B2, C1, C2, C3), Conventional Commits, escopo em kebab-case
   (`refactor(onboarding)`, `feat(home)`, `refactor(settings)`, `refactor(transactions)`). Mensagem
   num arquivo no scratchpad e `git commit -F`; `git add` numa chamada separada; sem heredoc inline.
   Terminar a mensagem com a linha `Co-Authored-By` indicada no lembrete de atribuição da sessão.
4. Antes de commitar: `git status --short --ignored` e conferir se nenhum `.dart` aparece ignorado.
5. **Parar para revisão do usuário ao fim de B e ao fim de C** (marcar em `tasks/todo.md`).
6. Ambiente Windows: caminho absoluto em toda chamada; nunca `&&` no PowerShell 5.1; nada de
   `rm -rf` (hook bloqueia: `rm -f` por arquivo); nada de script em `/tmp`; **nunca rodar
   build/test via container/VM**. `flutter test` local é permitido.
7. Comandos de verificação (a cada subpasso e no fim da fase):
   ```bash
   cd /c/Users/vilan/Vilanance && flutter analyze
   cd /c/Users/vilan/Vilanance/app && flutter test
   cd /c/Users/vilan/Vilanance/packages/finance_core && dart test
   cd /c/Users/vilan/Vilanance/packages/statement_parser && dart test
   ```
   Se tocar `tables.dart` (não deve ser preciso): `dart run build_runner build -d` em `app/`.
8. Atualizar a spec (`docs/proposta-app-financas.md`) **no mesmo subpasso** que muda a tela; a spec é
   a fonte da verdade de regra e conteúdo. Citar as regras pelo ID.

## Roteiro de teste manual (o usuário roda no aparelho ao fim de cada fase)

1. Onboarding até "Pronto" sem passo de tetos (B).
2. Compartilhar uma fatura do Nubank pelo share sheet → tela de resultado → Confirmar → o Início mostra
   o mês e os bancos (A, B).
3. Lançar um gasto, receber a fatura, ver o par unido e **nada contado duas vezes** (invariante 2).
4. Desfazer o recebimento pelo Histórico (aba Receber) e conferir que o manual volta (R11.11).
5. Aba Receber: botão Receber por banco (C1); Transações: "Mais filtros" (C2); Ajustes agrupado, renda
   dentro de Tetos (C3).

## Como começar a próxima sessão

> Fases A, B e C prontas (2026-11-06), aguardando o roteiro de teste manual do usuário no aparelho.
> Não há próximo subpasso nesta fase: o que vier da revisão entra como correção, e `lesson-record` se
> for correção do usuário.
