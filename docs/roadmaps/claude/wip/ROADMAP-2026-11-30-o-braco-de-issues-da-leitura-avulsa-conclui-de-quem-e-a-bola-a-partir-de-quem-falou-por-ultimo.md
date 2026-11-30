---
status: wip
date: 2026-11-30
req: "docs/requisições/claude/REQ-2026-11-30-o-braco-de-issues-da-leitura-avulsa-conclui-de-quem-e-a-bola-a-partir-de-quem-falou-por-ultimo.md"
squad: "claude"
---

# Roadmap: o braco de issues da leitura avulsa conclui de quem e a bola a partir de quem falou por ultimo

> Created: 2026-11-30 | Status: wip

## Context
<!-- Derived from REQ: REQ-2026-11-30-o-braco-de-issues-da-leitura-avulsa-conclui-de-quem-e-a-bola-a-partir-de-quem-falou-por-ultimo.md -->
REQ: docs/requisições/claude/REQ-2026-11-30-o-braco-de-issues-da-leitura-avulsa-conclui-de-quem-e-a-bola-a-partir-de-quem-falou-por-ultimo.md
ADR: docs/adr/ADR-2026-11-30-o-braco-de-issues-reporta-fato-e-nao-conclusao-e-o-estado-derivavel-vem-de-issue-para-req-para-roadmap-nunca-de-issue-para-roadmap.md

O braço 3 carimba `-> A BOLA E NOSSA, leia` a partir de *quem falou por último*. Medido em 30/11 às
12:10 na [#707](https://github.com/kgsaran/trackfw/issues/707): o comentário dele termina numa
condicional, a condição não se cumpriu (o roadmap da REQ dele está em `backlog/`), e não havia ação
nossa. O sinal que decide é derivável, mas **não** grepando a issue nos roadmaps — esse caminho
devolve `done` pela REQ errada.

## Acceptance Criteria
<!-- Consolidated criteria for this roadmap. Detail per ML in the waves below. -->
- [ ] O carimbo `A BOLA E NOSSA` sai da saída, em todos os ramos (AC1)
- [ ] O ramo imprime autor, hora local e **idade em dias** (AC2)
- [ ] O estado vem de `issue → REQ → roadmap`, e o caminho `issue → roadmap` fica vetado por
      medição, com a `#707` como contra-exemplo (AC3)
- [ ] O braço novo é de custo zero, declarado por `# custo:`, e roda no `--sem-api` por classe (AC4)
- [ ] `upstream/main` ausente produz `N/A` nomeado e `rc=2` (AC5)
- [ ] Duas REQs e nenhuma REQ são ramos distintos, os dois nomeados (AC6)
- [ ] Falsificação por `gh`/`git` falsos que delegam e deixam marca, com denominador impresso (AC7)
- [ ] O D2 da `ADR-2026-11-29` continua de pé: pulado nunca vira `leitura completa` (AC8)

## Status Legend
⬜ Pending · 🔄 In progress · ✅ Done · ❌ Blocked

## Wave 0 — Threat Model
> Dependencies: none. Blocks all implementation.

### ML-0A — Threat model for this roadmap
**Status:** ⬜ Pending
**Files affected:** `scripts/leitura-avulsa-do-upstream.sh`, `scripts/vigia-do-upstream.sh`
**Actions:**
1. **Completude da enumeração** — o carimbo `A BOLA E NOSSA` e a conclusão sobre "de quem é a vez"
   existem em **mais algum sítio**? Varrer `scripts/`, o daemon, os gates e o handoff pelo literal,
   não só o braço 3. Declarar a lista fechada **ou** nomear o que falta.
2. **Modelo de ameaça** — quem esvazia esta Wave 0 sem quebrar regra escrita? Dois candidatos a
   investigar: (a) o braço do estado derivar `backlog` de uma ref **velha** de `upstream/main` e
   afirmar estado que já mudou; (b) o braço imprimir `nenhuma REQ dele cita` por falha de leitura
   em vez de ausência real — silêncio com cara de informação.
3. **Alvos de falsificação nas duas direções** — por sítio: o que quebra quando o comportamento
   regride (o carimbo volta), e o que quebra quando regride ao contrário (o braço passa a afirmar
   `A BOLA E DELE`, que o predicado também não sustenta).
4. **Residual declarado** — o que este desenho aceita não cobrir.
**Acceptance criteria:**
- [ ] As quatro seções acima respondidas com evidência medida, não afirmação de uma linha
- [ ] A varredura do literal é por `git grep`, com o denominador impresso
- [ ] Nenhuma linha de implementação escrita neste ML

**Gates da wave:**
```bash
bash -n scripts/leitura-avulsa-do-upstream.sh
test "$(grep -c "^# ── [0-9]\." scripts/leitura-avulsa-do-upstream.sh)" = 5
test "$(grep -c "^# custo:" scripts/leitura-avulsa-do-upstream.sh)" -ge 5
```

## Wave 1 — Implementation (derived from REQ criteria)
> Dependencies: Wave 0.

### ML-1A — o veredito recua ao que o predicado sustenta
**Status:** ⬜ Pending
**Files affected:** `scripts/leitura-avulsa-do-upstream.sh`
**Actions:**
1. O ramo "outro autor falou por último" para de imprimir `A BOLA E NOSSA` e passa a imprimir o
   **fato**: autor, carimbo em hora local e **idade em dias** (D1, D2).
2. O contador `nossa_vez` e a linha `com a bola do nosso lado: N de M` deixam de afirmar posse.
   O denominador **fica** — ele é a propriedade 4 do arquivo —, mas conta *"issue(s) com fala dele
   por último"*, que é o que se mede.
3. Os outros dois ramos (`sem comentário ainda` e `último: nós`) passam pelo mesmo critério: eles
   dizem `aguardando ele`, que é conclusão. Reescrever para fato, ou declarar por que a conclusão
   se sustenta ali — 🔴 **e essa decisão vai escrita, não implícita**.
4. A idade sai do carimbo que a API já devolve; **zero** chamada nova.
**Acceptance criteria:**
- [ ] `A BOLA E NOSSA` tem **0** ocorrências na saída real, conferido por contagem (AC1)
- [ ] A linha traz autor, hora local e idade em dias (AC2)
- [ ] O denominador continua impresso, e o que ele conta está escrito na saída
- [ ] Os três ramos revisados, com a decisão sobre `aguardando ele` escrita no arquivo
- [ ] Nenhuma chamada de API nova, provado por `gh` falso que conta invocações

### ML-1B — o estado derivável, por issue → REQ → roadmap
**Status:** ⬜ Pending
**Files affected:** `scripts/leitura-avulsa-do-upstream.sh`
**Actions:**
1. Para cada issue nossa aberta, procurar o número em `docs/req` de `upstream/main` por `git grep`.
2. Para cada REQ encontrada, derivar o estado pelo roadmap **vinculado àquela REQ** — a chave
   `roadmap:` do frontmatter, com queda para casamento de slug quando a chave não existir.
3. 🔴 **Não** grepar a issue em `docs/roadmaps`: o caminho está vetado por medição (D3).
4. Declarar `# custo: zero` no braço e deixar o `--sem-api` selecioná-lo **pela classe** (D4).
5. `upstream/main` ausente → `N/A` nomeando `git fetch upstream`, conta para `problemas`, `rc=2`
   (D5).
6. Duas REQs → as duas impressas com os seus estados; nenhuma REQ → `nenhuma REQ dele cita` (D6).
**Acceptance criteria:**
- [ ] Com a `#707`, o braço imprime o estado `backlog` e nomeia a REQ que cita (AC3)
- [ ] O caminho vetado, rodado à parte como contra-exemplo, devolve `done` — a prova de que o
      desenho óbvio estava errado, medida e escrita
- [ ] `# custo: zero` presente, e o `--sem-api` roda o braço **sem** editar lista de números (AC4)
- [ ] Ref ausente → `N/A` nomeado + `rc=2`; ref presente → estado derivado. As duas direções (AC5)
- [ ] Os ramos "duas REQs" e "nenhuma REQ" exercitados e distintos entre si e de `done` (AC6)
- [ ] Zero chamada de API acrescentada, provado pela marca do `gh` falso

**Gates da wave:**
```bash
bash -n scripts/leitura-avulsa-do-upstream.sh
test "$(grep -c 'A BOLA E NOSSA' scripts/leitura-avulsa-do-upstream.sh)" = 0
grep -qF 'docs/req' scripts/leitura-avulsa-do-upstream.sh
bash scripts/check-vigia-forma.sh
```

## Wave 2 — Falsificação e registro
> Dependencies: Wave 1.

### ML-2A — falsificação consolidada, e o registro
**Status:** ⬜ Pending
**Files affected:** `CLAUDE.md`, `docs/agents-working-context.md`
**Actions:**
1. Exercitar **todos** os ramos novos por `gh` e `git` falsos no PATH que **delegam ao real e
   deixam marca** — é o que a declaração do `FORA` no agregador exige para este script.
2. Imprimir o **denominador** dos ramos exercitados, e fechar a conta contra os ramos que existem.
3. Rodar os quatro gates do upstream que lintam os nossos `.sh` (eles varrem `git ls-files '*.sh'`),
   antes de subir — a lista se deriva, não se escreve.
4. Registrar no `CLAUDE.md` o contra-exemplo da `#707` e o caminho vetado, e no handoff o que não se
   deriva.
**Acceptance criteria:**
- [ ] Cada ramo novo tem braço próprio, e o denominador fecha
- [ ] Os falsos **delegam** ao real e a marca prova que foram chamados (AC7)
- [ ] `leitura completa` continua ausente no modo barato e presente no padrão (AC8)
- [ ] O agregador `run-local-gates.sh` fecha sem falha, lido do **arquivo** e não do `rc` do cano
- [ ] O registro nomeia o caminho vetado, para ninguém "simplificar" de volta

**Gates da wave:**
```bash
bash -n scripts/leitura-avulsa-do-upstream.sh
bash scripts/check-vigia-forma.sh
bash scripts/check-mktemp-cleanup.sh
bash scripts/check-no-trap-local-var.sh
```
