---
status: Done
date: 2026-12-04
author: "claude"
adr: "docs/adr/ADR-2026-11-29-a-leitura-avulsa-ganha-modo-de-custo-zero-e-leitura-parcial-por-escolha-declara-o-que-nao-cobriu-sem-virar-n-a.md"
roadmap: "docs/roadmaps/claude/done/ROADMAP-2026-12-04-o-leitura-avulsa-nao-le-discussions-e-o-gate-da-convencao-de-custo-que-ele-declara-nao-existe.md"
---

# REQ: o leitura-avulsa nao le Discussions, e o gate da convencao de custo que ele declara nao existe

> Date: 2026-12-04 | Status: Done
| Linear Issue: 
| Jira Issue: 

## Motivation

**Medido em 04/12/2026 às 10:10**, respondendo ao pedido *"veja se kleber evoluiu"*. O
`scripts/leitura-avulsa-do-upstream.sh` rodou e os cinco braços responderam — e **a pergunta não
estava respondida**, porque a nota que nós postamos na véspera vive numa **Discussion**, e o script
não lê Discussions.

```
04/12 10:10   leitura-avulsa: "leitura completa: os cinco bracos responderam"
              main 428f6a12 (27/11) · PRs 0 · a nossa #707 com fala dele de 25/11
o que FALTAVA  a Discussion #664, onde o nosso comentario de 03/12 15:16 e o ULTIMO do fio
```

🔴 **É exatamente o defeito que este script existe para fechar.** O cabeçalho dele registra, de
09/11, que a varredura digitada à mão devolveu *"nada novo"* quatro vezes com resposta esperando — e
hoje eu supri a Discussion **à mão**, o que reinstala a mesma dependência de alguém lembrar.

**E há um segundo achado, da mesma causa.** A propriedade 5 do script decide que **braço novo que
fala com a API não entra no modo `--sem-api` em silêncio**: a classe de custo é lida do próprio
arquivo, na linha seguinte ao cabeçalho, e classe ausente é lida como `nao-zero` (falha fechada). O
comentário do `classe_do_braco` afirma:

> *"Convenção verificada pelo gate da Wave 1, que compara a contagem de `# custo: ` com a de
> cabeçalhos."*

🔴 **Esse gate NÃO existe.** Derivado em 04/12: nenhum `scripts/check-*.sh` conta cabeçalho de braço,
e a única ocorrência de `custo: ` em gate é **prosa** dentro do
`check-interpolated-path-in-python.sh`, sobre outro assunto. É afirmação falsa sobre
instrumentação nossa — a mesma classe da lista de scripts que ficou um mês citando um arquivo
apagado.

**Os dois são a MESMA causa**, pelo teste da Regra Dura: o sexto braço é o **primeiro** braço novo
desde que a convenção foi escrita, logo é o caso que aquele gate existiria para guardar. Corrigir
um sem o outro deixa a propriedade 5 afirmada e não verificada.

## Acceptance Criteria

- [x] AC1 — o script tem um **sexto braço** que lê as **nossas** Discussions abertas no upstream e
      quem falou por último em cada uma, na mesma forma do braço 3: **fato**, nunca posse da vez;
      denominador impresso; `N/A` nomeado quando a leitura falha, nunca "nada novo".
      🔴 **O escopo saiu MAIS LARGO que o escrito, por medição**: o braço lê as **abertas e as
      fechadas**, e imprime o estado. Filtrar por aberta o deixaria silencioso para sempre — 3 de 3
      são fechadas (T4 do ML-0A, confirmado por protótipo).
- [x] AC2 — o braço novo **declara a classe de custo** na linha imediatamente seguinte ao cabeçalho,
      e o `--sem-api` o **pula** nomeando-o, porque ele fala com a rede. Medido: `braco 6 (nossas
      Discussions …): PULADO por --sem-api` e `NAO foram lidos os bracos 2 3 4 6`.
- [x] AC3 — existe o **gate da convenção** que o script já declara: `scripts/check-leitura-avulsa-classe-de-custo.sh`.
      Falsificado em **cinco** direções, não duas (ML-1A).
- [x] AC4 — o gate tem **guarda de vacuidade** (varrer zero cabeçalho reprova) e está em `EXECUTAR`
      do `run-local-gates.sh`. Ganhou também passo próprio no `local-gates.yml`, porque o acervo real
      exercita só o ramo que passa.
- [x] AC5 — o braço novo é falsificado por **`gh` falso no PATH que DELEGA ao real e deixa marca**:
      5 caso(s) · 0 falha(s), com os três ramos, **dois** modos de falha do `gh` (rc≠0 e rc=0 com
      saída vazia) e o controle do `--sem-api`. Limite declarado: o fake devolve o TSV final, então a
      expressão jq é provada pela corrida real, não por ele.
- [x] AC6 — a contagem de braços **deixa de ser escrita à mão**. 🔴 Eram **dois** sítios no script,
      não três: o terceiro `cinco` fala de **propriedades**, e tocá-lo seria o erro de escopo que o
      ML-0A antecipou.
- [x] AC7 — nenhum `# custo:` novo é escrito como `zero` sem medição: o braço de Discussions custa
      **1** chamada GraphQL (1390 ms, `totalCount=3`), medida por protótipo **antes** de a linha de
      classe ser escrita, e por isso ele é `api`.

**Achado do ciclo, fechado na mesma REQ (ML-1C):** a saída do braço novo imprimiu `ha 0 dia(s)` para
fala de **19 h 32 min**, de ontem. O `idade_de` contava períodos de 24 h e rotulava `dia`, e a guarda
que existia cobria só carimbo ilegível. Mesma família que esta REQ trata — instrumento afirmando o
que o predicado não mede —, logo **ML novo na REQ vigente**, não REQ nova, com o PR aberto até os
quatro sítios de chamada entrarem.

## Linked ADR
<!-- Reference the ADR that governs this requirement -->
ADR: docs/adr/ADR-2026-11-29-a-leitura-avulsa-ganha-modo-de-custo-zero-e-leitura-parcial-por-escolha-declara-o-que-nao-cobriu-sem-virar-n-a.md

🔴 **Nenhuma ADR nova, e isso é decisão:** este trabalho **aplica** duas já escritas em vez de
decidir algo. A `ADR-2026-11-29` é a dona da propriedade 5 — classe de custo por braço, classe
ausente lida como não-zero, falha fechada —, e é ela que declara o gate que **não existe**; a
`ADR-2026-11-30` (D1) é a dona da forma: o braço imprime **fato**, nunca posse da vez. O desenho do
braço 6 cai inteiro dentro das duas, e o único ponto que poderia parecer novo — reportar o **estado**
da Discussion em vez de filtrar por aberta — é consequência direta da regra de não produzir zero
indistinguível de ausência, que a `ADR-2026-11-29` já decide.

## Blocked by ADRs
<!-- none -->

## Linked Roadmap
<!-- Reference the roadmap that implements this requirement -->
Roadmap: docs/roadmaps/claude/done/ROADMAP-2026-12-04-o-leitura-avulsa-nao-le-discussions-e-o-gate-da-convencao-de-custo-que-ele-declara-nao-existe.md
