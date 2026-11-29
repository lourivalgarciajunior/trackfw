---
status: analyzing
date: 2026-11-29
req: "docs/requisições/claude/REQ-2026-11-29-o-braco-de-prs-da-leitura-avulsa-nao-reporta-draft-nem-atividade-e-falta-o-modo-sem-api.md"
squad: "claude"
---

# Roadmap: o braco de PRs da leitura avulsa nao reporta draft nem atividade, e falta o modo sem API

> Created: 2026-11-29 | Status: analyzing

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
- [ ] O braço 2 reporta `draft`, `updatedAt` local e as contagens de comentário e de review por PR
      aberto dele, com o conjunto ainda vindo do `snap_prs` e o detalhe lido aqui
- [ ] Existe modo de **custo zero**, selecionado por **classe de custo declarada** no arquivo, que
      nomeia os braços não lidos, nunca imprime `leitura completa`, e dá veredito binário
- [ ] Braço pulado por escolha não conta para `problemas` nem muda o código de saída, e **é** outra
      coisa que `N/A` — falsificado nas duas direções
- [ ] Sem bandeira, o comportamento é o de hoje, provado por `diff` da saída completa

## Status Legend
⬜ Pending · 🔄 In progress · ✅ Done · ❌ Blocked

## Wave 0 — Threat Model
> Dependencies: none. Blocks all implementation.

### ML-0A — Threat model for this roadmap
**Status:** 🔄 In progress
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
- [ ] As quatro seções acima respondidas com evidência medida, não afirmação de uma linha
- [ ] A enumeração dos sítios que leem a lista de PRs declarada **fechada por medição**, com o
      denominador impresso
- [ ] Nenhuma linha de implementação escrita neste ML

**Wave gates:**
```bash
test "$(grep -c "^# ── [0-9]\." scripts/leitura-avulsa-do-upstream.sh)" = 5
test "$(grep -cF 'gh api "repos/$REPO/pulls' scripts/vigia-do-upstream.sh)" = 1
```

## Wave 1 — Implementation (derived from REQ criteria)
> Dependencies: ML-0A done.

### ML-1A — o braço 2 passa a reportar draft e atividade, por PR aberto dele
**Status:** ⬜ Pending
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
- [ ] Com PR aberto, a linha dele traz draft, hora local de atualização e as duas contagens
- [ ] Com **zero** PRs abertos, nenhuma chamada de detalhe é feita e a saída completa fica idêntica à
      de hoje fora do carimbo de hora — provado por `diff`
- [ ] Detalhe ilegível produz `N/A` nomeando o PR e `rc=2`, falsificado por `gh` falso no PATH
- [ ] A declaração sobre `.draft` e `ready_for_review` está no arquivo, com a data

**Wave gates:**
```bash
bash -n scripts/leitura-avulsa-do-upstream.sh
grep -qF 'ready_for_review' scripts/leitura-avulsa-do-upstream.sh
bash scripts/check-vigia-forma.sh
```

### ML-1B — o modo de custo zero, e o terceiro estado
**Status:** ⬜ Pending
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
- [ ] O modo faz **zero** chamadas de API, provado por `gh` falso no PATH que marca quando é chamado
- [ ] A saída nomeia os braços pulados e nega cobertura de issue, PR e comentário
- [ ] `leitura completa` **não** aparece no modo barato, e aparece no modo padrão — as duas direções
- [ ] Braço pulado não altera `problemas` nem o `rc`; braço que **falhou** continua produzindo `rc=2`
      no mesmo modo — o que separa o terceiro estado do `N/A`
- [ ] Sem bandeira, a saída é idêntica à de hoje fora do carimbo de hora, por `diff`
- [ ] A seleção é derivada da classe declarada: acrescentar um braço de custo zero no arquivo o faz
      entrar no modo **sem** editar nenhuma lista

**Wave gates:**
```bash
test "$(grep -c '^# custo: ' scripts/leitura-avulsa-do-upstream.sh)" = 5
bash -n scripts/leitura-avulsa-do-upstream.sh
bash scripts/check-vigia-forma.sh
```

## Wave 2 — Falsificação e fechamento
> Dependencies: ML-1A e ML-1B done.

### ML-2A — falsificação nas duas direções, e o handoff
**Status:** ⬜ Pending
**Files affected:** `docs/agents-working-context.md`
**Actions:**
1. Exercitar os dois modos contra `gh` falso no PATH — com **marca** que prove se ele foi chamado,
   porque "zero chamadas" sem marca é indistinguível de sonda que não chegou lá.
2. Rodar os dois modos contra o acervo real e comparar a saída completa com a passada de 29/11
   18:10 por `diff`, para provar que o padrão não mudou.
3. Registrar no handoff o que foi medido, o que ficou declarado como residual, e a armadilha do
   `.draft` como estado de agora.
**Acceptance criteria:**
- [ ] As duas direções exercitadas por braço, com o denominador impresso
- [ ] `diff` contra a saída de 29/11 18:10 limitado ao carimbo de hora, no modo padrão
- [ ] Handoff atualizado — e o `check-handoff-cobre-o-ciclo.sh` cobra isto ao mover o roadmap

**Wave gates:**
```bash
bash scripts/check-gates-uma-linha-por-comando.sh
bash scripts/check-vigia-forma.sh
./bin/trackfw validate
```
