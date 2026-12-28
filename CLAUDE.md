# Vilanance

App Android e iOS de finanças pessoais, **100% offline**: a pessoa lança à mão só os
gastos que quer controlar ("acompanhados") e, no fechamento, recebe a fatura /
extrato do banco (CSV/OFX, Nubank e Banco do Brasil); o app **concilia** os dois
para que nada conte duas vezes.

- **Spec (fonte da verdade de regra e conteúdo):** `docs/proposta-app-financas.md`.
  Cite as regras pelo ID (`R11.3`, `R10.5`, `T05`, `F02`) em código, teste e commit.
- **Protótipos (fonte da verdade visual):** `design/*.zip` (os três zips são
  idênticos; leia com `unzip -p "design/Uso_Diario.zip" "Uso Diário.dc.html"`).
  São anteriores à última revisão da spec — não têm "+ Lançar" central, bloco
  "Acompanhados" nem a etapa Conciliar. Visual vem do protótipo; fluxo vem da spec.
- **Design v0.2 (visual a implementar, substitui o brutalista):**
  `design/v0.2-calmo/` (README com tokens e decisões; canvas
  https://claude.ai/artifact/G9N9C5woTbWVF7eF4itgjs). Início, Extrato e Ajustes
  vêm dele; telas ainda não desenhadas (T05, T06, T13, filtros avançados) seguem
  a mesma linguagem e os zips só valem como fluxo.
- **Plano e progresso:** `MELHORIAS.md`. Lições: `tasks/lessons.md`.

## Stack real

| Parte | Tecnologia |
| --- | --- |
| App | Flutter 3.50.3 / Dart 3.14, Android e iOS (`app/`); o iOS só no iPhone do dono, com conta Apple gratuita e sem App Store; Swift nativo em `app/ios/Runner/` |
| Estado | Riverpod |
| Banco | Drift + SQLCipher (do `sqlite3` 3.x, ligado por `hooks.user_defines` no `pubspec.yaml` raiz); chave de 32 bytes no `flutter_secure_storage` |
| Leitura de arquivos | `packages/statement_parser` — Dart puro |
| Regras de negócio | `packages/finance_core` — Dart puro |
| Monorepo | Dart pub workspace (`pubspec.yaml` raiz), sem melos |

**Não é a stack web do CLAUDE.md global.** Não há backend, API, JWT, Prisma nem
Zod aqui. As rules `vilanir/backend-*`, `prisma-schema`, `typescript-core` e
`frontend-components` só entram por caminho (`.ts`, `.prisma`, `.tsx`), o que
não acontece aqui, e **não se aplicam**; valem só as `ecc/common/*` e
`vilanir/testing` (como princípio), que vêm do índice do CLAUDE.md global.

## Comandos

Sempre com caminho absoluto (o cwd do Bash reseta entre chamadas).

```bash
flutter pub get                                   # na raiz: resolve o workspace inteiro
dart test                                         # dentro de packages/<pacote>
flutter test                                      # dentro de app/
flutter analyze                                   # na raiz: analisa os três membros
dart run build_runner build                       # dentro de app/ — gera *.g.dart do Drift
dart run drift_dev schema dump lib/database/app_database.dart drift_schemas/   # dentro de app/, a cada mudança de schema
dart run drift_dev schema generate drift_schemas/ test/database/generated/       # depois do dump: alimenta test/database/migration_test.dart
```

Nunca dois `flutter test` de `app/` ao mesmo tempo: disputam `build/native_assets` e falham em falso.

Dados de exemplo no emulador (`app/tool/demo/`, fora do app normal), dentro de `app/`:

```bash
flutter run -d <emulador> -t tool/demo/main_demo.dart   # popula só se o onboarding não foi feito
flutter run -d <emulador> -t tool/demo/main_demo.dart --dart-define=DEMO_RESET=true   # APAGA todos os dados do app e popula de novo (só debug)
```

APK para o celular, dentro de `app/`: `flutter build apk --release` e depois
`adb install -r build/app/outputs/flutter-apk/app-release.apk`.

- Exige JDK 17 (`JAVA_HOME`) e o Android SDK em `ANDROID_HOME`
  (`/opt/homebrew/share/android-commandlinetools` neste Mac), com licenças aceitas.
- A assinatura vem de `app/android/key.properties` (`storeFile`, `storePassword`,
  `keyAlias`, `keyPassword`), fora do git. Sem ele o APK sai sem assinatura e não
  instala. Perder a chave obriga a desinstalar o app, o que apaga o banco.

No Windows, no Git Bash (conferido em 2026-12-24: `analyze`, as três suítes e o
APK de debug):

```bash
export PATH="$HOME/development/flutter/bin:$PATH"   # Flutter 3.50.3; o gate do kit usa este caminho
export JAVA_HOME="C:/Program Files/Android/Android Studio/jbr"
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
```

- APK de release: copie do Mac o `key.properties` e a mesma chave.
- iOS (build, simulador e testes Swift) só no Mac.

Widget do Android (R21, T16): `HomeWidget*.kt` só desenha; o resumo sai de `app/lib/home_widget/`
pelo canal `vilanance/home_widget`. Regra nova vai para o Dart, porque o Kotlin não tem teste aqui.

Sugestões do banco (R14, T17, T18): `BankNotification*.kt` só filtra e guarda numa fila cifrada; quem
lê o texto é o `statement_parser`, e quem grava é `app/lib/notification_suggestions/`, pelo canal
`vilanance/bank_notifications`. Os textos de aviso dos testes são sintéticos.

iOS (simulador), dentro de `app/`: `flutter build ios --simulator` e depois
`xcrun simctl install <udid> build/ios/iphonesimulator/Runner.app` (o `<udid>` sai
de `xcrun simctl list devices`). Instalar por cima preserva o banco; desinstalar
apaga. Os dois passos foram executados no iPhone 17 do simulador.

- Exige o Xcode com a licença aceita. Não rode o build do Xcode junto com as
  suítes de teste (Mac de 8 GB). Um simulador por vez.
- O Face ID do simulador não persiste: depois de reiniciar, inscreva de novo
  (`xcrun simctl spawn <udid> notifyutil -s com.apple.BiometricKit.enrollmentChanged 1`
  e `-p` na mesma chave). Rosto certo/errado: notificações Darwin
  `com.apple.BiometricKit_Sim.pearl.match` e `.nomatch`.
- Aparelho: o build em release **nunca rodou num iPhone físico** (só um build sem
  assinatura, nunca executado). O projeto não tem `DEVELOPMENT_TEAM`: o time da
  conta gratuita se escolhe no Xcode. Essa conta faz o app parar de abrir após 7
  dias, até reinstalar pelo Mac.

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
5. **Investimento é um terceiro lado do mês (R15)**: aporte nunca soma em gasto nem
   resgate em entrada. Quem decide é a categoria de sistema, por `sideOf`.
6. **Nada sai do aparelho**: sem rede, sem analytics, sem fonte baixada em runtime.
7. Conciliação e dedup só comparam a **mesma conta**. Carteira nunca concilia.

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

Toda mudança de código entra pela skill `conduzir` (CLAUDE.md global). Dentro
dela, ou fora, invoque a skill da linha (ferramenta `Skill`) **no momento**
indicado. `dart-flutter-patterns` e `flutter-dart-code-review` têm
`paths: **/*.dart`: só aparecem no catálogo depois que você lê ou edita um
`.dart`, e chegam por lembrete de sistema nesse momento.

| Quando                                                                 | Skill / comando                  | Agent                 |
| ---------------------------------------------------------------------- | -------------------------------- | --------------------- |
| Qualquer mudança de código (feature, bug, refactor), antes de começar  | `conduzir`                       | —                     |
| Planejar uma fatia e de novo antes de dizer pronto                     | `arch-check` (só separação de camadas; os itens web não se aplicam) | — |
| Regra em `finance_core`/`statement_parser`, correção de bug, refactor: antes do código | `tdd-workflow` (teste com o ID da regra primeiro) | — |
| Escrever ou mudar tela, widget, provider Riverpod ou rota GoRouter     | `dart-flutter-patterns`          | —                     |
| Bug, teste vermelho, build quebrado ou comportamento estranho: antes de propor correção | `systematic-debugging` | `dart-build-resolver` (se for `analyze`, `pub get` ou build) |
| Botão que não faz o que promete sem causa achada, ou depois de refactor de navegação ou de provider compartilhado | `click-path-audit` | — |
| Revisar o diff antes de commitar                                       | `flutter-dart-code-review`, `/code-review` | `flutter-reviewer` |
| Chegaram achados de revisão (agent, `/code-review` ou a pessoa): antes de aplicar | `receiving-code-review` | —             |
| Diff engole erro ou tem fallback silencioso (parser, import, banco)    | —                                | `silent-failure-hunter` |
| Limpeza / código morto, depois da fatia verde                          | `/simplify`                      | `refactor-cleaner`, `code-simplifier` |
| Antes de afirmar "pronto", "corrigido" ou "passando", e antes do commit | `verification-before-completion` | —                   |
| Depois de uma correção do dev ou de uma causa raiz que pode se repetir | `lesson-record`                  | —                     |

Para `verification-before-completion`, a prova são `flutter analyze`,
`dart test` e `flutter test`. Sem o Flutter no PATH não há prova: diga que não
verificou.

Drift e SQLCipher não têm skill na biblioteca do kit: vale a seção de
Comandos acima e o `tasks/lessons.md`.

**Ler da biblioteca quando chegar a hora, sem instalar** (`kit-router`):
`architecture-decision-records` (decisão de arquitetura fora da spec),
`accessibility` (auditar telas novas), `kotlin-patterns` e
`kotlin-coroutines-flows` (widget e leitura de notificação nativos).

Instalação: `kit install <projeto> --with delivery` (evidência `pubspec.yaml` →
`stack/flutter-dart`). A curadoria fica em `kit.json → manual` e sobrevive a um
novo install: +`tdd-workflow` (o núcleo é TDD), +`systematic-debugging`,
+`verification-before-completion`, +`receiving-code-review`,
+`click-path-audit` (fluxo de desenvolvimento, independem de stack); −docker, kubernetes,
deployment, cost-tracking e codehealth-mcp (app offline); −`github-ops` (repo
sem remote), `terminal-ops` e `repo-scan` (fluxos do ECC), `production-audit`
(sem produção), `git-workflow` e `coding-standards` (este arquivo já cobre).
A skill `code-reviewer` foi arquivada no kit em favor do `/code-review` nativo.

`.claude/skills` e `.claude/agents` não vão para o git; `kit sync <projeto> --apply` os recria a partir do `kit.json`.

## Commits

Conventional Commits, escopo = pacote ou domínio em kebab-case (`feat(reconciliation): …`,
`test(statement-parser): …`, `feat(import-batches): …`) — o hook de commit só aceita
`[a-z0-9-]` no escopo. Mensagem por arquivo: `git commit -F <arquivo>`; `git add` numa
chamada separada (se o hook barrar o commit, barra o comando inteiro).

