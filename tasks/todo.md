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
- [ ] **PARAR para revisão do usuário**

## Fase 4 — Entrada, configuração e segurança
- [ ] T00 Bloqueio + FLAG_SECURE (inclusive antes de processar arquivo do share sheet — hoje `SharedFileListener` processa direto) · T01 Onboarding · T07–T10 · T12 · apagar dados

## Decisões
- R11.8: manual com data **antes** do início do período do lote fica intocado
  (a spec só define "dentro" e "depois"). Confirmado pelo usuário em 2026-10-19.
- R11.5: manual parcelado unido a compra à vista — as parcelas irmãs ficam
  `conciliado` apontando para o importado (não são apagadas), para o desfazer
  (R11.11) restaurar todas. (2026-10-21)
- R11.11: desfazer recebimento também devolve a `aguardando` os "Não encontrados"
  que caíam no período do lote desfeito (a spec só cita os absorvidos). (2026-10-21)
- R2.1: "cartão cadastrado" = existe alguma conta cartão ativa; sem nenhuma, o
  pagamento de fatura do extrato vira gasto em "Fatura não detalhada". (2026-10-21)
