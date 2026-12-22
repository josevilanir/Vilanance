# Estudo de caso — Vilanance × Kontto

Pesquisa de 2026-12-22. Os ajustes da seção 5 já foram aplicados à Onda P do `MELHORIAS.md`;
as citações do plano abaixo são da versão anterior.

**Como ler as evidências.** O site do Kontto e as lojas estavam bloqueados no ambiente da
pesquisa: tudo sobre ele veio de trechos e resumos de busca dessas páginas, não da leitura
delas nem do uso do app. "Não encontrado" não significa "não existe".

---

## 1. Veredito

**Não somos superados em tudo, mas somos na maior parte, e a aposta principal do plano
ficou mais fraca.**

- **Como produto geral de finanças, o Kontto vence hoje.** Tem mais funções, mais bancos,
  duas lojas, clientes pagantes e lança versões rápido. Não dá para alcançar por volume.
- **A aposta "De quem é essa compra?" (R19) não é inédita.** O Kontto já tem a tela
  **"Quem me deve"**, e outros apps já dividem a fatura por pessoa (seção 4).
- **Resta uma vantagem que o Kontto não copia sem abrir mão do que já vende:** um app que
  não tem como enviar dados, porque não pede internet, não tem SDK de medição e cifra o
  banco inteiro.
- **Ainda não há prova de que alguém pague por isso.** Como ferramenta pessoal, o
  Vilanance continua fazendo sentido; como negócio, depende dos testes da seção 6.

---

## 2. Quem é o Kontto

| | O que foi encontrado | Fonte |
| --- | --- | --- |
| Equipe | Um desenvolvedor solo | Stringers |
| Instalações (Android) | Faixa "10 mil+"; estimativa de pouco menos de 20 mil | Play, Stringers |
| Notas | 4,8 na Play (551 avaliações) e 4,8 na App Store (60) | Site do Kontto |
| Receita | Alguns milhares até US$ 10–20 mil/mês; **estimativa**, erro de 2–3× | Stringers |
| Preço | R$ 11,90/mês, R$ 79,90/ano, R$ 149,90 vitalício (conferir no app) | Stringers |
| Ritmo | Da 1.0.47 (13/ago) à 1.0.72 (19/out): 25 números de versão em 67 dias | App Store |
| Aquisição | Guias "como conferir a fatura do banco X", vídeos e anúncios na Meta | Site, Stringers |

O caso ensina duas coisas. Uma pessoa sozinha **consegue** vender app de finanças offline
no Brasil, então o mercado existe. E o canal que o plano previa na P.7 (guias por banco)
**já está ocupado** por ele em mais de dez bancos e lojas.

---

## 3. Comparação

"Hoje" é o código atual, ainda sem publicação e com arquivos de teste sintéticos.
"Plano" é o que está no `MELHORIAS.md`.

| Tema | Kontto | Vilanance hoje | Plano | Vantagem |
| --- | --- | --- | --- | --- |
| Bancos na fatura | Mais de dez, incluindo Nubank, Ourocard, Itaú, Bradesco | Nubank (cartão e conta) e conta do BB | Outros, se o beta pedir | **Kontto** |
| Formatos | PDF (inclusive com senha), print, CSV; OFX no extrato | CSV e OFX | PDF | **Kontto** |
| Notificações do banco | Sim | Não | 3B | **Kontto** |
| iPhone | Na App Store | Não | Só o do dono | **Kontto** |
| Casal, sincronização | Sim, no Pro | Não | Fora do escopo | **Kontto** |
| Backup | Sim, no Drive ou manual | **Não** | P.3 | **Kontto** |
| Metas, projeção de parcelas | Sim | Não | Parcial (2B) | **Kontto** |
| Quem me deve | Sim, com atraso, parcelas e PDF | Não | P.2 | **Kontto** |
| IA | No app, com chave de API da pessoa | Não | P.4: compartilhar, sem chave | Empate |
| Conferir a fatura | Faltando, sobrando, valor diferente, créditos, aviso de total | Pares automáticos e sugeridos, não encontrados, não lançados, conferência do total | T05 mais enxuto (2A) | **A testar** |
| Desfazer a conferência | Não encontrado | Par a par ou o recebimento inteiro (R11.10, R11.11) | — | **A testar** |
| Compra depois do fechamento | Não encontrado | Fica "Aguardando próxima fatura" (R11.8) | — | **A testar** |
| Mês completo × parcial | Não encontrado | Sim (R12) | — | **A testar** |
| Conferências grátis | 1 no Android; nenhuma no iPhone | — | 2 meses | **Vilanance**, pouco |
| Medição e anúncios de terceiros | Firebase Analytics, Sentry e, em versões de campanha, SDK da Meta; sem botão para desligar | Nenhum | Nenhum | **Vilanance** |
| Banco local cifrado | A política avisa que a cifra do backup não significa banco cifrado | Sim (SQLCipher) | — | **Vilanance** |
| Internet | Usa (Drive, casal, IA, medição) | Permissão não declarada no manifest principal | Manter | **Vilanance** |

O Kontto afirma que a medição não leva valores, descrições nem nomes de contas, e que o
modo casal cifra os lançamentos antes do envio. A diferença honesta não é "eles vazam seus
dados"; é "aqui não há o que confiar, porque não há envio".

---

## 4. O que muda na aposta da Onda P

O plano diz: *"Não foi encontrado, nele nem em outro app, quem separe compras de terceiros
a partir da fatura"*. **Isso não se sustenta mais.**

| App | O que faz | Limite percebido |
| --- | --- | --- |
| **Kontto** | "Quem me deve": saldo por pessoa, atraso, parcelas do mês, "Recebi", PDF mensal | Não encontrado: marcar a compra **a partir da fatura** e tirá-la dos gastos e do orçamento |
| **Fattura** | Lê PDF/CSV/OFX, divide por pessoa, resumo com WhatsApp e Pix; grátis até 3 pessoas | A pessoa envia a fatura a um serviço online |
| **Kautela** | Lê o PDF no aparelho e divide a fatura por quem pagou | Detalhes não confirmados |
| **Projetos abertos** (Organizador do cartão, Anti-Serasa, Divide Fatura) | Partes da mesma ideia, alguns offline | Sem alcance de loja aparente |

Sobra um espaço mais estreito, que é a **combinação** da R19: marcar na própria fatura,
inclusive em parte; tirar essa parte dos gastos e dos tetos (R19.2); e abater quando o Pix
chega (R19.4). O frágil é que o Kontto já tem as duas metades (conferência e pessoas).
Se ligar uma à outra, a diferença some. **É uma boa função, não uma barreira.**

O lado bom: tantos apps atacando o mesmo problema sugerem que a dor é real.

---

## 5. Como se diferenciar

### Recomendação: "o app que não tem como te vigiar", com a fatura separada por pessoa

- **Privacidade verificável é a razão para existir.** O Kontto teria de largar Drive,
  casal, IA integrada e campanhas da Meta para igualar.
- **A R19 é a utilidade do dia a dia**, porque privacidade sozinha raramente convence
  alguém a trocar de app.
- **A conciliação que se desfaz é a prova de qualidade**, se o teste confirmar a vantagem.

Mensagem possível: *"Sua fatura deu R$ 3.200. Só R$ 1.950 são seus. E ninguém além de você
fica sabendo: este app não tem acesso à internet."*

**Risco:** isso inverte o que o plano decidiu ("o offline é o motivo para confiar, não o
título"). A inversão se justifica porque a R19 deixou de ser exclusiva, mas o público que
paga por privacidade pode ser pequeno demais.

### Onde não competir

Quantidade de bancos, casal, sincronização, IA integrada, metas e preço. O teste de
R$ 69,90/ano está só R$ 10 abaixo do Kontto e o vitalício é igual: preço não fará ninguém
trocar.

### Ajustes ao plano (aplicados)

1. **Adiantar a P.0 para agora**, antes de escrever qualquer código da Onda P.
2. **Adiantar o portão técnico da P.6:** se a biblioteca de cobrança do Google acrescentar a
   permissão `INTERNET`, a principal diferença cai. É uma checagem curta no manifest final.
3. **Corrigir o contexto da Onda P**, que dizia que ninguém separa compras de terceiros.
4. **Na entrevista da P.2, perguntar também** que app a pessoa já tentou e por que parou.
5. **Tratar o backup (P.3) como obrigação**, não atrativo: sem ele, perder o celular é
   perder tudo, e o Kontto já resolve isso.
6. **Manter as Ondas 0, 1 e 2A.** Melhoram o uso pessoal, seja qual for o resultado aqui.

---

## 6. Teste que decide (P.0)

O Android dá **uma** conferência grátis no Kontto. Juntar todos os casos numa fatura só,
ou assinar um mês. Usar a mesma fatura nos dois apps.

| # | Caso | Esperado no Vilanance | Kontto |
| --- | --- | --- | --- |
| 1 | Restaurante lançado a R$ 80,00, cobrado a R$ 82,50 | Par sugerido (R11.3) | |
| 2 | Compra lançada 2 dias antes da data da fatura | Par sugerido (R11.3) | |
| 3 | Duas compras iguais no mesmo dia | Dois pares, um a um (R11.4) | |
| 4 | Lançada à vista, veio em 10× | Par sugerido com aviso (R11.5) | |
| 5 | Compra feita depois do fechamento | Aguardando próxima fatura (R11.8) | |
| 6 | Separar um par errado depois de confirmar | Manual volta (R11.10) | |
| 7 | Desfazer a conferência inteira | Todos os manuais voltam (R11.11) | |
| 8 | Receber a mesma fatura duas vezes | Aviso, nada duplica (R5.1) | |
| 9 | Marcar, na fatura, uma compra como de outra pessoa | Planejado (R19.1) | |
| 10 | Essa compra sai dos gastos e do orçamento | Planejado (R19.2) | |
| 11 | Dividir uma compra ao meio com alguém | Planejado (R19.1) | |
| 12 | Pix recebido abate a dívida sem virar renda | Planejado (R19.4) | |

**Como decidir** (cortes nossos, não padrão de mercado):

- **Kontto faz 9, 10 e 12 bem:** a R19 deixa de ser aposta de venda. Fica só se o dono
  quiser usá-la.
- **Kontto falha em algum desses três:** a R19 segue para as entrevistas da P.2.
- **Kontto falha em 3 ou mais dos casos 1 a 8:** a conciliação entra na mensagem da loja.
- **Kontto passa em quase tudo:** assumir o Vilanance como projeto pessoal e de portfólio,
  fazer só o backup (P.3) e seguir para a 2B. É um resultado legítimo e poupa a onda mais cara do plano.

---

## 7. Fontes

- Kontto: [site](https://kontto.com.br/) · [política de privacidade](https://kontto.com.br/privacidade/) ·
  [conferir fatura Nubank](https://kontto.com.br/blog/conferir-fatura-nubank/) ·
  [C6](https://kontto.com.br/blog/conferir-fatura-c6/) ·
  [Neon](https://kontto.com.br/blog/conferir-fatura-neon/) ·
  [Google Play](https://play.google.com/store/apps/details?id=com.finapp.app) ·
  [App Store](https://apps.apple.com/br/app/kontto-finan%C3%A7as-pessoais/id6779804042)
- Análise de terceiro: [Stringers](https://stringers.io/en/apps/play_com.finapp.app.html)
- Divisão por pessoa: [Fattura](https://www.usefattura.com.br/en) ·
  [apresentação do Fattura](https://www.tabnews.com.br/jonathasgouv/pitch-cansei-de-somar-fatura-de-cartao-da-familia-na-mao-e-criei-um-leitor-de-pdf-divisor-colaborativo-fattura) ·
  [Kautela](https://kautela.com.br/) ·
  [Organizador do cartão](https://github.com/mariahlins/organizador-cartao) ·
  [Anti-Serasa](https://github.com/JordanAquino/Anti-Serasa) ·
  [Divide Fatura](https://github.com/magoboy/Divide-Fatura)
