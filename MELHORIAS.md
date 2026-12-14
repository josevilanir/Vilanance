# Melhorias v0.2 — navegação, entradas, investimentos e interações

Plano para a próxima rodada do Vilanance, a partir do uso real do protótipo.
Este arquivo **não substitui a spec**: cada fase começa escrevendo suas regras em
`docs/proposta-app-financas.md` (IDs novos abaixo) e só depois vai para o código,
com TDD em `finance_core`/`statement_parser` como sempre.

Invariantes do `CLAUDE.md` continuam valendo em todas as fases: dinheiro em
centavos `int`, nada conta duas vezes (R11), staging fora dos números (R4.3),
competência pela compra (R1), **nada sai do aparelho**.

---

## Visão geral

| Fase | Entrega | Mexe em regra/banco? | Porte |
| --- | --- | --- | --- |
| A | 3 abas + botão "+" flutuante; aba Receber some | Não (navegação) | Médio |
| B | Entradas nos números e gráficos; aba Categorias com rosca/barras | Pouco (categorias de entrada) | Médio |
| C | Limites arrastando a barra, redistribuir entre categorias | Não | Pequeno |
| D | Investimentos como categoria + visão Investimentos + meta em anel | Sim (marcador + somas) | Médio |
| E | Interações de lançar/revisar (teclado, chips, desfazer, deslizar) | Não | Médio |
| F | Gráficos interativos (filtro por toque, scrub, troca de mês, comparação) | Não | Médio |
| G | Conciliação arrastando + progresso do fechamento | Não (só UI sobre R11) | Médio |
| H | Sugestões a partir das notificações do banco | Sim (regra nova R14, tabela nova) | Grande |
| I | Widget na tela inicial do Android | Não | Médio |

Ordem recomendada: A → B → C → E → F → D → G → I → H. As fases A, B, C, E e F
dão o maior ganho de uso sem tocar em regra; a H é a mais arriscada e fica por
último.

---

## Fase A — Navegação em 3 abas + "+" flutuante

**Hoje:** 5 itens na barra (`Início · Transações · [+ Lançar] · Receber · Ajustes`),
em `app/lib/shell/` (`bottom_bar.dart`, `bottom_bar_items.dart`, `router.dart`, `routes.dart`).

**Passa a ser:** `Início · Categorias · Ajustes`, com **FAB "+"** sempre visível
acima da barra em todas as abas.

- **FAB:** toque → T06 Lançar. Toque longo (ou mini-menu ao tocar) → "Lançar" /
  "Importar extrato".
- **Aba Receber morre.** O que ela fazia vai para:
  - "Importar extrato" no FAB;
  - card **"Fechamento pendente"** no Início (ver G2), que abre T05 já na conta certa;
  - share sheet do Android continua indo direto para T05 (`shared_file_listener.dart`);
  - Histórico de recebimentos (T11) vai para Ajustes.
  - O botão "Receber" por conta (`receive_actions.dart`) passa para o detalhe da conta (T08).
- **Transações (T03)** deixa de ser aba: entra pelo Início ("Ver todas") e pelo
  toque em categorias/gráficos (F1). **Decisão a confirmar** antes de codar.
- **Aba Categorias** nasce aqui com o conteúdo atual de `home/presentation/category_breakdown.dart`
  e da tela de Tetos (T12); os gráficos novos chegam na fase B.

**Spec:** reescrever §7 "Navegação principal" (texto + mermaid), T02, T05 (pontos
de entrada), T07 (ganha Histórico), nova **T13 — Categorias**.

**Código:**
- `shell/`: 3 destinos + `FloatingActionButton` no `Scaffold` do shell (`StatefulShellRoute` do GoRouter).
- Remover `import_batches/presentation/receive_tab_screen.dart` e a rota; mover ações.
- Badge de lote pendente migra do item Receber para o card do Início.

**Testes:** widget de shell (3 destinos, FAB visível nas 3 abas, toque longo abre
menu), rota do share sheet ainda chega em T05, T11 acessível por Ajustes.
Atualizar testes que navegam pela aba Receber.

---

## Fase B — Entradas e a aba Categorias com gráficos

### B1. Entradas como cidadãs de primeira classe
- Categorias passam a ter **tipo**: `gasto` ou `entrada`. Seed ganha categorias
  de entrada (Salário, Freela, Aluguel recebido, Outras entradas, Retorno de
  investimento — ver D).
- Lançamento positivo só aceita categoria de entrada; negativo, de gasto.
- **Início:** resumo `Entradas × Saídas × Saldo do mês`, com a mesma etiqueta
  Parcial/Em andamento (R12).

**Spec:** novo **R2.x** (o que conta como entrada, por categoria), T09 (tipo da
categoria), T02 (bloco entradas).
**Banco:** coluna `kind` em `categories` + migration (dump em `drift_schemas/`,
`migration_test.dart`). Lançamentos de entrada antigos sem categoria → "Outras entradas".
**finance_core:** `incomeByCategory(...)`, `monthBalance(...)` puros, sem dupla contagem.

### B2. Aba Categorias (T13)
- Segmento **Gastos | Entradas** no topo.
- Alternância **Rosca | Barras**:
  - **Rosca**: proporção do mês, total no centro, top 6 + "Outros".
  - **Barras**: valor por categoria com o limite (R10) marcado.
- Usuário escolhe **quais categorias aparecem** (configurável) e a ordem.

**Dependência nova:** biblioteca de gráficos (`fl_chart`) **ou** `CustomPainter`
próprio. Recomendado: `CustomPainter` — sem dependência, controle total dos
gestos das fases C e F. Dependência nova só com aprovação.

**Testes:** `finance_core` (agregação, "Outros", entradas não somam em gasto);
widget (troca de segmento, troca rosca/barras, categoria oculta some).

---

## Fase C — Limites arrastando a barra

- **C1. Arrastar até o limite:** em "Editar limites", cada barra ganha uma alça;
  arrastar sobe/desce em passos de R$ 10 (R$ 50 acima de R$ 1.000), com
  `HapticFeedback.selectionClick` a cada passo e o valor flutuando sobre o dedo.
  Linha tracejada mostra o gasto atual. Toque no valor abre o teclado (E1) para
  valor exato.
- **C2. Redistribuir entre categorias (envelopes):** segurar uma barra e arrastar
  para outra move valor de limite de uma para outra; o total orçado fica fixo e
  aparece no topo.
- **C3. Barra que "enche como líquido":** cor neutra → âmbar (≥ 80%) → vermelha
  (≥ 100%); ao cruzar 100% a barra treme uma vez e vibra.

**Spec:** T12/T13 (interação de edição), R10.x para passo de arredondamento e
para a transferência de limite (soma constante). Limites percentuais (R10.2):
o arrasto mostra o valor e grava como percentual equivalente.
**finance_core:** `snapLimit(cents)`, `moveLimit(from, to, cents)` puros.
**Testes:** unidade do snap/move; widget com `tester.drag` na alça grava o valor
esperado; cores por faixa.

---

## Fase D — Investimentos

Modelo escolhido: **categoria**, sem conta nova nem transferência.

- Duas categorias de sistema, não apagáveis, marcadas `isInvestment`:
  - **"Investimento"** (gasto): aportes — Nu Reserva, caixinha, CDB, corretora.
  - **"Retorno de investimento"** (entrada): resgates e rendimentos creditados.
- **Regras de estabelecimento pré-carregadas** no seed para os textos típicos do
  Nubank e do BB ("APLICACAO", "RESGATE", "NU RESERVA", "CDB"…), aplicadas no
  recebimento — o usuário não lança nada.
- **Início:** investimento **conta como gasto**, mas o total mostra o recorte:
  "Gastou R$ 4.200 (R$ 1.000 investidos)".
- **Visão Investimentos** (card na aba Categorias → tela própria):
  - aportes − resgates no mês e acumulado = **"Guardado (estimado)"**;
  - linha do tempo do saldo estimado;
  - retornos recebidos no período.
  - Aviso fixo: o app vê o que entrou e saiu, não o rendimento lá dentro.
    Opcional depois: "Ajustar saldo atual" manual.
- **D2. Meta em anel:** "Guardar R$ X/mês"; o anel fecha conforme aportes do
  extrato chegam; animação discreta ao completar.

**Spec:** novo **R15** (categorias de investimento, saldo estimado, meta), T13 e
nova **T14 — Investimentos**.
**Banco:** `isInvestment` em `categories`; tabela `investment_goals` (linha única,
`CHECK (id = 1)` — ver lessons); migration.
**finance_core:** `investedBalance(txs)`, `monthInvested(...)`, `goalProgress(...)`.
**Testes:** R15 TDD (aporte e resgate no mesmo mês, conciliado não duplica,
staging fora); seed de regras casa as descrições de fixture.

---

## Fase E — Lançar e revisar mais rápido

- **E1. Teclado de valor próprio:** dígitos entram pelos centavos (`4290` →
  R$ 42,90), teclas grandes, háptico. Usado em T06, limites e meta.
  Lógica pura em `finance_core` (`appendDigit`, `backspace`) — testável.
- **E2. Chips de categorias recentes** no topo do T06: as 5 mais usadas para o
  horário/dia da semana atual, calculadas localmente do histórico.
- **E3. Desfazer em vez de confirmar:** excluir, conciliar, aceitar sugestão →
  SnackBar "Desfazer" por 5 s. Diálogo de confirmação só para ação em massa e
  desfazer recebimento (R11.11).
- **E4. Deslizar para categorizar** na lista "Para revisar" (itens sem categoria
  do extrato e, na fase H, sugestões de notificação): direita aceita a sugestão,
  esquerda ignora, segurar abre o seletor.

**Spec:** T06 (teclado, chips), T03/T04 (desfazer), nova lista "Para revisar" no T02.
**Testes:** unidade do teclado e do ranking de recentes; widget de swipe (`Dismissible`) e desfazer.

---

## Fase F — Gráficos que respondem ao toque

- **F1. Tocar filtra:** tocar numa fatia/barra mostra abaixo os lançamentos
  daquela categoria (sem trocar de tela); "Ver todas" abre T03 já filtrada.
- **F2. Scrub na linha do mês:** arrastar o dedo pelo gráfico de gasto acumulado
  mostra o valor do dia e a **projeção** até o fim do mês ("nesse ritmo: R$ 5.300").
  Projeção pura em `finance_core` (`projectMonthEnd`).
- **F3. Deslizar o mês:** swipe horizontal no cabeçalho do mês (`month_header.dart`)
  troca o mês em todas as abas; números animam contando (`TweenAnimationBuilder`).
- **F4. Comparar meses:** segurar e arrastar o mês para o anterior sobrepõe o mês
  anterior em cinza no gráfico.
- **F5. Modo discreto com um toque:** R13.5 já existe; adicionar toque duplo no
  saldo / ícone de olho no cabeçalho para alternar.

**Testes:** unidade da projeção (mês parcial, início de mês, sem gastos);
widget de toque/drag com `tester.drag` e checagem do texto do indicador.

---

## Fase G — Conciliar arrastando e fechamento visível

- **G1. Conciliação lado a lado:** no resultado do Recebimento (T05), colunas
  Manuais × Extrato; pares sugeridos ligados por linha; arrastar um sobre o outro
  une (R11.3 manual), arrastar para longe separa (R11.10). Regras de R11 não mudam:
  a UI chama o mesmo `batch_reconciliation_service.dart`.
- **G2. Progresso do fechamento:** card no Início "3 de 4 contas com extrato em
  dezembro"; tocar abre T05 na conta que falta. Usa a cobertura de R12
  (`coverage_providers.dart`).

**Spec:** T05 (nova interação), T02 (card), sem regra nova.
**Testes:** widget de drag que une e separa e verifica o estado no banco; card com
contagem certa em mês parcial/completo.

---

## Fase H — Sugestões pelas notificações do banco

Continua **100% offline**: a leitura é local, via `NotificationListenerService`.

**Fluxo:**
1. Notificação de pacote permitido (Nubank, BB) chega → parser local extrai valor,
   estabelecimento, data e conta.
2. Vira uma **sugestão** (tabela própria, fora dos números — como staging, R4.3).
3. Aparece em "Para revisar" (E4): aceitar → vira lançamento manual `aguardando`;
   ignorar → descartada.
4. No fechamento, o lançamento aceito concilia com o extrato pela R11 normal.

**Spec:** novo **R14**:
- R14.1 só pacotes da lista permitida são lidos; o resto é descartado sem gravar nada.
- R14.2 sugestão não entra em soma, teto nem gráfico até ser aceita.
- R14.3 sugestão aceita = lançamento manual (entra em R11).
- R14.4 mesma notificação repetida não gera duas sugestões (chave por pacote + texto + horário).
- R14.5 categoria sugerida pelas regras de estabelecimento (R7).
- R14.6 recurso desligado por padrão; ligar pede a permissão com tela explicativa.

**Código:**
- **Nativo Android (Kotlin)** em `app/android/`: `NotificationListenerService` +
  `MethodChannel`/`EventChannel`; declaração no `AndroidManifest.xml`; guarda em
  fila local quando o app está fechado.
- **Parser** de notificação em `statement_parser` (Dart puro), com fixtures
  sintéticas por banco → recalibrar com notificações reais anonimizadas (como §11).
- Domínio novo `app/lib/notification_suggestions/` (data/application/presentation).
- Tabela `notification_suggestions` + migration.

**Riscos:** permissão sensível (ver todas as notificações) — tela de pedido clara e
desligar em Ajustes; texto das notificações muda sem aviso (parser tolerante, falha
= ignora, nunca grava lixo); Android pode matar o serviço (aceitável: o extrato
continua sendo a fonte de verdade).

**Testes:** TDD do parser e de R14 em `finance_core`; repositório em memória;
widget de aceitar/ignorar; canal nativo mockado (fronteira externa).

---

## Fase I — Widget na tela inicial

- Widget Android: gasto do mês × limite total, e botão "+" que abre o T06 direto
  no teclado de valor.
- Respeita o modo discreto (R13.5) e o bloqueio: abrir pelo widget passa por T00.
- **Dependência nova** (`home_widget`) **ou** widget nativo próprio — decidir com aprovação.
- Dado para o widget é gravado pelo app ao mudar o mês (nada de ler o banco
  cifrado de fora do app).

**Spec:** nova **T15 — Widget**; regra de privacidade (valor oculto com modo discreto).

---

## Decisões pendentes antes de começar

1. Transações (T03) fora da barra, entrando pelo Início e pelos gráficos — confirmar.
2. FAB: toque longo ou mini-menu para "Importar extrato".
3. Gráficos com `CustomPainter` próprio (recomendado) ou `fl_chart`.
4. Widget de tela inicial: `home_widget` ou nativo.
5. Passo do arrasto de limite (R$ 10 / R$ 50) e faixas de cor (80% / 100%).

## Checklist por fase (definição de pronto)

- [ ] Regras novas escritas na spec com ID antes do código.
- [ ] `finance_core`/`statement_parser` em TDD, nome do teste com o ID da regra.
- [ ] Migration com `schema dump` + `schema generate` + `migration_test.dart` verde.
- [ ] Widgets com `pumpApp`/`unmountApp`, sem `runAsync` com banco.
- [ ] `flutter analyze` limpo; `dart test` e `flutter test` verdes.
- [ ] Revisão (`flutter-dart-code-review`/`/code-review`) e `/simplify` sobre o diff.
- [ ] `tasks/todo.md` atualizado; commit `feat(<domínio>): …` citando os IDs.
