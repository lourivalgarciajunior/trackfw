---
status: Accepted
date: 2026-11-29
author: "claude"
---

# ADR: a leitura avulsa ganha modo de custo zero, e leitura parcial POR ESCOLHA declara o que nao cobriu sem virar N/A

> Date: 2026-11-29 | Status: Accepted

## Context

O `scripts/leitura-avulsa-do-upstream.sh` nasceu em 09/11/2026 porque a varredura do upstream era
**digitada na hora** e devolveu *"nada novo"* quatro vezes seguidas enquanto havia resposta do
mantenedor esperando desde 08/11 15:43 — ele comentou a nossa
[#676](https://github.com/kgsaran/trackfw/issues/676) quatro minutos depois de eu abri-la. O cego
não era o daemon: era o conjunto que eu media à mão, que não tinha comentário em issue aberta.

**Medido em 29/11, e é o que motiva esta ADR:** o upstream está parado desde **27/11 11:36** (o tip
`428f6a12`, o #712), e o instrumento rodou **seis vezes em 24 h** — 28/11 às 13:07, 15:02, 16:19 e
17:05, e 29/11 às 13:16 e 18:10. As duas últimas passadas, comparadas por `diff`, diferem em
**uma linha: o carimbo de hora**.

🔴 **A decomposição de custo é derivada do próprio arquivo, não estimada** — e ela mostra que a
resposta a *"ele andou?"* é de graça:

```
braco 1  main        snap_main   -> git ls-remote refs/heads/main      0 chamada(s) de API
braco 5  branches    git ls-remote --heads  +  --symref HEAD           0 chamada(s) de API
braco 2  PRs         snap_prs    -> gh api repos/<repo>/pulls          1
braco 4  comentarios snap_com    -> gh api .../issues/comments         1
braco 3  nossas issues           -> gh api issues + 1 por issue        1 + N
```

Os dois braços que respondem *"o acervo dele mexeu?"* são os **dois de custo zero**. Hoje pagamos
`3 + N` chamadas para receber bytes idênticos.

**E o braço 5 é o que decide quando a `main` está parada**, medido em 09/11: naquele dia, com a
`main` sem andar e **zero** PR aberto, a única coisa que respondia *"ele andou?"* era a branch de
trabalho dele.

**Segunda lacuna, medida no mesmo dia, e esta é de conteúdo:** o braço 2 imprime `#N -> OPEN` e
nada mais, porque o `snap_prs` do daemon devolve o par `numero:ESTADO`. Então PR dele **em draft**,
ou **parado há dias**, é indistinguível de PR pronto e ativo.

## Decision

**D1 — O modo barato roda os braços de CUSTO ZERO, por critério declarado.** Cada braço declara a
sua classe de custo no próprio arquivo, e o modo seleciona **pela classe**, nunca por uma lista de
números escrita à mão. Lista enumerada à mão sobre conjunto que cresce apodrece por construção —
é o diagnóstico que este repositório já aplicou à lista de scripts só nossos.

**D2 — Braço pulado POR ESCOLHA é um TERCEIRO estado, e não é N/A.** A propriedade 3 do arquivo diz
que *leitura que falhou nunca vira "nada novo"*: braço ilegível imprime `N/A` nomeando o motivo e o
script sai 2. Braço **deliberadamente não executado** é outra coisa: ele é **nomeado**, não conta
para `problemas`, não muda o código de saída — e 🔴 **a linha final NUNCA pode ser
`leitura completa`**. Confundir os dois estados reintroduz, por desenho, o silêncio com cara de
verde que criou o arquivo.

**D3 — O modo barato não é o padrão, e diz o que não cobriu.** Sem bandeira, a leitura é a
completa, de cinco braços. 🔴 **A razão é medida, não preferência:** o defeito de 09/11 foi
exatamente a ausência do braço de comentários, e um modo que o descarta **reintroduz aquela
cegueira**. Então o modo barato existe para a pergunta estreita — *"o acervo dele mexeu?"* — e
imprime, em linha própria, que issue nossa, PR dele e comentário **não foram lidos**.

**D4 — O veredito do modo barato é binário e aciona.** Tip igual ao esperado e nenhuma branch com
tip fora do checkout → *não mexeu*. Qualquer diferença → ele manda **rodar a leitura completa**, e
não tenta concluir nada sobre os braços que não rodou.

**D5 — O read de DETALHE por PR mora neste script, não no daemon.** O daemon tem o read da
**lista** (`snap_prs`); de detalhe ele não tem nenhum. O **conjunto** de PRs abertos continua
saindo do `snap_prs` — fonte única —, e só o **detalhe** é buscado aqui, uma chamada por PR aberto.
É o mesmo precedente do braço 5, que já está escrito no arquivo: *"não é duplicação — é o primeiro
sítio; se o daemon ganhar esse braço um dia, este passa a reusá-lo"*.

**D6 — `draft` é estado de AGORA, e o arquivo declara isso.** Medido em 29/11 no #711:

```
created           27/11 07:50 local      ready_for_review  27/11 11:10 local
merged            27/11 11:10 local      <- 33 s depois
tempo como draft  3 h 20 min
`.draft` da API, hoje   false            <- o campo NAO carrega historia
quem diz a verdade      o evento `ready_for_review` do timeline
```

Então o braço reporta o draft **do PR vivo**, que é a pergunta útil, e **não** reconstrói história.
Quem conferir um PR já mesclado pelo campo `.draft` conclui que ele nunca foi draft.

## Consequences

**Positivas.** A pergunta que se faz seis vezes por dia passa a custar **zero** chamada de API, e
continua cobrindo o braço que decidiu em 09/11. PR dele em draft ou parado ganha sinal, em vez de
exigir um `gh pr view` digitado ao lado — que é a compensação que o handoff declarava.

**Negativas, e a primeira é a que importa.** 🔴 **Passam a existir dois modos, e o barato é
honestamente cego para a bola do nosso lado.** Se alguém o rodar como se fosse a leitura completa,
está de volta ao 09/11. O D2 e o D3 são o que torna esse erro visível na saída; não há gate que o
impeça, porque não há como um gate saber qual pergunta a pessoa estava fazendo.

**Custo do detalhe cresce com os PRs abertos dele** — uma chamada por PR. Hoje são **zero** PRs
abertos, logo o custo é zero; na janela medida de 15, o máximo histórico recente é pequeno, mas o
número não se escreve aqui: ele é o `abertos` que o próprio braço 2 imprime.

## Alternatives Considered

**(a) Comparar só o tip** — foi o que eu ofereci ao usuário em 28/11 17:05 e em 29/11. **Rejeitado
por ser estreito demais:** descarta o braço 5, que foi o **único** que respondeu em 09/11 com a
`main` parada, e manter o braço 5 custa **zero**. A oferta estava certa no custo e errada no
conjunto.

**(b) Pôr o read de detalhe no daemon** — rejeitado. O daemon faz **diff** de estado ao longo do
tempo, e detalhe por PR não tem base de diff numa sessão fria; além disso somaria N chamadas a
**todo** ciclo do laço, enquanto aqui ele é pago uma vez, quando alguém pergunta.

**(c) O script guardar a saída anterior e fazer o diff sozinho** — rejeitado por ora, e fica como
**residual declarado**: instrumento que guarda estado e decide o que mudou **é o daemon**. Hoje o
`diff` entre duas passadas é feito por quem lê, e foi ele que provou a identidade das duas últimas.

**(d) Não fazer nada e continuar digitando o `gh pr view` ao lado** — rejeitado: é exatamente a
varredura digitada à mão que este instrumento substituiu, e ela já falhou quatro vezes seguidas.
