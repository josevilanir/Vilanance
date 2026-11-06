# Vilanance v0.1 — Plano

Spec: `docs/proposta-app-financas.md`. Implementação em fases, com revisão do
usuário entre elas.

## Architecture Compliance Check — Fase 1

O app não tem backend, então "Controller → Service → Repository" vira
"widget → Notifier/Service → Repository", e "Zod na fronteira" vira "validação
na fronteira do parser e do formulário".

- [x] Camada certa? Regras puras em `finance_core`; leitura de arquivo em
      `statement_parser`; Drift só em `app/lib/**/data`.
- [x] Entrada validada na fronteira? O parser rejeita/ignora linha malformada
      com motivo (R4.5); nada não validado chega ao domínio.
- [x] Erro tratado, nunca engolido? O parser devolve `ignored` com motivo; não
      há `catch` vazio.
- [x] API externa? Nenhuma (R13.4). Fonte empacotada, sem rede.
- [x] Bloquear/desabilitar aplicado na regra, não só na UI? Data futura (R9.11),
      categoria não acompanhável (§6) e teto só em acompanhada (R3.3) são
      validados em `finance_core`.
- [x] Teste junto: TDD nos pacotes; Drift em memória nos repositórios.
- [x] Sem duplicar lógica: uma função de soma (`month_summary`) usada pelo
      Início, pelos tetos e pela prévia.
- [x] Conventional Commits.

## Fase 1 — Fundação + núcleo + banco

- [x] Scaffold: git, workspace, `app/`, `packages/*`, lint estrito
- [x] Kit: `kit install --apply`, `kit add tdd-workflow`, `kit rm` dos irrelevantes, `kit rules --apply`, `CLAUDE.md`
- [x] `statement_parser`: detecção de formato e banco (R4.2)
- [x] `statement_parser`: fatura Nubank CSV
- [x] `statement_parser`: extrato Nubank CSV
- [x] `statement_parser`: OFX (SGML v1 / XML v2; Nubank e BB; UTF-8/Latin-1)
- [x] `statement_parser`: classificação de tipo, parcelas (R8.1), ignorados (R4.5), hash (R5.1)
- [x] `finance_core`: money, YearMonth, competência (R1)
- [x] `finance_core`: higienização de nomes (R6) e parcelas (R8)
- [x] `finance_core`: categorização e escopo de aplicação (R7)
- [x] `finance_core`: dedup (R5)
- [x] `finance_core`: conciliação (R11) + merge, unpair, undo, regra aprendida
- [x] `finance_core`: soma do mês (R2), tetos (R10), cobertura (R12)
- [x] `finance_core`: cenários F01–F07
- [x] `app`: dependências, tabelas Drift, abertura SQLCipher, seed (§6), repositórios + testes
- [x] Verificação: `dart test` ×2, `flutter test`, `flutter analyze`; commit
- [x] **PARAR para revisão do usuário** (retomado em 2026-10-19)
- [x] Correção: `.gitignore` sem âncora tirava `finance_core/src/coverage` do commit

## Fase 2 — Shell + uso diário

Decisões: `flutter_riverpod` (sem codegen) + `go_router` + `intl`/`flutter_localizations`;
ícones do SDK (`Icons.*_rounded`/`*_outlined`); tema segue o sistema. Barra: fluxo da
spec ("+ Lançar" no centro, Receber como aba com badge), visual do protótipo.

- [x] 2a Fundação: deps, fonte Hanken Grotesk empacotada, tokens/tema claro+escuro, `formatCents` (TDD), providers de banco/repos, router + barra + placeholders
- [x] 2b T06 + Lançar: `ManualEntryService` (R9.2–R9.11), prévia de teto (R10.9), sheet com Desfazer
- [x] 2c T02 Início: soma (R2), Acompanhados (R10), status do mês (R12), modo discreto (R13.5), estados vazios
- [x] 2d T03 Transações: busca, filtros, grupos por dia, tags, seleção múltipla (excluir restaura manual)
- [x] 2e T04 Detalhe + D01: edição restrita no serviço, Separar (R11.10), R11.8, aplicar para outros (R7.2)
- [x] Verificação: `dart test` ×2 (143 + 26), `flutter test` (71), `flutter analyze` limpo; commit por subpasso.
      Sem aparelho Android/emulador nesta máquina: o app não foi aberto de verdade; a verificação é pelos testes de widget.
- [x] **PARAR para revisão do usuário** (retomado em 2026-10-21)

## Fase 3 — Wizard de Recebimento

Decisões (2026-10-21): canal nativo próprio em Kotlin (sem `file_picker` nem
`receive_sharing_intent`); commit por subpasso, parada só no fim. Staging não toca
nos manuais: o par fica no importado em staging e só é aplicado em "Confirmar".

- [x] 3a Serviço do lote: schema v2 (`reconciledAt`, `pairDeclined`), `evaluatePair`/`unpairedOutcome`/`installmentGroupKey` (TDD), receber/staging, conciliar, confirmar, descartar, desfazer; F01–F07 pelo serviço
- [x] 3b Canal de arquivos (Kotlin + `StatementFileSource`) · rota `/recebimento` · Etapas 1–2
- [x] 3c Etapa 3 Conciliar (4 seções)
- [x] 3d Etapas 4 Revisar (R4.10) e 5 Confirmar (R10.8)
- [x] 3e Aba Receber (cobertura) + T11 Histórico (desfazer R11.11)
- [x] 3f Share sheet ponta a ponta (T00 antes do arquivo fica para a Fase 4)
- [x] Verificação: `dart test` ×2 (164 + 26), `flutter test` (137), `flutter analyze` limpo,
      `flutter build apk --debug` compila (Kotlin e manifest). Commit por subpasso.
      Sem aparelho nem emulador: o seletor de arquivos e o share sheet **não foram executados
      de verdade**; os testes vão até a fronteira `StatementFileSource` (falsa).
- [x] **PARAR para revisão do usuário** (retomado em 2026-10-21)

## Fase 4 — Entrada, configuração e segurança

Decisões (2026-10-21): biometria com `local_auth` (aprovado; `MainActivity` vira
`FlutterFragmentActivity`); backup fica fora da v0.1 — Ajustes > Dados só tem
"Apagar todos os dados" (R13.6). Commit por subpasso, parada só no fim.

- [x] 4a T00 Bloqueio: prompt de biometria/PIN do aparelho (R13.1), rebloqueio após N s em segundo plano (R13.2), `FLAG_SECURE` (R13.3); o `SharedFileListener` só processa o arquivo depois de desbloquear
- [x] 4b T01 Onboarding (5 passos) + redirecionamento na primeira execução; passo 3 cria as contas marcadas, passo 4 grava acompanhamento, tetos e renda de referência (R3.1–R3.3, R10.3)
- [x] 4c T12 Tetos e acompanhamento: cabeçalho com base (R10.3) e soma; editor de teto % / fixo com conversão, média de 3 meses e vigência (R10.6); aviso > 100% (R10.7); deixar de acompanhar encerra o teto (R3.4)
- [x] 4d T07 Ajustes: menu, renda de referência, Segurança (biometria, tempo de bloqueio), Sobre, apagar tudo com confirmação dupla (R13.6)
- [x] 4e T08 Contas: lista com cobertura, Carteira "Sistema · sem conferência", criar/editar/arquivar, detalhe do cartão (faturas: total lido × impresso)
- [x] 4f T09 Categorias: abas Gastos/Entradas, interruptor Acompanhar (R3.1, R3.4, R3.6), criar/editar/arquivar (sistema não exclui, §6)
- [x] 4g T10 Regras: do usuário e aprendidas (R7.5), editar/excluir; de sistema recolhidas, só leitura
- [x] Verificação: `dart test` ×2 (180 + 26), `flutter test` (205), `flutter analyze` limpo,
      `flutter build apk --debug` compila. Commit por subpasso (+ `refactor` do `InTransaction` e
      `fix` das arquivadas). Sem aparelho: biometria, `FLAG_SECURE` e rebloqueio **não foram
      executados de verdade**; os testes vão até a fronteira `DeviceAuthenticator` (falsa).
- [ ] **PARAR para revisão do usuário**

## Fase 5 — Simplificação do fluxo

Plano em `C:\Users\vilan\.claude\plans\generic-orbiting-sketch.md` (2026-11-06). Diagnóstico: o app não
estava granulado demais, estava repetido e sem hierarquia. Lançar à mão (Acompanhados) e consolidar os
bancos ficam com o **mesmo peso**; o wizard de 5 etapas vira **escolher arquivo + uma tela de resultado**.

- [x] A. Recebimento em tela única (`ReceiptScreen` → `ReceiptResult`/`ReceiptBody`): concilia ao abrir
      (`ensureReconciled`, idempotente), mostra só o que pede decisão, recolhe o que está certo, resumo e
      impacto nos tetos recalculam a cada decisão, rodapé fixo "Confirmar e fechar período".
      Saíram `wizard_screen`, `wizard_progress`, `wizard_footer`, os 4 `*_step`, `setStep`, a prévia da Etapa 2
      e o filtro de 5 chips da Revisar. Spec (T05, §7, F01, F02, F08, R4.8, R11.1) atualizada.
      Verificação: `dart test` ×2 (180 + 26), `flutter test` (203), `flutter analyze` limpo.
- Próximos passos detalhados (B e C): `tasks/fase-5-proximos-passos.md`.
- [x] B. Onboarding 5 → 3 passos e Início reordenado (total do mês, Acompanhados, Por conta, Por categoria top 5).
      T01: boas-vindas + biometria, contas, pronto; `TrackingStep` e os rascunhos de tetos/renda saíram.
      T02: `TopMerchants` saiu, "Receber" ao lado do que falta (T05), "Ver todas" com mais de 5 categorias
      (T03 no mês). A T03 consome os parâmetros da rota e a busca acompanha o filtro, senão repetir o toque
      no Início mantinha o refinamento antigo. Spec (T01, T02, R3.1, R10.3) atualizada.
      Verificação: `dart test` ×2 (180 + 26), `flutter test` (206), `flutter analyze` limpo.
- [x] C. Aba Receber por banco, Transações com "Mais filtros", Ajustes agrupado.
      C1: botão Receber em cada conta da aba, com a conta sugerida (R4.2). C2: T03 com Mês, Conta, Categoria e
      "Mais filtros (n)". C3: T07 agrupado, renda de referência no T12, Histórico só na aba Receber, cobertura fora
      do T08. Spec (R4.2, R10.3, T03, T05, T07, T08, T11, T12) atualizada.
      Revisão com `/code-review`: achados 2, 3, 4, 5, 6 e 8 corrigidos; 7, 9 e 10 adiados; 1 pendente (abaixo).
      Verificação: `dart test` ×2 (180 + 26), `flutter test` (229), `flutter analyze` limpo.
- [ ] **PARAR para revisão do usuário** (A, B e C prontas; roteiro em `tasks/fase-5-proximos-passos.md`)

## Decisões
- Fase 5/C, R4.2: a conta sugerida pelo botão Receber só decide quando o arquivo não identifica a conta e não a
  contradiz. ACCTID conhecido ou conta única do banco vencem a sugestão; outro banco ou outro ACCTID levam à
  pergunta, inclusive na conta única. Banco que o arquivo não identifica não contradiz nem escolhe a conta de
  "outro banco". Com lote pendente, as contas ficam sem o botão (R4.7). (2026-11-06)
- Fase 5/C, T03: os chips quebram a linha em vez de rolar, porque "Mais filtros" começaria fora da tela. Mês curto
  ("Out 2026") e nome cortado em 120 dp limitam a duas linhas com a fonte padrão; a barra para em metade da altura
  e rola sozinha. "Mais filtros (n)" conta os filtros ativos. (2026-11-06)
- Fase 5/C, T12: no modo discreto, com renda informada, o toque só avisa. Abrir o diálogo vazio não servia: salvar
  vazio apaga a renda. (2026-11-06)
- **Pendente (achado 1 da revisão, não corrigido):** o ACCTID é gravado na conta ao iniciar o lote, e "Trocar" ou
  descartar não desfazem. Corrigir de vez exige guardar o ACCTID no lote (migration). (2026-11-06)
- Fase 5/B: em mês "Em andamento", Acompanhados vem antes do total, porque o total ainda não tem todos os
  bancos; em "Parcial" e "Completo", o total vem primeiro. Confirmado pelo usuário em 2026-11-06.
  `MonthSummary.spentByMerchant` fica sem uso no app: a fase não mexe no `finance_core`.
- Fase 5/A: a coluna `wizardStep` fica na tabela, sem ler nem gravar (sem migration). A conciliação roda
  sozinha ao abrir o resultado; "Trocar conta" zera `reconciledAt` e ela roda de novo. "Impacto nos tetos"
  segue a R10.8 (mostra todo teto cujo gasto muda), não só os que mudam de faixa como no rascunho do plano.
  "Novos para conferir" = sem categoria ou com aviso de duplicata (R5); o resto fica recolhido. (2026-11-06)
- R11.8: manual com data **antes** do início do período do lote fica intocado
  (a spec só define "dentro" e "depois"). Confirmado pelo usuário em 2026-10-19.
- R11.5: manual parcelado unido a compra à vista — as parcelas irmãs ficam
  `conciliado` apontando para o importado (não são apagadas), para o desfazer
  (R11.11) restaurar todas. (2026-10-21)
- R11.11: desfazer recebimento também devolve a `aguardando` os "Não encontrados"
  que caíam no período do lote desfeito (a spec só cita os absorvidos). (2026-10-21)
- T00 (R13.1): aparelho sem biometria **nem** bloqueio de tela não tem como confirmar a
  pessoa; o app abre (quem tem o aparelho em mãos já tem acesso a ele). (2026-10-21)
- T00: `minSdk` 28 (Android 9+). O BiometricPrompt do `local_auth` quebra no Android 8 e
  anteriores sem tema AppCompat, e o app não depende do AppCompat. (2026-10-21)
- T01 passo 4: o teto opcional do onboarding é só **valor fixo**; percentual fica no editor
  do T12. A média de 3 meses (T12) conta só meses com algum lançamento. (2026-10-21)
- T01: arquivo compartilhado com o app **já aberto** durante o onboarding se perde (o shell,
  que escuta o share sheet, ainda não existe). O que abriu o app espera e entra depois. (2026-10-21)
- T08: editar conta muda só nome e dias de cobrança; tipo e instituição ficam (lotes e
  conciliação já gravados dependem deles). Arquivar é recusado com recebimento pendente
  da conta. A Carteira não é editada nem arquivada. (2026-10-21)
- T09: as categorias de sistema que o app atribui sozinho (Tarifas e Juros, Transferências,
  Fatura não detalhada, Outros, Outras Entradas — §5.2, R2.1, R7.4) **não** são arquivadas;
  as demais podem (§6). Arquivar uma acompanhada encerra o teto (R3.4). Arquivadas somem das
  escolhas mas continuam com nome no que já foi lançado. (2026-10-21)
- R2.1: "cartão cadastrado" = existe alguma conta cartão ativa; sem nenhuma, o
  pagamento de fatura do extrato vira gasto em "Fatura não detalhada". (2026-10-21)
