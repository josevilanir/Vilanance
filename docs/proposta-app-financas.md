# App de Finanças Pessoais — Especificação v0.1

> Documento de referência para o system design e a implementação.
> Define **o que** o app faz, **quais regras** valem e **o que cada tela faz**.
> Todas as regras estão **decididas**. Itens marcados **[v0.2]** ou posteriores estão fora da v0.1.

---

## Sumário

1. Visão geral
2. Escopo e decisões técnicas
3. Glossário
4. Entidades de domínio
5. Regras de negócio
6. Categorias iniciais
7. Mapa de telas e navegação
8. Especificação das telas
9. Fluxos ponta a ponta
10. Roadmap
11. Pendências

---

## 1. Visão geral

App Android e iOS para controlar os gastos que a pessoa **quer** controlar, sem obrigá-la a registrar tudo.

### A ideia central: dois tipos de gasto

| | **Gastos acompanhados** | **Gastos não acompanhados** |
|---|---|---|
| O que são | Gastos que dependem de escolha e que a pessoa quer segurar | Gastos inevitáveis ou ocasionais |
| Exemplos | Saídas, restaurantes, delivery, compras online, lazer | Uber, gasolina, contas, mercado, farmácia |
| Como entram no app | **Lançados à mão no dia a dia** (e confirmados depois pela fatura) | **Só pela fatura/extrato**, no fechamento |
| Teto | Sim, opcional por categoria | Não |
| Quando aparecem nos números | Na hora em que são lançados | Quando a fatura é recebida |

O tipo é uma configuração **da categoria**. O usuário escolhe quais categorias acompanha.

### O mês em dois momentos

```
Dia 1 ─────────── durante o mês ───────────► Fechamento da fatura ──► Mês completo
   │                                              │
   │  "+ Lançar" a cada saída/compra              │  "Receber" a fatura do cartão
   │  acompanhando a barra de cada teto           │  O app concilia: o que já foi lançado
   │  (R$ 100... R$ 150... R$ 280 de R$ 450)      │  conta uma vez só; o resto entra
   │                                              │  como gasto não acompanhado
```

1. **Durante o mês — Lançar.** No dia 1 os contadores zeram. A cada gasto acompanhado, a pessoa toca em **"+ Lançar"**, informa valor, categoria e como pagou, e vê na hora quanto já gastou de cada teto.
2. **No fechamento — Receber e conciliar.** Quando a fatura fecha, a pessoa exporta o arquivo no app do banco e compartilha com o app. O **Recebimento** lê a fatura, **concilia** e mostra o resultado numa tela só: cada lançamento manual que aparece na fatura (mesma data, mesmo valor) é unido ao lançamento do banco e **conta uma vez só**. Os gastos não acompanhados (Uber, gasolina) entram nessa hora. O mês passa a mostrar **tudo** o que foi gasto e para onde foi.

### Princípios

1. **Controlar só o que importa.** Ninguém precisa lançar o Uber. O app pede esforço só onde a pessoa quer controle.
2. **Nada conta duas vezes.** A conciliação entre manual e fatura é a regra mais importante do app.
3. **Os números precisam bater com o banco.** Depois do fechamento, o total do cartão confere com a fatura.
4. **Lançar em 5 segundos.** Valor, categoria, pronto. O resto tem padrão.
5. **Nada sai do aparelho sem a pessoa mandar.** Sem backend, sem sync, sem IA na nuvem: só sai o que a pessoa compartilha ou exporta, depois de ver a prévia (R19.9).
6. **O app aprende.** Correções de nome e categoria viram regra.

---

## 2. Escopo e decisões técnicas

### Escopo da v0.1

| Item | Decisão |
|---|---|
| Plataforma | Android e iOS (o iOS só no iPhone do dono, sem App Store) |
| Bancos | Nubank e Banco do Brasil |
| Formatos | CSV e OFX (PDF fica para a v0.2) |
| Armazenamento | Local, banco criptografado |
| Backend / sync | Fora da v0.1 |

### Decisões técnicas

- Flutter, Android primeiro; o iOS vem como segunda plataforma, com o mesmo código Dart e uma camada nativa em Swift só para arquivos, Face ID e cobertura da tela.
- Banco local **Drift + SQLCipher**; chave no `flutter_secure_storage`.
- Estado com **Riverpod**.
- Motor de leitura como **pacote Dart puro** (`packages/statement_parser`), sem Flutter nem banco de dados, testado com arquivos reais anonimizados.
- **Motor de conciliação** também isolado e testável (`packages/reconciliation` ou módulo de domínio puro), por ser a regra mais crítica.
- Dinheiro sempre em **centavos (`int`)**. Sinal: negativo = saída, positivo = entrada.
- IDs em UUID.
- Importação por **file picker** e **share sheet** (Android) / **compartilhar e "abrir com"** (iOS, sem Share Extension).
- Biometria com `local_auth` (BiometricPrompt no Android, Face ID no iOS); proteção de tela com `FLAG_SECURE` no Android e cobertura própria no seletor de apps no iOS (R13.3).
- Design system: **Finanças Suíço** (minimalismo suíço sobre Material 3).

---

## 3. Glossário

| Termo | Significado |
|---|---|
| **Categoria acompanhada** | Categoria que o usuário quer controlar no dia a dia. Aparece no "+ Lançar" e pode ter teto. |
| **Categoria não acompanhada** | Categoria de gasto inevitável ou ocasional. Entra normalmente só pela fatura/extrato. |
| **Lançamento manual** | Lançamento criado pelo usuário no "+ Lançar". |
| **Lançamento importado** | Lançamento lido de um arquivo do banco. |
| **Conciliação** | Processo que une um lançamento manual ao lançamento importado correspondente, para contar uma vez só. |
| **Par** | Um manual + um importado que representam o mesmo gasto. Pode ser **automático**, **sugerido** ou **vinculado** pela pessoa (R11.13). |
| **Aguardando fatura** | Manual feito no cartão ou numa conta que ainda não teve o arquivo recebido cobrindo aquela data. |
| **Não encontrado** | Manual cuja data está dentro do período de um arquivo recebido, mas sem par nele. |
| **Não lançado** | Gasto importado numa categoria acompanhada que não tinha lançamento manual (o usuário esqueceu de lançar). |
| **Parte** | Quanto de um lançamento é de uma pessoa que não é a dona do app (R19). O resto é da dona. |
| **A receber** | Soma das partes de uma pessoa nos lançamentos que contam, menos o que ela já pagou (R19.3). |
| **Conta** | Origem de lançamentos: cartão de crédito, conta corrente ou Carteira (dinheiro). |
| **Carteira** | Conta de sistema para dinheiro em espécie. Nunca recebe arquivo, então nunca concilia. |
| **Fatura** | Lançamentos de um cartão com fechamento, vencimento e total impresso. |
| **Lote** | Tudo o que entra por um Recebimento. |
| **Período do lote** | Intervalo de datas coberto pelo arquivo (primeira à última data). |
| **Staging** | Estado do lote antes da confirmação. Nada em staging aparece nos números. |
| **Cobertura** | Até que data cada conta já teve arquivo recebido. Define se um mês está completo. |
| **Mês parcial / completo** | Parcial: ainda falta receber arquivo de alguma conta para cobrir o mês. Completo: todas as contas importáveis cobertas até o último dia do mês. |
| **Teto** | Limite mensal de uma categoria acompanhada, em % das entradas ou em valor fixo. |
| **Regra** | Associação aprendida entre um estabelecimento e um nome limpo e/ou categoria. |
| **Descrição original / limpa** | Texto como veio do banco (`PAG*JoseDaSilva`) / texto exibido (`Jose Da Silva`). |
| **Competência** | O mês ao qual um lançamento pertence para fins de soma. |

---

## 4. Entidades de domínio

Visão conceitual para guiar o modelo de dados. Os nomes de campos são sugestões.

### Conta (`Account`)
| Campo | Descrição |
|---|---|
| id, nome | — |
| instituição | Nubank, Banco do Brasil, Outro, Nenhuma (Carteira) |
| tipo | Cartão de crédito, Conta corrente, Carteira |
| diaFechamento, diaVencimento | Só cartão |
| importável | `false` para a Carteira; `true` para as demais |
| coberturaAté | Última data coberta por um arquivo recebido e confirmado (derivado dos lotes) |
| sistema, arquivada | — |

### Categoria (`Category`)
| Campo | Descrição |
|---|---|
| id, nome, ícone, cor | — |
| natureza | Gasto ou Entrada |
| **acompanhada** | `true` = aparece no "+ Lançar" e pode ter teto (só categorias de gasto) |
| sistema, arquivada | — |

### Lançamento (`Transaction`)
| Campo | Descrição |
|---|---|
| id, contaId, faturaId, loteId | loteId nulo = manual |
| origem | `importado` ou `manual` |
| dataCompra | — |
| competência | Mês calculado pela R1 (derivado) |
| descriçãoOriginal, descriçãoLimpa | Manual: descriçãoOriginal nula |
| valorCentavos | Com sinal |
| tipo | compra, estorno, tarifa, iof, pagamentoFatura, transferênciaEntrada, transferênciaSaída, entrada, ajuste |
| categoriaId | — |
| transferênciaPrópria | R2.2 |
| grupoParcelasId, parcelaNúmero, parcelaTotal | R7 |
| moedaOriginal, valorOriginalCentavos | Compra internacional |
| status | `staging` ou `confirmado` |
| incluídoNoLote, marcaDuplicata, duplicataDeId | Revisão do lote |
| **statusConciliação** | Só manuais: `semConciliação` (Carteira), `aguardando`, `conciliado`, `naoEncontrado` |
| **conciliadoComId** | No manual conciliado: o importado que o substituiu. No importado: o manual que ele absorveu. |
| **tipoPar** | `automatico`, `sugerido` ou `vinculado` (para auditoria e desfazer) |
| hashDedup, observação, criadoEm | — |

> **Como a conciliação é guardada:** o manual **não é apagado**. Ele fica com `statusConciliação = conciliado`, sai de todas as somas e aponta para o importado. Isso permite desfazer o par ou desfazer o recebimento e restaurar o manual (R11.10, R11.11).

### Pessoa (`Person`)
| Campo | Descrição |
|---|---|
| id, nome | O nome fica só no aparelho (R19.10) |
| arquivada | Pessoa com partes não se apaga, só se arquiva (R19.11) |
| criadaEm | — |

### Parte de lançamento (`TransactionShare`)
| Campo | Descrição |
|---|---|
| lançamentoId, pessoaId | Chave dos dois; apagar o lançamento leva as partes dele |
| valorCentavos | Parte da pessoa no lançamento, com o **mesmo sinal** dele (R19.1): gasto dividido = negativa; Pix recebido ligado à pessoa = positiva, do valor inteiro (R19.4) |

> **Do lançamento para a dona:** o lançamento guarda também `valorDeOutrosCentavos` (padrão 0), a soma das partes. O que é da dona é `valorCentavos − valorDeOutrosCentavos`, e é esse valor que entra nas somas (R19.2). Quem grava as partes grava a soma na mesma transação. O que a pessoa deve é a soma de `−valorCentavos` das partes dela nos lançamentos que contam (R19.3).

### Fatura, Lote, Grupo de parcelas, Regra
Como antes:
- **Fatura (`Statement`)**: id, contaId, mêsReferência, dataFechamento, dataVencimento, totalImpresso.
- **Lote (`ImportBatch`)**: id, contaId, faturaId, nomeArquivo, hashArquivo, formato, status (`staging`, `confirmado`, `descartado`, `desfeito`), períodoInício, períodoFim, qtdLidos, qtdIgnorados, linhasIgnoradas, criadoEm, confirmadoEm.
- **Grupo de parcelas (`InstallmentGroup`)**: id, contaId, descriçãoLimpa, totalParcelas, valorParcelaCentavos, dataCompra.
- **Regra (`MerchantRule`)**: id, padrão, tipoCorrespondência, nomeLimpo, categoriaId, origem, prioridade, criadaEm.

### Teto (`Budget`)
| Campo | Descrição |
|---|---|
| id, categoriaId | Só categorias **acompanhadas**; um teto ativo por categoria |
| tipo | `percentual` ou `valorFixo` |
| percentual, valorCentavos | — |
| vigenteDesde, vigenteAté | R10.6 |

### Sugestão (`NotificationSuggestion`)
| Campo | Descrição |
|---|---|
| id, chaveDoAviso | A chave do aviso no Android mais o horário dele, única (R14.4) |
| pacote, impressãoDigital, horário | O app do banco, o resumo cifrado de pacote e texto, e quando o aviso chegou |
| situação | `pendente`, `aceita`, `descartada` ou `não entendida` |
| valorCentavos, estabelecimento, tipo, parcelas | O que o app leu do aviso; o valor é o total, positivo |
| contaEscolhida, categoriaEscolhida | Só o que a pessoa escolheu antes de aceitar |
| textoOriginal | Só nas não entendidas (R14.9) |
| criadaEm | — |

A sugestão não é um lançamento: fica em tabela própria, fora de todos os números (R14.2).

### Configurações (`Settings`)
Biometria, tempo para bloquear, modo discreto, onboarding concluído, renda de referência, meta mensal de investimento (R15.3), última conta usada no "+ Lançar".

---

## 5. Regras de negócio

### 5.1 Competência

- **R1.1** Os gastos são agrupados pela **data da compra**, não pelo vencimento da fatura.
- **R1.2** Conta corrente e Carteira usam a data da compra quando o banco a informa (R4.11); senão, a data do lançamento.
- **R1.3** **Parcelas:** cada parcela pertence ao mês `data da compra + (n − 1) meses`.
- **R1.4** Sem data original da compra no arquivo, usa-se a data disponível.
- **R1.5** A visão por fatura existe só no detalhe do cartão (T08), para conferência do total.
- **R1.6** **Consequência importante:** como a fatura fecha no meio do mês (ex.: dia 25), as compras de 26 a 31 de outubro só chegam na fatura de novembro. Um mês só fica **completo** depois que o arquivo seguinte cobrir até o último dia dele (R12).

### 5.2 O que conta como gasto

| Tipo de lançamento | Entra no gasto do mês? | Regra |
|---|---|---|
| Compra (manual ou importada) | Sim | Uma vez só, mesmo que exista manual e importado (R11) |
| Estorno | Sim, abatendo | Abate na categoria da compra original |
| IOF, juros, anuidade, tarifa | Sim | Categoria "Tarifas e Juros" |
| "Pagamento recebido" na fatura | Não | Só para conferir o total |
| Pagamento de fatura no extrato | Depende | R2.1 |
| Transferência entre contas próprias | Não | R2.2 |
| Pix/TED para terceiros | Sim | Categoria sugerida ou "Transferências" |
| Salário, rendimento, Pix recebido | Não, é entrada | Conta para o Livre no mês |
| Aporte (categoria "Investimento") | Não, é investimento | R15 |
| Resgate (categoria "Resgate de investimento") | Não, nem é entrada | R15 |
| Manual conciliado | Não | Quem conta é o importado que o absorveu |

- **R2.1** Pagamento de fatura no extrato só é ignorado se o cartão estiver cadastrado; senão conta como gasto em "Fatura não detalhada".
- **R2.2** Transferências entre contas próprias são marcadas manualmente e saem das somas.
- **R2.3** Livre no mês = entradas − gastos − investido líquido (R15.2), sem pagamentos de fatura e transferências próprias. Gastos e entradas são os da dona: a parte dos outros fica fora (R19.2, R19.4).
- **R2.4** As entradas do mês também se somam por categoria, na mesma passada do total: a soma das categorias é igual ao total de entradas. Entrada sem categoria aparece como "Sem categoria".

### 5.3 Categorias acompanhadas

- **R3.1** Toda categoria de gasto é **acompanhada** ou **não acompanhada**. O app já nasce com o padrão de R3.2 e o usuário pode mudar a qualquer momento em Categorias (T09) ou Tetos e acompanhamento (T12).
- **R3.2** Por padrão são acompanhadas: **Restaurantes e Delivery, Lazer e Compras**.
- **R3.3** Só categorias acompanhadas podem ter **teto** (R10). Uma categoria acompanhada sem teto é permitida: o usuário só acompanha quanto gastou.
- **R3.4** Deixar de acompanhar uma categoria **encerra o teto** dela e a tira do "+ Lançar". Lançamentos existentes não mudam.
- **R3.5** O "+ Lançar" mostra as categorias acompanhadas, em ordem fixa. O botão **"Mais"** abre as outras; a escolhida lá aparece no lugar dele, que continua abrindo a lista. Elas não são bloqueadas (um Uber pago em dinheiro precisa poder ser lançado), mas não poluem o fluxo principal.
- **R3.6** Categorias de entrada nunca são acompanhadas. As duas de investimento (R15.1) também não: não têm teto.

### 5.4 Lançamento manual

- **R9.1** Criado pelo botão **"+"** (+ Lançar), que fica acima da barra inferior nas 3 abas.
- **R9.2** Campos: **valor**, **categoria**, **como pagou** (conta) e **data**. O tipo (**Gasto** ou **Entrada**) se escolhe no topo. Opcionais: descrição, parcelas, observação, transferência própria.
- **R9.3** Padrões para lançar em 5 segundos: data = hoje; conta = última usada; tipo = gasto; descrição = nome da categoria se ficar vazia.
- **R9.4** **Como pagou** define se o lançamento será conciliado:
  | Como pagou | statusConciliação inicial | Conciliado com |
  |---|---|---|
  | Cartão de crédito (Nubank, BB) | `aguardando` | A fatura daquele cartão |
  | Conta (Pix/débito) | `aguardando` | O extrato daquela conta |
  | Dinheiro (Carteira) | `semConciliação` | Nunca |
- **R9.5** Lançamentos manuais são **confirmados na hora** e entram em todos os números imediatamente.
- **R9.6** Manual tem a etiqueta "Manual" enquanto não for conciliado.
- **R9.7** Manual parcelado (ex.: R$ 1.200 em 10x) gera um grupo com 10 parcelas manuais de R$ 120, uma por mês (R1.3), cada uma `aguardando` a sua fatura.
- **R9.8** Manuais passam pelas regras de categorização: descrição com regra preenche a categoria.
- **R9.9** Sugestões de descrição a partir dos estabelecimentos conhecidos e botão "Salvar e outro".
- **R9.10** Ao escolher uma categoria com teto, o formulário mostra a prévia do teto (R10.9).
- **R9.11** Data no futuro não é permitida. Data num mês já **completo** é permitida, com aviso.
- **R9.12** O valor entra pelos centavos, no teclado próprio do "+ Lançar" (T06), até **11 dígitos** (4, 2, 9, 0 = R$ 42,90).
- **R9.13** Excluir um lançamento acontece na hora, com **"Desfazer"** por 5 s, que devolve o lançamento, o parcelamento e o par que ele tinha. Vale no T03 e no T04. Excluir vários de uma vez e o "Excluir" de Não encontrados no Recebimento (T05) continuam pedindo confirmação.

### 5.5 Recebimento e lotes

- **R4.1** Cada Recebimento gera um **lote** em staging.
- **R4.2** Banco e formato detectados pelo conteúdo do arquivo. A conta é identificada, nesta ordem: pelo identificador de conta do OFX já lembrado numa conta; pela única conta do mesmo banco e tipo, se o arquivo identificou o banco e essa conta não lembra outro identificador; pelo botão "Receber" de uma conta (cobertura no T05) ou "Importar extrato" no detalhe dela (T08), que sugerem essa conta; a sugestão vale se o arquivo não a contradisser (outro banco, outro identificador). Nos demais casos, o usuário escolhe, e o identificador do arquivo fica lembrado na conta escolhida.
- **R4.3** Nada em staging aparece nos números fora do Recebimento.
- **R4.4** Um lote é **confirmado** (passa a valer) ou **descartado** (tudo apagado; nenhum manual é afetado).
- **R4.5** Linhas não entendidas não somem em silêncio: "X lidos, Y ignorados".
- **R4.6** Lote confirmado pode ser **desfeito** no histórico (R11.11).
- **R4.7** Só existe **um lote em staging por vez**.
- **R4.8** O lote em staging e as decisões do usuário (pares recusados, vínculos, itens desmarcados, categorias) são salvos a cada alteração; sair não perde nada, e o Recebimento reabre no resultado.
- **R4.9** Formatos da v0.1 (sujeitos a confirmação com arquivos reais):
  - Nubank: CSV da fatura; CSV e/ou OFX do extrato da conta.
  - Banco do Brasil: OFX do extrato da conta corrente.
  - Fatura do cartão BB: provavelmente só PDF → v0.2.
- **R4.10** No Recebimento, o usuário pode adicionar um lançamento esquecido ("Esqueceu algo?"); ele entra no lote como manual já conciliado com nada (`semConciliação` se Carteira, senão vale a regra normal) e segue o destino do lote.
- **R4.11** No OFX da conta corrente do Banco do Brasil, a data do lançamento é o `DD/MM` do início do `MEMO`, quando existe e cai de 0 a 7 dias antes de `DTPOSTED`; senão vale `DTPOSTED`. O ano sai de `DTPOSTED` (na virada, 31/12 lançado em 02/01 é do ano anterior), e dia inexistente (31/11) vale `DTPOSTED`. No BB, o tipo do lançamento sai do `NAME` quando ele existe (uma loja "UNITED" em "Compra com Cartão" continua compra; "Proventos TED" com valor positivo é receita). A descrição original (`NAME - MEMO`) não muda.

### 5.6 Deduplicação entre importados

- **R5.1** Mesmo arquivo (mesmo hash) → aviso "Este arquivo já foi recebido em DD/MM", sem criar lote.
- **R5.2** Impressão digital do lançamento importado: conta + data + valor + descrição normalizada + número da parcela.
- **R5.3** **Já existe** (mesma impressão digital de um importado confirmado): aparece desmarcado. No BB, a mesma data e hora no texto, com a mesma conta e valor e até 7 dias de distância, também é "Já existe": o app já usou a data do banco (R4.11).
- **R5.4** **Possível duplicata** (outro importado da mesma conta, mesmo valor, até 1 dia, descrição diferente): aparece marcado; o usuário decide.
- **R5.5** Deduplicação compara só a mesma conta. A comparação com **manuais** não é deduplicação: é conciliação (R11).

### 5.7 Conciliação (manual × importado)

A regra mais importante do app: **o que foi lançado à mão e depois aparece no arquivo do banco conta uma vez só.**

- **R11.1 Quando roda.** Ao abrir o resultado do Recebimento (uma vez por lote; trocar a conta refaz), para cada lançamento importado do lote, contra os manuais da **mesma conta** com status `aguardando` ou `naoEncontrado`.
- **R11.2 Par automático.** Mesma conta, **mesma data** e **mesmo valor** (centavo a centavo). Une sem perguntar.
- **R11.3 Par sugerido.** Mesma conta e qualquer uma das combinações:
  - data com até **3 dias** de diferença e mesmo valor; ou
  - mesma data (ou até 3 dias) e valor com diferença de até **10% ou R$ 5,00** (o que for maior) — cobre gorjeta, frete, arredondamento.

  O par sugerido vem **pré-selecionado para unir**, destacado, e o usuário pode separar com um toque.
- **R11.4 Desempate.** Se um importado tiver vários candidatos, vence o de menor diferença de data, depois de valor, depois o mais antigo. Cada manual e cada importado participa de **no máximo um par**. Dois ingressos de cinema iguais no mesmo dia formam dois pares, um a um.
- **R11.5 Parcelas.** A parcela manual `n/N` concilia com a parcela importada `n/N` do mesmo valor (R11.2/R11.3 sobre a parcela). Se o manual foi lançado à vista e a fatura veio parcelada (ou o contrário), vira par **sugerido** com o aviso "Lançado à vista, veio parcelado em 10x"; ao unir, o grupo de parcelas do importado prevalece.
- **R11.6 Resultado da união.** Fica **um** lançamento, o importado, com:
  | Campo | Vem de |
  |---|---|
  | Valor, data, conta, fatura, parcela, descrição original | **Importado** (é o dado real do banco) |
  | Descrição limpa, categoria, observação | **Manual** (foi o usuário que escolheu) |

  O manual fica `conciliado`, fora das somas, ligado ao importado. No detalhe aparece "Lançado por você em 12/10 como R$ 80,00".
- **R11.7 Valor divergente.** Se o par uniu valores diferentes, o gasto passa a valer o da fatura e a diferença aparece no resumo ("Ajuste de + R$ 2,50 em 3 lançamentos"). Tetos são recalculados com o valor real.
- **R11.8 Manual sem par.**
  - Data do manual **depois do fim do período do lote** → continua `aguardando` ("Aguardando próxima fatura"). É o caso normal das compras depois do fechamento.
  - Data **dentro do período** → vira `naoEncontrado` e aparece em "Não encontrados" com as ações: **"Manter"** (pode ter ido para outra conta ou ainda não ter sido processado), **"Vincular"** (R11.13), **"Mudar conta"**, **"Excluir"** (compra cancelada). Continua contando nos números enquanto existir. "Manter" no resultado do Recebimento vale ao confirmar: o manual segue `aguardando` e não entra em "Conferir"; sem decisão, vira `naoEncontrado`. Até confirmar, a escolha pode ser desfeita ali mesmo e sobrevive a sair da tela, mas não a fechar o app.
- **R11.9 Não lançado.** Compra ou Pix a terceiros importado numa **categoria acompanhada**, sem par manual, é marcado **"Não lançado"** no resultado do Recebimento. É informativo: conta normalmente no teto, e mostra ao usuário o que escapou do controle diário.
- **R11.10 Desfazer um par.** No detalhe do lançamento (T04) ou no resultado do Recebimento, "Separar": o manual volta a `aguardando`/`naoEncontrado` e os dois passam a contar separados (o usuário decide o que excluir).
- **R11.11 Desfazer recebimento.** Apaga os importados do lote e **restaura** todos os manuais que eles tinham absorvido para `aguardando`. Nenhum lançamento manual é perdido.
- **R11.12 Carteira.** Manuais na Carteira nunca entram na conciliação.
- **R11.13 Vincular.** Num manual "Não encontrado" (R11.8), **"Vincular"** deixa a pessoa escolher qualquer gasto do arquivo, **da mesma conta**, mesmo fora da tolerância de data e valor da R11.3. A lista traz primeiro os mais próximos em data e, em empate, em valor.
  - Valem as exigências do par: mesmo sinal, não ser pagamento de fatura e parcelas comparáveis (R11.5, com o mesmo aviso). Não entram na lista o importado desmarcado, o "já existe" (R5) e o que já está unido, nem o manual que já tem par.
  - O vínculo é um par de tipo próprio: une como os demais (R11.6), conta uma vez só e a diferença de valor entra no ajuste (R11.7). Fica no bloco "Vinculados por você", com a diferença e **"Desfazer vínculo"**, que devolve o manual a "Não encontrados" (R11.10).
  - Não cria regra automática (R7.5) e a conciliação nunca o sugere sozinha.
  - Trocar a conta do lote (R11.1) desfaz os vínculos.

### 5.8 Cobertura e mês completo

- **R12.1** A **cobertura** de uma conta importável é a maior data `períodoFim` entre seus lotes confirmados.
- **R12.2** Um mês está **completo** quando todas as contas importáveis ativas têm cobertura até o último dia do mês. Caso contrário, está **parcial**.
- **R12.3** No mês parcial, o Dashboard mostra o total com a etiqueta **"Parcial"**. Enquanto faltar arquivo de alguma conta, o cabeçalho mostra uma **exclamação**: neutra no mês corrente, em `warning` num mês passado parcial. O toque abre um resumo do que falta, conta por conta ("Falta a fatura do Nubank Cartão de 26/11 a 30/11"), com **"Receber"**. Com tudo recebido, nada aparece. O lote em staging continua no card de ação pendente.
- **R12.4** O mês atual é sempre parcial; o Dashboard o mostra como **"Em andamento"**.
- **R12.5** Contas sem nenhum lote recebido não bloqueiam o status "completo" de meses anteriores à criação da conta.

### 5.9 Higienização de nomes

- **R6.1** A descrição original é sempre guardada.
- **R6.2** Ordem: regra do usuário → normalização (maiúsculas, sem acento, espaços) → remoção de prefixos de adquirentes (`IFD*`, `PAG*`, `MP*`, `MERCADOPAGO*`, `PG *`, `EC *`, `SUMUP *`, `PICPAY*`, `EBN*`, `HTM*`, lista expansível) → remoção de marcadores de parcela → remoção de cidade/UF final → regra de sistema (`IFD*IFOOD` → "iFood") → Title Case.
- **R6.3** Lançamento conciliado mantém a descrição limpa do manual (R11.6).
- **R6.4** Do nome limpo saem o tipo, a data, a hora e o CPF que o BB põe na descrição; a original continua guardada (R6.1). Só vale para o formato exato do BB (data e hora presentes); qualquer outro texto fica igual. Adquirente e cidade seguem a R6.2.
  - `Compra com Cartão - 05/12 19:40 LOJA` → "Loja".
  - `Pix - Enviado - …` → só o favorecido; `Pix - Recebido - …` → "Pix de Fulano"; `Pix-Recebimento devolvido - …` → "Pix Devolvido a Fulano" (Title Case da R6.2); `Proventos TED - …` → "Proventos".
  - Enviado e recebido não têm o mesmo núcleo: a regra de um não dá categoria da natureza errada ao outro (R7.6).
  - Nome de pessoa em Pix não passa pela remoção de cidade/UF: "Bezerra MA" fica inteiro.

### 5.10 Categorização e regras de memória

- **R7.1** Categoria sugerida: regra do usuário → regra de sistema → sem categoria.
- **R7.2** Ao mudar categoria (ou renomear), se há outros lançamentos com o mesmo nome, o app pergunta: **Só este / Este e os próximos / Todos**. "Este e os próximos" cria regra; "Todos" cria e atualiza os confirmados com a mesma descrição limpa. Sem outros, aplica só neste e oferece **"Criar regra"** num aviso. Dentro do Recebimento, continua perguntando e também aplica aos itens do lote.
- **R7.3** Regras do usuário vencem as de sistema; excluir regra não altera lançamentos.
- **R7.4** Lançamento sem categoria ao confirmar o lote vai para "Outros" (com aviso antes).
- **R7.5** Quando um par une manual e importado, o app **cria automaticamente uma regra** "descrição original do banco → descrição limpa e categoria do manual", se ainda não existir. Assim, na próxima fatura, o mesmo estabelecimento já vem com o nome e a categoria que o usuário usa. Par vinculado pela pessoa (R11.13) não cria regra: a escolha foi pontual. No BB, a regra guarda só o estabelecimento, sem data e hora (R6.4).
- **R7.6** Só se escolhe categoria da mesma natureza do lançamento: gasto ou entrada. Estorno é da natureza de gasto.

### 5.11 Parcelas

- **R8.1** Parcelas identificadas pelo texto (`2/10`, `Parcela 2/10`, `PARC 02/10`).
- **R8.2** Agrupamento: mesma conta, descrição limpa, total de parcelas e valor da parcela.
- **R8.3** Competência pela R1.3.
- **R8.4 [v0.2]** Projeção de parcelas futuras de compras importadas.

### 5.12 Tetos de gastos

- **R10.1** Um teto mensal por **categoria acompanhada** (R3.3).
- **R10.2** Tipos: **percentual** das entradas do mês ou **valor fixo**.
- **R10.3** Base do percentual: entradas confirmadas do mês, sem o Pix ligado a uma pessoa (R19.4) nem o resgate de investimento (R15.2); sem entradas, a **renda de referência** (T12); sem nenhuma, "Aguardando entradas". Como as entradas costumam chegar só com o extrato, a renda de referência pode ser cadastrada a qualquer momento (T12).
- **R10.4** Consumo = gasto da categoria no mês pela competência, contando manuais `aguardando`/`naoEncontrado` e importados, **sem duplicar conciliados**.
- **R10.5** Faixas: **Dentro** até 79% (`positive`) · **Atenção** 80–100% (`warning`) · **Estourado** acima de 100% (`danger`) · **Aguardando** sem base.
- **R10.6** Teto recorrente; alterar encerra o atual no mês anterior e cria um novo, sem reescrever meses passados.
- **R10.7** Tetos percentuais somando mais de 100% geram aviso, mas podem ser salvos.
- **R10.8** **Prévia no Recebimento** (resultado, "Impacto nos tetos"): como cada teto fica se o lote for confirmado, já considerando a conciliação (manuais unidos não somam de novo) e os "Não lançados".
- **R10.9** **Prévia no "+ Lançar"**: consumo atual → depois de salvar. Conta só o que pesa no mês: em compra parcelada, a primeira parcela; em transferência própria, nada.
- **R10.10** Avisos visuais dentro do app na v0.1; notificações ficam para depois.
- **R10.11** Sem acúmulo de sobra entre meses.
- **R10.12** **Ajuste arrastando** (T13, "Ajustar limites", e o editor de teto do T12). No T13 só vale no mês corrente, porque mudar o teto vale dele em diante (R10.6).
  - O valor anda em passos de **R$ 10** até R$ 1.000 e de **R$ 50** acima, sempre no passo mais próximo, com mínimo de R$ 10.
  - A régua termina no maior entre o dobro do limite, 1,5 vez o gasto e R$ 200, arredondado para cima no passo, e não muda durante o arrasto.
  - No T13 grava uma vez, ao soltar. No editor, arrastar só muda o rascunho; quem grava é "Salvar teto".
  - Em teto percentual grava o percentual equivalente sobre a base (R10.3) e mostra o valor recalculado dele, que pode diferir do passo por centavos. O arrasto para em 100% da base (nunca abaixo do mínimo de R$ 10); um teto que já passa disso só pode diminuir por ele, e a digitação aceita mais. Sem base, o T13 avisa e oferece trocar para valor fixo, e o editor fica só com o campo de percentual.

### 5.13 Privacidade e segurança

- **R13.1** Biometria (ou PIN do aparelho) ao abrir.
- **R13.2** Rebloqueio após 30 s em segundo plano; configurável.
- **R13.3** Conteúdo oculto fora do app, por sistema. **Android:** `FLAG_SECURE`, que esconde o conteúdo nos apps recentes e bloqueia capturas. **iOS:** uma cobertura sobre a janela (`PrivacyCover`) esconde o conteúdo no seletor de apps; o sistema não permite bloquear a captura de tela, então ela continua possível.
- **R13.4** Dados criptografados no aparelho; nada enviado a servidor. Nada sai do aparelho sem a pessoa mandar: o resumo de uma pessoa (R19.9) e qualquer exportação só saem por ação dela, com prévia. Fora do banco cifrado ficam só o resumo do widget da tela inicial, enquanto houver um (R21.2), e a fila de avisos do banco, que é cifrada com uma chave do próprio aparelho e guarda o aviso só até o app abrir, no máximo 200 avisos e 30 dias (R14).
- **R13.5** Modo discreto: valores ocultos (`R$ ••••`), estado lembrado. Vale também para a meta, o anel, o guardado e o card de investimentos (R15), inclusive para leitor de tela, e para o widget da tela inicial (R21.3).
- **R13.6** Apagar todos os dados, com confirmação dupla.

### 5.14 Ritmo do mês

- **R20.1** A curva é o gasto acumulado por dia da compra. Usa as mesmas somas do gasto do mês (R2, R11.6): o último ponto de um mês passado é igual ao total de gastos.
- **R20.2** Parcela (R1.3) e dia inexistente no mês: vale o dia da compra, limitado ao último dia do mês.
- **R20.3** Estorno abate no dia dele; a curva pode descer.
- **R20.4** No mês atual a curva vai até hoje. Lançamento com data futura fica fora da curva até o dia chegar, mas segue no total do mês.
- **R20.5** Projeção linear em centavos inteiros: gasto até hoje × dias do mês ÷ dia de hoje, arredondada para o centavo mais próximo e nunca menor que o já lançado no mês.
- **R20.6** Sem projeção em mês passado, sem gasto ou antes do dia 3.
- **R20.7** `vs mês anterior` sobrepõe a curva do mês anterior ao selecionado. O chip vem desligado. Ligado:
  - A curva anterior tem cor própria (`comparison`), é contínua e termina num ponto; tracejada é só a projeção. Uma legenda diz qual é qual.
  - Uma frase diz a diferença até o mesmo dia: "R$ 120,00 a menos que em novembro até o dia 28" ("a mais" quando gastou mais; sem diferença, diz que está igual). O dia é o último da curva mostrada (R20.4); se o mês anterior for mais curto, a conta dele para no último dia que tem. O leitor de tela ouve a mesma frase.
  - No modo discreto (R13.5) nenhum valor da curva aparece, nem a frase, nem para leitor de tela.

### 5.15 De quem é essa compra?

- **R19.1** Todo gasto é da pessoa dona do app, salvo marcação. Pode ser de outra pessoa por inteiro ou em parte. A parte de cada pessoa tem o sinal do lançamento, nunca é zero, uma pessoa aparece uma vez só e a soma das partes não passa do valor. Na divisão igual entre a dona e outras pessoas, as partes somam exatamente o total em centavos e a sobra do arredondamento fica com a dona.
- **R19.2** Só a parte da dona entra em gastos, categorias, estabelecimentos, contas, tetos (R10), gráficos, ritmo (R20), investido (R15) e Livre no mês (R2.3). Compra inteira de outra pessoa não cria linha em categoria nem em estabelecimento. A conferência com o banco, a conciliação, a deduplicação e o total da fatura usam sempre o valor cheio.
- **R19.3** A parte dos outros vira **a receber**, fora de Entradas. A dívida de uma pessoa é a soma das partes dela com o sinal trocado, só nos lançamentos que contam (§5.2): staging (R4.3), manual conciliado (R11.6), transferência própria (R2.2) e pagamento de fatura ficam fora, mesmo que tenham partes gravadas. Transferência própria e pagamento de fatura não podem ter partes. A dívida nasce sempre da marcação de um lançamento: o **"Adicionar"** de "A receber" (T02 e T15) é um atalho que pergunta a pessoa e abre o "+ Lançar" com ela (T06). O que é salvo aumenta a dívida dela e não soma nos gastos da dona (R19.2).
- **R19.4** Entrada ligada a uma pessoa é sempre inteira dela: a parte é o valor todo. Ela abate a dívida, não conta como renda nem entra na base dos tetos percentuais (R10.3). Pagamento parcial deixa saldo; pagamento a mais vira crédito da pessoa (saldo negativo).
- **R19.5** Parcelas seguintes herdam a marcação. Ao mudar, o app pergunta se vale só para esta ou para esta e as próximas.
- **R19.6** Ao conciliar (R11), a marcação do manual passa para o importado e o manual guarda a dele. Vale mesmo que o importado já tenha sido marcado na conferência; se o manual não tem partes, fica a do importado. Se o valor mudou (gorjeta), as partes são refeitas na mesma proporção, com arredondamento para baixo e a sobra com a dona. Se a compra era inteira de outras pessoas, continua inteira e soma exato. Parte que chega a zero sai. Parcelas absorvidas (R11.5) somam as partes por pessoa no importado. Desfazer (R11.10, R11.11) restaura o manual com as partes originais. Ao separar (R11.10) um manual que tem partes, o importado que continua perde todas as dele (e a marca "só esta"); se o manual não tem partes, a marcação do importado fica.
- **R19.7** Estorno abate cada parte na mesma proporção: o app propõe as partes do estorno, de sinal contrário, e a pessoa pode ajustar. Estorno maior que a dívida deixa a pessoa com crédito.
- **R19.8** "Não vou receber" devolve o valor ao gasto da dona, no mês da compra (R1). O pagamento já feito cobre as compras mais antigas; o que falta sai das partes das compras mais novas para as mais antigas, pelo mês de competência. O que já voltou em estorno do mesmo estabelecimento não volta de novo. Com saldo zero ou crédito, não faz nada. Depois dele o saldo da pessoa é exatamente zero.
- **R19.9** O resumo compartilhado traz só as compras daquela pessoa, nunca o total da fatura nem compras de outros, com prévia antes de enviar. Leva o nome dela, o que deve até este mês e, de cada lançamento em aberto (depois da última vez em que o saldo zerou), a data, a descrição limpa, a parcela e a parte dela; pagamento sai só como "Pagamento". O que falta em parcelas futuras vai à parte, fora do valor cobrado. Nunca leva outra pessoa, a parte da dona, o valor cheio, a conta, a categoria, a observação nem a descrição original do banco: lançamento sem descrição própria sai como "Compra", e Pix ou transferência ainda com o texto do banco sai como "Pix ou transferência", sem o nome do favorecido (boleto, "Boleto"). O que a pessoa escreveu na descrição sai como está. No mesmo dia, a ordem é pagamento, compra e estorno. No modo discreto (R13.5), o envio pede para desligá-lo antes.
- **R19.10** Nomes ficam só no aparelho e no backup cifrado; o arquivo da IA mostra "outra pessoa".
- **R19.11** Pessoa com partes não se apaga, só se arquiva; apagar todos os dados (R13.6) leva pessoas e partes.

### 5.16 Investimentos

- **R15.1** Investimento é um **terceiro lado do mês**, ao lado de gasto e entrada, definido pela categoria de sistema: **"Investimento"** (natureza gasto, os aportes) e **"Resgate de investimento"** (natureza entrada). Nenhuma das duas pode ser acompanhada (sem teto) nem arquivada. Outra categoria não conta como investimento, e "Rendimentos" continua Entrada comum: rendimento é dinheiro novo.
- **R15.2** O aporte não entra em Gastos (nem em categoria, conta, estabelecimento, teto ou ritmo); o resgate não entra em Entradas nem na base dos tetos percentuais (R10.3). O **investido líquido** do mês é aportes − resgates, e **Livre no mês = entradas − gastos − investido líquido**: resgate maior que o aporte aumenta o livre. Valem as exclusões de sempre (staging, R4.3; manual conciliado, R11.6; transferência própria, R2.2) e a parte da dona (R19.2).
- **R15.3** A **meta** é mensal e única. Não há histórico: vale a atual em qualquer mês mostrado. O progresso é o investido líquido do mês sobre a meta, de 0 a 100%: líquido negativo é 0, acima da meta é 100%, e sem meta não há progresso. Guardar e resgatar o mesmo valor no mês não cumpre a meta.
- **R15.4** **Guardado (estimado)** é o investido líquido acumulado até o mês mostrado, inclusive. Pode ficar negativo (resgate de dinheiro guardado antes do app). O app não vê o rendimento dentro da corretora, e a tela diz isso.
- **R15.5** **Reconhecimento ao receber um arquivo:** só na conta corrente e só nos tipos compra, entrada e transferência; o texto do banco diz que é investimento e o sinal decide entre as duas categorias (saída = aporte, entrada = resgate). Ordem: regra da pessoa (R7.3), investimento, regra de sistema, tipo. Compra no cartão, Pix a uma pessoa, rendimento da conta, IOF, tarifa e estorno não viram investimento.
- **R15.6** Investimento não tem partes de outras pessoas (R19): o lançamento de investimento não aceita pessoa, e trocar para Investimento um lançamento com pessoa é recusado com o motivo. No "+ Lançar", com Investimento escolhido, "De quem é" some e a marcação não é gravada, mas volta se a pessoa trocar de categoria; em "Todos" (R7.2), o manual conciliado que tem pessoa fica como está.

### 5.17 Widget na tela inicial

Só no Android. É um resumo que se vê sem abrir o app, e um atalho para lançar.

- **R21.1** Mostra o **gasto acompanhado do mês corrente** sobre a **soma dos tetos**, os mesmos números do bloco Acompanhados do Início (R10.4), e nunca o mês escolhido no seletor. A barra é o gasto sobre os tetos, com as faixas de R10.5 e cheia no máximo em 100%. Sem teto, mostra só o gasto, sem barra; sem categoria acompanhada, convida a escolher.
- **R21.2** O widget nunca abre o banco. O app grava para ele, na área privada do próprio app e fora do banco cifrado, só o mês, o nome do mês, o texto do valor, a porcentagem e a faixa. O resumo só existe com um widget na tela: sem nenhum, é apagado. Também é apagado ao apagar todos os dados (R13.6) e enquanto o onboarding (T01) não foi feito. O app atualiza o resumo quando os números mudam, mesmo com a tela bloqueada: o que está no widget fica visível a quem vê a tela inicial.
- **R21.3** No modo discreto (R13.5) o resumo leva só `R$ ••••`, sem porcentagem nem faixa, e o número real não fica gravado para o widget. Ligar ou desligar o modo atualiza o widget na hora.
- **R21.4** Virado o mês sem o app ter sido aberto, o widget não mostra o mês velho: pede para abrir o Vilanance. A troca pode levar algumas horas depois da virada.
- **R21.5** O **"+"** abre o T06 depois do T00 (R13.1), uma vez só por toque; se a autenticação falhar, o pedido continua valendo. Sem onboarding, abre o T01 e o pedido é descartado. Com o T06 já aberto, não abre outro nem apaga o que foi digitado. Tocar no resto do widget só abre o app. O widget não vai para a tela de bloqueio do aparelho.

### 5.18 Sugestões pelas notificações do banco

Só no Android. O app do banco avisa uma compra, o Vilanance lê o aviso no próprio aparelho e o mostra como **sugestão**, que a pessoa aceita ou descarta. O extrato continua sendo a fonte da verdade: aviso perdido chega por ele.

- **R14.1** Só são lidos os avisos do Nubank (`com.nu.production`) e do Banco do Brasil (`br.com.bb.android`). Os demais são descartados sem gravar, assim como o aviso sem `R$`, para nunca guardar código de verificação. Viram sugestão a compra no crédito, a compra no débito e o Pix ou transferência enviada. Pix recebido, estorno, compra recusada, fatura e propaganda são ignorados: chegam pelo extrato. No Nubank, compra sem "débito" no texto é no crédito; no BB, compra sem tipo fica sem tipo.
- **R14.2** A sugestão não entra em soma, teto nem gráfico até ser aceita.
- **R14.3** A sugestão aceita vira um **lançamento manual normal** e concilia por R11. A conta sai do banco e do tipo: se só uma conta ativa serve, é usada; se nenhuma ou várias servem, a pessoa escolhe ao aceitar. No Pix, o manual leva o nome da categoria (R9.3) e o favorecido vai para a observação, para nunca sair no resumo de cobrança (R19.9).
- **R14.4** O mesmo aviso entra uma vez só: a chave é a do aviso no Android mais o horário dele. De reserva, o mesmo texto do mesmo app em até 5 minutos é repetido, qualquer que seja a situação da sugestão. Duas compras iguais nesse intervalo podem virar uma só; a outra chega pelo extrato.
- **R14.5** A categoria é sugerida pelas regras de estabelecimento (R7), calculada na hora de mostrar. Sem categoria, aceitar abre o seletor; fechar o seletor não aceita nada.
- **R14.6** Vem **desligado**. Ligar mostra antes uma tela que explica o que é lido, o que é guardado e que nada sai do aparelho, e só então pede a permissão do Android. Ligado = opção do app e permissão do Android. Aviso anterior à ativação é ignorado. Desligar apaga a fila de avisos ainda não lidos; as sugestões já na lista ficam.
- **R14.7** Sugestão com um lançamento igual já existente (mesma conta e valor, até 3 dias de diferença, um para um) mostra **"Parece já lançado"** e pede confirmação para aceitar. Na parcelada, o total é comparado com a primeira parcela vezes o número delas.
- **R14.8** O extrato vence. A sugestão com data mais de 3 dias antes do fim da cobertura da conta (R12.1) sai da fila, porque aceita ela não conciliaria mais. Nos 3 últimos dias cobertos ela fica, com o aviso **"Pode já estar no extrato"** e confirmação, porque a compra pode vir só no arquivo seguinte (R11.3). Desfazer o recebimento a devolve.
- **R14.9** O aviso com valor que o app não entendeu não some calado (R4.5): o texto fica no banco cifrado (os últimos 20, por até 30 dias) e aparece no T18, só para leitura. Dos avisos entendidos o texto não é guardado.
- **R14.10** Como a conciliação roda uma vez por lote (R11.1), a sugestão da conta de um lote em staging, com data até o fim do período dele, fica **retida** ("Aguardando o recebimento") e não pode ser aceita até o lote ser confirmado ou descartado.

As regras R14.7, R14.8 e R14.10 valem de novo na hora de aceitar, com a conta que a pessoa acabou de escolher.

---

## 6. Categorias iniciais

Categorias de sistema não podem ser excluídas, só renomeadas, recoloridas, arquivadas ou ter o acompanhamento alterado; as duas de investimento (R15.1) não se arquivam nem se acompanham.

### Gastos

| Categoria | Exemplos | Acompanhada por padrão |
|---|---|---|
| Restaurantes e Delivery | iFood, restaurantes, bares, cafés | **Sim** |
| Lazer | Cinema, shows, saídas, jogos, passeios | **Sim** |
| Compras | Roupas, eletrônicos, compras online, marketplace | **Sim** |
| Mercado | Supermercado, atacarejo, padaria, feira | Não |
| Transporte | Uber, 99, combustível, estacionamento, ônibus | Não |
| Moradia | Aluguel, condomínio, IPTU, manutenção | Não |
| Contas e Serviços | Luz, água, gás, internet, celular | Não |
| Assinaturas | Netflix, Spotify, apps, nuvem | Não |
| Saúde | Farmácia, consultas, exames, plano | Não |
| Educação | Cursos, livros, faculdade | Não |
| Cuidados Pessoais | Barbearia, salão, cosméticos, academia | Não |
| Viagem | Passagens, hospedagem | Não |
| Pets | Ração, veterinário, pet shop | Não |
| Presentes e Doações | Presentes, dízimo, ofertas | Não |
| Tarifas e Juros | IOF, anuidade, juros, tarifas | Não (não pode ser acompanhada) |
| Transferências | Pix/TED para terceiros | Não |
| Fatura não detalhada | Pagamento de fatura de cartão não cadastrado | Não (não pode ser acompanhada) |
| Investimento | Aplicação em RDB, CDB, caixinha (R15.1) | Não (não pode ser acompanhada) |
| Outros | Fallback | Não |

### Entradas

Salário · Freelance · Rendimentos · Reembolsos · Outras Entradas · Resgate de investimento (R15.1).

---

## 7. Mapa de telas e navegação

### Inventário

| ID | Tela | Tipo | Acesso |
|---|---|---|---|
| T00 | Bloqueio | Tela cheia | Ao abrir e ao voltar do segundo plano |
| T01 | Onboarding | Fluxo em 3 passos | Primeira execução |
| T02 | Início (Dashboard) | Aba | Barra inferior |
| T03 | Extrato | Aba | Barra inferior; atalhos do Início e do T13 |
| T04 | Detalhe do lançamento | Tela empilhada | T03, Recebimento |
| T05 | Recebimento (escolher arquivo + resultado numa tela) | Tela cheia | Início; "Importar extrato" no T08; T11 (retomar); T01; share sheet |
| T06 | **+ Lançar** (formulário manual) | Bottom sheet em tela cheia | **Botão "+"** acima da barra, nas 3 abas; "Adicionar" de A receber (T02, T15) |
| T07 | Ajustes | Aba | Barra inferior |
| T08 | Contas | Tela empilhada | T07 |
| T09 | Categorias | Tela empilhada | T07 |
| T10 | Regras de estabelecimentos | Tela empilhada | T07 |
| T11 | Histórico de recebimentos | Tela empilhada | T07 |
| T12 | Tetos e categorias acompanhadas | Tela empilhada | T07; Início |
| T13 | Análise por Categorias e Limites | Tela empilhada | Início |
| T14 | Investimentos (meta em anel) | Tela empilhada | T07; Início |
| T15 | Pessoas e detalhe de uma pessoa | Telas empilhadas | T07; Início |
| T16 | Widget | Widget na tela inicial (só Android) | Lista de widgets do sistema |
| T17 | Para revisar | Tela empilhada (só Android) | Início |
| T18 | Sugestões do banco | Tela empilhada (só Android) | T07 |
| D01 | Diálogo "Aplicar para outros" | Diálogo | T04, Recebimento |

### Navegação principal

Barra inferior flutuante com 3 abas, **Início · Extrato · Ajustes**, e o botão **"+"** acima dela, à direita.

- **"+"** é a ação do dia a dia: abre o T06 nas 3 abas. Some apenas durante a seleção múltipla do Extrato, para não cobrir a lista.
- Não há aba de recebimento. Importar o arquivo do banco, a ação do fechamento, começa no Início (a exclamação do cabeçalho, R12.3, e o card "Continuar recebimento"), no detalhe de uma conta (T08, "Importar extrato") ou no compartilhamento do sistema.
- Lote pendente aparece no card "Continuar recebimento" do Início.
- O mês é um só para Início, Extrato, T13 e T14: trocar numa tela troca nas outras.

```mermaid
flowchart TD
    Start([Abrir app]) --> T00[T00 Bloqueio]
    T00 -->|1ª execução| T01[T01 Onboarding]
    T00 --> T02
    T01 --> T02[T02 Início]

    Share([Share sheet do Android ou do iOS]) --> T00
    T00 -.->|arquivo recebido| T05

    Widget([T16 Widget]) --> T00
    T00 -.->|+ do widget| T06

    NAV{{Barra inferior: 3 abas}}
    T02 --> NAV
    NAV --> T02
    NAV --> T03[T03 Extrato]
    NAV --> T07[T07 Ajustes]
    NAV -->|+| T06[T06 Lançar]

    T02 -->|Receber, Continuar| T05[T05 Recebimento]
    T02 -->|Adicionar em A receber| T06
    T02 -->|A receber| T15
    T15 -->|Adicionar| T06
    T02 -->|Gerenciar| T12
    T02 -->|Por categoria, Entradas| T13[T13 Análise]
    T13 -->|Ver no Extrato| T03
    T02 -->|Card de investimentos| T14[T14 Investimentos]
    T14 --> T04
    T02 -->|N para revisar| T17[T17 Para revisar]
    T03 --> T04[T04 Detalhe]
    T04 --> D01[D01 Aplicar para outros]

    subgraph Receb [T05 Recebimento]
        E1[Escolher arquivo] --> E2[Resultado]
    end
    E2 -->|Confirmar e fechar período| T02

    T07 --> T08[T08 Contas]
    T07 --> T09[T09 Categorias]
    T07 --> T10[T10 Regras]
    T07 --> T11[T11 Histórico]
    T07 --> T12[T12 Tetos]
    T07 --> T14
    T07 --> T15[T15 Pessoas]
    T15 --> T04
    T07 --> T18[T18 Sugestões do banco]
    T08 -->|Importar extrato| T05
```

---

## 8. Especificação das telas

Formato: **Objetivo · Como se chega · O que mostra · O que o usuário pode fazer · Regras · Estados · Para onde vai**

---

### T00 — Bloqueio

**Objetivo:** impedir acesso sem autenticação.

**Como se chega:** ao abrir o app; ao voltar do segundo plano após o tempo configurado; antes de processar um arquivo do share sheet; antes de abrir o T06 pedido pelo "+" do widget (R21.5).

**O que mostra:** nome do app e o prompt de biometria. Nenhum dado financeiro.

**Ações:** autenticar; "Desbloquear" para reabrir o prompt.

**Regras:** R13.1–R13.3.

**Para onde vai:** T01 (primeira vez), T05 (veio do share sheet), T06 (veio do "+" do widget) ou a última tela.

---

### T01 — Onboarding

**Objetivo:** deixar o app pronto para receber a primeira fatura ou o primeiro lançamento.

**Passos:**
1. **Boas-vindas e proteção:** "Todos os seus gastos, em todos os seus bancos, em um lugar só.", os dois caminhos (receber a fatura ou o extrato dos bancos e lançar à mão o que quer controlar) e o aviso de que nenhum dado sai do aparelho. Na mesma tela, interruptor para ativar a biometria (pode pular).
2. **Contas:** marcar Nubank Cartão, Nubank Conta, BB Cartão, BB Corrente; dias de fechamento e vencimento dos cartões. A Carteira é criada automaticamente.
3. **Pronto:** "Receber fatura ou extrato" (abre T05) ou "Lançar um gasto" (abre T06), com o mesmo peso, ou "Depois".

O acompanhamento já nasce com o padrão de R3.2; tetos e renda de referência se configuram depois (T12).

**Regras:** R3.2, R13.1.

---

### T02 — Início (Dashboard)

**Objetivo:** responder em 5 segundos: **"quanto já gastei do que eu quero controlar?"** e, depois do fechamento, **"quanto gastei no total e com o quê?"**

**Como se chega:** aba Início; após confirmar um lote ou salvar um lançamento.

**O que mostra (cards, de cima para baixo, nesta ordem em todo status):**
1. **Cabeçalho:** mês (seletor por setas ou arrastando, um mês por gesto, até o corrente; o mesmo do Extrato e do T13), a exclamação de arquivo faltando, só quando falta algo (R12.3), e botão de modo discreto.
2. **Acompanhados:**
   - Total gasto nas categorias acompanhadas e soma dos tetos ("R$ 812,40 de R$ 1.350,00").
   - Uma barra por categoria acompanhada (com teto) ou só o valor (sem teto), ordenadas da mais consumida para a menos.
   - Atalho "+ Lançar" contextual em cada linha (abre T06 com a categoria preenchida).
   - Contagem discreta: "6 lançamentos aguardando fatura".
3. **Hero, todos os bancos:**
   - Gastos totais com o status: **Em andamento** · **Parcial** · **Completo** (R12).
   - Com compra de outra pessoa no mês, o destaque é a parte da dona (R19.2) e a linha de baixo soma a dos outros: "R$ 3.200,00 com a parte dos outros". Só aparece quando essa parte é positiva.
   - Entradas e **Livre no mês** (R2.3); havendo aporte ou resgate no mês, também **Investido**, o líquido (R15.2).
   - Curva do ritmo do mês e projeção (R20).
   - Chip `vs mês anterior`: liga e desliga a curva do mês anterior (R20.7).
   - Variação do total vs mês anterior, em texto (só entre meses completos).
4. **Ação pendente**, um card só, nesta ordem: o lote em staging ("Continuar recebimento"); depois as sugestões na fila ("N para revisar", que abre T17, só no Android, R14). Sem nenhum dos dois, o card não aparece: o arquivo que falta é a exclamação do cabeçalho.
5. **Investimentos** (R15): anel pequeno da meta e o investido líquido do mês; tocar abre T14. Só existe com meta definida ou algum investimento já lançado.
6. **A receber** (R19.3): o que cada pessoa deve até este mês, somando os meses anteriores, inclusive a arquivada; as três maiores dívidas primeiro, com o total de todas no título quando houver mais de uma pessoa, e "Ver todas". Não muda com o mês escolhido e aparece também em mês sem lançamentos. Quem só tem crédito ou parcelas futuras não entra. O card aparece sempre, com **"Adicionar"** (R19.3); sem ninguém devendo, diz "Ninguém te deve agora". Enquanto carrega, não ocupa espaço. Falha na leitura é dita no próprio card.
7. **Por categoria:** barra empilhada do mês inteiro + lista das 5 maiores (acompanhadas e não acompanhadas, com o rótulo "Acompanhada" nas primeiras). O percentual é sobre a soma das categorias com gasto positivo. Tocar numa linha abre T13 já com a folha dessa categoria; com mais de 5, "Ver todas" abre T13.
8. **Por conta:** quanto saiu de cada conta, sem os aportes (R15.2); é o bloco que mostra os vários bancos num lugar só.

**Ações:** trocar mês; modo discreto; tocar numa linha de Acompanhados → T03 filtrada; Por categoria e "Ver todas" → T13; tocar em Entradas → T13 em Entradas; exclamação → resumo do que falta, e o "Receber" dele fecha o resumo e abre T05; "Adicionar" em "A receber" → a folha "Quem vai te pagar?" e depois T06; "Gerenciar" → T12; card de investimentos → T14; "+" numa linha → T06 com a categoria; "N para revisar" → T17; tocar numa pessoa de "A receber" → T15 no detalhe dela; "Ver todas" do mesmo card → T15.

**Regras:** R1, R2, R10.4, R10.5, R11.6, R12, R13.5, R14, R15, R19.2, R19.3, R20.

**Estados:**
- Início do mês sem lançamentos: bloco Acompanhados com barras vazias e "Nenhum gasto acompanhado ainda. Toque em + Lançar quando gastar."
- Nenhuma categoria acompanhada: convite para escolher em T12.
- Mês só com aporte ou resgate não é mês vazio.
- Acompanhados é o primeiro card também no mês vazio.
- Sem nenhum dado: estado vazio com "Lance seu primeiro gasto".

---

### T03 — Extrato

**Objetivo:** encontrar, conferir e corrigir lançamentos.

**Como se chega:** aba Extrato; linha de Acompanhados no Início; "Ver no Extrato" no T13.

**O que mostra (de cima para baixo):**
- Cabeçalho com o mês, o mesmo do Início e do T13.
- Busca (descrição limpa, original e valor) e botão de **filtros avançados**, com o número de filtros ativos.
- **Filtros avançados** (folha): no alto, **Contas** ("Todas as contas" por padrão; aceita várias, e conta arquivada escolhida continua aparecendo); depois origem (manual, importado), situação da conciliação (aguardando fatura, não encontrado, não lançado, conciliado) e "Transferências" (enviadas, recebidas, entre contas e pagamento de fatura). As contas escolhidas entram no número de filtros ativos. "Não lançado" é o da R11.9: gasto importado sem par, em categoria acompanhada. Situação da conciliação e "Conferir" se excluem. Não há filtro de data: o mês já é o recorte.
- **Categorias:** fileira rolável de badges com o nome embaixo, com check nas escolhidas, "Todas" quando nenhuma filtra e várias aceitas. Segue o tipo: em **Gastos**, só as de gasto; em **Entradas**, só as de entrada; em **Tudo** e **Conferir**, todas. As de investimento ficam fora de Gastos e Entradas (R15.2); "Sem categoria" vale em todos. Trocar o tipo tira do filtro a categoria incompatível e mantém a compatível. Categoria em filtro aparece na fileira mesmo arquivada ou vinda do T13.
- **Tipo** e faixa de resultado, na mesma linha. O tipo é uma pílula com a opção atual ("Tudo ▾"); tocada, expande `Tudo · Gastos · Entradas · Conferir` no lugar e recolhe ao escolher. Gastos e Entradas seguem o §5.2: Pix a terceiros e estorno ficam em Gastos; pagamento de fatura, transferência própria e investimento (R15.2), em nenhum. Investimento só aparece em **Tudo**, não entra no total do dia nem na faixa de resultado. **Conferir** reúne só os **"Não encontrado"** (R11.8), o que pede decisão, com contador em `warning`, visível também na pílula recolhida quando há pendência. "Manter" tira o lançamento da conta. Aguardando fatura e Não lançado são informativos e ficam só nos filtros avançados.
- Faixa de resultado ("N lançamentos · gastos R$ X", gastos líquidos; no segmento Entradas, "entradas R$ X"; em Tudo e Conferir, os gastos) e "Limpar filtros", que não muda o mês; estado vazio quando nada passa.
- Lista agrupada por dia, com total do dia.
- **Compra de outra pessoa** (R19.2): a linha destaca a parte da dona (R$ 0,00 quando é toda de outra; Pix ligado a uma pessoa, em cor neutra), apoia com o valor cheio ("de R$ 120,00"; o positivo, como estorno ou Pix, leva sinal: "de +R$ 120,00") e diz "De Ana", "Dividida com Ana", "Dividida com Ana e Bia" ou "Dividida com 3 pessoas" ("Com outra pessoa" se os nomes não puderem ser lidos). A busca por valor usa o valor cheio.
- Etiquetas por item: `2/10`, **"Aguardando fatura"** (manual `aguardando`), **"Não encontrado"** (`naoEncontrado`, em `warning`), **"Conciliado"** (ícone discreto de vínculo), "Entre contas".

Categorias somam entre si (uma **ou** outra), e contas também; categoria e conta se cruzam (categoria **e** conta).

**Ações:** tocar → T04; seleção múltipla (mudar categoria, marcar entre contas, excluir). Um só selecionado é excluído na hora, com "Desfazer"; vários pedem confirmação (R9.13). Com gastos e entradas juntos, trocar categoria só avisa "Selecione só gastos ou só entradas" (R7.6). Trocar o mês ou qualquer filtro limpa a seleção.

> O "+ Lançar" é o botão "+" acima da barra inferior; ele some durante a seleção múltipla.

**Regras:** R2, R2.2, R7.2, R7.6, R9.6, R9.13, R11, R15.2.

---

### T04 — Detalhe do lançamento

**Objetivo:** ver tudo sobre um lançamento e corrigi-lo.

**O que mostra:**
- Descrição limpa, valor, tipo, data, conta, fatura, categoria, parcela (com atalho para as outras).
- Descrição original (importados).
- **Bloco de conciliação**, conforme o caso:
  - Manual aguardando: "Aguardando a fatura do Nubank Cartão". É aqui, e não no "+ Lançar", que o app diz onde o lançamento será conferido.
  - Manual na Carteira: "Dinheiro: não será conferido", sem ação (R11.12).
  - Manual não encontrado: "Não apareceu na fatura de outubro" + ações Manter / Mudar conta / Excluir.
  - Importado conciliado: "Lançado por você em 12/10 como R$ 80,00 · Cinema" + ação **"Separar"** (R11.10).
- Origem: lote e data do recebimento, ou "Lançado por você em DD/MM".
- **De quem é** (R19), logo abaixo do valor; em entrada, "De quem veio": "Sua" (entrada: "De ninguém"), "De Ana", "Ana deve R$ 40,00" (estorno: "Abate R$ 40,00 de Ana") ou "Dividida com 3 pessoas". Tocar abre a folha "De quem é essa compra?".

**Ações:** editar descrição e categoria (→ D01 quando há outros com o mesmo nome, R7.2; categorias só da natureza do lançamento, R7.6); editar valor, data e conta **só em manuais não conciliados**; marcar transferência própria; observação; excluir, sem diálogo: fecha o detalhe e avisa "Lançamento excluído" com "Desfazer" (R9.13).

**Regras:** R7.2, R7.6, R9.13, R11.6, R11.8, R11.10, R11.12, R19.

**Folha "De quem é essa compra?"** (T04, T05, T06 e o "Adicionar" de A receber):
- "Minha", as pessoas ativas (e a arquivada que já está na compra), "Nova pessoa" e "Dividir". Um toque numa pessoa leva a compra inteira para ela; a pessoa criada ali já fica escolhida, e nome repetido usa a que existe (R19.11).
- **Dividir:** marcar quem participa. Partes iguais, com a sobra na sua parte, ou um valor por pessoa; "Concluir" não libera se a soma passar do valor (a folha diz quanto passou) ou faltar um valor. Sem valor digitado ainda, só partes iguais.
- No "Adicionar" de A receber (T02, T15), o título é **"Quem vai te pagar?"**, sem "Minha" e sem "Dividir". Fechar sem escolher não abre o "+ Lançar".
- Em entrada: "De quem veio?", com "De ninguém", as pessoas e "Nova pessoa", sem "Dividir" (R19.4).
- No modo discreto os valores ficam escondidos.

---

### D01 — Diálogo "Aplicar para outros"

"Aplicar para outros lançamentos de 'Uber'?" com a contagem de afetados e as opções **Só este · Este e os próximos · Todos**. Fora do Recebimento, só abre quando há outros lançamentos com o mesmo nome (R7.2).

---

### T05 — Recebimento

**Objetivo:** fechar o período com o arquivo do banco, **conciliando** o que já foi lançado à mão — em **duas telas**: escolher o arquivo e ver o resultado.

**Como se chega:** no Início, pelo "Receber" do resumo da exclamação (R12.3) ou por "Continuar recebimento"; no detalhe de uma conta (T08), por "Importar extrato" ou "Continuar recebimento"; no Histórico (T11), ao retomar um lote; no fim do T01; pelo share sheet. Sair devolve à tela de onde a pessoa veio; sem tela anterior, ao Início.

**De quem é a compra** (R19): os novos do arquivo têm um chip ao lado do de categoria, que abre a folha do T04. A parcela que herda a marcação já mostra de quem é antes de confirmar.

**Estrutura comum:** sem indicador de etapas; Sair (X) mantém o lote em staging (R4.8) e "Continuar recebimento" (card no Início, botão no T08) reabre o resultado; menu → "Descartar recebimento".

> **Sem lote pendente**, a tela mostra "Escolher arquivo" e, abaixo, a cobertura de cada conta ("Nubank Cartão: recebido até 25/10"), cada uma com o seu botão **Receber**, que sugere a conta (R4.2). Com lote pendente, ela abre no resultado (R4.8) e não se começa outro (R4.7).

#### Escolher arquivo
- "Escolher arquivo" (CSV, OFX) ou arquivo vindo do share sheet.
- Validações: arquivo repetido (R5.1), lote pendente (R4.7), formato, detecção da conta (R4.2).
- Ajuda "Como exportar do meu banco".
- Ao ler o arquivo com sucesso, o lote vai para staging e a tela de resultado abre já conciliada (R11.1).

#### Resultado ⭐
**Objetivo:** garantir que nada conte duas vezes, mostrar o que escapou do controle e deixar a pessoa fechar o período — pedindo decisão **só** do que precisa dela.

O resultado tem **duas camadas**. A primeira é sempre visível e traz só o que pede a atenção da pessoa; a segunda, atrás de um botão, guarda o que já está certo.

**Sempre visível**, de cima para baixo:

1. **Card de resumo:** quantos lançamentos do arquivo entram, quantos foram unidos aos seus e o total de gastos deles (sem pagamento de fatura nem transferência própria). Os desmarcados e os "já existe" (R5.3) não contam; o total lido fica em Detalhes da leitura. Em uma linha: "5 lançamentos depois de 25/10 aguardam a próxima fatura".
2. **Impacto nos tetos** (R10.8): antes → depois, só se algum teto mudar de faixa.
3. **Decisões da pessoa** (cada bloco só aparece se tiver itens):
   - **Precisam de confirmação** (pares sugeridos, R11.3/R11.5): lado a lado o que o usuário lançou e o que veio do banco, com a diferença destacada ("Lançado R$ 80,00 em 12/10 · Fatura R$ 82,50 em 12/10 · + R$ 2,50"). Pré-selecionado "Unir"; ação "São gastos diferentes".
   - **Vinculados por você** (R11.13): o par com a diferença de data e de valor e a ação "Desfazer vínculo".
   - **Não encontrados na fatura** (R11.8): manuais dentro do período sem par, com Manter / Vincular / Mudar conta / Excluir (com confirmação, R9.13).
   - **Novos para conferir:** importados sem par que estão sem categoria ou marcados como possível duplicata / já existente (R5), com checkbox, descrição limpa e original, chip de categoria e valor.
4. **Aviso** se o total da fatura não conferir com o do arquivo.

**Atrás de "Ver todos os N lançamentos"** (N são os lidos no arquivo), num botão só, que abre tudo de uma vez:

5. **Novos sem pendência** — o resto dos novos, com a mesma lista (checkbox e categoria editáveis, R5.4).
6. **Unidos automaticamente** (R11.2) — pares com a ação "Separar" (R11.10).
7. **Não lançados** (R11.9) — gastos de categorias acompanhadas que vieram só na fatura. Informativo: "Você não tinha lançado estes 3 gastos de Restaurantes e Delivery".
8. **Detalhes da leitura** — conta (com "Trocar"; a conciliação roda de novo e desfaz os vínculos, R5.5/R11.13), período, "87 lidos, 2 ignorados" com as linhas ignoradas (R4.5) e a conferência do total da fatura.
9. Botão de texto "Esqueceu algo? Adicionar lançamento" (R4.10) e os lançamentos adicionados agora.
10. **O que confirmar faz:** ajustes de valor (R11.7), descartados, regras novas (R7.5) e itens sem categoria que vão para "Outros" (R7.4) — só as linhas com valor. O resumo se recalcula a cada decisão.
11. **Impacto nos tetos** (R10.8) completo, e o **status de cada mês do período** (R12), depois de confirmar: "Outubro: falta a fatura de novembro para os dias 26 a 31" ou "Outubro completo".

Sem nenhuma pendência, a tela é o card de resumo, o botão "Ver todos os N lançamentos" e "Confirmar e fechar período".

**Rodapé fixo:** **"Confirmar e fechar período"** → confirma o lote, aplica os pares, cria as regras da R7.5, abre o Início no mês.

---

### T06 — + Lançar

**Objetivo:** registrar um gasto acompanhado em **5 segundos**.

**Como se chega:** botão "+" acima da barra inferior (nas 3 abas); "+" numa linha do bloco Acompanhados (categoria já preenchida); "+" do widget (T16), depois do T00; "Adicionar" de A receber, no Início e em Pessoas (a pessoa já escolhida).

**O que mostra** (folha em altura total, sem o teclado do sistema; cabe numa tela, e só o miolo rola quando não couber; com o celular deitado ou fonte muito grande, rola a folha inteira):
1. **Gasto | Entrada** no topo, com o fechar.
2. **Valor** em destaque (R9.12).
3. **Categoria:** grade de ícone e nome com as acompanhadas e **"Mais"** (R3.5). Em Entrada, as categorias de entrada, sem "Mais" (R7.6).
4. **Prévia do teto** da categoria escolhida: "Lazer: R$ 280 → R$ 317 de R$ 450 (70%)".
5. **Pílulas:** conta (a última usada), data ("Hoje" por padrão; Hoje, Ontem ou "Outro dia"), **"De quem é"** ("De quem é: Minha" ou "De Ana"; abre a folha do T04, R19) e **"+ detalhes"**. "De quem é" só existe em gasto: some em entrada, transferência própria e investimento (R15.6).
6. **Teclado próprio:** 1 a 9, 00, 0 e apagar (segurar limpa tudo); embaixo, "Salvar e outro" e "Salvar".

**"+ detalhes"** abre uma segunda folha: descrição (com sugestões), parcelas (só em gasto), observação e transferência própria. Ao reabrir, mostra o que já foi preenchido.

**Ações:** "Salvar" fecha e mostra um aviso de 5 s com "Desfazer". "Salvar e outro" mantém a folha aberta com conta, data e categoria e confirma dentro dela ("Lazer: R$ 12,50 salvo · Desfazer") até a próxima tecla. A pessoa volta para "Minha"; aberto pelo "Adicionar", mantém a última escolhida.

**Regras:** R3.5, R7.6, R9.1–R9.12, R10.9.

**Estados:** valor obrigatório e maior que zero; categoria obrigatória; data futura bloqueada; data em mês completo com aviso.

---

### T07 — Ajustes

Agrupados: **Seus bancos** (Contas, T08; Histórico de recebimentos, T11; Sugestões do banco, T18, só Android) · **Categorias e regras** (Categorias, T09; Regras, T10) · **Controle do mês** (Tetos e acompanhamento, T12, com a renda de referência; Investimentos, T14; Pessoas, T15) · **Segurança** · **Dados** (backup, apagar tudo) · **Sobre**.

---

### T08 — Contas

- Lista de contas com o tipo; a cobertura fica no Recebimento (T05). Carteira com etiqueta "Sistema" e "sem conferência".
- Criar, editar, arquivar.
- Detalhe da conta importável: **"Importar extrato"**, que abre o T05 com a conta sugerida (R4.2); com lote pendente, "Continuar recebimento" (R4.7). A Carteira não tem o botão.
- Detalhe do cartão: faturas por mês com total lido × total impresso e status.

---

### T09 — Categorias

- Abas Gastos e Entradas.
- Cada categoria de gasto com **interruptor "Acompanhar"** (R3.1, R3.4) e o teto ao lado quando houver.
- Criar, editar, arquivar.

---

### T10 — Regras de estabelecimentos

- Regras do usuário (padrão → nome limpo · categoria), incluindo as criadas por conciliação (R7.5), marcadas como "Aprendida na conciliação".
- Editar padrão, tipo de correspondência, nome e categoria; excluir.
- Regras de sistema recolhidas, só leitura.

---

### T11 — Histórico de recebimentos

- Lotes com arquivo, conta, período, status e contagens (novos, unidos, ignorados).
- Retomar lote pendente.
- **"Desfazer recebimento"**: a confirmação explica "87 lançamentos importados serão apagados; seus 12 lançamentos manuais que tinham sido unidos voltarão a aguardar fatura" (R11.11).

---

### T12 — Tetos e acompanhamento

**Objetivo:** escolher o que acompanhar e definir os limites.

**O que mostra:**
- Cabeçalho: base de entradas usada (R10.3), soma dos tetos.
- **Renda de referência** (R10.3): valor ou "Não informada"; um toque edita, vazio apaga. No modo discreto (R13.5), com renda informada, o toque só avisa para desligar o modo, porque editar mostraria o valor.
- **Acompanhadas:** cada categoria com seu teto (ou "Sem teto"), barra do mês e ações editar teto / deixar de acompanhar.
- **Não acompanhadas:** lista com o gasto do mês e "Acompanhar".
- Editor de teto (bottom sheet): Percentual / Valor fixo, barra arrastável nos dois modos (R10.12), conversão em tempo real, média dos últimos 3 meses, nota de vigência (R10.6) e "Salvar teto". Nada é gravado antes dele.
  - Sem teto, a alça parte da média dos últimos 3 meses; sem média, do gasto do mês; sem gasto, de R$ 200.
  - Digitar continua possível: o valor exato no teclado próprio (T06) e o percentual exato no campo. Percentual sem base fica só com o campo.
  - No modo discreto (R13.5), alça, valor sobre o dedo, média, conversão e leitor de tela ficam sem valor.

**Regras:** R3, R10.

---

### T13 — Análise por Categorias e Limites

**Objetivo:** ver para onde foi (ou de onde veio) o dinheiro do mês e ajustar os limites.

**Como se chega:** Início, por "Por categoria" (linha ou "Ver todas") ou por Entradas. Abre no mês que o Início mostra.

**O que mostra:**
- Cabeçalho com o mês, o mesmo do Início e do Extrato.
- Segmentos `Gastos | Entradas` (R2, R2.4) na largura toda, metade para cada, o escolhido marcado por fundo e peso. Abaixo, `Rosca | Barras` à esquerda e "Ajustar limites" à direita; sem o ajuste (entradas, mês passado), `Rosca | Barras` ocupa a linha. Com fonte grande, a segunda linha empilha. Os totais são os mesmos do Início. Investimento não entra em nenhum dos dois (R15.2): a visão dele é a T14.
- **Rosca:** total líquido do mês no centro; as 6 maiores categorias e **"Demais"**, que junta o resto e não é a categoria "Outros" nem "Sem categoria". O percentual é sobre a soma das categorias positivas; categoria zerada ou negativa (estorno maior que o gasto) fica fora.
- **Barras:** valor por categoria, acompanhadas e maiores primeiro, com a marca do limite (R10). Acompanhada com teto e sem gasto também aparece.
- **Toque numa fatia ou barra:** abre uma folha com os lançamentos que contam naquela categoria, o mesmo total dela e "Ver no Extrato", que fecha a folha e abre o T03 já filtrado com esse total. Cabeçalho e "Ver no Extrato" ficam fixos; só a lista rola. Vindo do Início com a categoria, a folha abre uma vez só. Abrir um lançamento e voltar mantém a folha; excluir o único a fecha. Fechar limpa a seleção. Lançamento dividido mostra a parte da dona e, como apoio, o valor cheio (R19.2). Tocar no centro ou fora do anel não seleciona nada.
- **Estornos além dos gastos:** quando alguma categoria fica negativa, uma linha abaixo do gráfico traz a soma delas e, tocada, abre a mesma folha com os lançamentos. Somada às categorias positivas, dá o total do mês.

**Ajustar limites** (só no mês corrente): cada categoria acompanhada com teto ganha uma alça arrastável (R10.12), com vibração a cada passo, o valor acima do dedo e uma linha tracejada no gasto atual. Tocar no valor abre o teclado próprio (T06) para digitar o valor; em valor fixo, grava o exato. Acompanhada sem teto mostra "Definir limite". Falha ao gravar volta ao limite anterior e avisa; trocar de mês sai do ajuste.

**Regras:** R2, R2.4, R10.5, R10.6, R10.12, R11.6, R13.5.

**Estados:** mês sem valores mostra mensagem; no modo discreto nenhum valor aparece. Cada fatia tem rótulo de acessibilidade com nome, valor e percentual; a alça tem 48 dp e ações de aumentar e diminuir.

---

### T14 — Investimentos

**Objetivo:** ver quanto foi guardado no mês e ao longo do tempo, contra uma meta.

**Como se chega:** Ajustes, "Investimentos"; card de investimentos do Início.

**O que mostra:**
- Cabeçalho com o mês, o mesmo do Início e do Extrato.

Quatro páginas lado a lado, que se passam pelo gesto ou pelos indicadores (48 dp, com nome e posição para o leitor de tela). Cada uma rola na vertical, e trocar o mês mantém a página.
1. **Meta:** anel com o investido líquido do mês sobre a meta (R15.3), com os valores em texto. Ao completar, uma animação curta, desligada quando o sistema pede menos animação.
2. **Resumo:** **Guardado no mês** e **Guardado (estimado)** acumulado (R15.4), com o aviso fixo: o app não vê o rendimento dentro da corretora; o guardado é a soma do que foi aplicado menos o que foi resgatado.
3. **Evolução:** uma linha do guardado acumulado nos 12 meses que terminam no mês mostrado e, abaixo, só os meses com movimento, com aportes e resgates em texto; sem nenhum neles, "Sem movimento nos últimos 12 meses".
4. **Lançamentos do mês** (aportes e resgates); tocar abre o T04.

**Ações:** definir, mudar e apagar a meta, no teclado próprio do T06; falha ao gravar mostra o motivo sem fechar a folha. Trocar o mês; passar as páginas.

**Regras:** R13.5, R15.

**Estados:** sem nenhum movimento não há páginas: a meta, como começar (lançar um aporte ou receber o extrato) e o aviso do rendimento, numa tela só; sem meta, convite para definir; no modo discreto nenhum valor nem a linha aparece, nem para leitor de tela. Com o sistema pedindo menos animação, a troca de página pelo indicador não anima.

---

### T15 — Pessoas

**Objetivo:** saber quanto cada pessoa deve e acertar a lista.

**Como se chega:** Ajustes, "Pessoas"; card "A receber" do Início.

**Lista:**
- Cada pessoa com a dívida (R19.3): "Ana deve R$ 40,00" ou "Ana tem R$ 10,00 de crédito" (R19.4), nunca só o sinal.
- Havendo parcelas futuras, o saldo se separa pela competência em "Até este mês" e "Em parcelas futuras", que somam a dívida. Crédito agora com dívida depois (ou o contrário) aparece em duas frases, sem compensar um no outro.
- O "este mês" é o corrente: na virada, o saldo se separa de novo ao retomar o app.
- Quem está em zero, e a arquivada sem dívida, ficam à parte em "Sem dívida". Arquivada com dívida fica junto das que devem.
- **"Adicionar"**, o mesmo do Início (R19.3): pergunta quem vai pagar e abre o "+ Lançar".
- Sem ninguém, a tela explica como marcar uma compra e mantém o "Adicionar".

**Detalhe da pessoa:**
- O saldo, separado como na lista.
- Compras, estornos e pagamentos que contam, do mês mais novo ao mais antigo, com a data e a parte da pessoa em destaque (a soma deles é o saldo); o valor cheio é apoio, sem sinal. Parcela mostra "3/10" e o mês dela. Entrada ligada aparece como "Pagamento". Tocar abre o T04.

**Ações:**
- **Cobrar** (R19.9): só com dívida até este mês. Mostra o texto exato que será enviado e "Compartilhar", que abre o compartilhar do aparelho. O app não guarda nem afirma que foi enviado. Sair do app fecha o compartilhar, para o texto não aparecer por cima do bloqueio (R13.2). No modo discreto, pede para desligá-lo antes.
- **Renomear:** nome repetido ou vazio mostra o motivo sem fechar (R19.11).
- **Arquivar / Reativar:** quem deve é avisada com o valor antes, e a dívida não se perde. O aviso de arquivada tem "Desfazer".
- **Não vou receber** (R19.8): só com dívida. A confirmação diz o valor inteiro, com as parcelas futuras; depois, o aviso tem "Desfazer".

**Estados:** carregando; falha ao ler; pessoa inexistente mostra um aviso. No modo discreto (R13.5) nenhum valor aparece, nem nos diálogos.

**Regras:** R13.5, R19.3, R19.4, R19.8, R19.9, R19.11.

---

### T16 — Widget

**Objetivo:** ver quanto já foi gasto do que se quer controlar e lançar sem procurar o app.

**Como se chega:** lista de widgets do Android; a prévia mostra valores de exemplo, nunca os da pessoa.

**O que mostra** (uma linha de altura, largura redimensionável, claro ou escuro conforme o sistema):
- O nome do mês corrente.
- O gasto acompanhado sobre a soma dos tetos ("R$ 812,40 de R$ 1.350,00") e a barra na cor da faixa (R10.5).
- O botão **"+"**, à direita.

**Ações:** tocar no "+" → T00 e depois T06; tocar no resto → abre o app.

**Regras:** R10.4, R10.5, R13.1, R13.5, R21.

**Estados:**
- Recém-colocado, sem resumo ou com o mês virado (R21.4): "Abra o Vilanance para atualizar", sem número e sem barra. O "+" continua funcionando.
- Sem teto: só o gasto, sem barra. Sem categoria acompanhada: convite para escolher.
- Modo discreto (R21.3): `R$ ••••`, sem barra.

O leitor de tela ouve o mês, o valor e a situação da barra; o "+" é anunciado à parte.

**Para onde vai:** T00.

---

### T17 — Para revisar

**Objetivo:** decidir em poucos gestos o que os avisos do banco sugeriram.

**Como se chega:** card de ação pendente do Início ("N para revisar"). Só no Android.

**O que mostra:** a lista das sugestões pendentes, cada uma com o estabelecimento ou favorecido, o valor, a data, a conta, a categoria sugerida (R14.5) e, na parcelada, o número de parcelas. Quando vale, o aviso "Parece já lançado" (R14.7), "Pode já estar no extrato" (R14.8) ou "Aguardando o recebimento" (R14.10).

**Ações:** deslizar para a direita aceita (R14.3); deslizar para a esquerda descarta; as duas com **"Desfazer"** por 5 s. Tocar abre o seletor de categoria, e a escolha fica gravada na sugestão. Sem categoria ou conta, aceitar abre o seletor. O leitor de tela tem ações equivalentes aos gestos.

**Regras:** R13.5, R14.2 a R14.5, R14.7, R14.8, R14.10.

**Estados:** fila vazia; item retido, que não desliza para aceitar; modo discreto, com os valores ocultos.

**Para onde vai:** T02.

---

### T18 — Sugestões do banco

**Objetivo:** explicar o recurso e ligar ou desligar com clareza.

**Como se chega:** T07, grupo Seus bancos. Só no Android; no iPhone a linha não existe.

**O que mostra:** o que é lido (os avisos do Nubank e do BB), o que é guardado, que nada sai do aparelho; a chave de ligar e a situação ("Falta a permissão" quando a opção foi ligada sem a permissão do Android); os avisos não entendidos, só para leitura (R14.9), escondidos no modo discreto.

**Ações:** ligar, que abre a permissão do sistema; desligar. Em app instalado fora da loja, o Android 13 ou mais novo pode barrar a permissão como "Configuração restrita": a tela explica o caminho (informações do app, três pontos, permitir) e abre as informações do app.

**Regras:** R13.4, R13.5, R14.1, R14.6, R14.9.

**Para onde vai:** T07.

---

## 9. Fluxos ponta a ponta

### F01 — Um mês típico ⭐
1. **1º de outubro:** o Início mostra Acompanhados zerado: Lazer R$ 0 de R$ 450, Restaurantes e Delivery R$ 0 de R$ 600, Compras R$ 0 (sem teto).
2. **Dia 4:** cinema. "+ Lançar" → 3, 7, 5, 0 (R$ 37,50) → Lazer → Nubank Cartão → Salvar. Lazer: R$ 37,50 de R$ 450.
3. **Dias 5 a 24:** a pessoa segue lançando saídas e compras; acompanha Lazer chegando a R$ 280 e Restaurantes a 92% (Atenção).
4. **Dia 12:** pizza paga em dinheiro → pílula da conta: Dinheiro. Não será conferida.
5. **Dia 25:** a fatura do Nubank fecha. A pessoa exporta o CSV e compartilha com o app.
6. **Recebimento:** o resultado abre com o resumo (64 lançamentos, 14 unidos aos seus) e o que pede decisão: 2 pares para confirmar (um com gorjeta) e 4 itens novos. Os 12 unidos automaticamente e os 3 "Não lançados" de delivery ficam em "Ver todos os 64 lançamentos". A pessoa categoriza os 4 itens e toca em "Confirmar e fechar período".
7. **Resultado:** Uber, gasolina e mercado entram como gastos não acompanhados; os 14 lançamentos manuais contam uma vez só; outubro fica **Parcial** ("falta a fatura de novembro para os dias 26 a 31").
8. **Dias 26 a 31:** novos lançamentos ficam "Aguardando fatura" e serão conciliados pela fatura de novembro, que deixa outubro **Completo**.

### F02 — Par sugerido com gorjeta
1. Lançou "Bar do Zé" R$ 80,00 no dia 12.
2. A fatura traz `PAG*BARDOZE` R$ 88,00 no dia 12 (gorjeta de 10%).
3. O resultado mostra o par em "Precisam de confirmação" com "+ R$ 8,00". O usuário mantém "Unir".
4. Fica um lançamento de R$ 88,00, descrição "Bar do Zé", categoria Lazer. Regra criada: `PAG*BARDOZE` → Bar do Zé · Lazer.

### F03 — Compra depois do fechamento
1. Lançou um tênis R$ 300,00 no Nubank Cartão em 28/10.
2. Recebe a fatura de outubro (período até 25/10): o tênis não é "Não encontrado"; segue "Aguardando próxima fatura".
3. Em novembro, a fatura traz o tênis com data 28/10: unido automaticamente, e outubro fica completo.

### F04 — Gasto esquecido
1. A pessoa não lançou um iFood de R$ 45,90.
2. Na fatura, ele aparece em "Não lançados" (Restaurantes e Delivery é acompanhada).
3. Conta no teto normalmente; o app só mostra o que escapou.

### F05 — Compra cancelada
1. Lançou uma compra online de R$ 150,00 em 10/10, mas ela foi cancelada.
2. A fatura (período até 25/10) não a traz: aparece em "Não encontrados".
3. O usuário toca "Excluir" e confirma; o teto de Compras é recalculado.

### F06 — Parcelado
1. Lançou um celular de R$ 1.200,00 em 10x no cartão, em 15/10.
2. O app cria 10 parcelas de R$ 120,00 aguardando, uma por mês.
3. A fatura traz `MAGALU 01/10` R$ 120,00: unida automaticamente com a parcela 1.

### F07 — Desfazer recebimento
1. O usuário recebeu o arquivo errado e desfaz no Histórico.
2. Os importados somem e os 14 manuais que tinham sido unidos voltam a "Aguardando fatura", com seus valores originais.

### F08 — Retomada do recebimento
1. Decide alguns pares e fecha o app sem confirmar.
2. O Início mostra "Continuar recebimento — Nubank Cartão, aguardando sua confirmação".
3. Volta ao resultado com as decisões já tomadas.

---

## 10. Roadmap

| Versão | Item |
|---|---|
| v0.2 | App no iOS, só no iPhone do dono (arquivos, Face ID e cobertura da tela; sem App Store) |
| v0.2 | Leitura de PDF (fatura BB, fatura Nubank), incluindo PDF com senha |
| v0.2 | Projeção de parcelas importadas e comprometimento futuro |
| v0.2 | Widget na tela inicial do Android, com o gasto acompanhado do mês e o "+" para lançar (R21, T16) |
| v0.2 | Sugestões pelas notificações do Nubank e do BB no Android, na fila "Para revisar" (R14, T17, T18) |
| v0.2 | Lembrete opcional no fechamento da fatura ("Sua fatura do Nubank fechou. Receber agora?") |
| v0.3 | Radar de assinaturas e aumento silencioso de preço |
| v0.3 | Detecção automática de transferências entre contas próprias |
| v0.4 | Divisão de contas (modo casal / grupos) |
| v0.4 | Fechamento mensal ("Wrapped") |
| Futuro | Backend com sync, IA para formatos desconhecidos |

---

## 11. Pendências

- [ ] Confirmar os formatos reais de exportação de cada banco (R4.9). BB confirmado em 2026-12-24 (OFX da conta corrente); falta o Nubank.
- [ ] Confirmar com arquivos reais **qual data a fatura do Nubank traz** (data da compra ou do processamento). Isso calibra a tolerância de 3 dias da R11.3.
- [ ] Juntar arquivos reais anonimizados como fixtures do parser e da conciliação, incluindo casos de gorjeta, parcelado, cancelamento e compra depois do fechamento.
- [ ] Atualizar os protótipos: barra inferior com 3 abas e o botão "+", Início com o bloco Acompanhados, tela de resultado do Recebimento com as seções de conciliação, formulário "+ Lançar" e onboarding de 3 passos (T01).
