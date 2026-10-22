# Vilanance

App Android de finanças pessoais, **100% offline**: a pessoa lança à mão só os
gastos que quer controlar ("acompanhados") e, no fechamento, recebe a fatura /
extrato do banco (CSV/OFX, Nubank e Banco do Brasil); o app **concilia** os dois
para que nada conte duas vezes.

- **Spec (fonte da verdade de regra e conteúdo):** `docs/proposta-app-financas.md`.
  Cite as regras pelo ID (`R11.3`, `R10.5`, `T05`, `F02`) em código, teste e commit.
- **Protótipos (fonte da verdade visual):** `design/*.zip` (os três zips são
  idênticos; leia com `unzip -p "design/Uso_Diario.zip" "Uso Diário.dc.html"`).
  São anteriores à última revisão da spec — não têm "+ Lançar" central, bloco
  "Acompanhados" nem a etapa Conciliar. Visual vem do protótipo; fluxo vem da spec.
- **Plano e progresso:** `tasks/todo.md`. Lições: `tasks/lessons.md`.

## Stack real

| Parte | Tecnologia |
| --- | --- |
| App | Flutter 3.35 / Dart 3.9, Android only (`app/`) |
| Estado | Riverpod |
| Banco | Drift + SQLCipher; chave de 32 bytes no `flutter_secure_storage` |
| Leitura de arquivos | `packages/statement_parser` — Dart puro |
| Regras de negócio | `packages/finance_core` — Dart puro |
| Monorepo | Dart pub workspace (`pubspec.yaml` raiz), sem melos |

**Não é a stack web do CLAUDE.md global.** Não há backend, API, JWT, Prisma nem
Zod aqui. As rules `vilanir/backend-*`, `prisma-schema`, `typescript-core` e
`frontend-components` do bloco abaixo vieram pelo índice padrão do kit e **não
se aplicam**; valem só as `ecc/common/*` e `vilanir/testing` (como princípio).

## Comandos

Sempre com caminho absoluto (o cwd do Bash reseta entre chamadas).

```bash
flutter pub get                                   # na raiz: resolve o workspace inteiro
dart test                                         # dentro de packages/<pacote>
flutter test                                      # dentro de app/
flutter analyze                                   # na raiz: analisa os três membros
dart run build_runner build -d                    # dentro de app/ — gera *.g.dart do Drift
dart run drift_dev schema dump lib/database/app_database.dart drift_schemas/   # dentro de app/, a cada mudança de schema
dart run drift_dev schema generate drift_schemas/ test/database/generated/       # depois do dump: alimenta test/database/migration_test.dart
```

`flutter build apk` exige o Android SDK cmdline-tools e as licenças aceitas
(`flutter doctor --android-licenses`).

## Arquitetura

```
packages/statement_parser   bytes → ParsedStatement      (sem Flutter, sem banco)
packages/finance_core       regras R1–R12 como funções puras sobre valores
app/lib/<domínio>/data          Repository: só Drift, sem regra
app/lib/<domínio>/application   Service/UseCase (usa finance_core + repos) e providers Riverpod
app/lib/<domínio>/presentation  telas e widgets (< ~150 linhas cada)
app/lib/database                tabelas Drift, abertura cifrada, seed
app/lib/theme                   tokens "Finanças Suíço"
```

- Regra de negócio **nunca** em widget nem em repository: vai para `finance_core`
  (se for pura) ou para o service do domínio (se orquestra I/O).
- `finance_core` e `statement_parser` não importam Flutter, Drift nem `dart:io`.
- Agrupar por domínio (`transactions/`, `budgets/`, `import_batches/`…). Sem `utils/`, `helpers/`, `common/`.

## Invariantes do domínio (quebrar qualquer uma é bug crítico)

1. **Dinheiro é `int` em centavos, com sinal**: negativo = saída, positivo = entrada. Nunca `double`.
2. **Nada conta duas vezes (R11).** Manual conciliado **não é apagado**: fica
   `conciliado`, sai de todas as somas e aponta para o importado (`conciliadoComId`).
   Desfazer par / desfazer recebimento restaura o manual.
3. **Staging nunca aparece nos números** fora do wizard (R4.3).
4. **Competência pela data da compra**, não pelo vencimento; parcela `n` cai em
   `compra + (n − 1) meses` (R1).
5. **Nada sai do aparelho**: sem rede, sem analytics, sem fonte baixada em runtime.
6. Conciliação e dedup só comparam a **mesma conta**. Carteira nunca concilia.

## Testes

- `finance_core` e `statement_parser`: TDD; nome do teste começa pelo ID da regra
  (`R11.4 desempata por menor diferença de data`). Fixtures de arquivo em
  `packages/statement_parser/test/fixtures/` são **sintéticas** (pendência §11 da
  spec: recalibrar com arquivos reais anonimizados).
- Repositórios: Drift em memória (`NativeDatabase.memory()`), sem cifra.
- Widgets: `flutter test` com providers sobrescritos; mockar só fronteira
  externa (biometria, secure storage, file picker).
- Widgets: subir com `pumpApp` e terminar **todo** teste com `unmountApp`
  (`app/test/support/pump_app.dart`); avançar o relógio com `settle`, nunca
  `runAsync` com o banco (ver `tasks/lessons.md`).
- `pumpApp` já marca o onboarding como feito (passe `onboarded: false` para o
  T01), usa `FakeAuthenticator` no lugar da biometria e aceita `clock:` mutável
  para testar o rebloqueio (R13.2).
- Para **mostrar** o que já foi lançado, `allCategoriesProvider`/`allAccountsProvider`;
  para **escolher**, `categoriesProvider`/`accountsProvider` (só ativas).

## Skills e agents do kit (`.claude/kit.json`)

Instalados por `kit install` (evidência: `pubspec.yaml` → `stack/flutter-dart`):

- `dart-flutter-patterns`, `flutter-dart-code-review` — padrões e checklist da stack.
- Agents `flutter-reviewer`, `dart-build-resolver` (erros de `pub`/analyzer/build),
  `silent-failure-hunter`, `code-simplifier`, `refactor-cleaner`.
- `tdd-workflow` (adicionado com `kit add`) — o núcleo é todo TDD.
- De `cross/delivery` ficaram `code-reviewer`, `coding-standards`, `git-workflow`,
  `github-ops`, `production-audit`, `repo-scan`, `terminal-ops`. Foram removidos com
  `kit rm` por não se aplicarem a app offline: docker, kubernetes, deployment,
  cost-tracking, codehealth-mcp.

`.claude/skills` e `.claude/agents` não vão para o git; `kit sync <projeto> --apply` os recria a partir do `kit.json`.

## Commits

Conventional Commits, escopo = pacote ou domínio em kebab-case (`feat(reconciliation): …`,
`test(statement-parser): …`, `feat(import-batches): …`) — o hook de commit só aceita
`[a-z0-9-]` no escopo. Mensagem por arquivo: `git commit -F <arquivo>`; `git add` numa
chamada separada (se o hook barrar o commit, barra o comando inteiro).

<!-- kit:rules:start -->
## Rules do kit — leitura sob demanda

Não estão carregadas nesta sessão e não foram copiadas para cá: só o índice
abaixo custa tokens. Leia o arquivo quando a tarefa tocar o assunto. A raiz do
kit nesta máquina está em `~/.claude/kit-root`:

```bash
cat "$(cat ~/.claude/kit-root)/library/rules/ecc/common/security.md"
```

| ler quando | arquivo |
| --- | --- |
| Agent Orchestration | `<kit-root>/library/rules/ecc/common/agents.md` |
| Code Review Standards | `<kit-root>/library/rules/ecc/common/code-review.md` |
| Coding Style | `<kit-root>/library/rules/ecc/common/coding-style.md` |
| Development Workflow | `<kit-root>/library/rules/ecc/common/development-workflow.md` |
| Git Workflow | `<kit-root>/library/rules/ecc/common/git-workflow.md` |
| Hooks System | `<kit-root>/library/rules/ecc/common/hooks.md` |
| Common Patterns | `<kit-root>/library/rules/ecc/common/patterns.md` |
| Performance Optimization | `<kit-root>/library/rules/ecc/common/performance.md` |
| Security Guidelines | `<kit-root>/library/rules/ecc/common/security.md` |
| Testing Requirements | `<kit-root>/library/rules/ecc/common/testing.md` |
| Camadas do backend | `<kit-root>/library/rules/vilanir/backend-layers.md` |
| Pilares de engenharia backend | `<kit-root>/library/rules/vilanir/backend-pillars.md` |
| CI e imagem (.yml .yaml .*) | `<kit-root>/library/rules/vilanir/ci-workflows.md` |
| Dependências (.json .yaml .lock .txt .toml) | `<kit-root>/library/rules/vilanir/dependencies.md` |
| Componentes (.tsx .jsx) | `<kit-root>/library/rules/vilanir/frontend-components.md` |
| Schema e migrations (.prisma .sql .ts) | `<kit-root>/library/rules/vilanir/prisma-schema.md` |
| Testes — matriz por camada (.*) | `<kit-root>/library/rules/vilanir/testing.md` |
| TypeScript — o inegociável (.ts .tsx) | `<kit-root>/library/rules/vilanir/typescript-core.md` |

<!-- gerado por `kit`. Edição à mão é sobrescrita no próximo sync. -->
<!-- kit:rules:end -->
