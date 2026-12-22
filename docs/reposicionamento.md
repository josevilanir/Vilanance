# Proposta de reposicionamento — "De quem é esse dinheiro?"

Pesquisa de 2026-12-22, feita por resultados de busca. **Proposta arquivada em
2026-12-22:** o Vilanance segue como projeto pessoal. Fica como referência, sem efeito na
spec nem no `MELHORIAS.md`. Parte do `docs/estudo-kontto.md`.

---

## 1. A ideia

**De:** app para anotar e conferir gastos, onde o Kontto está na frente.
**Para:** app que separa o dinheiro que passa pela conta de quem trabalha por conta própria.

A manicure, o eletricista e a confeiteira recebem o Pix da cliente, pagam o mercado e
compram material **na mesma conta**. No fim do mês não sabem se o negócio deu dinheiro.
O conselho de sempre é "abra outra conta", e a maioria não segue.

> **"Uma conta só, duas vidas. Importe o extrato e descubra quanto o seu trabalho
> realmente te deu."**

A pessoa importa o extrato **depois** que o mês aconteceu e responde, com um gesto por item,
*de quem é esse dinheiro?*: **meu**, **do negócio** ou **de outra pessoa**. O app aprende
com as respostas, e o mês seguinte pede menos.

O cartão emprestado (R19) não se perde: vira um dos três destinos da mesma pergunta.

---

## 2. Por que este nicho

| Sinal | Número | Fonte |
| --- | --- | --- |
| Trabalham por conta própria | 26,2 milhões | IBGE, início de 2026 |
| MEIs | 11,5 a 12,5 milhões, conforme a fonte | Sebrae RN, imprensa |
| Pequenos negócios que pagam despesa da empresa pela conta pessoal | 61% (60% em 2023) | Sebrae, 2025 |
| Controlam em caderno / não controlam | 25% / 10% | Sebrae, 2025 |
| Controlam por aplicativo ou sistema | só 20% | Sebrae, 2025 |

- **O hábito não muda.** 60% em 2023 e 61% em 2025: o conselho de separar contas não pega.
  Há espaço para quem aceita a mistura e a resolve depois.
- **Existe data.** A declaração anual do MEI vence em 31 de maio. O teto de R$ 81 mil vale
  para 2026 e sobe para R$ 110 mil em 2027 e R$ 140 mil em 2028 (LC 238/2026). O assunto
  estará em alta de janeiro a maio.
- **O motivo para pagar é mais forte.** "Quanto ganhei" e "posso passar do teto?" pesam mais
  que "quanto gastei com delivery". É hipótese: a seção 6 testa.

### Por que muda o jogo contra o Kontto

A força dele é a **fatura do cartão**, em PDF, banco a banco. Aqui o centro é o **extrato da
conta**, que costuma sair em OFX ou CSV, formatos que o app já lê. Deixamos de correr atrás
do ponto mais forte dele. (Confirmar quais bancos dos entrevistados exportam assim.)

---

## 3. Quem já está lá

| App | Como resolve | Brecha |
| --- | --- | --- |
| **Separadin** | Áudio no WhatsApp; classifica em pessoal, negócio ou misto; cerca de R$ 119/ano | Depende de registrar cada gasto; não encontrado: importar extrato |
| **Jota** | Conta digital com IA no WhatsApp; separa PF e PJ | Exige abrir conta e mudar o recebimento |
| **MEI Fácil (Miber)** | Vendas, despesas, fiado, teto anual; OFX/CSV no pago | Mais de mil downloads; não encontrado: separar o pessoal do negócio |
| **MEI Fácil (Neon)** | Mais de 10 milhões de downloads, nota 3,8 | Migrou para o banco; muitas queixas |
| **Valoriz** | Espaços Pessoal e Meu negócio; grátis | Sem importação de extrato |

**Leitura honesta:** o problema já tem dono, inclusive com o mesmo conceito de "pessoal,
negócio ou misto". Não encontrei quem junte *extrato importado + separação em um gesto +
aprendizado + sem conta nova*. A busca foi curta, e já erramos ao chamar a R19 de inédita.
**A inovação está no método (separar depois, a partir do extrato), não no tema.**

---

## 4. O que o app faria

**Primeira versão:**

1. **Separar:** cada linha do extrato em um cartão. Deslizar para um lado é meu, para o
   outro é do negócio; segurar divide ou marca outra pessoa.
2. **Aprender:** quem já pagou como cliente volta marcado como negócio; a pessoa só confirma.
3. **Resposta do mês:** *"Seu trabalho recebeu R$ 6.200, gastou R$ 1.900 e te deu
   R$ 4.300. Você levou R$ 4.800 para casa: R$ 500 a mais do que ganhou."*
4. **Termômetro do MEI:** quanto do teto já foi usado e em que mês ele acaba nesse ritmo.
5. **Resumo do ano:** receita mês a mês, com a lista que a sustenta, para a declaração.

**Depois, se o uso pedir:** "salário" sugerido para renda que varia; cobranças esperadas que
se quitam sozinhas quando o Pix aparece no extrato.

### O que se aproveita

| Já existe | Vira |
| --- | --- |
| Leitura de CSV/OFX, staging e dedup (R4, R5) | Entrada principal |
| Regras por estabelecimento (R7) | Aprender quem é cliente e quem é fornecedor |
| Conciliação e desfazer (R11) | Cobrança esperada × Pix recebido |
| Mês completo ou parcial (R12) | "Falta o extrato de março para fechar o ano" |
| R19 (planejada) | A base do modelo: de quem é cada parte |
| Offline e banco cifrado | Confiança: o extrato do negócio não sai do celular |

**Sairia da frente:** tetos por categoria e "acompanhados" viram secundários; IA e
investimentos (R18, R15) saem da fila. O offline continua, como motivo para confiar.

---

## 5. Nichos avaliados e descartados

| Nicho | Tamanho | Por que não |
| --- | --- | --- |
| Endividados | Cerca de 84 milhões de inadimplentes | O maior, mas precisa de renegociação, não de registro; e cobrar de quem está no aperto é difícil |
| Assistente com IA | Pierre: 2 milhões de usuários | Exige servidor, Open Finance e o capital de uma CloudWalk |
| Motoristas e entregadores | Cerca de 2 milhões em apps | Já têm apps próprios, que calculam por corrida; cabem aqui como autônomos |
| Fiado e cobrança | Amplo | Quase dez apps iguais só nesta busca |
| Casal e família | Amplo | Kontto e outros já atendem; pede sincronização |

---

## 6. Riscos e teste antes do código

| Risco | Como tratar |
| --- | --- |
| Depósito não é igual a receita: maquininha repassa já com a taxa descontada, e dinheiro vivo não aparece | Permitir valor bruto e venda em dinheiro; nunca chamar o número de "oficial" |
| Orientação fiscal errada | Validar regras com contador; o app organiza, não declara nem aconselha |
| Parecer ferramenta para esconder receita | O texto é sempre "declare certo", com a lista completa à vista |
| O dono não é o público | As entrevistas valem mais que a opinião dele |
| Regra que muda todo ano | Tetos em tabela por ano, atualizados por versão do app |

**Portão: 10 autônomos, duas semanas, zero código.**

1. Perguntar: *"quanto o seu trabalho te deu no mês passado?"* e *"como você sabe?"*.
2. No celular **da própria pessoa**, abrir o extrato do mês e separar 30 linhas em papel. Não
   recolher cópia. Anotar o tempo e onde ela teve dúvida.
3. Mostrar o resultado e oferecer a pré-venda: R$ 79,90 pelo primeiro ano, devolvidos se o
   app não sair.

**Seguir se** (cortes nossos, não padrão de mercado):

- 6 ou mais não souberem responder à pergunta 1 com segurança;
- 6 ou mais conseguirem exportar o extrato em CSV ou OFX; **e**
- 3 ou mais pagarem a pré-venda.

Se falhar, o app segue como projeto pessoal, com o plano atual.

**Calendário:** entrevistas em janeiro, primeira versão testada em março, a tempo de maio.
Perder a data não mata a ideia, mas tira o melhor momento de divulgação do ano.

---

## 7. Se for aprovada

- As Ondas 0, 1A e 1B seguem: servem aos dois caminhos.
- A 2A (fila com deslizar) vira o centro do produto e sobe na ordem.
- A Onda P é reescrita em torno desta proposta; o backup (P.3) continua.
- A spec ganha regras novas de destino, receita e teto, com ID antes do código.

## 8. Fontes

- Mercado: [IBGE, PNAD Contínua](https://agenciadenoticias.ibge.gov.br/agencia-sala-de-imprensa/2013-agencia-de-noticias/releases/47774-pnad-continua-trimestral-desocupacao-cai-em-13-das-27-ufs-no-2-trimestre-de-2026) ·
  [Agência Brasil, informalidade](https://agenciabrasil.ebc.com.br/economia/noticia/2026-03/taxa-de-informalidade-cai-no-mercado-de-trabalho-mostra-ibge) ·
  [Agência Brasil, trabalho por app](https://agenciabrasil.ebc.com.br/economia/noticia/2026-09/brasil-tem-2-milhoes-de-pessoas-que-trabalham-por-meio-de-aplicativos) ·
  [Sebrae RN, guia do MEI](https://blog.rn.sebrae.com.br/guia-mei/) ·
  [Sebrae PR, Hábitos Financeiros 2025](https://sebraepr.com.br/impulsiona/habitosfinanceiro2025/) ·
  [Terra, 61% misturam contas](https://www.terra.com.br/noticias/segundo-sebrae-61-dos-pequenos-negocios-misturam-contas,203f23200609bf4fe56d3cd87741c92cnwt9esju.html) ·
  [inadimplência](https://olivre.com.br/brasil-vive-crise-historica-de-endividamento-816-das-familias-tem-dividas-e-846-milhoes-estao-inadimplentes/)
- MEI: [Teto do MEI, gov.br](https://www.gov.br/memp/pt-br/prospera-mei/teto-do-mei) ·
  [Fenacon, LC 238/2026](https://fenacon.org.br/noticias/sancionada-lei-que-amplia-limite-de-faturamento-do-mei/) ·
  [declaração anual, gov.br](https://www.gov.br/pt-br/servicos/declarar-receita-bruta-anual-para-o-mei)
- Concorrentes: [Separadin](https://separadin.app/) ·
  [Jota](https://jota.ai/blog/ia-financeira-whatsapp-organizar-financas-negocio) ·
  [MEI Fácil (Miber)](https://play.google.com/store/apps/details?id=br.com.mibersistemas.mei_facil&hl=pt_BR) ·
  [MEI Fácil (Neon)](https://play.google.com/store/apps/details?id=com.appmei&hl=pt) ·
  [Valoriz](https://valoriz.app/) ·
  [Pierre](https://exame.com/tecnologia/ia-de-financas-da-cloudwalk-ganha-computador-para-fazer-compras/)
