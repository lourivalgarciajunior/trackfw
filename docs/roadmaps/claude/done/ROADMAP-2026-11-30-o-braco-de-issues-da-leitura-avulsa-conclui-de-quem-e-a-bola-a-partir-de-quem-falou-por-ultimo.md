---
status: done
date: 2026-11-30
req: "docs/requisições/claude/REQ-2026-11-30-o-braco-de-issues-da-leitura-avulsa-conclui-de-quem-e-a-bola-a-partir-de-quem-falou-por-ultimo.md"
squad: "claude"
---

# Roadmap: o braco de issues da leitura avulsa conclui de quem e a bola a partir de quem falou por ultimo

> Created: 2026-11-30 | Status: done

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
- [x] O carimbo `A BOLA E NOSSA` sai da saída, em todos os ramos (AC1)
- [x] O ramo imprime autor, hora local e **idade em dias** (AC2)
- [x] O estado vem de `issue → REQ → roadmap`, e o caminho `issue → roadmap` fica vetado por
      medição, com a `#707` como contra-exemplo (AC3)
- [x] A derivação não acrescenta chamada de API, provado por `gh` falso que delega e marca (AC4)
- [x] `upstream/main` ausente produz `N/A` nomeado e `rc=2` (AC5)
- [x] Duas REQs e nenhuma REQ são ramos distintos, os dois nomeados (AC6)
- [x] Falsificação por `gh`/`git` falsos que delegam e deixam marca, com denominador impresso (AC7)
- [x] O D2 da `ADR-2026-11-29` continua de pé: pulado nunca vira `leitura completa` (AC8)

## Status Legend
⬜ Pending · 🔄 In progress · ✅ Done · ❌ Blocked

## Wave 0 — Threat Model
> Dependencies: none. Blocks all implementation.

### ML-0A — Threat model for this roadmap
**Status:** ✅ Done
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
- [x] As quatro seções acima respondidas com evidência medida, não afirmação de uma linha
- [x] A varredura do literal é por `git grep`, com o denominador impresso
- [x] Nenhuma linha de implementação escrita neste ML

#### Resultado do ML-0A, medido em 30/11/2026 entre 12:10 e 12:40 local

**Ação 1 — a enumeração está FECHADA, e o denominador é 1 arquivo.** Varrido todo o conteúdo
rastreado por `git grep`, com quatro literais e não só um:

```
A BOLA E NOSSA        4 arquivo(s)  — 3 sao a propria governanca deste trabalho (prosa)
                                       1 e o script:  scripts/leitura-avulsa-do-upstream.sh
sitios no script      L46 (propriedade 4) · L215 · L226 · L228 · L230 · L231 · L234
scripts/vigia-do-upstream.sh            0  <- o daemon NAO conclui posse
docs/agents-working-context.md          0
CLAUDE.md · check-vigia-forma.sh        0 · 0
```

🔴 **Os três arquivos de prosa são da família do ruído permanente**, e é por isso que o gate da
Wave 1 grepa **só o script**: um gate que procurasse o literal no repositório inteiro ficaria
vermelho para sempre, porque o registro histórico cita a string — o defeito que levamos ao upstream
na [#530](https://github.com/kgsaran/trackfw/issues/530) e que o
`check-contorno-dos-shims-caducou.sh` já pagou aqui.

**Ação 2 — modelo de ameaça: TRÊS candidatos, e o terceiro foi medido e não estava previsto.**

| # | quem esvazia esta Wave 0 sem quebrar regra escrita | estado |
|---|---|---|
| T1 | `upstream/main` **velho** no checkout: o braço deriva `backlog` de uma ref que já mudou. O D5 cobre **ausência**, não **defasagem** | mitigação para o ML-1B: o braço 1 já lê o tip do **remoto** por `git ls-remote`; comparar com o local e **dizer** quando divergem |
| T2 | `nenhuma REQ dele cita` por **falha de leitura** em vez de ausência real | mitigação: `git grep` sai **1** para "não casou" e **≥2** para erro — distinguir os dois, nunca tratar não-zero como ausência. É a família do `grep -c` que sai 1 com zero correspondências |
| T3 | 🔴 **o `roadmap_gate_coverage` NÃO fala sobre este documento**, logo o bloco de gates da Wave 0 **não é guardado pelo `validate`** — só pelo `trackfw barrier` | medido em 8 braços, **não isolado**; ver abaixo |

**O T3, medido — e é o que torna este ML mais que cerimônia:**

```
BRACO 3   cabecalho trocado por `## Modelo de ameaca`          rc=1  roadmap_wave0_required ACUSA
BRACO 6   cabecalho EXATO `## Wave 0`                          rc=1  a MESMA regra acusa
  -> o laco da regra ALCANCA o nosso arquivo, e `HasWave0` exige a forma do template

BRACO 2   cercas do gate removidas, MLs todos pendentes        silencio   (esperado: ML-4D)
BRACO 4   cercas removidas + 1 ML nao-pendente (grafia EN)     silencio
BRACO 5   o mesmo, grafia PT (`🔄 Em andamento`)                silencio
BRACO 7   bloco trocado pela forma `Malformed` DO PRODUTO
          (`**Gates da wave:**` + prosa em blockquote)         silencio
BRACO 8   o mesmo, com os QUATRO MLs nao-pendentes             silencio
BRACO 1   arvore REAL, bloco real, ML-0A nao-pendente          silencio  rc=0 · 4 avisos
```

🔴 **O corpo do braço 7 é exatamente o caso que o teste do produto afirma ser `Wave0GateMalformed`**
(`internal/roadmapdoc/wave0_gate_cause_test.go`, caso *"marcador sem cerca antes do proximo
heading"*). Em isolamento ele acusa; dentro de um roadmap completo, cala. **Candidato não
isolado:** a fronteira da onda, ou a cerca de uma onda **posterior** satisfazendo a Wave 0 — este
documento tem bloco de gates em três ondas.

🔴 **Isto NÃO foi levado ao upstream, e a razão é regra desta casa:** achado em produto dele vira
**issue**, nunca correção local — e issue sem isolamento é o que me custou o #497 e o #499.
Isolar é trabalho próprio, e **não** é ML deste roadmap: a causa é outra (regra do produto dele, não
o braço do nosso script), logo pelo teste da Regra Dura ela não cabe nesta REQ.

🔴 **E a minha primeira sonda foi a ERRADA, pela sétima vez nesta casa.** Eu removi as cercas com
`sed` deixando os comandos como **texto pelado**, e o `ParseGates` os leu como comandos — então o
silêncio do braço 2 não dizia nada sobre cerca. O que separou foi ler o **predicado** no fonte
(`hasAnyNonPendingML`, `Wave0GateDiagnosisDetail`) e o **caso do teste do produto**, não insistir na
sonda. *Zero com sonda errada é cegueira.*

> ✅ **ISOLADO em 01/12/2026, e o isolamento REFUTOU o achado — a conclusão acima era falsa.** O
> caminho escrito aqui foi percorrido: binário 11.9.1 da árvore, worktree descartável, fixture num
> `wip/` criado só lá, veredito lido pelas **linhas** que mencionam gate/wave.
>
> ```
> C  fixture INTACTA                    0 mencao(oes)   silencio — correto
> A  as duas cercas fora, por NUMERO    1 mencao        ✗ ACUSA "gate block was not found"
> B  a forma `Malformed` DO PRODUTO     1 mencao        ✗ ACUSA, a mesma mensagem
> D  `sed` de PRIMEIRA ocorrencia       0 mencao(oes)   silencio — A SONDA ERRADA
> ```
>
> 🔴 **A regra FALA sobre este documento**, nas quatro causas e sem corte. E a causa do silêncio é a
> mais circular que esta casa registrou: **a sonda mutava a própria descrição dela.** Há **quatro**
> ocorrências de `**Gates da wave:**` neste arquivo, e a primeira em ordem é a **linha 100** — dentro
> da tabela de medição deste mesmo ML-0A, **dentro de cerca** (91–103), logo mascarada e invisível à
> regra. O bloco real, na 171, ficava intacto.
>
> **Então o T3 do residual (ação 4) está FECHADO, e não por ter virado issue:** não há defeito a
> levar. O isolamento era a pré-condição, e ele derrubou o achado — que é o desenho funcionando.
> Detalhe, cadeia de decisão lida no fonte e a retratação explícita estão na seção
> `✅ O roadmap_gate_coverage FALA sobre o nosso roadmap` do `CLAUDE.md`.
>
> 🔴 **E esta é a OITAVA grafia de *zero com sonda errada é cegueira* nesta casa** — a sétima está no
> parágrafo logo acima, do mesmo dia. A diferença é que ali a sonda lia o objeto certo pelo caminho
> errado; aqui ela **nunca tocou o objeto**.

**Ação 3 — alvos de falsificação nas duas direções, por sítio.**

| sítio | regressão (o carimbo volta) | regressão CONTRÁRIA |
|---|---|---|
| L230 | o gate `grep -c 'A BOLA E NOSSA' … = 0` da Wave 1 pega | 🔴 **nada pega** `A BOLA E DELE`, que o predicado também não sustenta |
| L226/L228 | — | `aguardando ele` é conclusão, e sobrevive à AC1 por não conter o literal |
| L215/L234 | — | o denominador pode passar a contar posse outra vez com outro nome |

🔴 **A direção contrária é a descoberta da ação 3**, e ela muda o gate: um gate que proíba **só** o
literal de hoje é burlável trocando a palavra. O gate da Wave 1 ganha, no ML-1A, uma linha que
conta a **família** de literais de posse — e **só fora de comentário**, porque o próprio script
passa a citar o literal ao explicar por que ele saiu.

> 🔴 **Emenda escrita no ML-1A, porque a frase original desta linha era FALSA.** Ela dizia que a
> família seria *"derivada e não enumerada à mão"*. **Sinônimo não se deriva** — não existe
> predicado que produza *"a bola é dele"* a partir do código. A família é uma **lista declarada,
> curta e literal**, e o residual da ação 4 já diz o que isso custa: sinônimo novo e não listado
> passa, e o remédio é acrescentá-lo à lista, nunca alargar a regra. É exatamente o precedente do
> `check-os-predicate-classification.sh`. Afirmar "derivada" sobre uma lista seria a mesma coisa
> que este arquivo recusa em todo lugar — chamar de medição o que é escolha.

**Ação 4 — residual declarado.**

- **Defasagem de ref (T1) fica mitigada, não fechada.** O braço dirá quando o local divergir do
  remoto; não haverá `git fetch` automático — script que muda o estado que mede deixa de ser
  medição, que é a razão de o `check-inherited-req.sh` não buscar sozinho.
- **A convenção do acervo dele** (a REQ citar o número da issue) valeu em **6 de 6** em 30/11 e não
  é garantia. O D6 cobre com `nenhuma REQ dele cita`.
- **O T3 fica aberto e fora desta REQ**, nomeado acima, com o caminho de isolamento escrito.
- **Nenhum gate guarda a direção contrária hoje.** O ML-1A fecha para a família de literais; um
  sinônimo novo e não listado volta a passar, e o remédio é acrescentá-lo à família — nunca alargar
  a regra, que é o precedente do `check-os-predicate-classification.sh`.

#### O gate novo da Wave 0 declara o que afirma, e foi falsificado

🔴 **Regra Dura de Reconciliação:** a quarta linha do gate afirma a **conclusão da ação 1** — que os
sítios do literal vivem em **um só** arquivo de `scripts/`. Falsificada nas duas direções, e o
limite medido:

```
escopo `-- scripts` (como escrito)   valor=1   test -le 1  ->  rc=0   passa
o MESMO teste, escopo `-- .`         valor=4   test -le 1  ->  rc=1   DISCRIMINA
arquivo NAO rastreado com o literal  valor=1                      <- invisivel
```

**Limite declarado:** o `git grep` só vê conteúdo **rastreado**, então sítio novo em arquivo não
commitado passa — é o mesmo limite que o `check-os-predicate-classification.sh` já declara, e em CI
não é limitação, porque lá tudo chega commitado.

**Gates da wave:**
```bash
bash -n scripts/leitura-avulsa-do-upstream.sh
test "$(grep -c "^# ── [0-9]\." scripts/leitura-avulsa-do-upstream.sh)" = 5
test "$(grep -c "^# custo:" scripts/leitura-avulsa-do-upstream.sh)" -ge 5
test "$(git grep -l -F 'A BOLA E NOSSA' -- scripts | grep -c .)" -le 1
```

## Wave 1 — Implementation (derived from REQ criteria)
> Dependencies: Wave 0.

### ML-1A — o veredito recua ao que o predicado sustenta
**Status:** ✅ Done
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
- [x] `A BOLA E NOSSA` tem **0** ocorrências na saída real, conferido por contagem (AC1)
- [x] A linha traz autor, hora local e idade em dias (AC2)
- [x] O denominador continua impresso, e o que ele conta está escrito na saída
- [x] Os três ramos revisados, com a decisão sobre `aguardando ele` escrita no arquivo
- [x] Nenhuma chamada de API nova, provado por `gh` falso que conta invocações

#### Resultado do ML-1A, medido em 30/11/2026 entre 12:43 e 12:48 local

**A saída real, lado a lado — `diff` das duas versões, fora o carimbo de hora:**

```
-     #707   🔴 ultimo: kgsaran (25/11 08:04)  -> A BOLA E NOSSA, leia
-   com a bola do nosso lado: 1 de 1
+     #707   ultimo: kgsaran (25/11 08:04, ha 5 dia(s))
+   com fala de outro autor por ultimo: 1 de 1
- NOSSAS issues abertas no upstream, e de quem e a bola:
+ NOSSAS issues abertas no upstream, e quem falou por ultimo:
```

**Contagens na SAÍDA, não no fonte** — que é o que a AC1 exige:

```
A BOLA E NOSSA   0      bola             0
A BOLA E DELE    0      aguardando ele   0
"dia(s)"         1      <- a idade, no unico ramo que a produz hoje
```

**Zero chamada de API nova, provado pela marca** — `gh` falso no PATH que **delega ao real** e
registra cada invocação:

```
copia de HEAD (antes do ML-1A)   rc=0   chamadas de gh: 4
a arvore (depois do ML-1A)       rc=0   chamadas de gh: 4
```

🔴 **A marca é o que torna isto controle:** com 4 registros, "zero chamada nova" não é
indistinguível de "o falso não entrou no PATH" — o modo de falha que esta casa já mediu.

**O `idade_de`, nos cinco ramos, com a função EXTRAÍDA do arquivo real:**

| entrada | saída |
|---|---|
| `2026-11-25T11:04:20Z` (o carimbo da #707) | `5` |
| vazio · sem argumento · `nao-e-data` | `?` · `?` · `?` |
| agora | `0` |

🔴 **Carimbo ilegível sai `?` e nunca `0`**, porque `ha 0 dia(s)` afirmaria que a fala é de hoje —
o engano que este ML existe para tirar. E `sem argumento` não estoura sob `set -u` por causa do
`${1:-}`, conferido por efeito.

**Os três ramos passaram pelo mesmo critério, e a decisão sobre o terceiro ficou escrita no
script:** o ramo em que **nós** falamos por último dizia `aguardando ele`, e isso também é
conclusão — a nossa própria fala pode ser pergunta, resposta ou nada a cobrar, e o predicado não
distingue. Saiu.

🔴 **E ao escrever o motivo no script eu pisei na armadilha da
[#530](https://github.com/kgsaran/trackfw/issues/530):** o comentário novo **cita** o literal, então
um gate `grep -c 'A BOLA E NOSSA' = 0` sobre o arquivo ficaria vermelho para sempre. O gate da wave
filtra comentário, e isso está falsificado nas duas direções:

```
com o filtro de comentario      rc=0   passa
SEM o filtro (o mesmo gate)     rc=1   <- o comentario basta para reprovar
```

**Resíduo fechado no caminho:** `pular 3` ainda dizia *"(de quem e a bola)"* — achado pela varredura
de `bola` **fora de comentário**, que devolveu 1 quando eu esperava 0. A sonda larga pegou o que a
estreita teria perdido.

🔴 **E o guard recusou a minha primeira sonda do `idade_de`**, por shell aninhado que ele não pode
ler (`shell wrapper not analyzed`). Falha fechada, e **não se contorna**: a sonda foi para arquivo,
que é a forma certa de qualquer modo — e a função é **extraída** do arquivo real, nunca reescrita na
sonda, porque reescrever mediria outra coisa.

### ML-1B — o estado derivável, por issue → REQ → roadmap
**Status:** ✅ Done
**Files affected:** `scripts/leitura-avulsa-do-upstream.sh`
**Actions:**
1. Para cada issue nossa aberta, procurar o número em `docs/req` de `upstream/main` por `git grep`.
2. Para cada REQ encontrada, derivar o estado pelo roadmap **vinculado àquela REQ** — a chave
   `roadmap:` do frontmatter, com queda para casamento de slug quando a chave não existir.
3. 🔴 **Não** grepar a issue em `docs/roadmaps`: o caminho está vetado por medição (D3).
4. A derivação vive **dentro** do braço 3 e **não acrescenta chamada de API** — `git grep` e
   `git show` sobre `upstream/main` (D4, emendado no próprio ML).
   > 🔴 **A ação original pedia um braço próprio de `# custo: zero` rodando no `--sem-api`, e a
   > medição a derrubou:** no modo barato o braço 3 é pulado e **não existe lista de issues**, logo
   > o braço de estado seria **vacuoso no único modo em que rodaria** — zero com sonda errada,
   > construído por mim de propósito. A ADR e a AC4 foram emendadas com a medição.
5. `upstream/main` ausente → `N/A` nomeando `git fetch upstream`, conta para `problemas`, `rc=2`
   (D5).
6. Duas REQs → as duas impressas com os seus estados; nenhuma REQ → `nenhuma REQ dele cita` (D6).
**Acceptance criteria:**
- [x] Com a `#707`, o braço imprime o estado `backlog` e nomeia a REQ que cita (AC3)
- [x] O caminho vetado, rodado à parte como contra-exemplo, devolve `done` — a prova de que o
      desenho óbvio estava errado, medida e escrita
- [x] O número de invocações de `gh` é **o mesmo** antes e depois, por `gh` falso que delega e
      marca — a derivação não acrescenta chamada (AC4, emendada)
- [x] Ref ausente → `N/A` nomeado + `rc=2`; ref presente → estado derivado. As duas direções (AC5)
- [x] Os ramos "duas REQs" e "nenhuma REQ" exercitados e distintos entre si e de `done` (AC6)
- [x] Zero chamada de API acrescentada, provado pela marca do `gh` falso

#### Resultado do ML-1B, medido em 30/11/2026 entre 12:55 e 13:20 local

**A saída, com o sinal que faltava — e ele responde o caso que abriu a REQ:**

```
    #707   ultimo: kgsaran (25/11 08:04, ha 5 dia(s))
           trabalho no acervo dele: backlog em REQ-2026-11-24-guard-de-write-scope-...
```

**O contra-exemplo do caminho VETADO, no mesmo acervo e no mesmo minuto:**

```
issue -> REQ -> roadmap  (adotado)   backlog        <- o trabalho esta parado do lado dele
issue -> roadmap         (vetado)    done em ROADMAP-2026-11-24-teste-de-orcamento-...
```

🔴 **O caminho óbvio devolve `done` para trabalho em `backlog/`**, porque o roadmap que importa não
cita a issue e um roadmap de **outra** REQ cita. O veto do D3 é medição, não preferência.

**Os seis ramos da função, com ela EXTRAÍDA do arquivo real:**

| ramo | `rc` | o que saiu |
|---|---|---|
| um vínculo (`#707`) | 0 | `backlog em REQ-...multiedit` |
| **duas** REQs (`#676`) | 0 | as duas, cada uma com o seu `done` |
| **nenhuma** REQ (`#999999`) | 0 | `nenhuma REQ dele cita` |
| `upstream/main` **ausente** (repo temporário) | **2** | `N/A: ... rode: git fetch upstream` |
| REQ **sem chave** `roadmap:` (`#217`) | 0 | `sem roadmap que eu consiga resolver em REQ-...` |
| **teto** (`#216`, quinze REQs) | 0 | 3 nomeadas `· (+12 REQ(s) a mais, de 15)` |

**Os três `rc` do `git grep` foram medidos antes de serem usados**, porque é o T2 do modelo de
ameaça: `0` casou, `1` não casou, **`128`** ref inválida. Tratar não-zero como ausência faria falha
de leitura virar `nenhuma REQ cita`.

**Zero chamada de API acrescentada:**

```
antes do ML-1A   4 chamadas      depois do ML-1A   4      depois do ML-1B   4
--sem-api        0 chamadas, braco 3 pulado, "leitura completa" 0 ocorrencia(s)
```

🔴 **O teto nasceu de uma medição, não de gosto:** a `#216` é citada por **quinze** REQs dele e a
linha passava de 1500 caracteres. O teto mostra 3 e **diz quantas são** — o denominador fica, que é
a propriedade 4 aplicada aqui. Nas nossas issues abertas o conjunto é de 1 a 2, então ele não morde
o caso comum.

🔴 **E o teto ESCONDEU o ramo que eu estava exercitando.** A sonda da queda por slug usava a `#216`,
cuja REQ sem chave está na **posição 5** — fora do teto. O ramo passou a ser medido pela `#217`, que
tem **três** REQs e cabe. *Instrumento que eu mesmo acabei de pôr mudou o que a sonda via*, e isso
é o controle raso da casa: a sonda se refaz depois de cada mudança, não antes.

**Duas medições de acervo que decidiram o desenho:**

```
chave `roadmap:` VELHA (aponta para arquivo inexistente)   0 de 271   <- nao ocorre hoje
REQ sem chave util                                        19 de 293   <- a queda por slug TEM caso
```

**Limite declarado:** o **casamento por slug em si** não foi exercitado — nos dois casos medidos a
REQ sem chave **também não tem roadmap nenhum** no acervo dele (conferido por `ls-tree`), então a
função cai no `sem roadmap que eu consiga resolver`, que é o veredito honesto. Exercitar o
casamento pediria uma REQ sem chave **com** roadmap de slug igual, e esse par não existe hoje.

🔴 **E peguei um defeito meu na própria sonda, antes de rodá-la:** `printf '%s' "$(f)"` seguido de
`$?` devolve o `rc` do **printf**, não da função. Família do `cano-mascara-exit-code`. O `rc` passou
a ser capturado na mesma atribuição.

**Gates da wave:**
```bash
bash -n scripts/leitura-avulsa-do-upstream.sh
test "$(grep -vE '^[[:space:]]*#' scripts/leitura-avulsa-do-upstream.sh | grep -ciE 'a bola e (nossa|dele)|bola|aguardando ele')" = 0
grep -qF 'docs/req' scripts/leitura-avulsa-do-upstream.sh
bash scripts/check-vigia-forma.sh
```

## Wave 2 — Falsificação e registro
> Dependencies: Wave 1.

### ML-2A — falsificação consolidada, e o registro
**Status:** ✅ Done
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
- [x] Cada ramo novo tem braço próprio, e o denominador fecha
- [x] Os falsos **delegam** ao real e a marca prova que foram chamados (AC7)
- [x] `leitura completa` continua ausente no modo barato e presente no padrão (AC8)
- [x] O agregador `run-local-gates.sh` fecha sem falha, lido do **arquivo** e não do `rc` do cano
      — **`16 executado(s) · 0 falha(s)`, `rc=0`**, com o marcador de fim presente. A linha ficou
      **desmarcada** enquanto a medição corria, em vez de marcada por otimismo.
- [x] O registro nomeia o caminho vetado, para ninguém "simplificar" de volta

#### Resultado do ML-2A, medido em 30/11/2026 entre 13:25 e 13:50 local

**O denominador da falsificação fecha, e os dois não exercitados estão nomeados:**

```
ramos que o codigo novo tem    13     exercitados  11     declarados fora  2
```

| grupo | ramos | exercitados |
|---|---|---|
| saída do braço 3 | 3 — sem comentário · nós falamos · outro falou | **3** |
| `estado_da_issue` | 7 — ref ausente · `grep rc≥2` · nenhuma REQ · chave boa · slug achou · slug não achou · teto | **5** |
| `idade_de` | 3 — carimbo válido · ilegível (`?`) · hoje (`0`) | **3** |

🔴 **Os dois fora, com o motivo e não com reticências:**

- **`git grep rc ≥ 2`** — com a ref válida não achei como fazer o `git grep` errar. O ramo existe
  porque o T2 do modelo de ameaça o pede (não-zero ≠ ausência), e fica **defensivo e declarado**.
- **o casamento por slug em si** — nos dois casos reais a REQ sem chave **também** não tem roadmap
  nenhum no acervo dele (conferido por `ls-tree`), então a função cai no veredito honesto. O par
  "sem chave **com** roadmap de slug igual" **não existe hoje**.

**Dois ramos do braço 3 não têm caso real, e foram exercitados por `gh` falso com UMA leitura
substituída** — os outros braços leem o upstream de verdade, e a marca prova que o falso entrou:

```
ramo "nos falamos por ultimo"   rc=0  marcas 4  N/A 0   #707   ultimo: nos (20/11 07:00, ha 10 dia(s))
ramo "sem comentario ainda"     rc=0  marcas 4  N/A 0   #707   sem comentario ainda
```

🔴 **A primeira versão desse falso interceptava `*/comments*` e pegou TAMBÉM o `issues/comments` do
braço 4**, que saiu `N/A` e levou o script a `rc=2`. O ramo que eu queria estava certo; o `rc`, não
— e **`rc=2` inexplicado numa sonda é indistinguível de defeito no produto**. O padrão passou a ser
`issues/<N>/comments`, com o número.

**O modo barato, intacto, e o D2 da `ADR-2026-11-29` de pé:**

```
--sem-api   rc=0   chamadas de gh: 0   ·   "leitura completa": 0 ocorrencia(s)
completo    rc=0   chamadas de gh: 4   ·   "leitura completa": presente
```

**O registro:**

```
CLAUDE.md                        +6147 byte(s)  CR-solto 0 antes e 0 depois
docs/agents-working-context.md   +4493 byte(s)  CR-solto 4 antes e 4 depois
LF puro                          0 nos dois, antes e depois
```

A seção do `CLAUDE.md` nomeia o **caminho vetado** com o contra-exemplo, para ninguém "simplificar"
de volta para `issue → roadmap`; o handoff carrega o que não se deriva dela — as quatro
autocorreções, as duas medições do acervo dele, e a lição de que **sonda se refaz depois de cada
mudança de instrumento**.

**O agregador, lido do arquivo pelo marcador de fim:**

```
run-local-gates: 16 executado(s) · 0 falha(s)     rc=0
16 linhas `ok`  ·  0 ocorrencias de FAIL
```

🔴 **E ele plantou sonda no `req_dir` REAL enquanto eu media** — `ZZ-SONDA-CADUCOU-mix.md`, do
`check-req-done-caducou-falsify.sh`. O `CLAUDE.md` avisa exatamente disto (*"não medir outra coisa
enquanto a sonda roda"*) e eu rodei `validate` no meio. Ela **não** foi estagiada, o arnês a limpou,
e o `validate` foi **re-medido depois** com o `req_dir` limpo: `rc=0 · 0 violações · 4 avisos`,
árvore em `git status` com **0** linha. Leitura concorrente ali seria da família do *verde pelo
motivo errado*.

**Gates da wave:**
```bash
bash -n scripts/leitura-avulsa-do-upstream.sh
bash scripts/check-vigia-forma.sh
bash scripts/check-mktemp-cleanup.sh
bash scripts/check-no-trap-local-var.sh
```
