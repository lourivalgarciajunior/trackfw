---
status: done
date: 2026-11-29
req: "docs/requisições/claude/REQ-2026-11-29-o-braco-de-prs-da-leitura-avulsa-nao-reporta-draft-nem-atividade-e-falta-o-modo-sem-api.md"
squad: "claude"
---

# Roadmap: o braco de PRs da leitura avulsa nao reporta draft nem atividade, e falta o modo sem API

> Created: 2026-11-29 | Status: done

## Context
<!-- Derived from REQ: REQ-2026-11-29-o-braco-de-prs-da-leitura-avulsa-nao-reporta-draft-nem-atividade-e-falta-o-modo-sem-api.md -->
REQ: docs/requisições/claude/REQ-2026-11-29-o-braco-de-prs-da-leitura-avulsa-nao-reporta-draft-nem-atividade-e-falta-o-modo-sem-api.md
ADR: docs/adr/ADR-2026-11-29-a-leitura-avulsa-ganha-modo-de-custo-zero-e-leitura-parcial-por-escolha-declara-o-que-nao-cobriu-sem-virar-n-a.md

Duas lacunas medidas em 29/11 no `scripts/leitura-avulsa-do-upstream.sh`, as duas de **conteúdo do
relato** e nenhuma de leitura falhando: o braço 2 não distingue PR em draft de PR pronto (âncora no
#711, **3 h 20 min** como draft em 27/11), e a pergunta estreita *"o acervo dele mexeu?"* custa
`3 + N` chamadas de API quando os dois braços que a respondem custam **zero**.

## Acceptance Criteria
<!-- Consolidated criteria for this roadmap. Detail per ML in the waves below. -->
- [x] O braço 2 reporta `draft`, `updatedAt` local e as contagens de comentário e de review por PR
      aberto dele, com o conjunto ainda vindo do `snap_prs` e o detalhe lido aqui
- [x] Existe modo de **custo zero**, selecionado por **classe de custo declarada** no arquivo, que
      nomeia os braços não lidos, nunca imprime `leitura completa`, e dá veredito binário
- [x] Braço pulado por escolha não conta para `problemas` nem muda o código de saída, e **é** outra
      coisa que `N/A` — falsificado nas duas direções
- [x] Sem bandeira, o comportamento é o de hoje, provado por `diff` da saída completa

## Status Legend
⬜ Pending · 🔄 In progress · ✅ Done · ❌ Blocked

## Wave 0 — Threat Model
> Dependencies: none. Blocks all implementation.

### ML-0A — Threat model for this roadmap
**Status:** ✅ Done
**Files affected:** `scripts/leitura-avulsa-do-upstream.sh`, `scripts/vigia-do-upstream.sh`
**Actions:**
1. **Completude da enumeração** — a lista de superfícies é fechada? São cinco braços
   (`grep -c '^# ── [0-9]\.'`), e o **conjunto** de PRs vem de um sítio só. Não limitar a busca aos
   arquivos nomeados pela REQ: varrer `scripts/` por outro lugar que leia a lista de PRs do upstream
   ou que derive "ele andou?" por conta própria, e nomear o que ficou de fora ou mostrar que fecha.
2. **Modelo de ameaça** — quem esvazia esta Wave 0 sem quebrar nenhuma regra escrita? O candidato
   nomeado é o próprio modo barato: alguém o roda, lê *"não mexeu"* e conclui *"nada novo"*, de volta
   ao defeito de 09/11, que era **exatamente** a ausência do braço de comentários.
3. **Alvos de falsificação nas duas direções** — por braço: o que quebra quando ele regride (deixa de
   acusar draft, deixa de nomear braço pulado) e o que quebra quando regride ao contrário (passa a
   contar braço pulado como `N/A` e sai 2 numa leitura que não falhou; passa a imprimir
   `leitura completa` no modo barato).
4. **Residual declarado** — o que este desenho aceita não cobrir: histórico de draft (o `.draft` é
   estado de agora), diff automático entre passadas (isso é o daemon), e o fato de nenhum gate poder
   saber qual pergunta a pessoa estava fazendo.
**Acceptance criteria:**
- [x] As quatro seções acima respondidas com evidência medida, não afirmação de uma linha
- [x] A enumeração dos sítios que leem a lista de PRs declarada **fechada por medição**, com o
      denominador impresso
- [x] Nenhuma linha de implementação escrita neste ML

#### Resultado do ML-0A, medido em 29/11 entre 18:25 e 18:55 local

**1 · Completude da enumeração — FECHADA, com denominador.**

```
scripts/ cujo grep de `gh api` casa, com o upstream no escopo    6 arquivo(s)
  dos 6, CHAMADA DE VERDADE                                      4
    vigia-do-upstream.sh             6   <- o daemon
    leitura-avulsa-do-upstream.sh    2   <- este
    censo-macos.sh                   2   <- runs do quality.yml do NOSSO repo (outra pergunta)
    check-required-status-checks.py  8   <- branch protection do NOSSO repo (outra pergunta)
  dos 6, o grep casou COMENTARIO e nao chamada                   2
    check-gates-falsify.sh:6371        falsify-recalibrate.sh:38
sitios que INVOCAM o endpoint pulls do upstream                  1   vigia-do-upstream.sh:144
cabecalhos de braco no leitura-avulsa                            5
```

🔴 **Dois dos seis eram comentário.** Contar *arquivo que casa o grep* daria **6** sítios onde há
**4** chamadas — mesma família do contador que procurou `divergen|inert` e devolveu 0 com o aviso
impresso duas linhas acima. A enumeração fecha em **2** scripts que leem estado do upstream para um
humano — o daemon e este — e **1** sítio que invoca a lista de PRs, que é o que o D5 exige para o
conjunto continuar saindo do `snap_prs`.

**2 · Modelo de ameaça — quem esvazia esta Wave 0 sem quebrar regra escrita.** Dois candidatos, e o
segundo saiu da revisão deste próprio ML:

- **O leitor apressado.** Roda o modo barato, lê *"não mexeu"* e conclui *"nada novo"* — o defeito de
  09/11 **por desenho**, e nenhum gate o alcança. Mitigação: D2 e D3.
- 🔴 **O braço novo sem classe de custo declarada.** Alguém acrescenta um braço que fala com a API e
  esquece a linha de classe. Se a seleção tratasse classe ausente como zero, o modo barato passaria a
  **gastar API em silêncio** — esvaziamento completo do D1. **Decisão tomada aqui:** classe ausente é
  lida como **custo não-zero**; o braço **não** entra no modo barato e **aparece** na lista de
  pulados. Falha fechada do lado do custo, visível do lado da cobertura.

**3 · Alvos de falsificação, nas duas direções.**

| propriedade | regride | regride ao contrário |
|---|---|---|
| detalhe do braço 2 | para de imprimir draft → PR em draft volta a parecer pronto | detalhe ilegível degrada em silêncio para a linha antiga, em vez de `N/A` + `rc=2` |
| classe de custo | braço de API entra no modo barato → gasta chamada | braço de custo zero fica de fora → o veredito perde o braço 5, que foi o que decidiu em 09/11 |
| terceiro estado | braço pulado conta para `problemas` → `rc=2` numa leitura que **não** falhou | braço que **falhou** é tratado como pulado → `rc=0` sobre leitura incompleta |
| linha final | modo barato imprime `leitura completa` | modo padrão deixa de imprimir, e a completa passa a parecer parcial |
| padrão sem bandeira | muda o comportamento de hoje | — (provado por `diff` da saída completa) |

**4 · Residual declarado.**

- **História de draft fica fora** — `.draft` é estado de agora (D6); história se lê no evento
  `ready_for_review`, à mão.
- **Diff automático entre passadas fica fora** (alternativa (c) do ADR): instrumento que guarda
  estado e decide o que mudou **é o daemon**.
- **Nenhum gate sabe qual pergunta a pessoa estava fazendo** — a defesa é a saída, não o gate.
- **O custo do detalhe cresce com os PRs abertos dele**, uma chamada por PR; hoje são zero.

#### 🔴 Este ML corrigiu um gate da Wave 1 que eu mesmo havia escrito com número chumbado

A primeira versão do gate do ML-1B era `... = 5`, e **isso apodrece por construção**: um braço 6 com
classe declarada faria o gate **reprovar por estar certo**. A propriedade é *"todo braço declara
classe"*, que é uma **igualdade entre duas contagens derivadas**:

```
grep -c '^# custo: '   ==   grep -c '^# ── [0-9]\.'
hoje:  0 == 5   ->  rc=1, e e o esperado — o ML-1B ainda nao rodou
```

🔴 **E o `= 5` do gate da Wave 0 FICA, de propósito:** ali a propriedade é outra — ele é **ratchet da
enumeração**. Um braço 6 **deve** reprovar aquele gate, porque a enumeração deste ML-0A passa a estar
aberta de novo.

**Wave gates:**
```bash
test "$(grep -c "^# ── [0-9]\." scripts/leitura-avulsa-do-upstream.sh)" = 5
test "$(grep -cF 'gh api "repos/$REPO/pulls' scripts/vigia-do-upstream.sh)" = 1
```

## Wave 1 — Implementation (derived from REQ criteria)
> Dependencies: ML-0A done.

### ML-1A — o braço 2 passa a reportar draft e atividade, por PR aberto dele
**Status:** ✅ Done
**Files affected:** `scripts/leitura-avulsa-do-upstream.sh`
**Actions:**
1. Manter o **conjunto** de abertos saindo do `snap_prs` (fonte única) e acrescentar, por número, um
   read de **detalhe** — `draft`, `updated_at`, `comments`, `review_comments` —, uma chamada por PR
   aberto, com a razão de morar aqui escrita no comentário do braço (precedente do braço 5).
2. Reportar `updated_at` em hora **local** pelo `local_de` que já existe, nunca com o sufixo `Z`.
3. Falha no detalhe de um PR imprime `N/A` **nomeando o PR**, incrementa `problemas` e o script sai
   2 — nunca degrada em silêncio para a linha antiga.
4. Declarar no comentário do braço que `.draft` é estado de **agora**, que história de draft se lê no
   evento `ready_for_review` do timeline, e datar a medição do #711.
**Acceptance criteria:**
- [x] Com PR aberto, a linha dele traz draft, hora local de atualização e as duas contagens
- [x] Com **zero** PRs abertos, nenhuma chamada de detalhe é feita e a saída completa fica idêntica à
      de hoje fora do carimbo de hora — provado por `diff`
- [x] Detalhe ilegível produz `N/A` nomeando o PR e `rc=2`, falsificado por `gh` falso no PATH
- [x] A declaração sobre `.draft` e `ready_for_review` está no arquivo, com a data

#### Resultado do ML-1A, medido em 29/11 entre 18:35 e 18:50 local

**O achado que mudou a implementação, medido ANTES de editar.** O laço do braço 2 rodava em cano,
logo em **subshell**, e um contador ali dentro se perde:

```
p=0; printf 'a\nb\n' | while read -r x; do p=$((p+1)); done   ->  p=0   PERDIDO
p=0; for x in a b;   do p=$((p+1)); done                      ->  p=2
```

🔴 Um `problemas=$((problemas+1))` naquele laço **sumiria**, e o script sairia **0** sobre leitura
que falhou — a falha **aberta** que a propriedade 3 proíbe. **Não era defeito do código de hoje** (lá
o laço só imprime), e seria defeito criado pela minha edição. Reestruturado para `for n in $nums`,
que é o padrão que o braço 3 já usa.

**Falsificação nas duas direções, com `gh` falso no PATH que DELEGA ao real e deixa MARCA** — sem
marca, *"zero chamadas"* é indistinguível de sonda que não chegou lá:

| braço | linha do PR | `rc` | linha final |
|---|---|---|---|
| detalhe **ok** | `#999 -> OPEN  🔴 DRAFT  atualizado 27/11 11:10  coment. 3 · review 1` | 0 | `leitura completa` |
| detalhe **falha** | `#999 -> OPEN  N/A: nao consegui ler o detalhe deste PR` | **2** | `1 braco(s) N/A: esta leitura esta INCOMPLETA` |

🔴 **O `rc=2` da segunda linha é a prova de que a reestruturação pegou** — no laço antigo o
incremento se perderia e o `rc` sairia 0.

**O custo do detalhe, provado por subtração em vez de afirmado:**

```
com injecao de 1 PR aberto    5 invocacoes do fake   das quais 1 no endpoint de detalhe
sem injecao (acervo real)     4 invocacoes           das quais 0 de detalhe
                              5 - 4 = 1  ->  uma chamada por PR aberto, e hoje sao ZERO
```

**E o padrão não mudou:** a saída completa contra a passada de 29/11 18:10 difere em **uma linha, o
carimbo de hora** (`diff rc=1`).

**Wave gates:**
```bash
bash -n scripts/leitura-avulsa-do-upstream.sh
grep -qF 'ready_for_review' scripts/leitura-avulsa-do-upstream.sh
bash scripts/check-vigia-forma.sh
```

### ML-1B — o modo de custo zero, e o terceiro estado
**Status:** ✅ Done
**Files affected:** `scripts/leitura-avulsa-do-upstream.sh`
**Actions:**
1. Cada braço declara a sua **classe de custo** numa linha de comentário canônica, e o modo
   seleciona **pela classe** lida do próprio arquivo — nunca por lista de números chumbada.
2. Braço não executado por escolha é **nomeado**, não conta para `problemas` e não muda o código de
   saída; a linha final do modo barato **não** é `leitura completa`.
3. O modo imprime, em linha própria, que a leitura **não** cobre issue nossa, PR dele nem comentário
   — nomeando os braços que ficaram de fora.
4. Veredito binário: sem diferença no tip nem branch com tip fora do checkout, diz que não mexeu;
   com diferença, manda rodar a leitura completa e não conclui nada sobre o que não rodou.
5. Sem bandeira, nada muda: cinco braços, como hoje.
**Acceptance criteria:**
- [x] O modo faz **zero** chamadas de API, provado por `gh` falso no PATH que marca quando é chamado
- [x] A saída nomeia os braços pulados e nega cobertura de issue, PR e comentário
- [x] `leitura completa` **não** aparece no modo barato, e aparece no modo padrão — as duas direções
- [x] Braço pulado não altera `problemas` nem o `rc`; braço que **falhou** continua produzindo `rc=2`
      no mesmo modo — o que separa o terceiro estado do `N/A`
- [x] Sem bandeira, a saída é idêntica à de hoje fora do carimbo de hora, por `diff`
- [x] A seleção é derivada da classe declarada: acrescentar um braço de custo zero no arquivo o faz
      entrar no modo **sem** editar nenhuma lista

#### Resultado do ML-1B, medido em 29/11 entre 18:52 e 18:56 local

**O modo barato, com `gh` falso no PATH que DEIXA MARCA:**

```
--sem-api   rc=0   invocacoes do gh falso: 0        <- zero chamada, PROVADA pela marca
  braco 1 (main)        rodou   428f6a12  commits a trazer: 0
  braco 5 (branches)    rodou   3 branch(es)  cemiterio 0
  bracos 2, 3 e 4       "PULADO por --sem-api, custo nao-zero."
  linha propria         "NAO foram lidos os bracos 2 3 4"
                        "esta leitura NAO cobre issue nossa, PR dele nem comentario."
  veredito              "o acervo dele nao mexeu. NADA se afirma sobre os bracos pulados."
  `leitura completa`    0 ocorrencia(s)
```

**Os dois contra-braços, com `git` falso que intercepta só o `ls-remote` e DELEGA o resto** — delegar
é o que faz disto controle:

| braço | `rc` | o que saiu |
|---|---|---|
| `ls-remote` **falha** | **2** | os dois braços de custo zero em `N/A`, e `2 braco(s) N/A: nem a parte de custo zero pode ser afirmada` |
| `ls-remote` devolve sha **novo** | 0 | `🔴 o acervo dele MEXEU. Rode a leitura completa` |

🔴 **A primeira linha é o que separa o terceiro estado do `N/A`:** com **3** braços pulados e **2**
braços falhando, a contagem saiu **2**, não 5 — braço pulado não entra em `problemas`. E o `rc=2`
prova que braço que **falhou** continua reprovando no mesmo modo.

**A seleção é derivada, provada com a mesma expressão do script contra fixture de 7 braços:**

```
braco 1 classe=[zero] RODA     braco 5 classe=[zero] RODA
braco 2 classe=[api]  PULADO   braco 6 classe=[zero] RODA   <- braco NOVO, nenhuma lista editada
braco 3 classe=[api]  PULADO   braco 7 classe=[]     PULADO <- classe AUSENTE = nao-zero (ML-0A)
braco 4 classe=[api]  PULADO
```

**Dois defeitos meus, achados antes de medir:** o sufixo de modo sairia **sempre**, porque
`${MODO:+...}` é não-vazio com `MODO` sempre definido — quebraria o AC da saída idêntica; e o
`--help` cortava justamente a linha do `--sem-api`.

🔴 **Decisão registrada no arquivo: o `rc` NÃO é sobrecarregado.** O contrato dele é integridade da
leitura (0 leu, 2 não pode afirmar); `MEXEU` sai com `rc=0`, e o veredito vai no texto. Misturar os
dois faria `rc=0` significar duas coisas, que é a família do verde pelo motivo errado.

**E o padrão não mudou:** `diff` da saída completa contra a passada anterior → **uma linha, o
carimbo de hora**. `--help` imprime o uso (`rc=0`) e opção desconhecida sai `rc=2` nomeando-a.

**Wave gates:**
```bash
test "$(grep -c "^# custo: " scripts/leitura-avulsa-do-upstream.sh)" = "$(grep -c "^# ── [0-9]\." scripts/leitura-avulsa-do-upstream.sh)"
bash -n scripts/leitura-avulsa-do-upstream.sh
bash scripts/check-vigia-forma.sh
```

## Wave 2 — Falsificação e fechamento
> Dependencies: ML-1A e ML-1B done.

### ML-2A — falsificação nas duas direções, e o handoff
**Status:** ✅ Done
**Files affected:** `docs/agents-working-context.md`
**Actions:**
1. Exercitar os dois modos contra `gh` falso no PATH — com **marca** que prove se ele foi chamado,
   porque "zero chamadas" sem marca é indistinguível de sonda que não chegou lá.
2. Rodar os dois modos contra o acervo real e comparar a saída completa com a passada de 29/11
   18:10 por `diff`, para provar que o padrão não mudou.
3. Registrar no handoff o que foi medido, o que ficou declarado como residual, e a armadilha do
   `.draft` como estado de agora.
**Acceptance criteria:**
- [x] As duas direções exercitadas por braço, com o denominador impresso
- [x] `diff` contra a saída de 29/11 18:10 limitado ao carimbo de hora, no modo padrão
- [x] Handoff atualizado — e o `check-handoff-cobre-o-ciclo.sh` cobra isto ao mover o roadmap

#### Resultado do ML-2A, medido em 29/11 por volta das 19:0x local

**As duas direções já tinham sido exercitadas dentro de cada ML, com `fake` que DELEGA e deixa
MARCA** — o consolidado, com os denominadores:

```
detalhe por PR      ok / falha          rc=0 / rc=2        5 e 5 invocacoes marcadas
custo do detalhe    com / sem injecao   5 e 4 invocacoes   5 - 4 = 1 por PR aberto
--sem-api           normal              rc=0, 0 invocacoes do gh falso
ls-remote           falha / sha novo    rc=2 / rc=0        3 e 7 invocacoes marcadas
selecao por classe  fixture de 7 bracos 7 de 7 classificados (inclui classe AUSENTE)
regras de wip/      base / sem cerca    0 mencoes / AC7 dispara
```

**O `diff` do modo padrão contra a passada de 29/11 18:10 — a de antes do ML-1A — fica numa linha,
o carimbo de hora.** Foi conferido em três pontos do ciclo (depois do ML-1A, depois do ML-1B e
depois da nota do `rc`), e nos três deu `diff rc=1` com a linha `agora:`.

**O handoff foi anexado pelo `anexa-crlf.sh`, que verifica por efeito em vez de prometer:**

```
7720 byte(s) anexados e verificados   ·   LF puro 0 antes e 0 depois
handoff   38942 -> 39082 linhas       ·   CR-solto 4 ANTES e 4 DEPOIS
```

🔴 **O `CR − CRLF` é o instrumento, não `CR == linhas`** — este arquivo tem 4 CR soltos de heredocs
antigos, e um deles já foi colapsado por uma edição em 11/11. Os dois números batem antes e depois.

**Wave gates:**
```bash
bash scripts/check-gates-uma-linha-por-comando.sh
bash scripts/check-vigia-forma.sh
./bin/trackfw validate
```
