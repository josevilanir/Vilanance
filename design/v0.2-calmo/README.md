# Design v0.2 — direção "Calmo" (referência a implementar)

Protótipo de alta fidelidade das 3 abas (`Início · Extrato · Ajustes`) + FAB "+",
aprovado em 2026-12-18. **Substitui o visual brutalista ("Finanças Suíço") dos
zips de `design/*.zip`**; o fluxo continua vindo da spec.

- Canvas (Claude Design): https://claude.ai/artifact/G9N9C5woTbWVF7eF4itgjs
- Cópia dos arquivos neste diretório (`*.dc.html`, formato do Claude Design, HTML
  com `<x-dc>`; abra no canvas, não direto no navegador). Em caso de divergência,
  vale o canvas aprovado; atualize esta cópia quando ele mudar.

| Arquivo | Tela | Spec |
| --- | --- | --- |
| `Main.dc.html` | Início | T02 |
| `Inicio-rolagem.dc.html` | Início rolado (Por categoria, Por conta) | T02 |
| `Extrato.dc.html` | Extrato com filtros (interativo) | T03 |
| `Ajustes.dc.html` | Ajustes | T07 (+ T09, T11) |

## Tokens (claro / escuro)

| Token | Claro | Escuro |
| --- | --- | --- |
| fundo | `#F6F5F1` | `#0F1211` |
| card | `#FFFFFF` | `#171B1A` |
| texto / secundário | `#1B1F1D` / `#5E6561` | `#EDF1EF` / `#A4ADA9` |
| borda | `#E9E7E0` | `#242A28` |
| acento (ação, FAB, progresso) | `#0F6B5C` | mistura 52 % com branco |
| entrada | `#0A7048` | `#5FD39C` |
| alerta ≥ 80 % (âmbar) | `#8A5A0B` / `#D99A2B` | `#EBBB62` / `#E0A63F` |
| estouro > 100 % (vermelho) | `#B83A33` / `#D4524A` | `#FF8F86` / `#E5675E` |

Fonte Hanken Grotesk, algarismos tabulares. Margem lateral 20, cards de raio
20–24 com borda 1 px **e sombra difusa mínima** (claro), barras de 10 dp,
badge de categoria pastel derivado do `colorHue` (`oklch`). Alvos de toque ≥ 44 dp,
contraste ≥ 4,5:1.

## Extrato (T03) — o que o mock decide

1. Cabeçalho com mês; busca + botão de **filtros avançados** (contador de filtros ativos).
2. **Tipo** em segmentado `Tudo · Gastos · Entradas · Conferir` (Conferir = Aguardando
   fatura, Não encontrado, Não lançado, com contador âmbar).
3. **Categorias** em fileira rolável de badges grandes (48 dp) com nome embaixo;
   multisseleção, "Todas" quando nenhuma filtra, check no selecionado.
4. **Contas** em fileira de pílulas com ponto de cor; multisseleção.
5. Faixa de resultado ("N lançamentos · gastos R$ X") + "Limpar filtros"; estado vazio.
6. Lista agrupada por dia com total do dia; "Gastos" ignora Entre contas (R11).

## Ainda não desenhado

- Tela/folha de **filtros avançados** (data, origem, situação da conciliação).
- Fileira de categorias com as 14 não acompanhadas ("Ver todas").
- T05, T06 (+ Lançar), T13 (Análise) na nova linguagem.
