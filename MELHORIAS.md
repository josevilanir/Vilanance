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

## Pendência aberta: R13.3 suspensa no Android (2026-12-28)

**R13.3 suspensa no Android (2026-12-28): religar o `FLAG_SECURE` ao fim dos ajustes de tela**
(`MainActivity.onCreate`). Até lá, o APK de release também mostra os valores em capturas de tela e
nos apps recentes. A spec não muda.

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
- **Modelo de negócio (pausado em 2026-12-22, projeto pessoal):** grátis + **Pro** (anual como oferta principal, com opção
  vitalícia), sem anúncios e sem servidor. Preço e limites são hipótese até o beta
  (Onda P).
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

## Visão geral: Onda 0 + 3 ondas + Onda P (Pro)

| Onda | Entrega | Mexe em regra/banco? | Porte |
| --- | --- | --- | --- |
| **0** | Base iOS: o app da v0.1 rodando no iPhone | Não (Swift nativo) | Médio-pequeno |
| **1A** | Refresh visual do tema + Home executiva com gráfico de ritmo e card de fechamento | Não (`finance_core` puro novo) | Médio |
| **1B** | Novo `+ Lançar` em 1 tela (teclado próprio, `Gasto \| Entrada`) + menos diálogos (Desfazer + D01) | Não (fix em `detail_actions`) | Médio |
| **1C** | Navegação em 3 abas (`Início · Extrato · Ajustes`) + FAB + Análise por Categorias (rosca/barras, filtro inline, swipe de mês, arrastar limite) | Pouco (`incomeByCategory`, sem migration) | Médio |
| **2A** | Recebimento (T05) enxuto em 2 camadas + Vincular à mão | Sim (R11.13, sem migration) | Médio |
| **P** | Lançamento do Pro: "De quem é essa compra?", backup, "Analisar com IA", beta fechado e cobrança | Sim (R16 a R19 + 1ª migration) | Grande |
| **2B** | Investimentos como 3º eixo + visão Investimentos (T14) + meta em anel | Sim (R15 + 2ª migration) | Médio |
| **3A** | Widget nativo Android na tela inicial | Não (Kotlin nativo) | Médio |
| **3B** | Sugestões offline pelas notificações do banco (Nubank/BB) + fila "Para revisar" com swipe | Sim (R14 + 3ª migration + Kotlin) | Grande |

**Ordem de execução:** `0 → 1A → 1B → 1C → 2A → P → 2B → 3A → 3B`.
Da Onda P, valeram só a P.1 e a P.2 (fechada em 2026-12-25). A 2B, a 3A e a 3B fecharam em 2026-12-27.
**Todas as ondas previstas fecharam.** Falta a conferência final em tela. A P.3 e a P.4
foram puladas e o lançamento está pausado (ver as decisões no início da Onda P).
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
- Resolvido em 2026-12-22: erro inesperado ao abrir ou receber um arquivo não se
  perde mais em silêncio nem mostra texto técnico, e o aviso espera o desbloqueio.
  No simulador só foi visto o arquivo acima de 5 MB com o app bloqueado; os erros
  inesperados estão só em teste automático.
- Achados na revisão desse conserto, sem dono: criar a conta do arquivo não é
  transacional com o lote (`startWithNewAccount`: se a gravação falha, a conta fica
  sem recebimento); `receipt_screen.dart` ainda mostra o erro bruto quando o
  recebimento não abre; no Android, se o seletor de arquivos não abrir, `pick`
  responde "já há uma escolha aberta" até o app ser reaberto (`MainActivity.kt`).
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

**Fechada em 2026-12-22**, em sete fatias: `arquivo-compartilhado` (0fb865f),
`spec-e-tokens` (832701b), `ritmo-do-mes` (a038f56), `componentes-visuais` (b6b2049),
`inicio-hero` (f48f875), `inicio-cards` (ec7d44d) e `badges-nas-listas`. As regras da
curva e da projeção são a R20 da spec.

Diferenças para o texto acima:
- O `VCard` leva sombra difusa mínima no tema claro, como no mock.
- A fila "Para revisar" entra no card de ação na 3B; o toque em Por categoria abre o
  T03 até o T13 existir (1C).
- Com fonte grande, o valor da linha do Extrato desce para baixo do nome; o
  "Acompanhar" dos Tetos também, e já com fonte normal em tela de 320 dp.
- Em 320 dp o ícone maior corta mais cedo as etiquetas do Extrato ("Aguardando
  fatura", "Não encontrado"): ver na conferência final.

Pendências achadas no caminho:
- Cinco telas (Início, Extrato e Tetos entre elas) mostram o carregamento por até
  ~38 s antes da mensagem de erro, por causa das novas tentativas do Riverpod 3.
- Se o app passa da meia-noite em segundo plano, o gráfico segue dizendo "hoje" com o
  dia anterior até os dados do mês mudarem.
- A curva pode terminar abaixo de "Gastos" (parcela cujo dia de compra ainda não
  chegou) e a projeção infla no começo do mês com gasto fixo. Decidir pelo uso.

### Conferência final em tela

Decisão de 2026-12-22: nenhuma fatia abre mais o simulador. A conferência em tela é
uma só, quando todas as ondas terminarem, até a 3B. Cada fatia acrescenta aqui o que
só a tela prova. Em claro e escuro:

- [ ] Início em cards: pílula de cobertura (texto inteiro e curto), card de ação com
  lote e com conta por fechar, Acompanhados, Por categoria e Por conta.
- [ ] Ícones de categoria no Extrato, Detalhe, `+ Lançar`, Categorias, Tetos, Regras,
  recebimento e folhas de escolha.
- [ ] Início, Extrato e Tetos em tela estreita e com fonte grande.
- [ ] Vibração da barra ao passar de 100% (só no aparelho).
- [ ] Capa de privacidade com as cores novas (os testes Swift passaram).
- [ ] `+ Lançar` em aparelho pequeno: em 360 x 640 com indicador de 48 dp a folga é zero,
  sem contar a barra de status; conferir se o miolo rola.
- [ ] `+ Lançar` deitado e com fonte grande: chegar até "Salvar".
- [ ] Toque das teclas, segurar apagar e vibração por tecla (vibração só no aparelho).
- [ ] "Desfazer" depois de salvar, de excluir no detalhe e de excluir no Extrato: some em
  5 s e não cobre nada importante.
- [ ] `+ detalhes` com o teclado do sistema aberto.
- [ ] Barra flutuante e "+": degradê, sombra e pílula ativa; sobre o indicador do iPhone
  e os 3 botões do Android; sumindo com o teclado; deitado, onde ocupam quase metade.
- [ ] Mês: arrasto do cabeçalho sem brigar com o voltar do iOS, números animando, seletor
  empilhado do Extrato com fonte grande e cabeçalho do Início em 320 dp a 200%.
- [ ] Extrato: em celular pequeno os filtros rolam sozinhos, com barra de rolagem à vista;
  decidir se devem rolar junto com a lista. Pílulas e contador de Conferir no escuro.
- [ ] Análise: cores e legenda da rosca, marca do limite, linha de estornos; se a lista da
  categoria, abaixo do gráfico, é notada em celular pequeno.
- [ ] Ajustar limites: sensação do arrasto e da vibração (só no aparelho), valor visível
  acima do dedo, linha tracejada, motivo da recusa no teclado com fonte grande.
- [ ] Recebimento: card de resumo, "Ver todos os N lançamentos" com um arquivo grande,
  Vincular e "Desfazer vínculo", em tela estreita, fonte grande e modo discreto.
- [ ] De quem é: folha de escolha (uma pessoa, dividir, valores) no detalhe, no `+ Lançar` e
  no Recebimento; card "a receber" no Início e tela Pessoas, em tela estreita, fonte grande
  e modo discreto.
- [ ] Cobrar no Android: o seletor abre com o texto, sem oferecer o Vilanance; escolher um app
  e um contato sugerido; Home e tela apagada com ele aberto; miniatura nos recentes.
- [ ] Cobrar no iPhone: rodar os testes Swift do compartilhar; sair do app com a folha aberta
  e voltar depois de 30 s: nada pode aparecer por cima do bloqueio. Um rascunho aberto pela
  folha deve se perder ao sair.
- [ ] Investimentos (T14), aberta pelos Ajustes e pelo card do Início: anel e a animação ao
  trocar de mês e ao completar, folha da meta, guardado, linha do tempo e lançamentos, em
  tela estreita, fonte grande e modo discreto.
- [ ] Início com "Livre no mês" e "Investido", lado a lado e empilhados com fonte grande, e o
  card de investimentos com e sem meta.
- [ ] Widget no Android (T16): prévia no seletor de widgets; claro e escuro; altura de uma
  célula, largura mínima e fonte grande sem cortar o valor nem a barra; barra nas três cores;
  modo discreto ligado e desligado; "Abra o Vilanance para atualizar" ao pôr o widget e na
  virada do mês; TalkBack no resumo e no "+".
- [ ] "+" do widget com o app fechado, aberto, bloqueado e com o seletor de arquivo ou o
  compartilhar por cima; reabrir pelos recentes não pode abrir o `+ Lançar` de novo.
- [ ] Sugestões do banco (T18), só no aparelho: ligar, "Configuração restrita" do Android 13+,
  voltar com e sem a permissão, tirar a permissão depois, desligar. Fonte grande.
- [ ] Compra real no Nubank e no BB: aviso com o app aberto, fechado e com o aparelho reiniciado;
  repetir com o app bloqueado. Conferir valor, nome, data e conta da sugestão.
- [ ] Para revisar (T17): sensação dos gestos, "Desfazer", seletores, confirmações, item retido,
  claro e escuro, fonte grande e modo discreto. Card "N para revisar" no Início.
- [ ] No iPhone: a linha "Sugestões do banco" não aparece.
- [ ] TalkBack e VoiceOver no botão de detalhes, na folha de Vincular, nas abas, no "+", no mês, em "Entradas", nos filtros e na alça.

Já visto no simulador em 2026-12-22, antes da decisão: o hero, com curva, projeção,
comparação, arrasto e modo discreto.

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

**Fechada em 2026-12-22**, em seis fatias de código: `spec-e-nucleo` (65f7100),
`servico-desfazer` (9965b62), `teclado-tela` (996c719), `seletores` (d5cc653),
`detalhe-sem-dialogo` (eedaa08) e `lancar-uma-tela` (35eaa51). Regras novas na spec: R7.6,
R9.12 e R9.13.

Diferenças para o texto acima:
- "Sem outros" é `countSameMerchant` igual a 1, porque ele conta o próprio lançamento.
- O filtro por natureza vale também na troca de categoria em lote do Extrato e na
  sugestão pela descrição.
- O atalho `Mais` abre a lista das outras; as mais usadas recentemente ficaram de fora.
- "Excluir" dos não encontrados no recebimento (T05) continua pedindo confirmação.
- Deitado, em tela dividida ou com fonte muito grande, a folha do `+ Lançar` rola inteira.
- "Dinheiro: não será conferido" passou para o detalhe do lançamento.

Consertado no caminho: salvar um manual agora grava tudo ou nada e avisa se falhar; a
prévia do teto conta só a primeira parcela, e nada em transferência própria.

Pendências achadas no caminho:
- Editar o valor no detalhe ainda usa o teclado do sistema.
- Excluir ou trocar categoria pelo Extrato e pelo detalhe não avisa se o banco falhar.
- Manual sem descrição leva o nome da categoria; D01 e "Criar regra" passam a valer para
  todos os que se chamam, por exemplo, "Lazer".
- `not_found_section.dart` diz num comentário que "Excluir" é imediato, mas abre diálogo.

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

**Fechada em 2026-12-24**, em nove fatias de código: `spec-e-nucleo` (4a66f9f),
`portas-do-recebimento` (33d8805), `graficos` (2c49cc8), `tres-abas` (da4eefa),
`mes-sincronizado` (3ac687a), `extrato-regras` (8133973), `extrato-tela` (b4c89a9),
`analise-t13` (0f4e79f) e `ajustar-limites` (b7b8caa). Regras novas na spec: R2.4 e
R10.12. Nada visto em tela.

Diferenças para o texto acima:
- O "+" some na seleção múltipla do Extrato e com o teclado aberto.
- A fatia que junta o resto chama-se "Demais", porque "Outros" já é uma categoria.
- O Extrato ganhou os filtros do mock. "Transferências" fica nos avançados: um Pix a
  terceiros aparece em Gastos e também lá.
- O percentual de Por categoria, no Início, é sobre as categorias com gasto positivo.
  Cada um é arredondado sozinho; a soma pode não dar 100.
- "Estornos além dos gastos" é uma linha a mais no T13. Uma acompanhada com teto e saldo
  negativo aparece nela e também nas Barras, onde se ajusta o limite.
- Em teto percentual o valor gravado pode diferir do passo por centavos.
- Par marcado como "São gastos diferentes": no Recebimento fica só na seção de pares; depois
  de confirmado, o Extrato pode mostrá-lo como "Não lançado".

Decidido em 2026-12-24, depois do fechamento:
- O arrasto do teto percentual para em 100% das entradas (R10.12).
- "Não lançado" inclui Pix a terceiros, no Recebimento e em Conferir (R11.9).

Consertado no caminho: arquivo compartilhado com o Recebimento já aberto empilhava uma
segunda tela; "Entradas" e Por categoria com uma linha só não abriam pelo leitor de tela.

Pendências achadas no caminho:
- Com o app aberto na virada do mês, "Próximo mês" segue desabilitado até a tela se
  atualizar; arrastar o cabeçalho funciona.
- Depois de "Ver no Extrato", o voltar do Android sai do app em vez de voltar ao T13.
- Repetir no Início a mesma categoria acompanhada não rola de novo a fileira do Extrato.
- Mês sem nenhum lançamento esconde Entradas e Por categoria, as portas do T13: no dia 1º,
  o limite só se ajusta pelos Tetos.
- Ao trocar o mês, o Extrato mostra por um instante a lista anterior sob o mês novo (os
  totais somem na hora); o Início anima e o T13 mostra o carregamento.
- Limpeza: o Extrato filtrado abre de dois jeitos (rota, por Acompanhados; filtro direto,
  pelo T13) e há dois segmentados parecidos (`KindSegments` e `AnalysisToggle`).

---

## Onda 2 — Fechamento leve e Investimentos (2ª migration, na 2B)

### 2A — Recebimento (T05) em 2 camadas e Vincular

**Recebimento sem cara de auditoria (`app/lib/import_batches/`):**
- Redesenhar o resultado de T05 (`receipt_body.dart`) em **2 camadas**:
  1. **Resumo + Pendências (sempre visível):**
     - Card resumo limpo: *"64 lançamentos · 12 unidos aos seus · R\$ 3.420 no total"* + impacto nos tetos se algum mudar de faixa.
     - Apenas os itens que **realmente pedem decisão** em cartões de ação rápida
       (1 toque): pares sugeridos (*Unir* / *Separar*), não encontrados (*Manter*
       / *Vincular* / *Excluir*) e itens novos sem categoria.
     - **Vincular manual a importado:** tocar em *Vincular* num "Não encontrado"
       abre uma bottom sheet já filtrada pelos importados próximos em data e
       valor (chama o mesmo `batch_reconciliation_service.dart` da R11, sem
       drag em 2 colunas).
     - Se não houver pendências, a tela vira basicamente **Resumo + "Confirmar"**.
  2. **Detalhes completos (recolhido num único botão):** *"Ver todos os 64
     lançamentos e detalhes da leitura"* (unidos automaticamente, novos sem
     pendência, não lançados, linhas ignoradas, conferência do total, "Esqueceu
     algo?").

**Spec:** atualizar T05 (estrutura em 2 camadas + ação Vincular). Sem migration.

**Fechada em 2026-12-24**, em seis fatias: `spec-e-nucleo` (3cbb5de),
`vincular-servico` (9e71f0d), `resumo-do-recebimento` (438e8f7), `vincular-tela`
(359363d), `detalhes-recolhidos` (8ddc71c) e `docs-windows` (ae87808). Regra nova na
spec: R11.13. Nada visto em tela.

Decidido em 2026-12-24:
- Vincular aceita qualquer gasto do arquivo na mesma conta, sem a tolerância da R11.3,
  que deixaria a lista quase sempre vazia. Não cria regra automática (R7.5).
- A fila "Para revisar" foi para a 3B: precisa de coluna no banco, e só as notificações
  trazem sugestões para aceitar.

Diferenças para o texto acima:
- "Não encontrado" manteve também "Mudar conta".
- O card de resumo conta e soma só o que entra; desmarcados e "já existe" ficam fora. O N
  de "Ver todos os N lançamentos" é o de lidos, e pode ser maior.
- O vínculo feito fica à vista, em "Vinculados por você", com "Desfazer vínculo".

Consertado no caminho: "Mantido" não some mais ao rolar a tela.

Pendências achadas no caminho:
- Manual vinculado que muda de conta e volta antes de confirmar reaparece vinculado. O
  mesmo vale para os pares sugeridos.
- Folhas de conta, categoria, teto e regra: fechar a folha no instante em que ela termina
  de salvar pode fechar também a tela de baixo.
- Trocar a conta do lote volta a lista ao topo.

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

**Banco (2ª migration da v0.2 — schema v4):**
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

**Fechada em 2026-12-27**, em oito fatias: `r15-nucleo` (2d0fa94), `banco-v4` (f0971eb),
`regras-no-recebimento` (538b838), `investimento-sem-partes` (caa9c36), `meta-em-anel`
(77db4b9), `guardado-e-linha-do-tempo` (9cfc925), `inicio-investido` (0f3b3fd) e
`fechar-2b`. Nada visto em tela.

Diferenças para o texto acima:
- "Rendimentos" continua Entrada comum: rendimento é dinheiro novo. O resgate tem categoria
  de sistema própria, "Resgate de investimento".
- Sem coluna `isInvestment` nem tabela `investment_goals`: quem define é a categoria de
  sistema, e a meta é a coluna `investment_goal_cents` das configurações.
- O anel segue o líquido (aportes − resgates): guardar e resgatar não cumpre a meta.
- Investimento não aceita pessoa (R15.6).
- O "Saldo" do Início virou "Livre no mês".
- A T14 abre também pelos Ajustes: sem meta nem investimento, o card do Início não aparece.

Pendências:
- Os textos de aplicação e resgate do BB e das caixinhas são supostos, sem arquivo real. O
  reconhecimento só olha o começo do texto: "Transferência para BB Rende Fácil" e "Dinheiro
  guardado" ou "resgatado" não são reconhecidos.
- Lançamentos antigos de aplicação e resgate não mudam de categoria sozinhos.
- Trocar em massa para Investimento, no Extrato, é recusado se a seleção tiver um manual
  conciliado com pessoa.
- Instalação nova interrompida no meio da criação do banco pode não reabrir (`onCreate`).
  Anterior a esta onda.
- O comentário de `canHoldShares` não cita investimento.

---

## Onda P — Lançamento do Pro

> **Decisão de 2026-12-25: pular a P.3 (backup) e a P.4 (analisar com IA) e seguir direto
> para a 2B**, porque o projeto é de uso pessoal. Substitui, para essas duas, o "Seguem" da
> decisão abaixo. O texto delas fica como referência, sem data para voltar. Consequência: sem
> backup, perder o celular ou desinstalar o app apaga os dados.

> **Decisão de 2026-12-22: o Vilanance segue como projeto pessoal, sem lançamento por
> ora.** O plano continua valendo, menos a parte comercial:
>
> - **Seguem:** P.1 (arquivos reais), P.2 (de quem é essa compra), P.3 (backup) e P.4
>   (analisar com IA), sem limite de uso nem versão paga.
> - **Pausadas:** P.0 (comparação com o Kontto), P.5 (beta), P.6 (cobrança, R17) e P.7
>   (loja), com a oferta, os preços e o "Critério para seguir".
> - Os portões de mercado (entrevistas e Kontto) deixam de travar a P.2. O portão técnico
>   da P.4 continua.
> - Se a ideia de lançar voltar: `docs/estudo-kontto.md` e `docs/reposicionamento.md`.

**Objetivo:** vender o Vilanance como serviço, sem servidor e sem quebrar o
"nada sai do aparelho". O que se vende é o **fechamento do mês**: leitores
atualizados quando o banco muda o formato, bancos novos e backup.

**Aposta principal (revista em 2026-12-22):** o app que não tem como enviar seus
dados, com a fatura separada por pessoa como utilidade do dia a dia. Mensagem da loja,
se os portões passarem: *"Sua fatura deu R$ 3.200. Só R$ 1.950 são seus. E ninguém além
de você fica sabendo: este app não tem acesso à internet."*

- A privacidade passou a ser o título porque a R19 deixou de ser exclusiva. Ainda não há
  prova de que alguém pague por isso.
- A conciliação que se desfaz (R11.10, R11.11) só entra na mensagem se a P.0 confirmar
  a vantagem.

**Contexto (pesquisa de 2026-12-22, feita por resultados de busca; estudo completo em
`docs/estudo-kontto.md`):** o concorrente direto é o **Kontto**, também offline, com
mais de 10 mil downloads. Já confere a fatura contra os lançamentos, lê PDF e
notificações, tem modo casal, metas, IA com chave do próprio usuário e a tela **"Quem me
deve"**. Disputar por quantidade de funções é perder.

- **Separar compras de terceiros não é inédito:** Fattura e Kautela dividem a fatura por
  pessoa. Não foi encontrado se o Kontto marca a compra na própria fatura e a tira dos
  gastos (confirmar na P.0).
- **O que ele não copia sem abrir mão do que vende:** não pedir internet, não ter
  medição de terceiros e cifrar o banco inteiro.
- **O hábito é comum:** 34% dos consumidores compraram no nome de outra pessoa em 12
  meses, 21% com cartão (CNDL/SPC Brasil, jan/2025).
- **Preços encontrados (conferir nos apps):** Kontto R$ 11,90/mês, R$ 79,90/ano ou
  R$ 149,90 vitalício; Mobills R$ 99,90/ano; Organizze R$ 199,90/ano. O nosso preço de
  teste é próximo demais do Kontto para ser argumento.

### Oferta (hipótese, a validar no beta)

| | Grátis | Pro |
| --- | --- | --- |
| Lançar, tetos, Início, Extrato, Análise (T13) | Sim | Sim |
| Biometria, modo discreto, backup e restauração | Sim | Sim |
| Recebimento com conciliação (T05) | 2 meses distintos | Ilimitado |
| De quem é essa compra? | 1 pessoa | Ilimitado |
| Leitura de PDF (quando existir) | Dentro dos 2 meses | Sim |
| Analisar com IA: mês atual × anterior | Sim | Sim |
| Analisar com IA: vários meses | Não | Sim |
| Investimentos (2B), widget (3A), notificações (3B) | Não | Sim |

- **Preço de teste:** R$ 9,90/mês, R$ 69,90/ano (oferta principal) e R$ 149,90
  vitalício.
- **Sem anúncios.** Segurança, backup e acesso aos próprios dados nunca são pagos.

### Fatias

- **P.0 Portões, antes de qualquer código da Onda P** (podem ser feitos já, em paralelo
  às Ondas 0 e 1):
  - **Comparar com o Kontto:** a mesma fatura nos dois apps, com os 12 casos do
    `docs/estudo-kontto.md` (seção 6). No Android só a primeira conferência é grátis:
    juntar todos os casos nela. O texto da loja só promete o que a comparação mostrar.
  - **Permissão de internet:** acrescentar a biblioteca do Google Play Billing num
    branch descartável e conferir o manifest final do release. Se ela trouxer
    `INTERNET`, parar e decidir: a aposta principal depende disso.
- **P.1 Arquivos reais:** recalibrar Nubank e BB com arquivos reais anonimizados
  (pendência §11 da spec). Sem isso, nenhuma fatia seguinte vai para o beta.
  **Fechada só para o BB em 2026-12-24**: `nomes-do-bb` (808f514) e `leitura-do-bb` (d5e1aed). Regras
  novas na spec: R6.4 e R4.11; a R1.2 passou a valer pela data da compra. Conferido com um
  extrato real de 45 lançamentos, que fica fora do git; a fixture é inventada.
  - **Falta o Nubank** (CSV e OFX): nenhum arquivo real foi visto.
  - Pix entre contas próprias contam como gasto e entrada até a pessoa marcar cada um.
    Uma regra que lembre "este favorecido sou eu" resolveria; pede coluna no banco.
  - Lançamentos do BB recebidos antes desta mudança guardam o nome e a data antigos.
  - Achado na revisão, anterior a esta onda: no modo discreto (R13.5), a conferência de total
    do Recebimento (`reading_parts.dart`) ainda mostra os valores.
- **P.2 De quem é essa compra? (R19), a utilidade do dia a dia:**
  - **Fechada em 2026-12-25.** Regras, banco (schema v3) e serviços vieram antes; as telas,
    em dez fatias: `so-esta` (4de338d), `seletor` (a87c7f5), `marcar-no-detalhe` (72862be),
    `marcar-no-lancar` (fdc7073), `marcar-no-recebimento` (2e8e313), `ver-nas-linhas`
    (b4addaf), `pessoas-tela` (f0eaeea), `ver-no-inicio` (58105db), `cobrar-resumo` (be9cbf9)
    e `cobrar-nativo` (858a749).
  - Diferenças para o texto abaixo:
    - Existe uma tela Pessoas (T15), aberta pelo card do Início, com o que cada uma deve.
    - A cobrança pede só o que vence até este mês; as parcelas futuras aparecem à parte.
    - No texto da cobrança, Pix, transferência e boleto com o texto do banco saem com um
      nome neutro, e lançamento sem descrição sai como "Compra". Assim não vazam nome de
      terceiro, documento nem categoria.
    - Ao conciliar, se manual e importado têm marcação, vale a do manual (R19.6).
    - Sair do app fecha o compartilhar, para o texto não ficar por cima do bloqueio.
  - **Sem prova:** os testes Swift do compartilhar só foram compilados, e o seletor do
    Android nunca foi aberto. Ver "Conferência final em tela".
  - **A decidir pela pessoa:**
    - "Não vou receber" numa compra parcelada importada: hoje a próxima parcela que chegar
      vem sem pessoa se nada foi pago, e com a pessoa se alguma já foi paga.
    - Dívida perdoada depois de conciliar volta ao separar o par ou desfazer o recebimento,
      porque o manual recupera as partes originais (R19.6 x R19.8).
  - Pendências:
    - Condições repetidas entre tela e serviço (`_keepsNext`, `isIncomeRow`, `_accepts`).
    - Cobrança: nome antigo de uma categoria criada e depois renomeada pela pessoa ainda sai
      como descrição; loja paga por Pix sai como "Pix ou transferência"; o formato de boleto
      é suposto, sem arquivo real.
    - Virada do mês com o app aberto: "até este mês" só muda ao voltar ao app ou gravar.
    - Modo discreto (R13.5) não esconde, no detalhe, o campo de valor, as outras parcelas nem
      o manual conciliado. Anterior a esta onda.
    - Estorno sugerido a partir de uma compra do mesmo lote, depois desmarcada, mantém as
      partes e vira crédito; ele também ignora parcela que só vai herdar a marca.
    - Arquivo com duas parcelas da mesma compra não leva a marca da 2 para a 3 antes de
      confirmar; escolher a mesma pessoa não estende "só esta" para as próximas.
    - "Entre contas" em massa no Extrato apaga as partes sem avisar, e ligar "Transferência"
      não avisa quando falha.
    - Valor desigual que zera ao mudar o total mostra a pessoa desmarcada sem aviso (o Salvar
      recusa); o chip do Recebimento fica "—" sem motivo se a leitura falhar.
    - Avisos de "Esqueceu algo?", Vincular e falha ao confirmar ainda cobrem o Confirmar do
      Recebimento.
    - O Extrato lê as partes de todo o histórico a cada mudança: o custo cresce com o tempo.
    - `owedByPersonProvider` não é usado por nenhuma tela.
  - **Portão, antes do código:** conversar com 10 pessoas que emprestam ou dividem
    o cartão e perguntar como fizeram **no mês passado**. Seguir se 6 ou mais já
    controlam isso por planilha, caderno ou WhatsApp. Abaixo disso, a fatia sai e a
    aposta é revista. Perguntar também que app já tentaram e por que pararam.
  - Só começa se a P.0 mostrar que o Kontto falha em marcar na fatura, tirar dos gastos
    ou abater com o Pix (casos 9, 10 e 12).
  - **Marcar:** no resultado do recebimento (T05), no detalhe (T04) e no
    `+ Lançar` (dentro de `+ detalhes`, sem atrasar o lançamento de 5 segundos).
    Pessoa inteira em 1 toque; dividir valor é o segundo passo.
  - **Ver:** o mês mostra "seu" em destaque e o total da fatura ao lado; uma lista
    por pessoa diz quanto cada uma deve.
  - **Cobrar:** botão que compartilha o resumo daquela pessoa (WhatsApp ou outro).
  - **Receber:** ligar a entrada (Pix) à pessoa quita ou abate a dívida.
  - **Banco (1ª migration da v0.2 — schema v3):** tabelas de pessoas e de partes
    por lançamento. Regras em `finance_core`, em TDD.
- **P.3 Backup e restauração (R16), obrigação e não atrativo** (o Kontto já tem; sem
  ele, perder o celular é perder tudo): arquivo cifrado com senha escolhida pela
  pessoa, salvo pelo seletor de arquivos do sistema (sem permissão de internet).
  - A chave do banco fica presa ao aparelho: copiar o `.db` não serve de backup.
    O arquivo precisa de chave própria, derivada da senha.
  - Restaurar valida o arquivo inteiro antes de trocar o banco atual, e aceita
    backup de schema anterior.
- **P.4 Analisar com IA (R18):** botão no mês que gera um arquivo e o entrega ao
  Claude, ChatGPT ou outro app pelo compartilhar do Android. O Vilanance não
  chama nenhuma IA.
  - **Portão, antes do código:** compartilhar um arquivo fictício com Claude e
    ChatGPT num celular real e anotar o que cada um recebe (arquivo, texto, os
    dois) e quais formatos aceita. Isso ainda não foi confirmado.
  - **Prompt dentro do arquivo**, no topo, além do texto do compartilhamento: se
    o app de destino descartar o texto, basta a pessoa escrever "analise".
  - Perguntas prontas: *onde posso cortar?*, *o que mudou desde o mês passado?*,
    *meus tetos fazem sentido?*
  - Montagem do conteúdo é função pura no `finance_core`; o Kotlin só entrega o
    arquivo, e a cópia temporária é apagada depois.
  - **Não é MCP:** o Claude acessa MCP pela nuvem, o que exigiria um servidor
    nosso com os dados das pessoas.
- **P.5 Beta fechado (portão):** 30 a 50 pessoas **fora do círculo do dono**, pelo
  teste fechado do Google Play, com tudo liberado. Sem analytics no app: a
  medição é por formulário e conversa.
  - Conta pessoal nova no Google Play exige 12 testadores por 14 dias seguidos
    antes da produção: abrir o teste cedo.
- **P.6 Cobrança (R17):** Google Play Billing, tela do Pro e restauração de compra.
  - Só começa com o portão de internet da P.0 resolvido; conferir de novo o manifest
    final do release com a versão da biblioteca que for publicada.
  - A oferta aparece depois de um fechamento confirmado, nunca ao lançar.
- **P.7 Loja:** ficha, política de privacidade, declarações do Play Console e
  guias "como conferir a fatura do banco X" como canal de aquisição, junto com
  vídeos curtos sobre cartão emprestado. O Kontto já ocupa os guias por banco em mais de
  dez bancos e lojas: priorizar o tema cartão emprestado e privacidade.

**Conforme o beta pedir (fora do caminho até a cobrança):**
- **Bancos novos:** Itaú, Inter, Bradesco e Santander. Cada um só entra com arquivo
  real.
- **PDF:** fatura do Nubank e do BB, inclusive com senha (já no roadmap da spec). A
  conferência do total é obrigatória: se não bater, a tela avisa.
- **Vigia da fatura:** avisar de assinatura que subiu de preço, cobrança repetida
  ou estabelecimento novo.

### Spec — regras novas

**R16 — Backup**
- **R16.1** O arquivo é sempre cifrado com a senha da pessoa; o app avisa que,
  sem ela, não há recuperação.
- **R16.2** O app não envia o arquivo: a pessoa escolhe onde salvar.
- **R16.3** Restaurar substitui tudo, com confirmação dupla; arquivo inválido ou
  senha errada não altera nada.
- **R16.4** Restaurar preserva os pares conciliados, sem contar nada duas vezes (R11).

**R17 — Pro**
- **R17.1** Conta como fechamento grátis o **mês** com recebimento confirmado, não
  o arquivo: receber duas contas do mesmo mês gasta um só. O mês é o do **fim do
  período** do arquivo (`períodoFim`): fatura que atravessa dois meses gasta um
  só, o do mês em que fecha.
- **R17.2** Desfazer um recebimento (R11.11) devolve o mês, se não restar outro
  confirmado nele.
- **R17.3** Quando o Pro acaba, nada some nem trava para leitura; só novos
  recebimentos pedem o Pro.
- **R17.4** Sem rede, vale o último estado de compra conhecido.
- **R17.5** O limite é checado antes de ler o arquivo, nunca depois das decisões.

**R18 — Analisar com IA**
- **R18.1** Nada sai sem ação da pessoa: antes de compartilhar, a tela mostra
  exatamente o que vai no arquivo e avisa que, a partir dali, vale a política de
  privacidade do app escolhido.
- **R18.2** O padrão envia só totais por categoria, tetos e comparação com o mês
  anterior. Incluir os lançamentos é opcional e começa desligado.
- **R18.3** Nunca vão número de conta, nome da pessoa nem observações. Com os
  lançamentos incluídos, a prévia avisa que a descrição pode citar terceiros
  (ex.: Pix).
- **R18.4** Os totais vão prontos do app, com as mesmas somas das telas: sem
  conciliado em dobro (R11) e sem staging (R4.3). O prompt pede para interpretar,
  não recalcular.
- **R18.5** O arquivo diz se o mês está em andamento, parcial ou completo (R12).
- **R18.6** No modo discreto (R13.5), a prévia esconde os valores e o envio pede
  para desligá-lo antes.

**R19 — De quem é essa compra?**
- **R19.1** Todo gasto é da pessoa dona do app, salvo marcação. Pode ser de outra
  pessoa por inteiro ou em parte; as partes somam exatamente o total em centavos, e
  a sobra do arredondamento fica com a dona.
- **R19.2** Só a parte da dona entra em gastos, categorias, tetos (R10), gráficos e
  saldo (R2.3). A conferência com o banco usa sempre o valor cheio.
- **R19.3** A parte dos outros vira **a receber**, fora de Entradas.
- **R19.4** Entrada ligada a uma pessoa abate a dívida dela: não conta como renda
  nem na base dos tetos percentuais (R10.3). Pagamento parcial deixa saldo;
  pagamento a mais vira crédito dela.
- **R19.5** Parcelas seguintes herdam a marcação. Ao mudar, o app pergunta se vale
  só para esta ou para esta e as próximas.
- **R19.6** Ao conciliar (R11), a marcação do manual passa para o importado. Se o
  valor mudou (gorjeta), as partes são refeitas na mesma proporção. Desfazer
  restaura o manual com as partes originais.
- **R19.7** Estorno abate cada parte na mesma proporção.
- **R19.8** "Não vou receber" devolve o valor ao gasto da dona, no mês da compra (R1).
- **R19.9** O resumo compartilhado traz só as compras daquela pessoa, nunca o total
  da fatura nem compras de outros, com prévia antes de enviar.
- **R19.10** Nomes ficam só no aparelho e no backup cifrado; o arquivo da IA (R18)
  mostra "outra pessoa".

A **R13.4** e o princípio 5 da spec passam a dizer: "nada sai do aparelho sem a
pessoa mandar".

### Critério para seguir

Cortes nossos, não padrão de mercado:

- **P.0:** se o Kontto passar em quase todos os 12 casos, a Onda P para aqui, menos o
  backup (P.3), que segue de qualquer jeito. Se fizer bem os casos 9, 10 e 12, a R19 deixa de ser aposta de venda.
- Ao menos **6 de 10** entrevistados já controlam compras de terceiros por fora
  (mede e libera a P.2).
- Ao menos **40%** do beta faz o **segundo fechamento** (mede em P.5, libera P.6).
- Ao menos **5 pessoas** do beta **pagam de verdade** (mede em P.6, libera P.7).

Abaixo disso, o Vilanance segue como projeto pessoal: faz-se o backup (P.3), se ainda
não existir, e a ordem volta para a 2B.

### Em aberto

- Taxa do Google Play para o Brasil e tributação da receita: confirmar antes de
  fechar o preço.
- Nome e disponibilidade da marca.
- R19: a sugestão automática de "de quem é" por estabelecimento (como em R7) vale a
  pena já na primeira versão?

**Depois da Onda P (não planejado):** modo casal por troca de arquivo cifrado,
retrospectiva anual e **Nota do mês** (Pro, pede migration):
a pessoa cola a conclusão da IA e ela pode ir no arquivo do mês seguinte, para dar
continuidade. Até lá, a análise fica no histórico do app de IA.

**Fora do escopo:** servidor, login, sync em nuvem, anúncios e venda no iOS.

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

**Spec:** nova **T16 — Widget** e regra de privacidade no widget.

**Fechada em 2026-12-27**, em quatro fatias: `widget-nativo` (3d9faca), `resumo-do-widget`
(f8d7e2b), `atalho-lancar` (486e4da) e `fechar-3a`. Nada visto em tela: a parte em Kotlin foi
provada só por compilação e revisão, sem emulador nem teste nativo.

Diferenças para o texto acima:
- O número é o do bloco Acompanhados do Início (gasto acompanhado sobre a soma dos tetos), sempre
  do mês corrente. Categoria acompanhada sem teto entra no gasto, como no Início: a barra pode
  ficar vermelha sem nenhum teto estourado.
- O app grava textos prontos, a porcentagem e a faixa. No modo discreto vai só `R$ ••••`.
- O resumo só fica gravado enquanto há um widget na tela. Recém-posto, ele pede para abrir o app.
- Na virada do mês ele pede para abrir o app, em até cerca de 6 horas, em vez de mostrar o mês velho.
- O widget fica fora da tela de bloqueio do Android.

Pendências:
- 3A-iOS não foi feita: falta confirmar se a conta Apple gratuita aceita App Groups.
- Fonte do sistema muito grande pode cortar o valor ou a barra numa célula de altura.
- No Android 9 a 11 o seletor de widgets mostra o ícone do app, sem a prévia de exemplo.
- Com o `+ Lançar` aberto e o Recebimento por cima dele, o "+" do widget não faz nada até a pessoa
  voltar. O valor digitado não se perde.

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
3. Entra na fila **"Para revisar"**: swipe direita aceita (vira manual
   `aguardando`, entrando em R11 no fechamento); swipe esquerda descarta.

**Fila "Para revisar" com swipe (E4, vinda da 2A):**
- Lista enxuta acessível pelo card de ação do Início (atualizar T02 na spec):
  - **Deslizar para a direita:** aceita a sugestão.
  - **Deslizar para a esquerda:** descarta.
  - **Toque / segurar:** abre seletor rápido de categoria (`CategoryBadge`).
  - Sempre com SnackBar **Desfazer (5 s)**.
- Se incluir também os importados que caíram em Outros, precisa de uma coluna que lembre
  o que já foi revisado.

**Spec — nova regra R14:**
- **R14.1** Só pacotes da lista permitida são lidos; demais descartados sem gravar.
- **R14.2** Sugestão não entra em soma, teto nem gráfico até ser aceita.
- **R14.3** Sugestão aceita vira lançamento manual normal (concilia via R11).
- **R14.4** Dedup de notificação repetida (chave por pacote + texto + janela de horário).
- **R14.5** Categoria sugerida pelas regras de estabelecimento (R7).
- **R14.6** Desligado por padrão; ativar mostra tela explicativa clara antes de
  pedir a permissão do Android.

**Código e banco (3ª migration da v0.2 — schema v5):**
- Nativo Android (Kotlin): `NotificationListenerService` + fila local quando o
  app está fechado + `MethodChannel`/`EventChannel`.
- Parser de notificações em `packages/statement_parser` (Dart puro), primeiro
  com fixtures sintéticas e depois recalibrado com notificações reais anonimizadas.
- Domínio `app/lib/notification_suggestions/` + tabela `notification_suggestions`
  + migration.

**Riscos mitigados:** parser tolerante (falha = ignora, nunca grava lixo); se o
Android matar o serviço em background, o extrato continua sendo a fonte da verdade.

**Fechada em 2026-12-27**, em nove fatias: `leitor-de-avisos` (6627c39), `regras-da-sugestao`
(a28ff7c), `escuta-nativa` (ac9e8e3), `banco-v5` (2d71100), `coleta` (ff8fe37), `aceitar-sugestao`
(61e1eb0), `ativar-sugestoes` (5db3160), `fila-para-revisar` (2e555dd) e `fechar-3b`. Nada visto em
tela, e o Kotlin foi provado só por compilação e revisão.

Roteiro no aparelho (APK `vilanance-0.1.0-onda-3b.apk`, instalado por cima do anterior):
1. Abrir o app e conferir que os lançamentos continuam lá (o banco passa para o schema v5).
2. Ajustes, "Sugestões do banco": ligar e dar a permissão na tela do Android. No Android 13 ou
   mais novo, se aparecer "Configuração restrita", liberar pelos detalhes do app e voltar.
3. Fazer uma compra pequena no cartão e esperar o aviso do banco, com o app fechado.
4. Abrir o app: o Início mostra "1 para revisar". Conferir nome, valor, data e conta.
5. Deslizar para a direita, conferir no Extrato, tocar em "Desfazer" e aceitar de novo.
6. Se não aparecer nada, olhar "Avisos que não entendi" na mesma tela dos Ajustes e copiar o texto
   à mão, trocando nome e valor: é ele que recalibra o leitor.
7. No fechamento, receber a fatura e conferir que a compra conciliou e conta uma vez só.

Diferenças para o texto acima (a R14 da spec é a que vale):
- Só viram sugestão compra e Pix ou transferência enviada. Pix recebido, estorno, recusada,
  fatura e propaganda são ignorados.
- A fila só tem sugestões do banco; os importados em "Outros" ficaram de fora.
- Proteções novas contra contar duas vezes: "Parece já lançado" (R14.7), "Pode já estar no
  extrato" (R14.8) e "Aguardando o recebimento" (R14.10).
- O aviso com valor que o app não entendeu aparece em T18, só para leitura (R14.9).
- Aceitar tem a categoria e a conta pedidas na hora quando faltam. Segurar não faz nada.
- Fora do plano (0fa9914): cobertura, situação do mês, histórico e faturas do cartão perdiam o que
  fosse gravado durante a primeira leitura. Corrigido, com teste.

Pendências:
- **Os textos dos avisos são sintéticos.** O leitor precisa ser recalibrado com um aviso real do
  Nubank e um do BB. Até lá, um texto diferente cai em "Avisos que não entendi".
- Aceitar uma sugestão, apagar o lançamento pelo Extrato e lançar à mão outra compra igual, de
  mesmo valor e até 3 dias, pode deixar a sugestão dessa outra sem o "Parece já lançado". Fechar
  isso pede uma coluna que ligue a sugestão ao lançamento.
- Com a gravação da fila nativa falhando (disco cheio, Keystore fora), o aviso novo se perde sem
  sinal. A compra chega pelo extrato.
- Fabricante que mata o serviço em segundo plano pode atrasar ou perder avisos.

---

## Onda 4 — Telas mais limpas pelo uso real (sem migration)

**Motivo:** no uso diário, telas carregadas, ações escondidas e um "Conferir" que nunca zerava.
Sem mudança de schema e sem dependência nova. A spec é a que vale para o comportamento.

**Decisões da pessoa (2026-12-28):**
- **Conferir** conta e lista só "Não encontrado". Aguardando e Não lançado ficam nos filtros
  avançados; a R11.9 continua informativa.
- Uma **exclamação** substitui a pílula "2/4 extratos"; com tudo recebido, nada aparece. O toque
  resume o que falta, com "Receber".
- **A receber:** card sempre visível no Início com "Adicionar", o mesmo em Pessoas, e pílula
  "De quem é" no `+ Lançar`.

**Escolhas de implementação:**
- A exclamação é neutra no mês corrente e `warning` em mês passado parcial.
- No editor de teto, arrastar muda o rascunho e "Salvar teto" grava; digitar continua possível.
- A curva do mês anterior segue atrás do chip `vs mês anterior`, desligado por padrão (R20.7).
- Em Investimentos, a evolução é uma linha do guardado acumulado e lista só os meses com movimento.

**Fatias:**
- [x] `spec-telas` — registrar as regras e telas na spec. (3191557)
- [x] `conferir-contador` — Conferir só com "Não encontrado" (T03, R11.8). (fdd1340)
- [x] `manter-recebimento` — "Manter" no Recebimento também tira de Conferir (R11.8, T05). (2806ae7)
- [x] `extrato-categorias` — categorias seguem o tipo (T03). (0d4f91d)
- [x] `extrato-topo` — tipo em pílula que expande; contas nos filtros avançados (T03). (56e2166)
- [x] `inicio-topo` — Acompanhados primeiro; exclamação no cabeçalho (T02, R12.3). (fc893bc, fb6f250)
- [x] `a-receber` — "Adicionar" no Início e em Pessoas; "De quem é" no `+ Lançar` (R19.3, T06). (08eef17)
- [x] `ritmo-contraste` — curva do mês anterior legível, com a diferença em frase (R20.7). (6ab8b74)
- [x] `analise-controles` — controles simétricos no topo da Análise (T13). (18ff876, 749763f)
- [x] `analise-folha` — lançamentos da categoria numa folha (T13). (dbfb0f3)
- [x] `limite-arrastavel` — barra arrastável também no editor de teto (T12, R10.12). (da319f8)
- [x] `investimentos-carrossel` — Investimentos em quatro páginas (T14). (77cd2d7)
- [x] `fechar-telas` — conferir no emulador e registrar a lição do contador.

**Conferido no emulador (Pixel 7 Pro, dados de demonstração, 2026-12-28):**
- Claro: Início (ordem, exclamação e folha, curva de novembro com legenda e diferença, "Adicionar"
  até o `+ Lançar` com "De Ana"), Análise (rosca, barras, folha da categoria e de Demais, "Ver no
  Extrato"), editor de teto (arrastar e salvar em R$ e em %, valor pelo teclado), Extrato (pílula de
  tipo, contas na folha, número no botão).
- Escuro: Início, folha da Análise, Extrato, Investimentos (quatro páginas e troca de mês) e editor.
- Modo discreto: Início e editor de teto.

**Revisão final (3d18d88..005e4a4):** dois achados, corrigidos com
teste. Passar por Percentual sem limite calculável trocava o teto fixo pela média; e, pelo
"Adicionar" de A receber, passar por Entrada e voltar a Gasto perdia a pessoa.

Pendências:
- "Manter" não foi visto no emulador: os dados de demonstração não têm "Não encontrado". Está coberto
  por teste (R11.8). Estornos na Análise e Investimentos no modo discreto também ficaram só nos testes.
- Em tela de 360x640 com a barra de três botões, o meio do `+ Lançar` rola 48 dp.
- iPhone: nada conferido, porque só compila no Mac.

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
