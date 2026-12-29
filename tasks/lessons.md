# Lições

Formato:

```
## [AAAA-MM-DD] — <título curto>
**Contexto**: <o que estava sendo construído>
**Erro**: <o que deu errado>
**Causa raiz**: <por quê>
**Regra**: <regra para não repetir>
**Corrigido**: <arquivos/ocorrências corrigidos agora, não depois>
```

## [2026-10-19] — Hook bloqueia `rm -rf`, inclusive em pasta gerada
**Contexto**: limpando o boilerplate do `dart create` (`example/`).
**Erro**: o `PreToolUse` `block-dangerous-bash` recusou o comando inteiro, junto com as escritas que vinham na mesma chamada.
**Causa raiz**: o hook barra qualquer `rm -rf`, não importa o alvo.
**Regra**: remover arquivo por arquivo com `rm -f` e a pasta vazia com `rmdir`. Não misturar remoção com escrita na mesma chamada: se o hook barrar, nada roda.
**Corrigido**: limpeza refeita com `rm -f` + `rmdir`.

## [2026-10-19] — Comando que lê stdin engole o resto do script do Bash
**Contexto**: criando os módulos base do `finance_core` num único comando Bash com várias heredocs.
**Erro**: um `python -` esquecido no início leu o resto do script pelo stdin. Nenhum arquivo depois dele foi criado, o comando ficou pendurado em segundo plano e o `dart test` seguinte disse "No tests were found".
**Causa raiz**: o script chega ao Bash pelo stdin; qualquer comando que leia stdin (`python -`, `cat` sem argumento, `read`) consome o que vem depois.
**Regra**: arquivo de código vai pelo Write (sem problema de aspas nem de `$`). No Bash, nunca deixar comando que leia stdin sem redirecionar (`< /dev/null`). Se um comando composto "não fez nada", conferir com `ls`/`git status` antes de seguir.
**Corrigido**: os arquivos perdidos (`competence.dart`, exports, testes) foram recriados com Write; a heredoc que quebrou a citação também virou Write.

## [2026-10-19] — `INTEGER PRIMARY KEY` ignora o DEFAULT no SQLite
**Contexto**: tabela de configurações de linha única (`AppSettings`, id = 1) no Drift.
**Erro**: o seed "idempotente" com `insertOrIgnore` criou uma linha nova a cada chamada (ids 1, 2, 3). O teste de idempotência pegou.
**Causa raiz**: no SQLite, `INTEGER PRIMARY KEY` é apelido do `rowid`. Insert sem id autoincrementa e o `DEFAULT 1` nunca é usado, então não há conflito para o `OR IGNORE` ignorar.
**Regra**: linha única = `CHECK (id = 1)` mais id explícito no insert. Nunca confiar em `withDefault` numa PK inteira.
**Corrigido**: `app/lib/database/tables.dart` (`AppSettings.id` com `check`), `seed.dart` (insert com `id: Value(1)`), e um teste que tenta gravar a segunda linha. Nenhuma outra tabela usa PK inteira (todas são UUID texto).

## [2026-10-19] — Regra de `.gitignore` sem âncora tirou código do commit
**Contexto**: commit da Fase 1 (núcleo + parser + banco).
**Erro**: `packages/finance_core/lib/src/coverage/` (R12) e `test/coverage/` ficaram fora do commit. O pacote exporta o módulo, então um clone limpo não compila.
**Causa raiz**: a regra `coverage/` (pensada para a saída do `--coverage`) casa com qualquer pasta com esse nome, em qualquer nível, inclusive a pasta de código do domínio.
**Regra**: regra de saída de ferramenta vai ancorada no lugar onde a ferramenta escreve (`/coverage/`, `/packages/*/coverage/`). Antes de commitar, rodar `git status --short --ignored` e ver se algum `.dart` aparece ignorado.
**Corrigido**: `.gitignore` ancorado; os dois diretórios adicionados. Varredura com `--ignored`: nenhum outro código ignorado (`app/android/*` ignorado é o padrão do Flutter).

## [2026-10-19] — Teste de widget com Drift: `runAsync` trava, desmonte deixa timer, close no tearDown trava
**Contexto**: primeiros testes de widget do shell, com o app inteiro sobre o banco em memória.
**Erro**: (1) inserir com `tester.runAsync` travou o teste por minutos; (2) "A Timer is still pending even after the widget tree was disposed" no fim de testes que passaram.
**Causa raiz**: (1) a escrita na zona real espera o lock do Drift, preso por uma consulta iniciada na zona falsa, que nunca avança. (2) Ao cancelar cada stream o Drift agenda um timer zero; o desmonte automático do framework acontece depois do corpo e a checagem de timers roda antes do tearDown.
(3) Depois, um teste que falhou fez o seguinte travar por minutos: o `db.close()` no tearDown, fora da zona falsa, esperava um timer do Drift que nunca dispara.
**Regra**: com `NativeDatabase.memory()` não usar `runAsync`: escrever direto no corpo e avançar o relógio com `pump(Duration(milliseconds: 1))` (`settle`). Terminar todo teste de widget com `unmountApp(tester)`, que desmonta, drena o timer e fecha o banco **dentro** da zona falsa. Nunca fechar o banco no tearDown de teste de widget. Tudo em `app/test/support/pump_app.dart`.
**Corrigido**: `pump_app.dart`; todos os testes de widget (`shell`, `home`, `transactions/*_screen_test`, `lancar_sheet_test`) terminam em `unmountApp`. Verificado com um teste que falha de propósito seguido de um que passa: a suíte termina em 1 s.

## [2026-10-21] — Escopo de commit com `_` é recusado pelo hook
**Contexto**: commit do 3a (`feat(import_batches): …`).
**Erro**: o `conventional-commit-guard` recusou a mensagem e, como o `git add -A` estava na mesma chamada, nada foi preparado.
**Causa raiz**: o hook aceita só `[a-z0-9-]` no escopo. O commit `fix(finance_core)` da Fase 1 passou porque, naquela versão, o hook não achava o arquivo do `-F` e liberava sem validar. O `CLAUDE.md` do projeto ainda ensinava `test(statement_parser)`.
**Regra**: escopo em kebab-case (`import-batches`, `statement-parser`, `finance-core`). `git add` e `git commit` em chamadas separadas.
**Corrigido**: exemplo do `CLAUDE.md` trocado para kebab-case, com a regra do hook escrita ali. Varredura no histórico: só `b73fcfc` usa `_`; fica como está (reescrever histórico por isso não compensa).

## [2026-10-21] — Riverpod 3.3: provider derivado observado por outro provider quebra na volta de uma tela
**Contexto**: wizard de recebimento (rota em tela cheia por cima do shell); teste de "Descartar recebimento".
**Erro**: ao fechar o wizard, "setState() or markNeedsBuild() called during build" no `UncontrolledProviderScope`.
**Causa raiz**: o Riverpod 3 pausa as inscrições dos widgets com `TickerMode` desligado (rota coberta, aba inativa do `IndexedStack`) e as retoma *durante o build* da troca de rota. Na retomada, `homeDataProvider` dá `flush` no `monthCompletenessProvider` (FutureProvider), que observava o `stagingBatchProvider` — que o wizard, visível, manteve vivo e mudou. O intermediário recalcula síncrono, notifica o `homeDataProvider`, que se invalida e agenda `setState` no scope em pleno build. Corrigido no Riverpod 3.4.0, mas a 3.4 não resolve com o Flutter 3.35 (`meta` fixo em 1.16.0).
**Regra**: provider observado por outro provider não pode observar um provider compartilhado com outra tela; derive direto do banco (stream do repositório ou `tableUpdates`). Streams do banco notificam de forma assíncrona e não disparam o erro. Teste de widget que muda dados numa rota empilhada deve terminar voltando à tela de baixo.
**Corrigido**: `monthCompletenessProvider` virou `StreamProvider` sobre `ImportBatchesRepository.watchCoverageInputs()` (lotes + contas). Varredura dos providers que observam outros providers (`home_providers`, `detail_providers`, `transactions_list_providers`): os demais observam só `StreamProvider` do banco ou `Notifier` — nenhum outro intermediário recalculado no flush.

## [2026-10-21] — Riverpod 3: `ref.read(p).value` num toque vê "carregando" se ninguém observa `p`
**Contexto**: seletor de categoria do editor de regra (T10).
**Erro**: o seletor abria vazio; trocando para `await ref.read(p.future)`, nem abria.
**Causa raiz**: o Riverpod 3 pausa o provider que não tem ouvinte. Um `read` no callback cria o provider (ainda sem valor) ou fica esperando um stream pausado. Funcionava em outras telas só porque *outro* widget da mesma tela observava o provider.
**Regra**: o que um callback lê com `ref.read(p).value` precisa ser observado com `ref.watch(p)` no `build` do próprio widget (ou de um ancestral que sempre está montado com ele). Ao trocar o que uma tela observa, conferir quem dependia disso para manter o provider vivo.
**Corrigido**: `rule_form_sheet.dart` e `selection_app_bar.dart` (que dependia de a T03 observar `categoriesProvider`, o que a troca para `allCategoriesProvider` desfez). Varredura dos `ref.read(...).value`: `reading_step`/`not_found_section` (cobertos pelo `wizard_screen`), `review_tile` (observa no `build`), `app_lock` (`appLockedProvider` observa `settingsProvider`).

## [2026-10-21] — Arquivar: mapa de nomes montado só com as ativas
**Contexto**: T08/T09 passaram a arquivar contas e categorias.
**Erro**: lançamento numa categoria/conta arquivada aparecia "Sem categoria"/"—" no Início, T03, T04 e Etapa 5.
**Causa raiz**: os mapas id → nome vinham de `categoriesProvider`/`accountsProvider`, que filtram as arquivadas — certo para escolher, errado para mostrar.
**Regra**: para **mostrar** o que já foi lançado, `allCategoriesProvider`/`allAccountsProvider`; para **escolher**, os providers de ativas. Feature de arquivar pede essa varredura no mesmo commit.
**Corrigido**: `home_providers`, `transactions_screen`, `detail_providers` (+ escolha filtrando arquivadas em `detail_actions`), `confirm_step`. Teste em `detail_screen_test.dart`.

## [2026-11-06] — Teste que foge do ramo e RED pela causa errada
**Contexto**: Fase 5/C, conta sugerida no recebimento (R4.2) e chips de T03 que quebram a linha; achados do `/code-review`.
**Erro**: (1) o teste "ACCTID diferente" criava uma segunda conta do banco e, com isso, não passava pelo ramo de conta única, onde estava o bug. (2) O primeiro teste de layout falhava com fonte em 200%, e tomei isso como RED da barra de filtros; o overflow vinha de `transaction_tile.dart` e `bottom_bar_items.dart`. (3) Parâmetro novo só teve RED de compilação, e o teste "sem botão com lote pendente" já passava antes de o botão existir. (4) Vi o ramo de conta única ignorando o ACCTID durante a implementação, classifiquei como comportamento antigo e não avisei.
**Causa raiz**: tratar "o teste falhou" como prova, sem ler por que falhou, e montar o cenário sem conferir qual ramo ele percorre.
**Regra**: RED só vale se a falha aponta para o código em questão: ler a mensagem e o arquivo do erro. Erro de compilação por parâmetro novo não prova o comportamento, e teste que já nasce verde também não: quebrar o código de propósito por um instante e ver o teste falhar. Para cada ramo novo, escrever um cenário que chegue nele sem passar por outro. Bug vizinho que parece antigo vai para o relatório ao usuário, mesmo fora do escopo.
**Corrigido**: testes de conta única e de banco não identificado em `batch_flow_test.dart`; teste "em pouca altura" em `transactions_screen_test.dart`, com RED real ao tirar o limite de altura (overflow em `filter_bar.dart`, lista com altura 0). Erros injetados em `_identify` e em `receive_tab_screen`: os 5 testes anteriores falharam como deviam. Overflows com fonte em 200% em `transaction_tile.dart` e `bottom_bar_items.dart` não corrigidos (fora do pedido, e a fonte de teste é mais larga que a real): relatados ao usuário.

## [2026-12-18] — Gate do kit sem configuração dá "inconclusivo" em monorepo Flutter
**Contexto**: upgrade para o Flutter 3.50.3; o quality gate bloqueou 5 vezes com "inconclusivo: test".
**Erro**: o gate nunca provou nada: no hook o `flutter` não era encontrado, e no `kit fatia --conferir` o comando falhava com `Test directory "test" not found`.
**Causa raiz**: sem `.claude/kit-gates.json` o kit deduz `flutter test` na raiz, que é só o workspace e não tem `test/`. O PATH do Flutter está só no `~/.zshrc`, que processo não interativo não lê.
**Regra**: em monorepo, versionar `.claude/kit-gates.json` com as três suítes e o PATH dentro do comando. O kit lê a versão do HEAD, então a mudança só vale commitada; quem edita o arquivo é a pessoa. Falha com "Xcode license" é ambiente, não código: aceitar a licença ou usar `DEVELOPER_DIR=/Library/Developer/CommandLineTools`.
**Corrigido**: `.claude/kit-gates.json` criado e liberado no `.gitignore`. Nenhum outro gate configurado no projeto.

## [2026-12-22] — Worker reprovado seis vezes pelo gate do diff, com a regra já escrita no pedido
**Contexto**: Onda 0; seis fatias entregues pelo worker sonnet voltaram do `kit fatia --conferir`.
**Erro**: as seis tiveram achado do gate `diff` ("conclusão falsa ou comentário novo"). Em cinco, esse foi o único gate vermelho: as suítes passavam.
**Causa raiz**: o pedido ao worker já diz para não escrever comentário novo, mas ele só descobre o deslize no fim, depois das suítes inteiras. Mais texto não resolve.
**Regra**: antes de rodar o `--conferir`, o worker confere no próprio diff se acrescentou comentário e corrige.
**Corrigido**: o pedido da fatia `arquivo-compartilhado` já leva esse passo. **Voltou em 2026-12-24** (Onda 1C, no Sonnet e na sessão principal), com os testes já verdes: a lição escrita não bastou, e a pessoa reconfirmou em 2026-12-25 a mudança no kit. **Voltou de novo em 2026-12-25** (P.2, `marcar-no-recebimento`) e em 2026-12-27 (2B: editar um comentário que já existia também conta como novo; apagar a linha não); em 2026-12-27 a pessoa manteve a correção para uma sessão no claude-kit. **Proposta pendente para uma sessão no claude-kit** (aprovada pela pessoa em 2026-12-22): estender `scripts/lib/fatia.mjs` e `worker.mjs` para o worker rodar o `verificar-diff` antes das suítes; teste que falha antes: entrega com comentário novo chega às suítes sem passar pelo verificador.

## [2026-12-22] — Widget que passa a guardar estado perde ou troca o estado na tela real
**Contexto**: Onda 1A, `BudgetBar` com animação e vibração (fatia `componentes-visuais`).
**Erro**: os testes da barra isolada passavam, mas no app a vibração nunca aconteceria e, ao mudar a ordem das linhas, uma barra animava a partir do valor da vizinha. Com erro na consulta, a prévia antiga ficava na tela.
**Causa raiz**: (1) família de provider por valor nasce sem valor a cada dígito, e o card devolvia `SizedBox.shrink()`, desmontando a barra; (2) lista reordenável sem chave reaproveita o `State` pela posição; (3) o Riverpod 3 repete a leitura que falhou, e nesse intervalo o estado é `AsyncLoading` com erro, não `AsyncError`.
**Regra**: ao tornar um widget `Stateful`, conferir todos os usos: lista que muda de ordem leva `ValueKey` da entidade, e quem o monta não pode sumir enquanto carrega. Para erro de provider, testar `hasError`, não só `AsyncError`. Pelo menos um teste passa pela tela real, não só pelo widget isolado.
**Corrigido**: `budget_preview_card.dart`, `tracked_block.dart`, `spend_by_account.dart`, `budgets_screen.dart`; testes em `budget_bar_test.dart` e `budget_bar_identity_test.dart`. Os quatro são todos os usos de `BudgetBar`.

## [2026-12-22] — Teste de fonte grande que só confere "não estourou" passa com o texto ilegível
**Contexto**: Onda 1A, cards do Início e ícones de categoria (fatias `inicio-cards` e `badges-nas-listas`).
**Erro**: os testes em 320 dp a 200% passavam, mas o nome da categoria ficava com ~43 dp ("M…"), porque reticências e `FittedBox` nunca estouram. Só a revisão pegou, nas duas fatias.
**Causa raiz**: `takeException` prova que nada passou da borda, não que o texto se lê. O ícone maior tirou espaço do nome sem nenhum teste reclamar.
**Regra**: teste de tela estreita ou fonte grande mede também a largura (ou a altura, para nome partido) do texto principal, em 320 dp a 100% e a 200%. Quando não couber, o texto secundário desce de linha (`Wrap` ou limite por largura ÷ escala); não encolher nem cortar o principal.
**Corrigido**: `tracked_row.dart`, `category_spend_row.dart`, `coverage_pill.dart`, `transaction_tile.dart`, `budget_tiles.dart`, `apply_scope_dialog.dart`; testes em `home_cards_test.dart` e `category_badge_lists_test.dart`. Barra inferior em 320 dp a 200% fica para a 1C (`MELHORIAS.md`). **Voltou em 2026-12-27** (2B, card do Início e `MonthTotals`): dentro de `FittedBox` o texto nunca quebra, então `expectWholeWords` passa sempre. Aí o teste compara a altura desenhada (`getRect`) com a do layout (`getSize`) e exige um piso; o Início passou a empilhar os totais com fonte grande.

## [2026-12-22] — Toque rápido calcula a partir de um valor que já ficou velho
**Contexto**: Onda 1B, teclado próprio do `+ Lançar` (fatia `teclado-tela`).
**Erro**: dois toques antes do próximo quadro perdiam um dígito: 4 e 2 viravam R$ 0,02. Os testes passavam porque chamavam `pump` entre os toques.
**Causa raiz**: o callback calculava o novo valor a partir do `cents` recebido no `build`, que só muda no quadro seguinte.
**Regra**: controle que calcula o próximo valor a partir do atual guarda o último emitido no `State` (e o ressincroniza em `didUpdateWidget`) ou manda a operação, não o resultado. O teste toca duas vezes sem `pump` no meio.
**Corrigido**: `amount_keypad.dart`; teste "dois toques antes do próximo quadro". Busca por `on…(valor ± n)` em `app/lib` não achou outro caso.

## [2026-12-22] — Teste de legibilidade com a fonte de teste não prova nada
**Contexto**: Onda 1B, grade de categorias (fatia `seletores`), mesmo com a lição de fonte grande no pedido.
**Erro**: o teste media largura e altura do nome e passava, mas "Restaurantes" sairia partido em 320 dp no app.
**Causa raiz**: `flutter test` usa uma fonte própria, bem mais larga que a do app; com reticências, largura e altura mínimas são sempre atendidas.
**Regra**: teste que mede texto carrega a fonte real (`loadAppFonts`, em `test/support/app_fonts.dart`) e confere `didExceedMaxLines` falso e a palavra numa linha só (`getBoxesForSelection`). Provar que ele falha com a medida errada.
**Corrigido**: `category_grid_test.dart`, `context_pills_test.dart` e `lancar_sheet_test.dart`. Os testes de largura da 1A (`home_cards_test.dart`, `category_badge_lists_test.dart`) ainda não carregam a fonte real.

## [2026-12-22] — Aviso de falha com o dado já gravado leva a pessoa a duplicar
**Contexto**: Onda 1B, "Não consegui salvar." no `+ Lançar`.
**Erro**: `ManualEntryService.save` inseria as linhas e só depois mexia nos ajustes e calculava o mês. Uma falha nessas etapas mostraria o aviso com o lançamento já no banco, e tocar de novo o gravaria duas vezes (invariante 2).
**Causa raiz**: o aviso foi acrescentado sem conferir se a operação era atômica.
**Regra**: antes de mostrar "não consegui" com opção de repetir, a operação inteira fica numa transação. O teste provoca a falha depois da inserção (gatilho SQL) e confere o banco vazio.
**Corrigido**: `manual_entry_service.dart`, com teste. `delete` e `restore` já rodavam em transação.

## [2026-12-24] — Busca do worker Gemini negada por usar caminho absoluto
**Contexto**: Onda 1B; as fatias `teclado-tela`, `seletores` e `detalhe-sem-dialogo` tiveram um `rg` negado pela frota (`frota:negado:rg`, 3 vezes).
**Erro**: `rg` está liberado, mas a sessão do agy teve a busca recusada, e a mensagem não diz qual regra pegou nem como refazer.
**Causa raiz**: provável, porque o log não guarda o comando. A mesma causa se reproduz com `rg <termo> <caminho absoluto do próprio worktree>`: a regra que barra caminho fora do worktree nega todo argumento que começa com `/`.
**Regra**: pedido de fatia para o Gemini manda buscar só com caminho relativo à raiz do worktree (`rg termo app/lib`).
**Corrigido**: nada no projeto. **Proposta pendente para uma sessão no claude-kit** (aprovada pela pessoa em 2026-12-24): em `scripts/lib/frota.mjs`, manter a regra e fazer a mensagem de negação por caminho absoluto mandar usar o relativo; teste que falha antes: `respostaDoHookDaFrota` com `rg x /abs/worktree/app/lib` traz essa orientação. Segue pendente também a de 2026-12-22 (worker roda o `verificar-diff` antes das suítes), que deve valer para o Gemini: a fatia `detalhe-sem-dialogo` caiu no mesmo gate.

## [2026-12-24] — Botão com o `InkWell` por fora de `Semantics` não abre pelo leitor de tela
**Contexto**: Onda 1C, "Entradas" e Por categoria no Início (fatia `analise-t13`).
**Erro**: o toque com o dedo funcionava e os testes passavam, mas no leitor de tela "Entradas" era botão sem ação, e ativar o card de gastos abria a tela de Entradas.
**Causa raiz**: `InkWell` > `MergeSemantics` > `Semantics(button)`: a ação de toque nasce no nó de fora, que se funde com o card, e o nó com o rótulo fica sem ela. `tester.tap` não passa pela semântica.
**Regra**: a ordem é `MergeSemantics` > `Semantics(button: true)` > `InkWell` > conteúdo. Todo botão feito à mão tem teste com `isSemantics(isButton: true, hasTapAction: true)`.
**Corrigido**: `month_totals.dart` e `category_spend_row.dart`, com teste. Busca em `app/lib` por `InkWell`/`GestureDetector` com `Semantics` dentro: nenhuma outra ocorrência (as que restam usam `ExcludeSemantics` de propósito).

## [2026-12-24] — Teste novo cujo primeiro vermelho é só de compilação não prova nada
**Contexto**: Onda 1C; em quase toda fatia o tipo ou a tela ainda não existia, e o vermelho do TDD foi erro de compilação.
**Erro**: testes verdes que passariam com o código errado: `drag` manda só dois movimentos e não pegava "vários meses por gesto"; "dois toques" cobria contas e não categorias; altura da lista incluía a parte atrás da barra; `bySemanticsLabel` depois de um só `pump` lia rótulo velho.
**Causa raiz**: o teste nunca foi visto falhando pela causa que diz cobrir.
**Regra**: quando o vermelho for de compilação, quebrar o código de propósito, um ponto por vez, ver o teste certo falhar e restaurar. Conferir com `cmp` que a quebra foi mesmo aplicada: `sed` que não casa deixa tudo verde. Gesto se testa com `timedDrag`; área visível desconta `MediaQuery.padding`.
**Corrigido**: `month_selector_test.dart`, `transactions_screen_test.dart`, `transaction_filter_test.dart` e `limit_drag_test.dart`.

## [2026-12-24] — Estado guardado dentro de item de lista some ao rolar
**Contexto**: Onda 2A, detalhes recolhidos e "Manter" no Recebimento (T05).
**Erro**: os detalhes abertos se fechavam ao rolar para longe ou ao trocar a conta, e "Mantido" voltava a mostrar os botões. A `ValueKey` não evitava.
**Causa raiz**: `ListView` descarta o item fora da área visível, e o `State` dele vai junto; a chave só ajuda quando o item muda de lugar.
**Regra**: estado que precisa durar fica acima da lista ou usa `AutomaticKeepAliveClientMixin`. O teste rola até o item sair da árvore (conferir com `skipOffstage: false`) e volta.
**Corrigido**: `receipt_result.dart` e `not_found_section.dart`, com teste.

## [2026-12-24] — Fechar a folha depois de gravar pode fechar a tela de baixo
**Contexto**: Onda 2A, folha de Vincular.
**Erro**: se a pessoa fechava a folha durante a gravação, o `pop` seguinte tirava o Recebimento da tela.
**Causa raiz**: `navigator.mounted` é do navegador, não da folha: continua verdadeiro depois que ela fecha.
**Regra**: guardar `ModalRoute.of(context)` antes do `await` e só dar `pop` com `route.isCurrent`. O teste segura a gravação com um `Completer`, fecha a folha e confere a tela de baixo.
**Corrigido**: `link_sheet.dart`, com teste. As folhas de conta, categoria, teto e regra usam `mounted`, com janela só durante a animação de saída: registradas como pendência no `MELHORIAS.md`.

## [2026-12-25] — Texto que sai do app não pode usar a descrição limpa como está
**Contexto**: Onda P.2, resumo para cobrar uma pessoa (fatia `cobrar-resumo`).
**Erro**: a prévia levava nome de terceiro, CPF parcial, agência e conta de um Pix, e o nome da categoria em lançamento sem descrição.
**Causa raiz**: `cleanDescription` parece texto da pessoa, mas sem regra é o texto do banco em outra caixa, e no manual sem descrição é o nome da categoria.
**Regra**: tudo que sai do aparelho passa por `shareableDescription` (`finance_core`). O teste usa descritor real de Pix, não só nome de loja. Vale para a P.4 (arquivo da IA).
**Corrigido**: `person_summary.dart`, com teste. É o único texto que sai do app hoje.

## [2026-12-25] — Tela do sistema aberta pelo app fica por cima do bloqueio
**Contexto**: Onda P.2, compartilhar no iPhone e no Android (fatia `cobrar-nativo`).
**Erro**: sair com o compartilhar aberto e voltar depois de 30 s mostraria o texto acima da tela de Face ID.
**Causa raiz**: o bloqueio é desenhado dentro do Flutter; o que o sistema apresenta fica acima dele.
**Regra**: tela nativa que mostra dado da pessoa se fecha ao ir para o segundo plano (`sceneDidEnterBackground`; `FLAG_ACTIVITY_NO_HISTORY`).
**Corrigido**: `SceneDelegate.swift` e `TextShare.kt`, sem prova em tela. O seletor de arquivos não mostra dado do app.

## [2026-12-25] — Provider com `autoDispose` lido só por item de lista recarrega ao rolar
**Contexto**: Onda P.2, card "a receber" no Início (fatia `ver-no-inicio`).
**Erro**: ao rolar para longe e voltar, o card sumia e reaparecia, empurrando a tela.
**Causa raiz**: `ListView` descarta o item; sem outro ouvinte, o provider morre junto e recomeça em "carregando".
**Regra**: provider lido só dentro de lista não é `autoDispose`, ou é observado acima dela. O teste rola até o item sair da árvore e volta.
**Corrigido**: `personBalancesProvider`, com teste.

## [2026-12-25] — Ler o worker que o kit devolve antes de despachar um agent
**Contexto**: Onda P.2, fatia `cobrar-resumo`.
**Erro**: despachei um agent Sonnet, mas o kit tinha respondido `na-sessao`; parei o agent e refiz na sessão.
**Causa raiz**: o worker muda no meio do plano, depois de reprovações, e supus o das fatias anteriores.
**Regra**: ler `status` e `worker` da saída de `kit fatia … --apply` antes de qualquer Agent. Não mudar o título do plano: ele é a chave do histórico.
**Corrigido**: nada no código; o agent parado não deixou arquivos.

## [2026-12-27] — Condição repetida em duas telas fica velha quando nasce um lado novo
**Contexto**: Onda 2B, mês só com aporte (fatia `inicio-investido`).
**Erro**: corrigi "mês vazio" no Início, mas a média dos tetos tinha a mesma condição copiada e tratava esse mês como sem uso. A revisão achou.
**Causa raiz**: a regra "mês sem movimento" estava escrita em dois lugares, fora do `finance_core`.
**Regra**: ao mudar uma condição de negócio, buscar os mesmos campos no app inteiro (`rg "spentCents == 0" app/lib`). Repetida, ela vira um getter no `finance_core`.
**Corrigido**: `MonthSummary.isEmpty`, usado pelo Início e pela média dos tetos, com teste em cada um.

## [2026-12-27] — "Já enviei" guardado durante uma falha segura o envio seguinte
**Contexto**: Onda 3A, resumo do widget (fatia `resumo-do-widget`).
**Erro**: se o canal falhasse depois de o nativo gravar o número, religar o modo discreto não mandava nada: o app achava que o valor discreto ainda era o último entregue. A revisão achou.
**Causa raiz**: o "último enviado" só mudava no sucesso, mas a falha deixa o outro lado em estado desconhecido.
**Regra**: quem evita reenvio comparando com o último enviado apaga esse valor antes de tentar e só o grava no sucesso. O teste falha o valor B, volta ao A e exige que A saia de novo.
**Corrigido**: `WidgetPublisher`, com teste. É o único envio comparado no app.

## [2026-12-27] — Aviso do nativo pode chegar antes de o Dart ouvir
**Contexto**: Onda 3A, "+" do widget (fatia `widget-nativo`).
**Erro**: com o app aberto, o toque ia só na mensagem `launch`; sem ouvinte no Dart, o pedido se perdia.
**Causa raiz**: a mensagem carregava o pedido, em vez de só avisar que havia um.
**Regra**: o nativo guarda o pedido até o Dart buscá-lo (`takeLaunch`); a mensagem é só aviso, e o Dart também busca ao montar e ao retomar.
**Corrigido**: `MainActivity.kt` e `WidgetLaunchListener`. O arquivo compartilhado com o app aberto (`shared`) ainda vai dentro da mensagem: não mexi, fora da fatia.

## [2026-12-27] — Ler e só depois assinar perde a mudança do meio
**Contexto**: Onda 3B, fila "Para revisar" (fatia `aceitar-sugestao`).
**Erro**: `watch()` fazia `yield await read()` e só depois assinava `tableUpdates`; o que fosse gravado durante a primeira leitura não aparecia até outra mudança. A revisão achou.
**Causa raiz**: `tableUpdates` é broadcast e não guarda evento sem ouvinte.
**Regra**: stream relido a cada mudança assina antes da primeira leitura: `db.watchTables({…}).asyncMap((_) => read())` (`database/table_changes.dart`). O teste grava logo depois do `listen`, sem esperar a primeira leitura.
**Corrigido**: `ReviewQueue.watch`, com teste. As outras quatro leituras com o mesmo desenho (cobertura, situação do mês, histórico e faturas do cartão) foram corrigidas junto. O teste `watched_reads_test.dart` grava em 60 instantes diferentes e parte de um banco com um recebimento: gravar num instante só, ou com o banco vazio, não reproduzia o defeito. O resumo do widget já assinava antes de ler.

## [2026-12-27] — Teste de tela que passa com a proteção removida
**Contexto**: Onda 3B, T17 (fatia `fila-para-revisar`).
**Erro**: quatro proteções podiam ser apagadas com a suíte verde: a trava de gesto duplo, o cancelar da confirmação, a direção bloqueada do item retido e a volta do item ao desfazer.
**Causa raiz**: o teste conferia só o resultado no banco, que uma segunda proteção também garantia.
**Regra**: teste de tela confere também o que a pessoa vê (quantas folhas abriram, se o diálogo fechou, se apareceu aviso), e cada proteção é removida uma vez para ver o teste dela falhar.
**Corrigido**: os quatro testes de `review_queue_screen_test.dart`.

## [2026-12-27] — Drift junta streams pelo SQL, sem olhar `readsFrom`
**Contexto**: Onda 3B, fatia `fechar-3b`, ao corrigir a lição de cima nas outras leituras.
**Erro**: usei `customSelect('SELECT 1', readsFrom: …)` em quatro lugares. Com duas leituras abertas, a segunda recebia o stream da primeira e não avisava das próprias tabelas. A suíte completa achou; os testes da correção, que abrem uma leitura por vez, passavam.
**Causa raiz**: a chave do cache do Drift é o SQL mais as variáveis.
**Regra**: aviso de mudança de tabela só por `watchTables`, que põe os nomes no SQL. Teste de stream abre duas leituras ao mesmo tempo.
**Corrigido**: as quatro leituras, com teste em `table_changes_test.dart`.

## [2026-12-28] — Queda no meio do teste de mutação deixa a sabotagem no código
**Contexto**: retomada das melhorias de telas (fatia `investimentos-carrossel`), depois de a máquina cair.
**Erro**: o arquivo ficou com `if (true)` no lugar de `if (!discreet)`: o modo discreto mostraria o guardado.
**Causa raiz**: a mutação editava a única cópia, sem commit, e a restauração dependia de o script chegar ao fim.
**Regra**: antes de sabotar código, guardar os originais fora do repositório; ao retomar trabalho interrompido, procurar mutação esquecida (o `mut` na transcrição) antes de confiar no diff.
**Corrigido**: arquivo restaurado e as sete mutações refeitas, com cópia e `trap`.

## [2026-12-28] — Mudar a ordem do Início quebra testes de outras pastas
**Contexto**: melhorias de telas (fatia `inicio-topo`), com os testes da pasta verdes.
**Erro**: com Acompanhados no topo, quatro testes de `import_batches` e `notification_suggestions` tocavam num card que desceu para fora da tela; e um erro de tipo só o `flutter analyze` via.
**Causa raiz**: a fatia feita em worktree foi conferida só com os testes da própria pasta.
**Regra**: fatia de worktree só é integrada depois de `flutter analyze` e da suíte inteira na `main`. Teste que parte do Início rola até o card antes de tocar.
**Corrigido**: os quatro testes e `missing_coverage_sheet.dart` (fb6f250).

## [2026-12-28] — Estado informativo contado como pendência
**Contexto**: melhorias de telas (fatia `conferir-contador`), pelo uso real do app.
**Erro**: "Conferir" contava também Aguardando fatura e Não lançado, então o número nunca zerava, nem depois de "Manter".
**Causa raiz**: o contador juntou todo estado diferente de conciliado, sem perguntar se a pessoa tinha algo a fazer.
**Regra**: contador de pendência só soma estado com ação que o tira da conta. O teste faz a ação e exige zero.
**Corrigido**: `_needsReview` só com "Não encontrado" (fdd1340) e "Manter" no Recebimento (2806ae7).

## [2026-12-28] — Trocar de modo e voltar apaga o que já estava preenchido
**Contexto**: revisão final das melhorias de telas, com as suítes verdes.
**Erro**: no editor de teto, ir a Percentual sem base e voltar trocava R$ 450 fixos pela média; no `+ Lançar` aberto por "Adicionar", ir a Entrada e voltar trocava a pessoa por "Minha".
**Causa raiz**: a troca de modo gravava o valor padrão sem ver que havia um valor guardado (`_cents`) ou recebido na abertura (`args.owner`).
**Regra**: valor padrão só entra onde não há valor. Toda tela com troca de modo tem teste de ida e volta que salva e confere o banco.
**Corrigido**: `_switchKind` e `_ownerAfter`, este também na transferência própria.
