# Melhorias v0.2 — menos burocracia, mais visual e nova arquitetura

Plano revisado para a v0.2 do Vilanance a partir do uso real do protótipo v0.1
e da auditoria do código atual (`app/lib/`, `packages/finance_core/`).

Este arquivo **não substitui a spec**: cada fatia começa atualizando as regras
em `docs/proposta-app-financas.md` (IDs novos abaixo) e segue em TDD no
`finance_core`/`statement_parser`.

**Invariantes do `CLAUDE.md` preservadas em todas as ondas:** dinheiro em
centavos `int`, nada conta duas vezes (R11), staging fora dos números (R4.3),
competência pela data da compra (R1), **100% offline — nada sai do aparelho**.

---

## Diretriz de produto desta versão

O protótipo v0.1 provou o motor (conciliação, parser, banco cifrado), mas no uso
real ficou **burocrático demais e pouco visual**. Toda entrega da v0.2 precisa
atacar estes dois pontos:

1. **Mais visual, sem perder a sobriedade do "Finanças Suíço":**
   - Usar os **ícones das categorias que já existem no banco** (`seed.dart`) em
     badges coloridos suaves, no lugar do quadrado genérico `10×10` (`CategorySquare`).
   - Agrupar blocos da Home em **cards `surface1` com borda sutil (`divider`)**
     — continua sem sombra pesada, mas com hierarquia clara.
   - Engrossar barras de progresso (`4 dp` → `8–10 dp`, cantos arredondados) e
     aplicar as faixas de cor na própria barra (neutra/positiva → âmbar ≥ 80% →
     vermelha > 100%).
   - Trazer visualização de **ritmo do mês** (curva acumulada + projeção) e
     **distribuição por categoria** (rosca e barras) em `CustomPainter` próprio
     (sem dependência externa).
2. **Menos burocracia no dia a dia:**
   - `+ Lançar` (T06) em **1 tela fixa, sem scroll**, com teclado numérico
     próprio e seletor `Gasto | Entrada` no topo.
   - Trocar modais de confirmação por ação imediata + SnackBar **Desfazer (5 s)**
     e silenciar o diálogo D01 quando não há outros lançamentos afetados.
   - Tirar a aba `Receber` da barra inferior (ação mensal, não diária) e enxugar
     o resultado do Recebimento (T05) para **2 camadas** (só o que pede decisão
     à frente; auditoria completa recolhida).

---

## Decisões já fechadas (não reabrir sem pedir)

- **Design de referência:** `design/v0.2-calmo/` (direção "Calmo", aprovada em
  2026-12-18; README com tokens e decisões). Tokens, `CategoryBadge`, cards,
  barras, barra flutuante + FAB e o **Extrato com filtros** (tipo segmentado,
  categorias em badges roláveis, contas em pílulas, botão de filtros avançados)
  saem dele. Onde o mock diverge do texto das fatias, **vale o mock**: o `VCard`
  leva sombra difusa mínima (não "sem sombra") e o T03 troca os chips de filtro
  por esse arranjo. A spec (T02, T03, T07) é atualizada na fatia correspondente.

- **Barra inferior:** **3 abas** — `Início · Extrato · Ajustes` — + **FAB "+"**
  sempre visível acima da barra nas 3 abas.
  - `Extrato` é a tela T03 (Transações).
  - Gestão de **Categorias (T09)** continua em **Ajustes** (junto com Contas,
    Regras, Tetos e Histórico de recebimentos).
  - Análise visual por categoria (rosca/barras + ajuste de limites) vive a
    partir do **Início** (seção visual + tela de análise T13 aberta ao tocar).
  - FAB `"+"` abre direto T06 (`+ Lançar`). **Não esconder "Importar extrato" em
    toque longo**; importação entra pelo card de Fechamento no Início, pelo
    detalhe da conta (T08) e pelo share sheet do Android.
- **Gráficos:** `CustomPainter` próprio (zero dependência nova, controle total
  de gestos e visual fiel aos tokens).
- **Entradas:** `categories.nature` (`CategoryNature.expense` / `income`) e as
  5 categorias de entrada **já existem** em `tables.dart`, `seed.dart` e
  `system_category.dart`. **Não criar coluna `kind` nem migration para isso.**
- **Investimentos:** modelados como categoria de sistema (sem conta de corretora),
  mas em um **3º eixo próprio no `finance_core`** (`Entradas · Gastos · Investido`).
  Aportes **não** inflam Gastos e resgates **não** inflam Entradas nem a base
  dos tetos percentuais (R10.3).
- **Widget Android:** nativo leve em Kotlin (`AppWidgetProvider` + `SharedPreferences`
  só com resumo/flag discreto), sem dependência `home_widget`.
- **iOS é a segunda plataforma:** uso só no iPhone do dono, com conta Apple
  gratuita (sem TestFlight nem App Store). A base iOS (Onda 0) vem **antes da
  1A**, para as telas novas já nascerem conferidas nos dois sistemas.

### Itens cortados explicitamente (fora de escopo)

- **Cortado:** redistribuir tetos arrastando uma barra sobre outra (estilo
  envelopes) — conflita com scroll/drag no mobile e foge do modelo do Vilanance
  (orçamento parcial, não base-zero).
- **Cortado:** conciliação em 2 colunas lado a lado com drag-and-drop — não cabe
  em tela de celular (~390 dp); substituído pelo T05 em 2 camadas + "Vincular".
- **Cortado:** gesto "segurar e arrastar o mês sobre o anterior" para comparar —
  substituído por um chip `vs mês anterior` de 1 toque no gráfico.
- **Cortado:** tela extra para escolher quais categorias aparecem/ordem no
  gráfico e reordenação de chips por horário/dia da semana — mais configuração e
  quebra memória muscular.

---

## Visão geral: Onda 0 + 3 ondas

| Onda | Entrega | Mexe em regra/banco? | Porte |
| --- | --- | --- | --- |
| **0** | Base iOS: o app da v0.1 rodando no iPhone | Não (Swift nativo) | Médio-pequeno |
| **1A** | Refresh visual do tema + Home executiva com gráfico de ritmo e card de fechamento | Não (`finance_core` puro novo) | Médio |
| **1B** | Novo `+ Lançar` em 1 tela (teclado próprio, `Gasto \| Entrada`) + menos diálogos (Desfazer + D01) | Não (fix em `detail_actions`) | Médio |
| **1C** | Navegação em 3 abas (`Início · Extrato · Ajustes`) + FAB + Análise por Categorias (rosca/barras, filtro inline, swipe de mês, arrastar limite) | Pouco (`incomeByCategory`, sem migration) | Médio |
| **2A** | Recebimento (T05) enxuto em 2 camadas + fila "Para revisar" com swipe | Não (UI sobre R11) | Médio |
| **2B** | Investimentos como 3º eixo + visão Investimentos (T14) + meta em anel | Sim (R15 + 1ª migration) | Médio |
| **3A** | Widget nativo Android na tela inicial | Não (Kotlin nativo) | Médio |
| **3B** | Sugestões offline pelas notificações do banco (Nubank/BB) | Sim (R14 + 2ª migration + Kotlin) | Grande |

**Ordem de execução:** `0 → 1A → 1B → 1C → 2A → 2B → 3A → 3B`.
Toda a **Onda 1** entrega o maior salto visual e de usabilidade **sem nenhuma
migration de banco**.

---

## Onda 0 — Base iOS

**Veredito: viável, porte médio-pequeno.** Quase tudo é Dart e serve aos dois
sistemas; o trabalho está no ambiente, na cifra do banco e na entrada de
arquivos. Estimativa de 2026-12-16, feita por leitura do código: nada foi
compilado para iOS ainda.

### Métrica

| Medida | Valor |
| --- | --- |
| Dart existente (`app/lib` + 2 pacotes, sem gerado) | 16.748 linhas |
| Nativo Android a reproduzir | 175 linhas de Kotlin, 1 canal |
| Arquivos Dart que falam com a plataforma | 3 |
| Código novo estimado | ~200 linhas de Swift + ~150 de Dart (cerca de 2% da base) |
| Migration / regra de negócio | nenhuma |

| Parte | Esforço | Risco |
| --- | --- | --- |
| Regras, parser, telas, Riverpod, Drift | Só conferir | Baixo |
| Ambiente (Xcode, Flutter, CocoaPods, assinatura) | Médio, quase todo espera | Médio: Mac com 8 GB de RAM, nada instalado ainda |
| SQLCipher | Baixo | Médio: o build pode ligar o SQLite do sistema, sem cifra |
| Escolher e receber arquivo (T05) | Médio | Médio |
| Face ID (R13.1) | Baixo | Baixo |
| Ocultar conteúdo (R13.3) | Baixo | O iOS não deixa bloquear captura de tela |

### Fatias

- **0.1 Ambiente:** Xcode e CocoaPods. O Flutter já está no 3.50.3, com suporte a
  UIScene (exigido de apps compilados com o SDK do iOS 27).
  `analyze` e as suítes verdes antes de criar `ios/`. Testes no simulador, um por vez
  (o Mac tem 8 GB); o iPhone físico fica para o fim da onda.
  Ambiente pronto e pasta `ios/` criada, com Swift Package Manager no lugar do
  CocoaPods.
- **0.2 Banco cifrado (portão):** se o SQLCipher não carregar em debug **e**
  release, parar e decidir; trocar a biblioteca de cifra afetaria também os
  bancos Android existentes. Banco fora do backup do iCloud e chave do Keychain
  restrita a este aparelho (nada sai do aparelho).
  Em 2026-12-18 o portão passou **só em debug**, no simulador: banco cifrado e
  pasta fora do backup (se a marca falhar, o app registra no log e tenta de novo
  na próxima abertura). A chave está configurada como `first_unlock_this_device`.
  **Portão aberto em release:** o build sem assinatura contém só o SQLCipher, mas
  nunca foi executado; falta rodar no iPhone físico, que não foi conectado.
- **0.3 Arquivos (T05):** em Swift, o mesmo contrato do canal
  `vilanance/statement_files`. CSV/OFX abertos pelo compartilhar do iOS sem Share
  Extension. Apagar a cópia em texto puro que o iOS deixa na pasta do app.
  Em 2026-12-19 pronta **no simulador**: canal Swift (`StatementFilesChannel.swift`)
  com fila nativa, seletor `UIDocumentPickerViewController` com `asCopy` e abertura
  pela cena; testes Swift novos verdes. No simulador, com CSV e OFX sintéticos, o
  recebimento abriu pelo seletor (app aberto) e por `simctl openurl` com o app
  fechado e aberto (no aberto, mesmo processo: `openURLContexts`); a cópia some do
  container em todos os caminhos e a limpeza da abertura apagou sobras plantadas.
  A cópia do seletor cai em `tmp/<bundle>-Inbox` e a do "abrir com" em
  `Documents/Inbox`, como o leitor supõe. Cancelar e fechar a folha por arrasto
  liberam o próximo `pick`.
- **0.4 Segurança (R13):** Face ID com textos em pt-BR e cobertura da tela no
  seletor de apps.
  Em 2026-12-19 pronta **no simulador** (iPhone 17, Face ID inscrito): rosto certo
  abre, rosto errado mantém o T00, sair com o prompt aberto e voltar não trava, e o
  rebloqueio após 30 s pede o rosto de novo. Arquivo que chega com o app bloqueado ou
  em segundo plano só é lido depois da volta e do desbloqueio. A cobertura
  (`PrivacyCover.swift`) esconde os valores no seletor de apps, em claro e escuro e
  com o seletor de arquivos aberto. Ao perder o foco ela também fecha o teclado, que
  o iOS desenha acima de qualquer janela do app: na volta é preciso tocar no campo de
  novo. Sem código no aparelho, o app abre sem pedir nada, como no Android. As cores
  da cobertura repetem as de `tokens.dart` e mudam à mão se o tema mudar.
- **0.5 Telas e documentos:** áreas seguras, gesto de voltar e teclado numérico
  (no iOS não tem tecla "concluir"). Atualizar a spec (plataforma, R13.3 por
  sistema, roadmap) e o `CLAUDE.md`.
  Em 2026-12-19 pronta **no simulador** (iPhone 17, 402x874 pt, Face ID inscrito,
  em claro e escuro, instalada por cima do build de `5b81671`): os rótulos dos
  chips do T06 aparecem legíveis, com o selecionado em destaque (`4c0c01c`); o
  "Salvar" das folhas de conta, categoria e teto termina 24 pt acima da faixa do
  indicador com o teclado fechado (`a162597`) e sobe para cima do teclado quando ele
  abre (`d21f5b7`); no T06 o toque
  num chip fecha o teclado e seleciona na primeira vez, e o toque fora do campo de
  valor o fecha (`5b81671`); o gesto de voltar da borda esquerda leva do T04 à lista,
  em claro e escuro. A spec passa a dizer Android e iOS em plataforma, importação e
  proteção, com R13.3 por sistema e o iOS fora do "Futuro"; o `CLAUDE.md` traz o
  build do iOS. Comentários de `statement_file_source.dart` e
  `device_authenticator.dart` citam os dois sistemas. Sem prova nesta fatia: ver
  "Em aberto".

### Limites da conta gratuita

- O app **para de abrir após 7 dias**, até ser reinstalado pelo Mac.
- Reinstalar **por cima** preserva os dados; **apagar o app apaga o banco**, e não
  há backup.
- A conta paga (US$ 99/ano) resolve o prazo sem mudar código.

### Em aberto

- Que tipo de arquivo os apps do Nubank e do BB compartilham no iPhone (e se
  chega como CSV, OFX/QFX ou texto puro: o Info.plist só declara esses).
- Fatia 0.3, ainda sem prova: no iPhone físico; o menu "Compartilhar > Vilanance"
  do Arquivos e dos apps dos bancos (o simulador foi exercitado por `simctl
  openurl`, que entra pelo mesmo caminho da cena, sem tocar o menu); arquivos
  reais do Nubank e do BB (só sintéticos); arquivo acima de 5 MB pela interface (só
  teste unitário).
- Fatia 0.4, ainda sem prova: Face ID e cobertura no iPhone físico; nenhum teste
  automático cobre as chamadas a `super` do `SceneDelegate`, das quais dependem o
  rebloqueio e o reenvio do Face ID (só o roteiro no simulador).
- Fatia 0.5, ainda sem prova: tudo no iPhone físico (teclado, indicador e gesto de
  voltar do aparelho real); o toque fora fechando o teclado nos campos de dinheiro e
  dia do cartão (só o valor do T06 foi tocado; o campo do teto abriu o teclado
  numérico, mas o toque fora não foi exercitado) e o arrastar da lista do T06; a
  folha de regra, o seletor de escolha (`choice_sheet`), as telas de leitura e o T13
  (só conta, categoria e teto foram vistos; a regra do usuário nasce de um ajuste e
  não havia como abri-la pelo roteiro); o gesto de voltar do recebimento (só em
  teste de widget); o estouro lateral do T06 em 375 e 360 pt (nenhuma faixa de
  estouro nas capturas de 402 pt, mas não se mediu nas larguras menores); o tamanho
  de fonte do sistema acima do padrão. O banco do simulador tinha dados de
  desenvolvimento e o roteiro acrescentou lançamentos de R$ 12,34.
- Sem dono: um erro inesperado ao abrir o arquivo recebido em `SharedFileListener`
  perde o arquivo em silêncio. `takeShared` só trata `StatementFileException`; outro
  erro sai sem captura do callback, e em `_drain` o arquivo já saiu da fila quando
  `_receive` lança. E `_failed` imprime o erro bruto (`$error`) na mensagem: no
  Android ele pode ser o texto da exceção nativa (`MainActivity.kt`), em vez de uma
  frase própria.
- Se a conta gratuita aceita App Groups, necessário à fatia 3A-iOS.

### Pronto quando

- Em release, no iPhone: lançar, fechar e reabrir, importar CSV e OFX (pelo
  seletor e por compartilhamento) e desbloquear com Face ID funcionam.
- O arquivo do banco no iPhone está cifrado (cabeçalho diferente de
  `SQLite format 3`).
- O build Android continua abrindo um banco já existente.

**Fora do escopo:** App Store, iPad, visual Cupertino e sincronização entre
aparelhos.

**Referências:** [UIScene no Flutter](https://docs.flutter.dev/release/breaking-changes/uiscenedelegate) ·
[contas Apple](https://developer.apple.com/support/compare-memberships) ·
[criptografia no Drift](https://drift.simonbinder.eu/Platforms/encryption)

---

## Onda 1 — Fim da burocracia e salto visual (sem migration)

### 1A — Refresh visual do Design System e Home executiva

**Linguagem visual (`app/lib/theme/`):**
- Criar componente de ícone de categoria (`CategoryBadge`: ícone do banco em
  container arredondado com fundo suave derivado do `colorHue` da categoria) e
  substituir o `CategorySquare` (`10×10`) nas listas principais (Home, Extrato,
  Lançar, Detalhe, Categorias).
- Criar contêiner padrão de bloco (`VCard`: fundo `surface1`, borda `1 px` em
  `divider`, raio consistente, sem sombra).
- Evoluir `BudgetBar` (`components.dart`): altura `8–10 dp`, cantos
  arredondados, preenchimento dinâmico pelas faixas de R10.5 (neutra/primária →
  âmbar ≥ 80% → vermelha > 100%) e animação suave + vibração leve ao cruzar 100%.

**Home (T02 — `app/lib/home/`):**
- Limpar o excesso de avisos textuais espalhados (`_MissingCoverageLine`,
  etiquetas repetidas): condensar cobertura em uma **pílula discreta** no topo
  do card (ex.: `2/4 extratos` clicável → abre fechamento) e um **card único de
  ação pendente** quando houver lote em staging, conta pendente de fechamento no
  mês ou itens em "Para revisar".
- **Hero card do mês:**
  - Resumo limpo: **Gastos** em destaque + **Entradas** e **Saldo** ao lado
    (com suporte a modo discreto R13.5 já no olho do cabeçalho + toque duplo no
    valor principal para alternar).
  - **Gráfico de ritmo acumulado do mês (`CustomPainter`):** curva do gasto
    acumulado dia a dia até hoje + linha pontilhada de projeção até o fim do mês
    ("nesse ritmo: R\$ 5.300").
  - **Scrub com o dedo:** arrastar pelo gráfico mostra o valor acumulado daquele
    dia; chip de 1 toque **`vs mês anterior`** sobrepõe a curva do mês passado
    em cinza.
- **Card Acompanhados:** barras vivas (`BudgetBar` nova) com `CategoryBadge`,
  percentual e atalho `+` para lançar já na categoria.
- **Card Por categoria (resumo visual):** mini rosca ou barra empilhada com top
  categorias + toque para abrir a tela **Análise por Categoria & Limites (T13)**
  (ou filtrar inline).
- **Card Por conta:** compacto, mostrando os bancos lado a lado.

**`finance_core`:**
- Funções puras (TDD): `dailyCumulativeSpend(...)` e `projectMonthEnd(...)`
  (cobrindo mês parcial, dia 1, sem gastos, meses completos).

**Spec:** atualizar T02 (estrutura em cards, hero com curva de ritmo, card único
de fechamento).

---

### 1B — `+ Lançar` em 1 tela sem scroll e menos diálogos

**Novo `+ Lançar` (T06 — `app/lib/transactions/presentation/lancar/`):**
- **Cabeçalho enxuto:** seletor segmentado **`Gasto | Entrada`** sempre visível
  no topo (tirar o switch `"É uma entrada"` de dentro de `more_options.dart`).
- **Valor em destaque** no centro superior, sem abrir o teclado do sistema.
- **Seletor visual de categoria:** grade compacta de `CategoryBadge` + nome
  curto. Categorias **Acompanhadas sempre em ordem fixa** (memória muscular),
  seguidas de um atalho `Mais` (para não acompanhadas) ou até 2–3 mais usadas
  recentemente. Em modo `Entrada`, exibe direto as categorias de entrada.
- **Prévia compacta do teto (R10.9)** em 1 linha visual logo abaixo da categoria
  quando ela tiver limite.
- **Linha única de contexto:** pílula da **Conta** (última usada) + pílula da
  **Data** (`Hoje` / `Ontem` / calendário) + botão discreto **`+ detalhes`**
  (abre descrição com sugestões, parcelas, observação e transferência própria).
  - Remover o texto longo fixo *"Será conferido na fatura do..."* de
    `account_picker.dart` (essa explicação fica só no detalhe do lançamento).
- **Teclado numérico próprio fixo na base:** dígitos entram pelos centavos
  (`4290` → `R$ 42,90`), teclas grandes, `HapticFeedback.selectionClick`, botão
  **Salvar** integrado no próprio teclado (e ação discreta "Salvar e outro").
  Tudo cabe em **1 tela fixa sem rolar**.

**Menos burocracia em ações e correção de bug (`app/lib/transactions/`):**
- **Desfazer em vez de diálogo:** excluir lançamento (T04/T03) executa na hora
  com SnackBar **"Desfazer" por 5 s**. Manter diálogo apenas para ação em massa
  destrutiva e desfazer recebimento (R11.11).
- **D01 inteligente (`detail_actions.dart`):** só abrir o diálogo *"Aplicar para
  outros"* quando `affected > 0`. Quando `affected == 0`, salvar direto e
  oferecer criação de regra via SnackBar não bloqueante.
- **Bug a corrigir junto (`detail_actions.dart`):** `editCategory()` hoje lista
  todas as categorias ativas sem filtrar por `CategoryNature`; filtrar para
  oferecer apenas categorias da mesma natureza do lançamento (gasto vs entrada).

**`finance_core`:**
- Lógica pura do teclado em centavos (`appendAmountDigit`, `backspaceAmountDigit`,
  limite máximo seguro) com testes unitários.

**Spec:** atualizar T06 (layout em 1 tela, teclado próprio, `Gasto | Entrada` no
topo), T04/D01 (desfazer + D01 condicional).

---

### 1C — Navegação em 3 abas + FAB e Análise visual por Categorias (T13)

**Navegação (`app/lib/shell/`):**
- Barra inferior passa de 5 itens para **3 abas**:
  **`Início · Extrato · Ajustes`**.
- **FAB `"+"`** sempre visível acima da barra nas 3 abas → abre T06 (`+ Lançar`).
- **Aba `Receber` removida** (`receive_tab_screen.dart` e rota da aba):
  - **Importar extrato** entra pelo card de fechamento no Início, por botão na
    tela de detalhe da conta (T08) e pelo share sheet do Android (inalterado).
  - **Histórico de recebimentos (T11)** vai para **Ajustes**.
  - Badge de lote pendente migra da barra inferior para o card no Início.
- **Gestão de Categorias (T09)** permanece dentro de **Ajustes** (criar, editar,
  arquivar, acompanhar).
- **Troca de mês sincronizada:** swipe horizontal no cabeçalho do mês
  (`month_header.dart`) + animação nos números (`TweenAnimationBuilder`),
  compartilhando o `selectedMonthProvider` entre Início, T13 e Extrato.

**Entradas nos números (sem migration!):**
- `finance_core/lib/src/summary/month_summary.dart`: adicionar
  `incomeByCategory` em `MonthSummary` (calculado no mesmo `summarizeMonth`,
  sem dupla contagem).
- Nenhuma alteração de schema necessária: `Categories.nature` e o seed de
  entradas já existem.

**Tela visual de Análise por Categorias & Limites (T13 — aberta pelo Início):**
- Segmento **`Gastos | Entradas`** no topo.
- Alternância **`Rosca | Barras`** (`CustomPainter` próprio):
  - **Rosca:** proporção do mês com total no centro, top 6 + "Outros", cores
    das categorias.
  - **Barras:** valor por categoria ordenado automaticamente por relevância
    (acompanhadas/maior gasto), com marcador visual do limite (R10).
- **Toque filtra inline:** tocar numa fatia da rosca ou numa barra mostra os
  lançamentos daquela categoria logo abaixo (sem trocar de tela), com atalho
  "Ver no Extrato" (abre T03 já filtrada).
- **Editar limites arrastando a barra (C1):** em modo "Ajustar limites", cada
  barra de categoria acompanhada ganha uma alça arrastável horizontalmente:
  - Passo (snap) de **R\$ 10** até R\$ 1.000 e **R\$ 50** acima de R\$ 1.000,
    com `HapticFeedback.selectionClick` e valor flutuando sobre o dedo.
  - Linha tracejada indica o gasto atual do mês.
  - Toque direto no valor abre o teclado próprio (1B) para digitar valor exato.
  - Limites percentuais (R10.2): se houver base de renda, mostra em R\$ e grava
    o percentual equivalente; sem base ("Aguardando entradas"), exibe aviso e
    permite alternar para valor fixo.

**`finance_core`:**
- `incomeByCategory` em `MonthSummary`; `snapLimit(cents)` puro + testes TDD.

**Spec:** reescrever §7 "Navegação principal" (3 abas + FAB + mermaid), atualizar
T02, T03 (rótulo Extrato), T05 (novos pontos de entrada), T07 (ganha T11), criar
**T13 — Análise por Categorias e Limites** e regra R10.x do snap.

---

## Onda 2 — Fechamento leve e Investimentos (1ª migration)

### 2A — Recebimento (T05) em 2 camadas e fila "Para revisar"

**Recebimento sem cara de auditoria (`app/lib/import_batches/`):**
- Redesenhar o resultado de T05 (`receipt_body.dart`) em **2 camadas**:
  1. **Resumo + Pendências (sempre visível):**
     - Card resumo limpo: *"64 lançamentos · 12 unidos aos seus · R\$ 3.420 no total"* + impacto nos tetos se algum mudar de faixa.
     - Apenas os itens que **realmente pedem decisão** em cartões de ação rápida
       (1 toque): pares sugeridos (*Unir* / *Separar*), não encontrados (*Manter*
       / *Vincular* / *Excluir*) e itens novos sem categoria.
     - **Vincular manual a importado:** tocar em *Vincular* num "Não encontrado"
       abre uma bottom sheet já filtrada pelos importados próximos em data e
       valor (chama o mesmo `batch_reconciliation_service.dart` da R11 — sem
       mudar regra e sem drag em 2 colunas).
     - Se não houver pendências, a tela vira basicamente **Resumo + "Confirmar"**.
  2. **Detalhes completos (recolhido num único botão):** *"Ver todos os 64
     lançamentos e detalhes da leitura"* (unidos automaticamente, novos sem
     pendência, não lançados, linhas ignoradas, conferência do total, "Esqueceu
     algo?").

**Fila "Para revisar" com swipe (E4):**
- Lista enxuta acessível pelo card de ação do Início (e reutilizada na Onda 3B
  pelas notificações do banco):
  - **Deslizar para a direita:** aceita categoria sugerida (ou confirma).
  - **Deslizar para a esquerda:** ignora / mantém em Outros.
  - **Toque / segurar:** abre seletor rápido de categoria (`CategoryBadge`).
  - Sempre com SnackBar **Desfazer (5 s)**.

**Spec:** atualizar T05 (estrutura em 2 camadas + ação Vincular) e T02 (card
"Para revisar"). Sem mudança de regra de negócio nem migration.

---

### 2B — Investimentos como 3º eixo e meta em anel (Fase D revisada)

**Modelo de domínio (sem conta de corretora e sem distorcer gastos/renda):**
- **3º eixo no `finance_core`:** adicionar `LedgerSide.investment` em
  `month_summary.dart` (ou recorte dedicado no `MonthSummary`):
  - **Aportes** (`amountCents < 0` em categoria de investimento): somam em
    `investedOutCents` — **não entram em `spentCents`**.
  - **Resgates / retornos** (`amountCents > 0` em categoria de investimento):
    somam em `investedInCents` — **não entram em `incomeCents`** e **não inflam
    a base dos tetos percentuais (R10.3)**.
  - Saldo exibido de forma clara: **Entradas · Gastos · Investido (líquido)** e
    **Livre no mês** (`entradas − gastos − investidoLíquido`).
- **Categorias de sistema (reaproveitando o seed atual):**
  - Nova categoria de sistema não apagável **`Investimento`** (aportes: Nu
    Reserva, caixinha, CDB, corretora), marcada `isInvestment = true`.
  - Reaproveitar **`Rendimentos`** (`SystemCategory.investmentIncome`, já
    existente em `system_category.dart`), marcada `isInvestment = true` (ou
    renomeada para *"Retorno / Resgate de investimento"*, preservando o
    `systemKey` estável).
- **Regras de estabelecimento de sistema (`system_merchant_rules.dart`):**
  padrões típicos do Nubank e BB (`APLICACAO`, `RESGATE`, `NU RESERVA`,
  `CAIXINHA`, `CDB`, `RDB`...) para categorizar automaticamente no recebimento.
- **Visão Investimentos (T14 — aberta pelo card no Início):**
  - **Meta mensal em anel (`CustomPainter`):** *"Guardar R\$ X/mês"*; o anel
    fecha conforme os aportes chegam (animação discreta ao completar).
  - **Guardado (estimado):** aportes − resgates no mês e acumulado + linha do
    tempo.
  - Aviso discreto fixo: o app enxerga o que entrou e saiu pelos extratos, não o
    rendimento dentro da corretora (opcional depois: ajuste manual de saldo).

**Banco (1ª migration da v0.2 — schema v3):**
- Coluna `isInvestment` (default `false`) em `categories`.
- Tabela `investment_goals` (linha única com `CHECK (id = 1)` e `id: Value(1)`
  explícito — ver `tasks/lessons.md`).
- Dump em `drift_schemas/` + `schema generate` + `migration_test.dart`.

**`finance_core` (TDD — nova regra R15):**
- `MonthSummary` com `investedOutCents`, `investedInCents`, `netInvestedCents`
  e `freeCents`; `investedBalance(txs)` acumulado; `goalProgress(...)`.
- Garantir nos testes: aporte não soma em gasto, resgate não infla teto % (R10.3),
  conciliado não duplica (R11), staging fica fora (R4.3).

**Spec:** nova regra **R15**, atualizar R2.3/R10.3, T02 e nova **T14 — Investimentos**.

---

## Onda 3 — Automação nativa Android

### 3A — Widget na tela inicial do Android

- Widget compacto: **gasto do mês × limite total** (barra visual) + botão **`+`**
  que abre T06 direto no teclado de valor.
- **Privacidade e segurança:** respeita modo discreto (R13.5 — atualiza o widget
  imediatamente ao alternar) e bloqueio biométrico (abrir pelo `+` passa por T00
  e redireciona para T06, seguindo o mesmo padrão do share sheet para T05).
- **Implementação:** `AppWidgetProvider` nativo em Kotlin (`app/android/`) +
  `MethodChannel` simples gravando apenas os números resumidos e a flag discreta
  em `SharedPreferences` (nunca acessa o SQLCipher de fora do app). Sem
  dependência `home_widget`.

- **iOS (fatia extra 3A-iOS, porte médio):** o Kotlin não é aproveitado; o widget
  é refeito em SwiftUI/WidgetKit, com o resumo passado por App Groups. Antes,
  confirmar se a conta Apple gratuita aceita App Groups.

**Spec:** nova **T15 — Widget** e regra de privacidade no widget.

---

### 3B — Sugestões offline pelas notificações do banco

Continua **100% offline**: leitura estritamente local via
`NotificationListenerService` do Android.

**Só Android:** o iOS não permite ler notificações de outros apps. No iPhone a
opção não aparece, e o extrato segue como entrada.

**Fluxo:**
1. Notificação de pacote permitido (Nubank, BB) chega → parser local extrai
   valor, estabelecimento, data e conta.
2. Grava como **sugestão** (tabela própria fora dos números, como staging R4.3).
3. Entra na fila **"Para revisar"** (Onda 2A): swipe direita aceita (vira manual
   `aguardando`, entrando em R11 no fechamento); swipe esquerda descarta.

**Spec — nova regra R14:**
- **R14.1** Só pacotes da lista permitida são lidos; demais descartados sem gravar.
- **R14.2** Sugestão não entra em soma, teto nem gráfico até ser aceita.
- **R14.3** Sugestão aceita vira lançamento manual normal (concilia via R11).
- **R14.4** Dedup de notificação repetida (chave por pacote + texto + janela de horário).
- **R14.5** Categoria sugerida pelas regras de estabelecimento (R7).
- **R14.6** Desligado por padrão; ativar mostra tela explicativa clara antes de
  pedir a permissão do Android.

**Código e banco (2ª migration da v0.2 — schema v4):**
- Nativo Android (Kotlin): `NotificationListenerService` + fila local quando o
  app está fechado + `MethodChannel`/`EventChannel`.
- Parser de notificações em `packages/statement_parser` (Dart puro), primeiro
  com fixtures sintéticas e depois recalibrado com notificações reais anonimizadas.
- Domínio `app/lib/notification_suggestions/` + tabela `notification_suggestions`
  + migration.

**Riscos mitigados:** parser tolerante (falha = ignora, nunca grava lixo); se o
Android matar o serviço em background, o extrato continua sendo a fonte da verdade.

---

## Checklist por fatia (definição de pronto)

- [ ] Regras novas/alteradas registradas em `docs/proposta-app-financas.md` com ID antes do código.
- [ ] `finance_core` / `statement_parser` em TDD, teste nomeado pelo ID da regra.
- [ ] Toda migration acompanhada de `schema dump` + `schema generate` + `migration_test.dart` verde.
- [ ] Providers Riverpod 3 seguros: sem provider derivado observando provider compartilhado entre rotas, e todo `ref.read(p).value` observado no `build` (ver `tasks/lessons.md`).
- [ ] Widgets testados com `pumpApp` / `unmountApp` e `settle`, sem `runAsync` com banco.
- [ ] `flutter analyze` limpo; `dart test` (nos 2 pacotes) e `flutter test` (em `app/`) verdes.
- [ ] Depois da Onda 0: telas novas ou alteradas conferidas também no iPhone.
- [ ] Revisão (`flutter-dart-code-review` / `/code-review`) e limpeza sobre o diff.
- [ ] Commit em Conventional Commits com escopo em kebab-case citando os IDs das regras.
