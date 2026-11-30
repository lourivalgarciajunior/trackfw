---
status: Done
date: 2026-11-29
author: "claude"
adr: "docs/adr/ADR-2026-11-29-a-leitura-avulsa-ganha-modo-de-custo-zero-e-leitura-parcial-por-escolha-declara-o-que-nao-cobriu-sem-virar-n-a.md"
roadmap: "docs/roadmaps/claude/done/ROADMAP-2026-11-29-o-braco-de-prs-da-leitura-avulsa-nao-reporta-draft-nem-atividade-e-falta-o-modo-sem-api.md"
---

# REQ: o braco de PRs da leitura avulsa nao reporta draft nem atividade, e falta o modo sem API

> Date: 2026-11-29 | Status: Done
| Linear Issue:
| Jira Issue:

## Motivation

O `scripts/leitura-avulsa-do-upstream.sh` é o instrumento que responde *"veja se kleber evoluiu"*.
Ele nasceu em 09/11/2026 porque a varredura era **digitada na hora** e devolveu *"nada novo"* quatro
vezes seguidas com uma resposta do mantenedor esperando. Duas lacunas dele foram medidas em 29/11, e
as duas são de **conteúdo do relato**, não de leitura falhando.

### Lacuna 1 — o braço de PRs não distingue draft de pronto, nem ativo de parado

O braço 2 imprime `#N -> OPEN` e nada mais, porque o `snap_prs` do daemon devolve o par
`numero:ESTADO`:

```
snap_prs()  ->  gh api "repos/<repo>/pulls?state=all&per_page=15"
                --jq '.[] | "\(.number):\(... MERGED / OPEN / CLOSED ...)"'
grep -c 'isDraft\|updatedAt' scripts/leitura-avulsa-do-upstream.sh   ->  0
```

🔴 **Isto já mordeu, e a âncora foi medida em 29/11 pelo timeline do #711:**

```
#711  created           27/11 07:50 local
      ready_for_review  27/11 11:10 local      <- saiu de draft
      merged            27/11 11:10 local      <- 33 s depois
      tempo como draft  3 h 20 min
```

Durante aquelas 3 h 20 min, a varredura diria **`#711 -> OPEN`** — indistinguível de PR pronto para
revisão. Em 27/11 eu soube que ele era draft **olhando à mão**, que é exatamente o defeito que este
instrumento existe para fechar. O handoff daquele dia declarou a lacuna e a compensação (*"pare a
varredura com um `gh pr view <N>` na mesma chamada"*), e compensação manual é o que apodrece.

🔴 **Armadilha de medição descoberta ao fixar a âncora, e ela é durável:** o campo `.draft` da API é
**estado de agora**, não história. Hoje o #711 responde `draft=false`, porque ele foi marcado como
pronto antes de mesclar — quem conferir um PR já mesclado por aquele campo conclui que **nunca** foi
draft. O discriminante é o evento `ready_for_review` no timeline. Mesma família do *zero com sonda
errada é cegueira*: o campo existe, responde, e responde **outra pergunta**.

### Lacuna 2 — a pergunta estreita é de graça e está sendo paga com 3 + N chamadas

Medido em 29/11: o upstream está parado desde **27/11 11:36** (`428f6a12`, o #712) e o instrumento
rodou **seis vezes em 24 h** — 28/11 às 13:07, 15:02, 16:19 e 17:05, e 29/11 às 13:16 e 18:10. As
duas últimas, comparadas por `diff`, diferem em **uma linha: o carimbo de hora**.

**A decomposição de custo é derivada do arquivo, não estimada:**

```
braco 1  main         git ls-remote refs/heads/main                  0 chamada(s) de API
braco 5  branches     git ls-remote --heads  +  --symref HEAD        0
braco 2  PRs          gh api repos/<repo>/pulls                      1
braco 4  comentarios  gh api .../issues/comments                     1
braco 3  nossas issues  gh api issues  +  1 por issue nossa aberta   1 + N
```

Os dois braços que respondem *"o acervo dele mexeu?"* são os **dois de custo zero**. 🔴 **E o braço
que decide quando a `main` está parada é o 5**, medido em 09/11: naquele dia, com a `main` sem andar
e **zero** PR aberto, a única coisa que respondia era a branch de trabalho dele. É por isso que
*"comparar só o tip"* — o que eu ofereci ao usuário em 28/11 e 29/11 — é **estreito demais**, e
manter o braço 5 custa zero.

### O que governa

A `ADR-2026-11-29` decide os seis pontos: seleção por **classe de custo declarada** e não por lista
de números; braço pulado por escolha como **terceiro estado**, que não é `N/A` e nunca imprime
`leitura completa`; modo barato **não** padrão, nomeando o que não cobriu; veredito binário que
manda rodar a completa; read de **detalhe** por PR morando aqui com o **conjunto** ainda vindo do
`snap_prs` (fonte única, precedente do braço 5); e `draft` declarado como estado de agora.

🔴 **O risco que esta REQ aceita e torna visível:** um modo que descarta os braços 2, 3 e 4
reintroduz, por desenho, a cegueira de 09/11 — era precisamente a ausência do braço de comentários.
Nenhum gate pode impedir isso, porque nenhum gate sabe qual pergunta a pessoa estava fazendo. O que
se pode fazer é a saída dizer, em linha própria, o que ficou de fora — e é isso que os ACs cobram.

## Acceptance Criteria

- [x] O braço 2 reporta, para cada PR **aberto** dele: `draft`, `updatedAt` em hora **local**, e as
      contagens de comentário e de comentário de review — com o **conjunto** de abertos ainda vindo
      do `snap_prs`, e só o detalhe lido aqui, uma chamada por PR aberto
- [x] Com **zero** PRs abertos dele, o braço 2 não faz nenhuma chamada de detalhe, e a saída do modo
      completo continua idêntica à de hoje fora do carimbo de hora — provado por `diff`
- [x] Falha na leitura do detalhe de um PR imprime `N/A` nomeando o PR, conta para `problemas` e o
      script sai 2 — nunca degrada em silêncio para a linha antiga
- [x] O arquivo declara, no comentário do braço, que `.draft` é estado de **agora** e que história de
      draft se lê no evento `ready_for_review` do timeline, com a medição do #711 datada
- [x] Existe um modo de **custo zero** que roda só os braços cuja classe de custo declarada é zero,
      selecionados **pela classe** lida do próprio arquivo, nunca por lista de números chumbada
- [x] O modo de custo zero imprime, em linha própria, **quais** braços não foram lidos e que a
      leitura **não** cobre issue nossa, PR dele nem comentário
- [x] O modo de custo zero **nunca** imprime `leitura completa`, e braço pulado por escolha **não**
      conta para `problemas` nem muda o código de saída — falsificado nas duas direções
- [x] O modo de custo zero dá veredito binário: sem diferença diz que não mexeu; com diferença manda
      rodar a leitura completa, sem concluir nada sobre os braços que não rodou
- [x] Sem bandeira, o comportamento é o de **hoje**: a leitura completa dos cinco braços
- [x] `check-vigia-forma.sh` e o agregador `run-local-gates.sh` continuam `rc=0`, e o script segue
      declarado em `FORA` com o motivo intacto — `16 executado(s) · 0 falha(s)` em 29/11. 🔴 **E a
      declaração do `FORA` estava desatualizada pela nossa própria mudança:** ela chumbava *"3 a 4
      chamadas da API"*, e o custo agora se **deriva** das linhas `# custo:` do script, com um modo
      de custo zero. Corrigida no mesmo ciclo

## Linked ADR
ADR: docs/adr/ADR-2026-11-29-a-leitura-avulsa-ganha-modo-de-custo-zero-e-leitura-parcial-por-escolha-declara-o-que-nao-cobriu-sem-virar-n-a.md

## Blocked by ADRs
<!-- none -->

## Linked Roadmap
Roadmap: docs/roadmaps/claude/done/ROADMAP-2026-11-29-o-braco-de-prs-da-leitura-avulsa-nao-reporta-draft-nem-atividade-e-falta-o-modo-sem-api.md
