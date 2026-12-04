---
status: wip
date: 2026-12-04
req: "docs/requisições/claude/REQ-2026-12-04-o-leitura-avulsa-nao-le-discussions-e-o-gate-da-convencao-de-custo-que-ele-declara-nao-existe.md"
squad: "claude"
---

# Roadmap: o leitura-avulsa nao le Discussions, e o gate da convencao de custo que ele declara nao existe

> Created: 2026-12-04 | Status: wip

## Context
<!-- Derived from REQ: REQ-2026-12-04-o-leitura-avulsa-nao-le-discussions-e-o-gate-da-convencao-de-custo-que-ele-declara-nao-existe.md -->
REQ: docs/requisições/claude/REQ-2026-12-04-o-leitura-avulsa-nao-le-discussions-e-o-gate-da-convencao-de-custo-que-ele-declara-nao-existe.md

## Acceptance Criteria
<!-- Consolidated criteria for this roadmap. Detail per ML in the waves below. -->
- [ ] O sexto braço le as nossas Discussions com o ultimo autor, em forma de FATO, com denominador e `N/A` nomeado
- [ ] O gate da convencao de custo EXISTE e reprova braco sem classe declarada, com guarda de vacuidade
- [ ] A contagem de bracos deixa de ser escrita a mao nos tres sitios que dizem `cinco`

## Status Legend
⬜ Pending · 🔄 In progress · ✅ Done · ❌ Blocked

## Wave 0 — Threat Model
> Dependencies: none. Blocks all implementation.

### ML-0A — Threat model for this roadmap
**Status:** 🔄 In progress
**Files affected:** `scripts/leitura-avulsa-do-upstream.sh` (leitura), `scripts/run-local-gates.sh` (leitura)
**Actions:**
1. Enumeration completeness — is the list of surfaces in this roadmap complete? Name what is missing, or show the list is closed. Do not limit the search to the files already named by the REQ — before declaring the list closed, search the repository for other places that emit the same artifact or the same pattern (for example, grep for the literal the final artifact contains).
2. Threat model — who empties this Wave 0 without breaking any written rule, and how?
3. Falsification targets in both directions — for each surface, what breaks when the behavior regresses, and what breaks when it regresses the opposite way?
4. Declared residual — what this design accepts not covering.
**Acceptance criteria:**
- [ ] The four sections above answered with evidence, not a one-line assertion
- [ ] No implementation line written for this ML

**Wave gates:**
```bash
# cada linha roda num sh -c proprio — ver docs/cli-parity.md regra 5
bash -c 'test "$(grep -c "^# ── [0-9]*\." scripts/leitura-avulsa-do-upstream.sh)" -ge 5 || { echo "o censo de bracos nao casa nada: a convencao de cabecalho mudou"; exit 1; }'
```

## Wave 1 — Implementation (derived from REQ criteria)
> Dependencies: Wave 0 fechada.

### ML-1A — o gate da convencao de custo, que o script declara e nao existe
**Status:** ⬜ Pending
**Files affected:** `scripts/check-leitura-avulsa-classe-de-custo.sh` (novo), `scripts/run-local-gates.sh`
**Actions:**
1. O gate deriva, do proprio `leitura-avulsa-do-upstream.sh`, o conjunto de cabecalhos de braco e o
   de linhas `# custo:` imediatamente seguintes, e reprova quando um cabecalho nao tem classe.
2. Guarda de vacuidade: varrer **zero** cabecalho reprova, porque zero ali e derivacao quebrada e
   nao script limpo.
3. Declara o gate em `EXECUTAR` do `run-local-gates.sh` — o consumidor que o
   `check-orphan-gates.sh` do upstream exige de todo `scripts/check-*.sh`.
4. Falsifica nas duas direcoes, em copia descartavel: braco plantado SEM classe reprova; a copia
   intacta passa; classe fora do vocabulario (`zero`/`api`) reprova.
**Acceptance criteria:**
- [ ] AC3 e AC4 da REQ satisfeitos, com a falsificacao nas tres direcoes escrita no relato
- [ ] O gate afirma a CONVENCAO (linha seguinte ao cabecalho), nao a mera presenca da string

### ML-1B — o sexto braco: as nossas Discussions, e quem falou por ultimo
**Status:** ⬜ Pending
**Files affected:** `scripts/leitura-avulsa-do-upstream.sh`
**Actions:**
1. Acrescenta o braco 6 com cabecalho na forma `# ── 6. …` e `# custo: api` na linha seguinte.
2. Le as Discussions **nossas** abertas no upstream por GraphQL, e o ultimo autor de cada uma, nos
   mesmos tres ramos do braco 3 — fala nossa, fala de outro, sem comentario —, com denominador.
3. `N/A` nomeado quando a leitura falha, somando a `problemas`, nunca "nada novo".
4. Troca os tres sitios que dizem `cinco` por contagem derivada dos cabecalhos.
**Acceptance criteria:**
- [ ] AC1, AC2, AC5, AC6 e AC7 da REQ satisfeitos
- [ ] O braco imprime FATO: nenhum ramo conclui de quem e a vez (D1 da ADR-2026-11-30)
- [ ] O gate do ML-1A passa com o braco novo — a propriedade deixa de ser so afirmada

**Wave gates:**
```bash
bash scripts/check-leitura-avulsa-classe-de-custo.sh
bash -c 'test "$(grep -c "^# custo: " scripts/leitura-avulsa-do-upstream.sh)" -eq "$(grep -c "^# ── [0-9]*\." scripts/leitura-avulsa-do-upstream.sh)" || { echo "cabecalho sem classe de custo"; exit 1; }'
bash -c 'grep -q "cinco bracos" scripts/leitura-avulsa-do-upstream.sh && { echo "a contagem de bracos continua escrita a mao"; exit 1; } || true'
```
