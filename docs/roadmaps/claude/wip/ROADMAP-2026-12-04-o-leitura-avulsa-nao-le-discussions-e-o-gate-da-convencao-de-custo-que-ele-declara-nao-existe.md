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
**Status:** ✅ Done

#### 1. Completude da enumeração — a lista é fechada, e DOIS dos doze sítios é que se tocam

Derivado em 04/12, no repositório inteiro, não só nos arquivos que a REQ nomeia:

```
quem usa a convencao de cabecalho/custo   leitura-avulsa-do-upstream.sh   5 cabecalhos / 5 custos
                                          e mais NENHUM arquivo
`cinco bracos` escrito a mao              12 sitios no repo
  no SCRIPT                                2   (linha 8, o uso; linha 492, o veredito)  <- os unicos a tocar
  em REQ/roadmap/ADR/handoff              8   registro DATADO -> nao se mexe
  CLAUDE.md:6243 e cli-parity.md:10518    2   outro assunto (`mode_downgrade`, gate do gemini)
o DAEMON                                  snap_main · snap_prs · snap_com · snap_issues
  mencoes a `discussion`                   ZERO
```

🔴 **A medição impediu dois erros de escopo.** Sem ela eu teria (a) "consertado" oito registros
datados, que é a forma de apodrecimento que esta casa já pagou, e (b) tocado duas linhas de outro
assunto por casar com a palavra.

**E o `snap_com` do daemon lê `repos/<repo>/issues/comments`, que NÃO inclui Discussion** — logo o
daemon é cego para a mesma superfície, e isso é residual declarado abaixo, não escopo deste ML.

#### 2. Threat model — quem esvazia esta Wave 0 sem quebrar regra escrita

| # | como | fechado por |
|---|---|---|
| **T1** | o gate compara duas contagens, e `0 == 0` **passa**: se a convenção de cabeçalho mudar, ele fica verde descrevendo o vazio | guarda de vacuidade: varrer zero cabeçalho **reprova** |
| **T2** | braço novo escreve `# custo: zero` **mentindo**, e entra no modo barato gastando API | 🔴 **NÃO fechado por gate** — ver residual R3 |
| **T3** | cabeçalho em outra forma (`# --- 6.`) fica invisível ao censo **e** ao `classe_do_braco` | o custo falha **fechado** (classe vazia ≠ `zero` → pulado), mas o censo não o vê: residual R2 |
| **T4** | o braço novo filtra `closed == false` e fica **silencioso para sempre** | medido: **3 de 3** Discussions nossas estão fechadas — o filtro óbvio é o próprio defeito |

🔴 **O T4 é o achado deste ML**, e ele veio de sonda que eu rodei esperando outra coisa: o
protótipo com `closed == false` devolveu **zero**, e zero ali é cegueira. A #664 foi fechada por ele
em **22/11 16:13**, onze dias antes de a nossa nota entrar no fio.

#### 3. Falsificação nas duas direções, por superfície

```
GATE   braco plantado SEM classe            -> REPROVA
       a copia INTACTA                      -> passa            <- o outro lado
       zero cabecalho (regex quebrada)      -> REPROVA por vacuidade
BRACO  fala NOSSA por ultimo                -> imprime fato, sem posse
       fala de OUTRO por ultimo             -> idem, e soma ao numerador
       sem comentario                       -> terceiro ramo
       leitura FALHA (gh falso que delega)   -> `N/A` nomeado, soma a `problemas`, rc=2
```

**O `gh` falso DELEGA ao real e deixa marca** — é o que faz dele controle em vez de simulação, e é a
forma já registrada para este script.

#### 4. Residual declarado

- **R1 — o daemon continua cego para Discussion.** Este ML dá o braço à leitura avulsa, que é o
  **primeiro sítio**, exatamente como o braço 5 (branches) fez. O caminho do `--sem-api`/diff segue
  sem Discussions.
- **R2 — cabeçalho fora da forma é invisível ao censo.** O custo falha fechado, então não há furo de
  gasto; o que se perde é o braço aparecer na contagem.
- **R3 — o gate verifica a FORMA da convenção, não a VERDADE da classe.** Nenhum gate pode medir
  quantas chamadas um braço faz sem rodá-lo. A verdade da classe é a medição do ML (AC7): o braço de
  Discussions custa **1** chamada GraphQL, medida por protótipo, e é por isso que ele é `api`.
- **R4 — Discussion que NÃO criamos e só comentamos fica fora**, porque o predicado é
  `author == ME`, o mesmo do braço 3. Hoje as 3 do repo são nossas, então o residual é vazio **por
  acervo**, não por desenho.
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
# cada linha roda num sh -c proprio — ver docs/cli-parity.md regra 5. O numero NAO se escreve aqui: o que se afirma e que o censo casa ALGO (vacuidade) e que a classe existe por cabecalho.
bash -c 'n=$(grep -c "^# ── [0-9]*\." scripts/leitura-avulsa-do-upstream.sh); test "$n" -ge 1 || { echo "o censo de bracos casou ZERO: a convencao de cabecalho mudou, e 0==0 passaria vacuamente (T1)"; exit 1; }'
bash -c 'test "$(grep -c "^# custo: " scripts/leitura-avulsa-do-upstream.sh)" -eq "$(grep -c "^# ── [0-9]*\." scripts/leitura-avulsa-do-upstream.sh)" || { echo "ha cabecalho de braco sem classe de custo na linha seguinte"; exit 1; }'
```

## Wave 1 — Implementation (derived from REQ criteria)
> Dependencies: Wave 0 fechada.

### ML-1A — o gate da convencao de custo, que o script declara e nao existe
**Status:** ✅ Done

#### O que o teste novo AFIRMA — uma frase por teste, Regra Dura de Reconciliação

O `--self-test` do gate afirma a conclusão do §2 deste roadmap (**T1**): que a comparação de duas
contagens **passa vacuamente em `0 == 0`**, e que por isso varrer zero cabeçalho tem de reprovar —
o caso `zero cabecalho REPROVA por vacuidade` é exatamente essa afirmação, exercitada por programa.

O passo novo no `local-gates.yml` afirma a conclusão de que **o acervo real exercita só o ramo que
passa**: com 5 de 5 braços declarando classe, nenhuma das três recusas roda no caminho real, logo
elas só existem verificadas se houver self-test com passo próprio.

#### Medição por efeito, no alvo real

```
check-leitura-avulsa-classe-de-custo  (alvo: scripts/leitura-avulsa-do-upstream.sh)
  cabecalhos: 5 · com classe: 5 · SEM classe: 0
  OK: todo cabecalho de braco declara a classe, e o vocabulario e `zero`/`api`.
rc=0        ·        baldes reconciliando: 5 + 0 = 5
```

#### Falsificação — cinco direções, em cópia descartável mutada POR PROGRAMA

```
copia intacta                                   rc=0   <- o outro lado
braco plantado SEM classe (`# ── 99.`)          rc=1   nomeia a linha do cabecalho
classe fora do vocabulario (`# custo: barato`)  rc=1   `zero`/`api` e lista fechada
`s/^# ── /# -- /`  (convencao quebrada)         rc=1   POR VACUIDADE, nao por sem-classe
alvo inexistente                                rc=2   "nao li" != "esta errado"
self-test: 5 caso(s) · 0 falha(s)      ·      piso no denominador: 5
```

🔴 **A quarta linha é a que vale.** Sem a guarda, aquele braço daria `0 == 0` e **rc=0** — verde
descrevendo o vazio, que é o defeito que o `run-local-gates.sh` e o
`check-req-done-com-criterio-aberto.sh` já pagaram nesta casa. O arquivo real **nunca** foi tocado:
as cinco fixtures são cópias dentro de um `mktemp -d`.

#### Os quatro gates do upstream que lintam os NOSSOS `.sh` — rodados, e um deles cobrou

```
check-git-branch-guard-hook-schema.sh    rc=0
check-interpolated-path-in-python.sh     rc=0
check-mktemp-cleanup.sh                  rc=0      <- a LAST-TRAP RULE, forma CONTAINED
check-no-trap-local-var.sh               rc=0
```

A primeira forma do self-test tinha **dois** `mktemp` e **um** `trap`, e o
`check-mktemp-cleanup.sh` recusa — é o mesmo gate que reprovou o CI em 14/11. A forma aceita é
**`CONTAINED`**: um `mktemp -d`, um `trap`, e todo arquivo derivado dentro dele.

🔴 **E a derivação desses quatro que o `CLAUDE.md` publicava NÃO TERMINA**: ela chama `git ls-tree`
**uma vez por script** e estourou os 120 s. Achado em passagem, de outra causa que a desta REQ —
corrigido no `CLAUDE.md` no mesmo ciclo, por ser afirmação nossa sobre instrumentação nossa, com a
decomposição medida em três passadas de cada forma.

🔴 **E o número que eu ia publicar lá era FICÇÃO — `0,195 s`.** Ele veio de uma cronometragem que
começou **depois** do `git ls-tree`, com o arquivo intermediário já escrito. A faixa honesta é
**20,3 a 22,9 s** para a forma com laço de `grep`, e **0,631 a 0,715 s** para a de três processos; o
`ls-tree` custa **248 a 280 ms**, logo a causa é criação de processo no MSYS, não a leitura do git.
Quem pegou foi a regra desta casa de rodar **três** passadas e escrever a faixa — a primeira passada
honesta deu 20 s, e 20 contra 0,195 não é variação de máquina.

**Files affected:** `scripts/check-leitura-avulsa-classe-de-custo.sh` (novo), `scripts/run-local-gates.sh`, `.github/workflows/local-gates.yml`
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
- [x] AC3 e AC4 da REQ satisfeitos, com a falsificacao nas tres direcoes escrita no relato —
      **cinco** direções, não três: as três recusas mais o alvo inexistente (rc=2) e a cópia intacta
- [x] O gate afirma a CONVENCAO (linha seguinte ao cabecalho), nao a mera presenca da string —
      o censo é uma máquina de estado (`esperando`) que casa a linha **imediatamente** seguinte, e o
      braço `# custo: barato` reprova, logo não é presença de string

### ML-1B — o sexto braco: as nossas Discussions, e quem falou por ultimo
**Status:** 🔄 In progress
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
