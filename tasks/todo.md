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
- [ ] **PARAR para revisão do usuário**

## Fase 2 — Shell + uso diário
- [ ] Tema "Finanças Suíço" (tokens do protótipo), fonte empacotada
- [ ] Router + barra inferior com "+ Lançar" central
- [ ] T06 + Lançar · T02 Início · T03 Transações · T04 Detalhe · D01

## Fase 3 — Wizard de Recebimento
- [ ] T05 (5 etapas, persistência R4.8) · aba Receber · T11 Histórico · share sheet

## Fase 4 — Entrada, configuração e segurança
- [ ] T00 Bloqueio + FLAG_SECURE · T01 Onboarding · T07–T10 · T12 · apagar dados

## Decisões em aberto
- R11.8: manual com data **antes** do início do período do lote fica intocado
  (a spec só define "dentro" e "depois"). Confirmar com o usuário.
