# trackfw — Instruções de Projeto (Claude Code)

> Regras globais de workflow estão em `~/.claude/CLAUDE.md` e se aplicam aqui.

## Visão geral

**trackfw** é um CLI de governança de entrega de software open-source.
Cadeia: `ADR → REQ → ROADMAP → backlog/wip/blocked/done/abandoned`

Leia `docs/visao-projeto/VISION.md` antes de qualquer tarefa.
Leia `docs/agents-working-context.md` para o estado atual de trabalho.

## Stack

- **Linguagem:** Go
- **CLI framework:** cobra (`github.com/spf13/cobra`)
- **Wizard:** huh (`github.com/charmbracelet/huh`)
- **Module:** `github.com/kgsaran/trackfw`

## Estrutura

```
cmd/trackfw/        → entry point
internal/commands/  → comandos CLI
internal/generators/→ geradores de artefatos por stack
internal/validator/ → validate + status
docs/               → visão, contexto de trabalho
scripts/            → install.sh
```

## Comandos

```bash
make build          # compila o binário em bin/trackfw
make test           # go test ./...
make lint           # go vet ./...
make quality        # Go + Node.js + Python + contratos de paridade
make install        # instala em /usr/local/bin
```

## Regra Dura — o Go é a implementação única (INVIOLÁVEL)

A partir da v8.0.0, o trackfw tem **uma implementação em Go** entregue por três canais
(`npm`, `PyPI`, `GitHub/Homebrew`). Não existem mais implementações separadas em Node.js e Python.

**Histórico e por quê isso importa:** o trackfw **nasceu em Go**. Os CLIs de Node.js e Python foram
criados **depois, por convenção**, para atender empresas com **restrição de segurança para baixar
executáveis** — elas já têm `npm` e `pip` liberados e um binário solto, não. Os dois existiam para
**entregar o mesmo produto por outro canal**, não para propor comportamento próprio. A v8 faz isso de
forma direta: o binário Go chega pelo canal que a política da empresa já autoriza. Não existem mais
dois artefatos adicionais para manter em paridade.

### 🔴 O Go é a expressão da verdade — por construção

**Na v8, divergência entre runtimes é impossível por construção** — existe uma única implementação.
Mas a regra continua vigente na sua forma original para qualquer código fora de `internal/`:
scripts, templates, documentação de contrato.

**Consequências práticas:**

- Toda mudança de comportamento do CLI vai em `internal/` (Go). Não há outro lugar.
- Scripts e templates em `scripts/` continuam sendo o segundo sítio de acerto — se o script diverge
  do que o binário faz, o binário é a referência.
- O contrato de comportamento continua documentado em `docs/cli-parity.md` — agora como contrato de
  canal (o que cada canal entrega) e contrato de comportamento (o que o binário faz).
- 🔴 **Nunca remova capacidade do Go para simplificar um canal.** O canal existe para entregar o
  produto; não é o produto que se adapta ao canal.

**Exemplo medido que levou à v8 (2026-09-12, issue #310):** os três `trackfw init` geravam
`scripts/trackfw-validate.sh` diferentes — Go/Node com mensagens ao usuário, Python silencioso e com
`set -euo pipefail`. O `set` do Python era objetivamente mais estrito. Convergiu para o Go mesmo
assim. A variante estrita, se for desejada, é mudança no Go primeiro. **Este é o último exemplo de
"divergência entre runtimes" — na v8 não há mais o que divergir.**

## Regra Dura de Reconciliação — todo teste novo declara o que afirma (INVIOLÁVEL)

**Todo ML que entregue teste novo declara, no relatório, qual conclusão do próprio ML aquele teste
afirma — em uma frase.** E a auditoria do arquiteto **verifica esse cruzamento**, não só se o teste
passa.

### Por que esta regra existe

Em 2026-09-05 um ML mediu, escreveu no relatório e registrou no vault que **`ENOTDIR` é
indistinguível de "ausente" no Windows** (`ENOTDIR = ERROR_PATH_NOT_FOUND`). **Na mesma entrega**, ele
criou um teste afirmando o contrário. O teste reprovou no CI de Windows, o ML foi marcado ✅, e o
arquiteto mergeou.

**Quem pegou foi uma auditoria externa**, um dia depois.

Não faltou medição — a medição estava certa e escrita. **Faltou reconciliar o artefato entregue com a
conclusão do próprio relatório.** O mesmo padrão apareceu em outros dois achados da mesma auditoria:

| | medimos | e mesmo assim declaramos |
|---|---|---|
| A1 | `ENOTDIR` indistinguível no Windows | teste afirmando que é distinguível |
| A2 | 7 grafias de vazio | "o vínculo está resolvido" |
| A3 | — | um discriminante que nunca testamos |

### Como aplicar

**No handoff**, o arquiteto inclui a exigência. **No relatório**, o agente escreve a frase, por teste
novo. **Na auditoria**, o arquiteto confronta cada frase com a seção de medição do mesmo relatório.

🔴 **Se não for possível escrever a frase para um teste, o teste não deveria existir.** Um teste que
não sustenta nenhuma conclusão do ML ou é decorativo, ou está afirmando outra coisa — e as duas
possibilidades são problema.

### O que esta regra NÃO cobre

Ela pega **contradição interna** — artefato contra conclusão do mesmo relatório. **Não pega premissa
errada compartilhada** pelos dois: se a medição estiver errada, o teste que a afirma passa na
reconciliação. Para isso serve a barreira independente (`hades-tf`), que reimplementa a partir da
leitura em vez de conferir o diff.

## Regra Dura de Causa Raiz — mesma causa, mesma REQ (INVIOLÁVEL)

**Achado de mesma causa de erro é tratado na MESMA REQ. Nunca vira REQ nova.**

Quando um microlote descobre que o defeito que ele corrige existe também em outros sítios — mesma
causa, mesmo mecanismo, mesma ADR governando —, esses sítios entram como **novo ML na REQ vigente**,
não como REQ nova.

### Por que esta regra existe

Medido em 2026-09-06: **59 ocorrências de "REQ própria" espalhadas por 30 roadmaps.** Cada uma é um
defeito **medido, localizado e não corrigido**, empurrado para uma REQ que entra numa fila de 36
abertas — onde espera priorização e **se perde**.

O efeito composto é o que o usuário nomeou:

> *"por isso temos essa enxurrada de REQs abertas, e pior: o erro permanece até priorizarmos a nova
> REQ gerada, e se perde na vastidão de REQs abertas."*

Duas consequências, e a segunda é pior:

1. **O backlog cresce por construção** — cada correção gera de uma a três REQs novas.
2. 🔴 **O defeito continua vivo em produção**, agora com a aparência tranquilizadora de estar
   "registrado". Registro não é correção.

### O que NÃO justifica abrir REQ nova

- **"Atribuição de causa"** — não misturar mudanças para saber qual produziu qual efeito. Isso
  justifica **ML separado** (ou commit separado), **não REQ separada**. Confundir os dois foi o erro
  que originou esta regra.
- **"Está fora do escopo declarado"** — se a causa é a mesma, o escopo estava **estreito demais**.
  Corrija o escopo da REQ vigente; não abra outra.
- **"É superfície diferente"** — parser vs. renderizador vs. escrita são superfícies diferentes do
  **mesmo** defeito. Mesma causa, mesma REQ.

### Mesmo SINTOMA também fica no mesmo roadmap — até a medição dizer o contrário

Acrescentado por decisão do usuário em 2026-09-06:

> *"Descobertas novas, se forem do mesmo sintoma ou mesma causa, devem ser fechadas dentro do mesmo
> roadmap."*

**Mesma causa → obrigatoriamente o mesmo roadmap.** Sem exceção.

**Mesmo sintoma → investiga no mesmo roadmap.** Se a medição mostrar que a causa é outra, pode
separar — 🔴 **mas só com a medição escrita**, nunca por presunção.

**Por que a distinção importa:** agrupar por sintoma foi o que produziu o erro mais caro desta
campanha. O grupo do `IsAbs` foi estimado em **14 falhas** e entregou **2**, porque falhas cuja causa
real era escape de aspas foram atribuídas a ele pelo sintoma parecido ("teste de guard falha com
caminho").

Então: o sintoma **inicia** a investigação junto; a **causa medida** é o que autoriza separar. O ônus
é de quem quer dividir, não de quem quer manter junto.

### Quando é legítimo abrir REQ nova

Somente quando a **causa é outra**. O teste é o mesmo da triagem por mecanismo:

> *"Se eu corrigir esta causa, exatamente estas falhas fecham — e nenhuma outra."*

Se o sítio novo **não fecha** com a correção da REQ vigente, é outra causa. Aí sim, REQ própria — e a
diferença de mecanismo fica **escrita**.

### Interação com as ADRs

🔴 **Uma ADR com decisão de "ponto único por runtime" não está satisfeita enquanto sobrar sítio.**
Fechar o roadmap com sítios conhecidos e não corrigidos marca como concluído algo cujo critério não
foi atendido — e é o achado A1 da auditoria externa de 2026-09-05, que este projeto já pagou uma vez.

### E o mesmo PR

**Mesma causa → mesma REQ → mesmo PR.**

A correção dos sítios descobertos entra **no PR que já está aberto** para aquela causa. Não se abre
PR novo, e não se mergeia o PR "parcial" prometendo o resto depois.

Motivo: um PR mergeado com a correção pela metade **fecha a janela de atenção**. O revisor viu, o
gate passou, a issue foi marcada — e os sítios restantes herdam a mesma fila onde as REQs órfãs se
perdem. O PR aberto é o que mantém a causa raiz visível até estar inteira.

Consequência prática: **um PR pode ficar aberto mais tempo, e isso é aceitável.** O custo de esperar
é menor que o de um defeito que sobrevive porque o PR que o fechava já foi mergeado.

### Como aplicar

Ao encontrar sítio de mesma causa: **acrescente um ML à REQ vigente**, mova o roadmap de volta para
`wip` se já tiver sido fechado, **mantenha o PR aberto** até todos os sítios entrarem, e registre no
roadmap **por que** o escopo original não os previa.

## Regras específicas

- **Nunca commitar na `main` sem PR** (mesmo sendo projeto novo)
- **Build obrigatório** após qualquer alteração: `go build ./...`
- **Atualizar `docs/agents-working-context.md`** ao iniciar e encerrar cada ciclo

## 🔴 Conteúdo autoral NUNCA viaja dentro de uma string de comando (INVIOLÁVEL)

Texto que vai para arquivo — handoff, gate, script, markdown — se escreve com a ferramenta
**`Write`** (arquivo novo ou reescrito inteiro) ou **`Edit`** (mudança pontual). **Nunca** por
`python - <<'PY'`, `cat > arquivo <<'EOF'` ou qualquer outra forma que ponha o conteúdo dentro do
comando.

### Por que, medido byte a byte em 2026-10-31

O **mesmo** conteúdo, escrito pelos dois caminhos e comparado em bytes:

```
padrao                                 Write    por string de comando
contrabarra + newline (continuacao)      2        1
contrabarra DUPLA   \\                   1        0     <- comida
contrabarra + t     \t                   1        0     <- comida
$'\r'                                    1        0     <- comida
contrabarra + n     \n                   1        1
contrabarra + ponto \.                   1        1
cmp das duas                          DIFEREM
```

🔴 **A causa não é o heredoc do bash — é a contrabarra atravessando a string de comando.** Trocar um
heredoc por outro não resolve; o que resolve é o conteúdo não passar por ali. O `Write` e o `Edit`
levam o conteúdo como **string de JSON**, sem shell no caminho.

### O que isso já custou

| quando | o que saiu errado |
|---|---|
| 2026-10-31 | o handoff publicou uma continuação de linha virada em `\n` literal — **comando que não roda** para quem copia. E pegou **duas vezes no mesmo minuto**: ao escrever, e na busca que tentava consertar (o `replace` procurando a contrabarra virou **no-op**) |
| 2026-10-01 | o `check-req-marcador-ancorado.sh` ficou com as **duas pernas do CRLF idênticas** — o caso CRLF nunca foi verificado |
| 2026-09-08 | um heredoc comeu metade das barras invertidas de uma sonda do corpus de predicados, e quase inverteu a conclusão |

🔴 **A memória `heredoc-come-contrabarra` já existia** e não impediu nenhuma das três. É por isso
que esta regra é mecânica em vez de "lembrar melhor".

### A ordem de escolha, medida

1. **`Edit`** para mudança pontual. **Ele preserva o CRLF de FIM DE LINHA**, medido em 2026-10-31 no
   `.github/workflows/local-gates.yml` (CRLF, 243 linhas): depois do acréscimo, `CR=261 LF=261`,
   **0 linhas LF puro**, e o diff saiu `+18` sem churn.

   🔴 **E em 11/11/2026 ele derrubou um CR SOLTO fora da região editada — a medição de 31/10 não
   alcançava esse caso, por construção.** Ali `CR=261 LF=261` quer dizer **zero CR solto no arquivo**:
   não havia o que perder. O `docs/agents-working-context.md` tem **4**, de heredocs antigos que
   escreveram `\r` como byte real, e uma edição na linha ~35800 colapsou o da **32079**:

   ```
   HEAD      ...endswith(b"<CR><CR>  + LF
   depois    ...endswith(b"<CR>      + LF        <- um CR colapsado
   CR solto  4 -> 3     ·     linhas LF puro  0 antes e 0 depois
   ```

   **Fim de linha intacto, conteúdo alterado** — e é por isso que o número que decide **não** é
   `CR == linhas`: esse teste passa nas duas versões. O instrumento é **`CR − CRLF`** (o CR solto),
   que só se lê com slurp binário:

   ```bash
   cat arquivo | perl -e 'binmode(STDIN); local $/; my $d=<STDIN>; my $cr=()=$d=~/\r/g; my $lf=()=$d=~/\n/g; my $crlf=()=$d=~/\r\n/g; printf("CR=%d LF=%d CRLF=%d LF-only=%d CR-solto=%d\n",$cr,$lf,$crlf,$lf-$crlf,$cr-$crlf);'
   ```

   🔴 **Três instrumentos de texto mentiram antes deste acertar**, e os três são da família já
   registrada — `awk '!/\r$/'` disse **35887 linhas sem CR** num arquivo em que todas têm;
   `grep -Unv $'\r$'` disse **zero** linhas sem CR, que é verdade e responde outra pergunta; e o
   `sed -n '<n>p' | od -c` **comeu o CR inclusive por cano**, o que me fez localizar o defeito na
   linha errada e declarar *"achado precisamente"* sobre a saída do `sed`. Antes de editar arquivo
   com CR solto, **meça `CR − CRLF` antes e depois** — e o `anexa-crlf.sh` não tem esse furo, porque
   compara os bytes anexados e confere que o conteúdo anterior não mudou.
2. **`Write`** para arquivo novo ou reescrito inteiro.
3. **`scripts/anexa-crlf.sh <fonte> <alvo>`** para anexar ao fim de arquivo grande — o caso em que
   o `Edit` pede âncora única e leitura prévia, e o `Write` reescreveria 32 mil linhas. A fonte se
   escreve com `Write`; o script recebe **só caminhos**, converte para CRLF e **verifica por
   efeito**: compara os bytes anexados com a fonte normalizada, confere que o conteúdo anterior não
   mudou, confere que não apareceu linha LF-only — e **restaura o alvo** se qualquer um falhar.

### Por que NÃO existe gate de repositório para isto

🔴 **A corrupção é sintaticamente válida.** `cmd --flag \n | foo` é linha de shell legal — ali `\n`
é só um `n` escapado —, então `sh -n` não vê, e o `check-gates-uma-linha-por-comando.sh` também não.
Um gate textual para a assinatura daria falso positivo na prosa que cita `\n` de propósito, e o
handoff faz isso em várias entradas.

O instrumento honesto é a **pós-condição dentro da ferramenta**, que decide sobre **bytes** em vez
de padrão de texto. O auto-teste dela tem passo próprio no `local-gates.yml`, com piso no
denominador, porque ela está declarada `FORA` do agregador — é ferramenta, não gate.

### Armadilha de medição, da mesma família

**`cat -A` depois de um `sed` mente sobre fim de linha** — o `sed` do MSYS converte CRLF em modo
texto, e as linhas aparecem sem `^M`. Em 2026-10-31 isso quase me fez registrar como LF uma entrada
que estava em CRLF, no mesmo minuto em que o `\n` literal era real. **Instrumento que passa por
filtro de texto não decide sobre fim de linha** — leia os bytes.

## Instalação de skills de terceiro (`trackfw <skills|agents> third-party`)

Instala skills externas (via URL) em duas fases obrigatórias, com um ponto de revisão humana entre
elas — **nunca instale sem revisar o conteúdo em quarentena antes de aprovar**:

1. `trackfw <skills|agents> third-party fetch <url>` — baixa o conteúdo e grava um registro de quarentena em
   `.trackfw/thirdparty-quarantine/<checksum>.json`. Nada é instalado ainda.
2. **Revisão humana obrigatória** do conteúdo em quarentena, seguida da aprovação (que grava
   `.trackfw/thirdparty-provenance.json` — nenhum comando do CLI escreve essa aprovação sozinho).
3. `trackfw <skills|agents> third-party install --checksum <sha256> --targets <...>` — só instala se houver
   aprovação de provenance correspondente ao checksum.

O checker de markers usado em `fetch` é uma tripwire para o caso óbvio, não uma defesa contra um
adversário competente (não cobre paráfrase, indireção, fragmentação, homoglifos ou conteúdo
auto-modificável depois de aprovado). Detalhes completos, os 3 schemas JSON e as garantias/limites
da regra `trackfw validate` `thirdparty_artifact_has_provenance` estão em
`docs/cli-parity.md` (seção `trackfw <skills|agents> third-party`).

## Sinalização de Atenção para o Board (`trackfw serve`)

Quando um agente precisar de confirmação ou ação do usuário durante uma implementação,
**escreva o arquivo `.trackfw-attention.json`** na raiz do diretório de roadmaps
(ex: `docs/roadmaps/.trackfw-attention.json`).

O `trackfw serve` monitora esse arquivo a cada 8 s e exibe um banner de alerta no board.

### Formato obrigatório

```json
{
  "roadmap": "nome-exato-do-arquivo.md",
  "ml": "ML-2A — Título do microlote",
  "message": "Descreva objetivamente o que você precisa do usuário.",
  "level": "action_required",
  "timestamp": "2026-06-18T10:30:00Z"
}
```

| Campo | Obrigatório | Valores | Descrição |
|---|---|---|---|
| `message` | ✅ | string | Pergunta ou informação clara para o usuário |
| `level` | ✅ | `"action_required"` \| `"info"` | `action_required` = banner âmbar; `info` = banner azul |
| `timestamp` | ✅ | ISO 8601 UTC | Usado para deduplicar dismissals no browser |
| `roadmap` | recomendado | basename do `.md` | Marca o card correspondente no board |
| `ml` | opcional | string | Microlote em andamento |

### Quando usar

- Agente encontrou ambiguidade bloqueante que não pode resolver com o contexto disponível.
- Agente precisa escolher entre duas abordagens e o impacto é significativo.
- Agente gerou artefato que requer revisão antes de continuar.

### Quando NÃO usar

- Dúvidas que podem ser resolvidas lendo o roadmap, CLAUDE.md ou o código existente.
- Decisões de baixo risco (nomenclatura, formatação, ordem de campos).

### Limpeza após resolução

**Apague o arquivo** assim que a atenção não for mais necessária — o banner desaparece automaticamente.

```bash
rm docs/roadmaps/.trackfw-attention.json
```

---

## Protocolo de Release (tag)

Ao gerar uma nova tag, o fluxo obrigatório é:

1. **Determinar a próxima versão** com base no SemVer e nos commits desde a última tag:
   - `git tag --sort=-version:refname | head -1` — última tag
   - `git log <última-tag>..HEAD --oneline --no-merges` — commits incluídos

2. **Gerar o changelog** a partir dos commits desde a última tag, agrupando por tipo:
   - `feat` → What's New / `### Added`
   - `fix` → Fixes / `### Fixed`
   - `refactor/perf` → `### Changed`
   - `docs/chore/test/style/build/ci` → omitir ou agrupar em "Internal"
   - Indicar Breaking Changes explicitamente (ou "Nenhum" se retrocompatível)

3. **Atualizar `CHANGELOG.md`** (raiz do projeto, formato [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)):
   inserir uma nova seção `## [x.y.z] - YYYY-MM-DD` **no topo** do arquivo,
   com o mesmo agrupamento do passo 2. Este é o mesmo PR do bump de versão
   (`chore(release): bump version files to x.y.z`) — nunca um commit separado.
   `CHANGELOG.md` é arquivo único na raiz; não duplicar em `npm/` ou `pypi/`.

3.5. **Verificar concordância entre required checks, declaração e workflows** (pré-condição obrigatória da tag):
   ```bash
   make check-required-full
   ```
   Executa a verificação completa D/R/W (declared vs required_status_checks da API vs workflow checks).
   Requer credencial de mantenedor (`gh auth login` com scope `repo`). Falha fatal se R não for legível.
   Por que aqui: a tag afirma que o estado do repositório está íntegro. R (o que bloqueia merge) vive
   fora do repositório e muda episodicamente; o momento certo para verificar é imediatamente antes de
   selar o estado com a tag — o mantenedor tem a credencial por definição, e o custo é uma chamada de API.
   CI verifica apenas D\\W (sem token, via `check-required-checks`); D\\R e R\\W são responsabilidade deste passo.

4. **Criar a tag anotada** com o changelog no corpo da mensagem:
   ```bash
   git tag -a v<x.y.z> -m "<changelog>"
   git push origin v<x.y.z>
   ```

5. **Nunca criar tag diretamente na main sem PRs merged** — a tag representa o estado pós-merge.

> Critério de versão: feat breaking → major; feat não-breaking → minor; fix/patch → patch.

<!-- trackfw:rules:start -->
## trackfw — Governance Rules

This project uses **trackfw** for AI-native delivery governance.
Chain: `ADR → REQ → ROADMAP` · States: `backlog / analyzing / wip / blocked / done / abandoned`

### Agent Protocol
1. **Before any implementation (mandatory):** create governance artifacts FIRST, then branch:
   `trackfw req new --agent <a> "title"` → `trackfw roadmap move <name> wip` → `./bin/trackfw branch new feat/<slug>`
   🔴 **NÃO rode `roadmap new` depois de `req new`: o `req new` JÁ cria e vincula o roadmap, e o**
   **`roadmap new` SOBRESCREVE em silêncio.** Medido por efeito em 2026-10-09, com o binário 9.4.0,
   em projeto temporário (nunca no acervo real — sonda no `req_dir` de verdade contamina medição):
   ```
   req new "sonda"        -> created REQ + ✓ created ROADMAP + ✓ linked
   (escrevi conteudo real no roadmap)   52 linhas, marca presente
   roadmap new "sonda"   -> "✓ created"  (sem aviso nenhum)
                            57 linhas, marca AUSENTE  <- o conteudo sumiu
   ```
   O caminho antigo era a sequência escrita aqui, e ela só não custou nada porque o `req new`
   **imprime** que criou o roadmap — a prática seguiu a saída do comando, não este texto.
   🔴 **O `roadmap new` continua certo no caso para o qual existe:** roadmap avulso, sem REQ nova,
   ou segundo roadmap de uma REQ. O que está vetado é rodá-lo sobre um slug que já existe.
   > ✅ **CORRIGIDO no produto em 2026-10-09, pelo [#550](https://github.com/kgsaran/trackfw/pull/550)
   > (publicado na 9.4.1), e a nota pedia medição antes de ser apagada — medi.** Com o binário
   > **9.4.1**, no mesmo roteiro de sonda em projeto temporário:
   > ```
   > roadmap new no MESMO titulo ->
   >   "ja existe em docs/roadmaps/backlog/… (criada por `trackfw req new`?)
   >    — nada sobrescrito; use --force para recriar"
   > antes 50 linhas, marca presente   depois 50 linhas, marca presente
   > ```
   > Em 9.4.0 o mesmo roteiro dava **52 → 57 linhas, marca AUSENTE**. O defeito acabou; **a
   > sequência acima fica**, porque ela é a certa de qualquer forma — `req new` já cria o roadmap,
   > e rodar `roadmap new` em seguida agora só imprime aviso.
   >
   > 🔴 **E a convergência foi medida, não suposta:** o diff do `CLAUDE.md` dele, impresso pelo
   > próprio sync, troca a mesma linha pela mesma sequência. A nossa é um superconjunto — ela leva
   > `--agent` (obrigatório com três namespaces) e `./bin/trackfw`. **Nada a trazer à mão.**
   ❌ Never create a branch before REQ + ROADMAP are in wip/
   ❌ Never defer REQ/ROADMAP creation to a future task — they are prerequisites, not deliverables
   ✓ `trackfw validate` enforces this via `branch_has_wip_roadmap` rule (v2.7.0+)
2. **Before starting:** run `trackfw context` · read `docs/agents-working-context.md`
3. **After finishing:** update `docs/agents-working-context.md` with what changed
   ✓ `scripts/check-handoff-cobre-o-ciclo.sh` cobra isto desde 2026-10-07: diff que move
     roadmap para `done/` sem tocar o handoff REPROVA. O passo falhou duas vezes em 24 h antes
     do gate existir, e nas duas quem pegou foi o usuário — nenhum instrumento olhava.
   🔴 **O que é DERIVÁVEL não entra como afirmação de estado.** SHA, contagem de PR e número de
     aviso saem de `git rev-parse HEAD`, `gh pr list` e `trackfw validate` a qualquer momento;
     escritos no handoff, só envelhecem. Em 2026-10-08 uma entrada declarou **`FIM`** com
     *"`main` em 6b67a16a … este ciclo tem **dois** PRs"* e, **três PRs depois**, afirmava o
     contrário do real — e o gate acima **não alcança**, porque ele dispara no roadmap indo para
     `done/` e nenhum dos três moveu roadmap. O handoff carrega o que **não** se deriva: a medição,
     o motivo, e o que a próxima sessão não reconstruiria. Número medido **com data e propósito**
     continua valendo (`135 refs → 4`); o que sai é o retrato de estado em presente — mesma família
     do `hoje` e da versão chumbada, as outras duas do mesmo dia.
   🔴 **E substituir um bloco "até a próxima âncora" come o que foi acrescentado no meio.** Ao
     aplicar a regra acima, eu troquei a tabela de estado por um range que ia até o `---` da entrada
     — e **apaguei a seção que justificava a própria regra**, inserida ali minutos antes. Peguei por
     `grep` do título antes de commitar, e recuperei de `git show main:<arquivo>`. **Confira o que
     está DENTRO do range antes de substituir**, ou delimite pelo fim real do bloco; é a mesma
     família do dois-pontos contra base de merge — âncora que não está onde se pensa.
   🔴 **E a formulação "derivável não entra" era INCOMPLETA — ela me fez apagar contexto útil e**
     **manter a célula errada.** Em 2026-10-08 eu removi três células que falavam do mantenedor e
     **mantive** a que falava do usuário, porque olhei o *raciocínio* (que não se deriva) e não vi
     que a célula também **afirmava estado**; trinta minutos depois ela era falsa. A forma que
     funciona é mais simples e não pede julgamento:

     > **Datado e no passado não envelhece. Presente envelhece.**

     *"às 22:03 a correção ficou pronta e o PR não havia sido aberto"* continua verdade para
     sempre; *"o PR não está aberto"* apodrece sozinho. Quando o estado em presente for
     indispensável, escreva **ao lado** como derivá-lo (`git branch --merged main`,
     `gh issue list`), e quem lê confere em vez de acreditar.
4. **Before PR:** `trackfw validate` must pass
5. **ML lifecycle — mandatory:**
   - Starting a ML: edit roadmap `**Status:** ⬜ Pendente` → `**Status:** 🔄 Em andamento` + commit.
   - Completing a ML: edit roadmap → `**Status:** ✅ Concluído` + include in ML commit.
   - Analyzing a roadmap: move from `backlog/` to `analyzing/`; to `wip/` only when coding starts.
6. **Obrigatório: Inspecione e respeite todos os ADRs globais nos diretórios listados em adr_dirs (inclusive caminhos ~/...) antes de propor alterações de arquitetura.**

### Attention Signal (when you need user input during a task)
Write `docs/roadmaps/.trackfw-attention.json`:
```json
{"roadmap":"file.md","ml":"ML-1A","message":"what you need","level":"action_required","timestamp":"ISO8601Z"}
```
Delete the file when resolved. Visible as a live banner in `trackfw serve`.

> **Windsurf users:** before asking the user a question or requesting approval, write
> `<roadmap_dir>/.trackfw-attention.json` manually — there is no automatic hook for this.
> Delete the file after the user responds.

### Architecture Directives (mandatory)
- **3-layer separation:** frontend / backend / database — never mix concerns
- **No in-memory data:** always database + ORM (never arrays/globals for persistence)
- **Auth from day 1:** never defer — refactoring auth later is very costly
- **Docker + .env from day 1:** containerize early; all config via env vars
- **2-layer validation:** frontend (UX) + backend (security) — never only one
- **API-first:** define OpenAPI contract before coding frontend/backend integration
- **Threat model waves:** every feature roadmap opens with a Wave 0 threat model (before implementation) and closes with a red-team review wave (before release)
- **Test coverage:** TDD for critical logic; min 60% (prototype) / 80% (production)
- Use `/trackfw:architect` to define stack before the first REQ

### Key Commands
- `trackfw context` — current governance state (always run first)
- `trackfw status` — all artifacts and states
- `trackfw validate` — governance consistency check
- `trackfw roadmap move <name> <state>` — transition roadmap state
- `trackfw serve` — live Kanban board at http://localhost:4080
<!-- trackfw:rules:end -->

---

## Este repositório é uma cópia consumidora, não o upstream

O produto vem de `kgsaran/trackfw`, adicionado como remote `upstream`. Este repo **consome** o
trackfw e o usa para governar a si mesmo; ele não é a linha principal do produto.

**Atualizar — use o script, não o `git merge` cru:**

```bash
git fetch upstream --prune
./bin/trackfw branch new chore/<slug>
scripts/upstream-sync.sh
```

O `upstream-sync.sh` mescla, **retém `docs/`, `vault/`, o `trackfw.yaml` e o `CLAUDE.md`** (o
`trackfw.yaml` desde 2026-09-18, quando o #393 do upstream colidiu com o nosso, e o `CLAUDE.md`
desde 2026-10-09, pela mesma causa e com a mesma decisão; o sync imprime o diff dos dois quando o
upstream os muda) — 🔴 **a lista não se lê aqui, deriva-se de
`GOVERNANCA_FORA_DE_DOCS` no `scripts/upstream-sync.sh`**, porque esta frase já ficou um mês
afirmando que o `CLAUDE.md` era *"o único que o sync NÃO retém"* e isso me fez dizer ao usuário, em
01/11, que sobraria arquivo para decidir à mão quando o script já o retinha — exceto `docs/cli-parity.md`, que é contrato
de produto lido por gate do upstream e vem dele desde 2026-09-16 (nota na `ADR-2026-08-29`) —, prova a
retenção por efeito, reporta a
proporção produto/governança e verifica que o `validate` não mexeu. Não commita nem faz push por
padrão: o commit carrega a medição, e quem mede é quem escreve. Aborta e devolve a árvore se sobrar
conflito de produto ou se a retenção não puder ser provada.

### 🔴 NÃO se escreve previsão sobre produto do upstream — ordem do usuário, 14/11/2026

**Somos um fork: não temos voto no que o mantenedor constrói, logo saber antes não muda nada que
esteja na nossa mão.** O usuário cobrou isto depois de a prática aparecer três vezes como cabeçalho
`🔴 Previsão escrita ANTES do evento`, e **o registro deste repositório é a favor dele.** Derivado
em 14/11, dos sete episódios que este arquivo carregava:

| episódio | veredito | mudou o que fizemos? |
|---|---|---|
| #550 — o `CLAUDE.md` vai conflitar | ✅ certa | **sim** — "mantenha o nosso texto" |
| `guard_wiring_removed` não vai acusar | ✅ certa | não — decidiram as 4 sondas |
| `.claude/agent-memory/` → produto = 0 | 🔴 **errada** | — |
| `wip/` vazio nos blinda | ✅ certa | não — o durável é o `ls` de uma linha |
| #528 matcher byte a byte | ✅ certa | não — decidiu o `cmp` |
| `git add -A` vai travar o sync | ⚠️ meia | errou o **prazo** (o binário do PATH) |
| #683, a guarda do `parity` | ⚠️ meia | acertou o número e errou o **mecanismo** |

**Uma de sete pagou o próprio custo.** E o custo não é hipotético: a única que mudou uma ação — a do
#550 — **virou a afirmação falsa mais caprichosa deste arquivo**, porque texto em futuro não se
revisita. Ela dizia que o `CLAUDE.md` era *"o único que o sync NÃO retém"*; o script passou a
retê-lo no mesmo dia do merge, e **um mês depois** eu repeti a frase ao usuário como estado atual.

🔴 **O que FICA, e não é previsão nenhuma:**

- **Medir por efeito o código que JÁ EXISTE** — branch, PR ou commit — contra a **nossa** árvore, e
  dizer o que o sync vai custar. Em 14/11 isto deu, do `fix/linha-de-hook-…` dele: a nossa linha
  vigente sai `rc=127` sob `errexit` herdado (falha **aberta**), o prefixo `set +eu` fecha nas três
  direções, e o hook real daqui **não** herda `errexit`, logo a exposição é latente. Zero imaginação:
  o fix está escrito, a linha é nossa, o `rc` é medido.
- **Antecipar a saída de um script que estou a ponto de rodar** (`PRODUTO 5 · RETIDO 29`) — isso é
  **autoteste**, não profecia: se o script discordar da minha derivação, um dos dois está errado e eu
  quero saber qual antes de commitar a medição.
- **O conflito de bloco compartilhado**, que é o caso do #550 — e ali os dois diffs já existem, então
  também não há futuro envolvido.

**O que SAI:** o cabeçalho cerimonial, o futuro verbal, e qualquer frase cuja verdade dependa de um
evento que ainda não aconteceu. As três seções abaixo foram reescritas no passado; as medições que
elas carregam ficam, porque são elas que explicam por que o texto existe.

### ✅ O sync do #550 conflitou no `CLAUDE.md` — e o conflito de bloco compartilhado é o caso que vale olhar adiante

O [#550](https://github.com/kgsaran/trackfw/pull/550) do upstream (aberto em 2026-10-09 09:57)
torna o `roadmap new` idempotente **e reescreve o protocolo gerado** — `AGENTS.md`, `GEMINI.md`,
`README.md` e o **`CLAUDE.md` da raiz**. Nós reescrevemos o **mesmo bloco** no nosso PR #240, duas
horas antes, depois de medir a sobrescrita por efeito.

**Medido por merge de ensaio, em worktree descartável, antes de ele mesclar:**

```
git merge --no-commit --no-ff <branch dele>   ->  rc=1, 6 conflitos
  CLAUDE.md                                      <- naquele dia, o unico NAO retido
                                                    (o script passou a rete-lo no MESMO dia)
  docs/agents-working-context.md                 } retidos por docs/,
  docs/req/REQ-2026-09-09-…  docs/req/REQ-2026-10-08-…   } resolvidos pelo
  docs/roadmaps/claude/done/…  docs/roadmaps/wip/…        } upstream-sync.sh
```

🔴 **Cinco dos seis são da governança dele e o `upstream-sync.sh` os resolve por retenção** — é
justamente o que o script existe para fazer, e é por isso que o ensaio foi com `git merge` **cru**:
ele mostra o conjunto inteiro, e a diferença entre os dois números é o valor do script.

**O que sobrou para decidir à mão foi um arquivo: o `CLAUDE.md`** — e o `upstream-sync.sh` **abortou
nele**, às 11:12 de 2026-10-09, com `conflito de PRODUTO remanescente. Resolva a mao. Arvore
devolvida. rc=1`. Mantivemos o **nosso** texto do Agent Protocol — ele carrega a medição por efeito e
as especificidades locais (`--agent` obrigatório com três namespaces, `./bin/trackfw branch new`) — e
trouxemos à mão a melhoria substantiva dele.

🔴 **A regra que sobrevive ao episódio, e ela não tem prazo: não resolva por "aceitar o deles".**
Quando os dois lados editam o **mesmo bloco**, a nossa versão é a que diz **por que** a sequência
mudou, e isso não está na dele. Vale para qualquer bloco compartilhado, não só para aquele.

🔴 **E o próprio texto desta seção foi o que apodreceu:** no mesmo dia do merge o script passou a
**reter** o `CLAUDE.md` (`GOVERNANCA_FORA_DE_DOCS="trackfw.yaml CLAUDE.md"`), e a frase em futuro
*"o único que o sync NÃO retém"* ficou aqui um mês até me fazer dizer ao usuário, em 01/11, que
sobraria arquivo para decidir à mão num sync em que o script já o retinha e **imprimia o diff dele**.
É a razão de a seção anterior existir.

### ✅ A `guard_wiring_removed` dele não acusou nada aqui — medido com o binário DELE antes do merge

> ✅ **CONFIRMADA em 2026-10-11, e o código MUDOU no meio — foi re-medida no que mesclou.**
> Ele mesclou o [#557](https://github.com/kgsaran/trackfw/pull/557) às 19:16 de 10/10 e publicou a
> **9.4.3** (#558, 19:36). 🔴 **A regra não é a que eu medi:** entre o `8f5f760f` da branch e a
> `main`, o `validator_guard_wiring.go` levou **+135 −23**, por dois furos que o red-team **dele**
> achou — R-1 (extração de comando recursiva deixava esconder o guard num campo de metadado e
> neutralizar o executável) e R-2 (campo `type` ≠ `command`, que o CLI não executa). A extração
> passou a ser **por esquema** — aninhado, plano e Kiro —, com falha fechada para caminho de hook
> sem esquema registrado.
>
> **Medido depois do sync, com o binário 9.4.3 da árvore:**
>
> ```
> validate                        0 violacoes · 3 avisos   rc=0
> mencoes a `wiring` na saida     0
> run-local-gates                 16 executado(s) · 0 falha(s)
> ```
>
> 🔴 **E o registro abaixo tinha um defeito de forma: ele não fixava o SHA do que foi medido.**
> Dizia *"o binário dele, compilado da branch"* — e branch anda. Sem o `8f5f760f` escrito, a
> previsão seria "confirmada" sobre código que mudou no meio, e eu não teria como saber. **Medição
> de branch alheia leva o SHA**, pela mesma razão que número de versão não se chumba: o nome do
> ponteiro não é o que se mediu.
>
> **E o sync abortou na primeira passada, por leitura que NÃO reproduz:** `validate 1 antes · 0
> depois`, com o script recusando seguir. O `1` não voltou em nenhuma das cinco medições seguintes
> — binário de `762e7fea` em worktree limpo (0), o mesmo binário na árvore principal (0), a
> sequência exata do baseline refeita à mão (0), três passadas no worktree (0, 0, 0) — e a segunda
> passada do sync deu `0 antes · 0 depois`. **Causa desconhecida, declarada**, como no caso dos
> 678 s: uma passada desta máquina não é medida. O que funcionou foi o **desenho do script** —
> ele recusou commitar uma mudança de governança que não sabia explicar.

Em 2026-10-10, entre 10:06 e 15:45, o upstream empurrou **nove commits** na branch
`fix/remover-a-entrada-pretooluse-nao-e-detectado` — **ainda sem PR** —, com +4.135 linhas e uma
regra nova de `validate`: `guard_wiring_removed` (`internal/validator/validator_guard_wiring.go`,
744 linhas). A `ADR-2026-10-10-a-fiacao-do-guard-e-ancorada-no-origin-main-por-tupla…` decide que a
**fiação** do hook — a entrada que chama o guard — passa a ser comparada contra a cópia em
**`origin/main`**, pela tupla `(arquivo, evento, matcher, guard)`, e que a remoção é **violação
mesmo em lenient**.

**Medido por efeito com o binário DELE, compilado da branch e rodado na NOSSA árvore** — não lido do
diff:

```
validate, binario 9.4.2 da arvore      0 violacoes · 3 avisos   rc=0
validate, binario da branch (ML-2B)    0 violacoes · 3 avisos   rc=0
diff das duas saidas                   IDENTICAS
mencoes a `wiring` na saida nova       0
```

🔴 **E silêncio tem duas causas, então as quatro sondas separam "fiação íntegra" de "regra
inerte"** — plantadas no worktree da branch dele, nunca na árvore viva, porque mexer no
`.claude/settings.json` real desliga a nossa própria cerca:

| sonda | rc | veredito |
|---|---|---|
| fiação intacta (base) | 0 | silenciosa — **o nosso caso** |
| grupo `PreToolUse` / `Bash\|PowerShell` apagado | 1 | **2 violações**, nomeando `git-branch` e `credential` |
| comando trocado por `true` | 1 | **2 violações** — matcher intacto não salva |
| `.claude/settings.local.json` com `disableAllHooks: true` | 1 | **1 violação**, declarada *"not tracked by git (no anchor)"* |
| matcher **alargado** para `Bash\|PowerShell\|Zsh` | 0 | silenciosa — **controle negativo** |

A quarta linha é a que vale guardar: o `settings.local.json` **não existe aqui** (conferido), e o
gerador nunca o escreve — mas se um dia ele aparecer com a chave ligada, o `validate` **local** sai
1 e o CI **não vê**, porque o arquivo não é rastreado. Veredito disk-only, por decisão D7 do ADR dele.

**E a âncora existe nos dois lugares onde o nosso `validate` roda**, que é a pergunta que decide se
o CI vira vermelho:

```
local-gates.yml / gates-locais     actions/checkout@v4 com fetch-depth: 0    -> origin/main presente
trackfw-gate.yml e -validate.yml   passo "ML-1A (severity anchor)", com
                                   git fetch --depth=1 origin +refs/heads/main:...  -> presente
```

Os dois workflows compartilhados **já** buscavam `origin/main` desde a âncora de severidade da
`ADR-2026-09-17`, e a regra nova reaproveita o mesmo `loadOriginMainAnchor`. Sem ref de `origin`
buscado ela fica **em silêncio**; com ref buscado e nenhum casando com a branch padrão, **falha
fechada** (R4b do ADR dele).

**Merge de ensaio, em worktree descartável, antes de ele abrir o PR:**

```
git merge --no-commit --no-ff <branch dele>   ->  rc=1, 3 conflitos
  docs/agents-working-context.md        } os tres sao retidos por docs/ e vault/,
  docs/req/REQ-2026-09-02-…             } logo resolvidos pelo upstream-sync.sh
  vault/notes/index.md                  }
conflito de PRODUTO                        ZERO
```

🔴 **Nenhum arquivo para decidir à mão** — é a diferença deste caso com o do #550, que trouxe o
`CLAUDE.md` e exigiu julgamento. Aqui os seis arquivos de `internal/validator/` entram inteiros,
porque a nossa divergência de produto é zero.

**O que a medição afirmava, e o bloco ✅ no topo desta seção é quem o fechou:** com a fiação íntegra,
o `validate` daqui sai **0 violações · 3 avisos** e o `guard_wiring_removed` não imprime nada. 🔴 **E
os dois modos de falha ficam nomeados, porque são eles que dizem onde olhar se um dia imprimir:** um
`settings.local.json` nascido no meio do caminho (veredito disk-only, invisível ao CI), ou a nossa
fiação divergindo da que a `main` guarda.

### `.claude/agent-memory/` NÃO entra na retenção — e a razão é a proporção, medida

Em 2026-10-10 o sync do #554 trouxe **2 arquivos de produto**, e os dois eram memória de agente
**dele** (`zeus-tf`). 🔴 **A previsão que eu havia escrito dizia `produto = 0`** — o commit é
`docs(governance)` —, e errou porque `.claude/agent-memory/` fica **fora** de `docs/` e `vault/`.

A pergunta seguinte é se o diretório deveria ser retido, como o `trackfw.yaml` e o `CLAUDE.md`. A
medição diz **não**:

```
no nosso HEAD      116        em ambos    107
no upstream/main   108        so nossos     9        so dele     1
```

**107 de 116 são dele, e nós nunca os editamos.** Retenção é por caminho, tudo-ou-nada: reter o
diretório **congelaria** a memória dos agentes dele, que é justamente o que queremos continuar
recebendo. O `trackfw.yaml` e o `CLAUDE.md` são o inverso — lá o conteúdo é **nosso** e o dele é
template.

🔴 **O limite fica declarado:** os **9** são nossos de verdade — notas do `hades-tf` sobre o
red-team do **trackfw-radar**, criadas aqui em 2026-09-23 (`32c64466`), com **0 commits** no
histórico do upstream. Se ele algum dia criar um arquivo com um desses caminhos, o sync **aborta
com "conflito de PRODUTO"** — alto e visível, como o `CLAUDE.md` fez em 2026-10-09 —, e aí a
decisão se revisita com o caso na mão.

> #### ✅ O limite acima era HIPOTÉTICO e hoje JÁ É VERDADE — medido em 2026-10-22, no sync do #595
>
> Ele diz *"se ele algum dia criar um arquivo com um desses caminhos"*. A realidade é mais fina, e a
> divergência já existe: o que é compartilhado não é uma das 9 notas, é o **índice**.
>
> ```
> .claude/agent-memory/hades-tf/MEMORY.md   +9 linhas nossas   (existe nos DOIS lados)
> as 9 notas em si                          só nossas          (0 commits no histórico dele)
> nasceu aqui no sync da 10.0.0             7007fffa, 2026-10-19
> ```
>
> 🔴 **E o git mescla, porque são apêndices em lugares diferentes** — então o sync **não** aborta
> hoje, e não abortou em nenhum dos três syncs desde 19/10. O dia em que ele editar as **mesmas
> linhas** do índice, aborta; a previsão escrita acima estava certa no mecanismo e **larga no
> gatilho**: não é "criar um arquivo com um desses caminhos", é **tocar o índice no mesmo lugar**.
>
> **E ele só apareceu porque o filtro da medição foi alargado.** A derivação que este arquivo
> publica usa `-- internal cmd Makefile`, e por aquele filtro a divergência é **zero** — verdade, e
> estreita. Com `.claude .codex .gemini docs/cli-parity.md scripts` no filtro, sai **1**, e as
> outras 31 entradas são **adição**, conferidas uma a uma contra `git ls-tree -r upstream/main`.
> Mesma lição da lista de scripts: o veredito depende do denominador, e o denominador se declara.

#### 🔴 Três instrumentos errados numa medição de dez minutos

| o que usei | por que mentiu |
|---|---|
| `git diff HEAD..upstream/main` para ver "o que o commit toca" | dois-pontos responde *"o que ele tem que nós não temos"* — 859 arquivos de `docs/`. O certo é o diff **do commit** |
| `git cat-file -e upstream/main:.claude/...` | **conversão de caminho do MSYS**: disse `nao` para 116 de 116, e o `ls-tree` lista os mesmos arquivos. `MSYS_NO_PATHCONV=1` conserta |
| o campo **autor** do último commit de cada arquivo | merge no fork leva a **nossa** identidade, não a origem do conteúdo — `lourivalgarciajunior` em 9 de 9, inclusive nos que são dele |

A `msys-mente-sobre-o-que-criou` já registrava o segundo **com `.github`**; `.claude` é a segunda
grafia do mesmo defeito. O discriminante que funcionou foi **comparar duas listas de `ls-tree`**,
e para a origem, `git log upstream/main -- <caminho>`: **0 commits** é a prova de que o arquivo
nunca existiu lá.

**Por que não `git merge` direto.** Com `roadmap_namespacing: by_agent`, o git detecta os roadmaps
flat do upstream (`docs/roadmaps/wip/`) como **renomeação** dos nossos (`docs/roadmaps/claude/done/`)
e produz uma enxurrada de `rename/delete` — **23 conflitos** no merge de `4f0ad33`. Resolver um a um
é caro e erra fácil, e a `ADR-2026-08-29` já decidiu o resultado: não há julgamento a fazer.

A ancestralidade que torna o merge possível veio daquela ADR, com um merge de históricos. Antes
disso o repo era cópia por ZIP, sem ancestral comum, e `git merge` se recusava a rodar — o que
deixou este repo cinco majors atrás sem ninguém perceber.

**A proporção é o discriminante.** Um merge que fecha com muito mais que uma mão-cheia de arquivos
de produto indica que algo de `docs/` passou. Medido nos merges reais: `4f0ad33` trouxe 4 de produto
e reteve 37; `6b3ba49` trouxe 42 e reteve 10.

**Falsificação:** `scripts/check-upstream-sync-falsify.sh` exercita o script contra esses dois
merges históricos mais dois controles negativos. A propriedade verificada é a **invariante** —
retido ⊆ `docs/` ∪ `vault/`, e todo o resto trazido —, não a contagem: a contagem à mão errou nos
dois casos.

### 🔴 `git fetch` não poda — e a leitura de "branches do upstream" media CEMITÉRIO

Medido em 2026-10-08, comparando a leitura local com a API do GitHub no mesmo instante:

```
refs locais de refs/remotes/upstream     135
branches reais em kgsaran/trackfw          4
podados por `git remote prune upstream`  131
```

🔴 **E não eram refs antigas e inócuas: eram as MAIS NOVAS.** As quatro primeiras linhas do
`for-each-ref` ordenado por data — `feat/req-done-open-criteria-decompoe-herdadas`,
`fix/credential-guard-nao-cobre-windsurf-e-amazon-q`, `chore/release-9.3.3` e
`fix/…-saida-nao-zero-no-powershell` — davam **404** na API, todas. O mantenedor apaga a branch ao
mesclar; a leitura local via o cemitério e o ordenava no topo.

**O custo é de leitura, e é o mesmo já registrado neste arquivo** na seção das 14 branches
`upstream-pr/*`: *"o acervo de branches **afirmava quatorze propostas pendentes** ao upstream.
Nenhuma estava pendente."* Lá eram branches nossas que ninguém apagou; aqui são refs de
rastreamento que o `git fetch` não poda. Mesmo sintoma — acervo de branches afirmando trabalho vivo
que não existe — e, pelo teste da Regra Dura, **causa outra**: apagar as 14 não poda ref de
rastreamento, e podar ref de rastreamento não apaga branch que existe no remoto. Nenhuma das duas
correções fecha a outra.

**Não houve relato errado hoje, e isso não é o instrumento funcionando** — é redundância: o head e a
lista de PRs concordavam em "nada novo", então a leitura de branches não foi o discriminante. Numa
pergunta em que ela fosse, uma branch mesclada e apagada entraria como trabalho em curso.

| peça | o que faz | onde |
|---|---|---|
| passo `poda_refs_de_rastreamento` no `upstream-sync.sh` | **age**: liga `fetch.prune`, que cobre **todos** os remotes (ML-1C) | roda no sync |
| a sequência documentada acima | leva `--prune` para a passada corrente | quem sincroniza |

🔴 **O passo é de CONFIGURAÇÃO, não de rede, e isso é desenho.** O `git fetch` acontece **antes**
do script, de propósito — script que muda o estado que ele mede deixa de ser medição, que é a mesma
razão pela qual o `check-inherited-req.sh` não faz `fetch` sozinho. Ligar a chave faz o **próximo**
fetch podar, inclusive o avulso digitado fora do sync, que é exatamente onde o defeito morde.

**Ele age em vez de só avisar**, pela divisão já escrita para a cópia do PATH: o passo mantém a
propriedade, o gate a torna verificável. Aviso que ninguém executa foi o que custou a leitura de
hoje.

**Falsificado nas duas direções, com o remoto REAL e uma ref sintética** (plantada por
`git fetch upstream main:refs/remotes/upstream/<nome>`, não por `git update-ref`, que o hook bloqueia
— e contornar o hook continua vetado):

```
fetch normal, config vazia      a ref sintetica SOBREVIVE   <- o defeito
o passo                         "LIGADA agora: remote.upstream.prune=true (era 'vazio')"
o MESMO fetch normal            a ref sintetica e PODADA    ->  135 ... 5 -> 4
```

E os cinco caminhos do passo, exercitados um a um em repositório temporário: config ausente (liga),
já ligada (idempotente), ligada só por `fetch.prune` global (**não** reescreve a do remote),
`--ref` sem barra (N/A nomeado) e `--ref` com remote inexistente (N/A nomeado). 🔴 **Os cinco
`return 0` têm `say` imediatamente antes, conferido retorno-a-retorno por `awk`** — não por
`grep say`, que provaria apenas que a palavra existe. É a lição do passo irmão, no mesmo arquivo.

#### 🔴 ML-1C: o passo cobria SÓ o `upstream`, e o `origin` já estava com o defeito — 60 min depois

A primeira versão derivava o remote de `$REF` (`upstream/main`), então **por construção nunca tocava
o `origin`**. Medido na varredura de *"o que ficou pendente"*, uma hora depois de eu declarar a
Wave 0 fechada:

```
remote.upstream.prune  true
remote.origin.prune    VAZIO          <- nao coberto, por construcao
origin/chore/sync-do-546-o-c-barra-na-segunda-camada   ref local EXISTE
  a mesma branch no GitHub                              404   (o --delete-branch do merge a apagou)
```

**O passo passou a ligar `fetch.prune`**, que cobre **todos** os remotes — inclusive os que ainda não
existem —, em vez de um por vez. É a mesma preferência que este arquivo já aplica a listas: *"a lista
NÃO se escreve à mão — ela se deriva"*.

🔴 **E ele enumera os remotes com `git remote`, nunca `origin` e `upstream` chumbados.** Falsificado
em seis direções, em repositório temporário: nenhum remote (N/A nomeado), dois descobertos (liga e
**nomeia quais eram**), já coberto (idempotente), um coberto por chave própria e o outro não,
`remote.<r>.prune=false` (ver abaixo) e **três** remotes com o terceiro acrescentado depois — este
último é o que prova que a classe fechou, e não um remote.

**A premissa do caminho 5 foi falsificada por efeito, com o remoto real, nas duas direções** — ela
não veio da documentação do git:

```
fetch.prune=true  +  remote.upstream.prune=false   ref sintetica SOBREVIVE  <- a chave do remote GANHA
fetch.prune=true  +  a chave do remote removida    ref sintetica PODADA
```

Por isso o passo **não** afirma cobertura quando há `false` explícito: ele diz `🔴 AINDA DESCOBERTO`
nomeando o remote, e dá o `--unset` como remédio. Declarar cobertura que o git não entrega seria
verde falso.

**E o resíduo do `origin` foi fechado por efeito, com `fetch` sem flag nenhuma:**

```
$ git fetch origin
 - [deleted]  (none) -> origin/chore/sync-do-546-o-c-barra-na-segunda-camada
refs de origin: 2 -> 1
```

**Mesma causa, mesma REQ, ML novo** — o roadmap voltou de `done/` para `wip/` para isto, que é o que
a Regra Dura de Causa Raiz manda. 🔴 **Terceira ocorrência do mesmo sintoma em um dia:** as 14
branches `upstream-pr/*`, os 131 refs do `upstream`, e agora o `origin`. O que muda a cada vez é só
**quem** deixou de podar.

#### 🔴 O `fetch.prune` NUNCA toca `refs/heads` — e aí mora uma lacuna de instrumento

Medido em 07/11/2026, depois de dois merges com `--delete-branch`: sobraram **9 branches locais**
mescladas na `main`, **todas** com a remota já apagada.

```
fetch.prune                      true   (ligado pelo upstream-sync.sh)
remotas das 9 no GitHub          0 de 9
refs de rastreamento do origin   podadas -> 1 (so a main)
as 9 branches LOCAIS             SOBREVIVERAM
```

🔴 **Pelo teste da Regra Dura isto é CAUSA OUTRA, não um quarto sítio da mesma:** podar ref de
rastreamento não apaga branch local, e apagar branch local não poda ref de rastreamento — nenhuma
das duas correções fecha a outra.

**E o que isso revela é lacuna de INSTRUMENTO, não de execução.** As três ocorrências acima foram
todas fechadas pelo `fetch.prune`, que **por construção** só olha `refs/remotes`. Então **nenhum
passo e nenhum gate mantém a higiene de `refs/heads`**: ela depende de alguém notar, e foi o que
aconteceu aqui.

**A derivação, para quem precisar** — `-d` e nunca `-D`, porque a recusa do `-d` é o que prova que a
branch estava mesclada, e **`main` excluída por NOME**:

```bash
git branch --merged main --format='%(refname:short)' | grep -vx main | xargs -r -n1 git branch -d
```

🔴 **O `grep -vx main` não é zelo — sem ele o comando APAGA A `main`.** Medido em 07/11/2026, de
dentro de uma branch de trabalho:

```
git branch --merged main | grep -v '^\*'      ->  main        <- o argumento do `-d`
a mesma linha, rodada de DENTRO da main       ->  (as 9)      <- segura por POSICAO
git branch -d <a branch corrente>             ->  "cannot delete branch ... used by worktree"
```

A primeira forma é a que eu havia escrito aqui, e ela só não destruiu nada porque a execução real
aconteceu **de dentro da `main`**, onde o `^\*` a excluía. `git branch --merged main` lista a própria
`main` — uma branch está mesclada em si mesma —, e o `grep -v '^\*'` protege apenas a **corrente**.
Fora da `main`, com ela não estando em checkout, o `-d` **teria sucesso**.

**A corrente, essa sim, é protegida pelo git** — a terceira linha acima é a prova por efeito, não
inferência —, e é por isso que o `--format` (que não imprime o `*`) continua seguro. **O que o git
não protege é a `main`.**

Mesma família do *"comando que eu nunca executei e entrego como pronto é palpite com cara de
instrução"*: aqui eu **executei**, e mesmo assim o texto publicado estava errado, porque o teste
rodou na única posição em que o defeito não aparece. **Controle raso: inclua sempre a posição
diferente.**

#### ✅ E a derivação acima NÃO funcionou quando foi usada — o instrumento é o `trackfw branch prune`

Medido em 20/11/2026, ao limpar a branch do nosso PR #349 logo depois de mesclá-lo:

```
git for-each-ref --merged main   ->   so `main`      <- a branch do #349 NAO aparecia
porque a main LOCAL estava 2 commits atras (e3d3172f contra cc035c80)
o laco acima, rodado ali          teria apagado NADA
```

🔴 **E o veredito vazio seria lido como *"não havia o que limpar"*.** A causa é a mesma que torna o
`--merged` frágil para este acervo: o upstream mescla por **squash**, e a nossa `main` local fica atrás
até alguém fazer o fast-forward — então a ancestralidade do git responde sobre uma `main` que não é a do
remoto.

**O `trackfw branch prune` decide por outro predicado, e ele está escrito no `--help` dele:**

```
mb      = git merge-base origin/main <branch>
touched = git diff --name-only mb <branch>
diverg  = git diff --name-only origin/main <branch> -- touched
touched vazio  ou  diverg vazio   ->  integrada (apaga)
diverg so de doc/config           ->  marcada para revisao, NUNCA apagada
```

Rodado ali, ele acertou com a razão escrita: `delete  merged PR #349 contains this branch`.

🔴 **Três propriedades dele que o laço à mão não tem**, e as três foram exercitadas no caso real:

- **`--dry-run` é o default** — a primeira passada imprime o veredito e não apaga nada.
- **A `main` é protegida NO PRODUTO** (`keep  default branch — never pruned`), em vez de depender de
  alguém lembrar o `grep -vx main` — que é a armadilha que esta seção documenta como *"sem ele o comando
  APAGA A `main`"*.
- **Ele tenta `git branch -d` primeiro** e só cai no `-D` quando o `-d` recusa, que é o caso esperado de
  squash — então a recusa do `-d` continua sendo evidência, sem travar a limpeza.

**O passo que não se pula:** ele **nunca avalia a branch corrente**, então o `checkout main` antes não é
zelo, é pré-condição — e o fast-forward também, porque o predicado lê `origin/main`.

**A derivação à mão fica escrita acima** por uma razão só: ela é o que explica a armadilha do `grep -vx
main`, e o hook recusa `git branch` cru pela minha mão de qualquer forma. 🔴 **Quem vai limpar usa o
comando.**

**Não virou gate**, e a razão é a de sempre nesta casa: o acervo foi a zero no mesmo dia, então um
gate nasceria descrevendo o vazio. Se o sintoma voltar **por esta causa**, aí há caso para
instrumento.

#### 🔴 E o PRODUTO também lê esses refs — achado no push deste próprio trabalho

> ✅ **CORRIGIDO no upstream em 2026-10-09 pelo [#549](https://github.com/kgsaran/trackfw/pull/549), que fecha a NOSSA [#547](https://github.com/kgsaran/trackfw/issues/547)** — e o que está abaixo
> descreve o defeito, não o estado de hoje. **Medido por efeito com o MESMO comando nas duas
> pontas**, antes e depois do sync:
> 
> ```
> trackfw push, binario 9.4.0 (com o defeito)    4 avisos, os 4 nomeando branch do UPSTREAM
> trackfw push, binario reconstruido do merge    0 avisos
> ```
> 
> 🔴 **O `--dry-run` NÃO mede isto:** o `detectPendingSquashMerges` roda **fora** do dry-run, e por
> ali dá `0` nas **duas** pontas — verde pelo motivo errado. Eu tentei por ali primeiro.
> 
> **Ele implementou a saída 1 e um caso que a nossa issue não tinha:**
> 
> ```
> - if candidate == "" || strings.Contains(candidate, "HEAD")
> + refName, _, _ := strings.Cut(candidate, " -> ")
> + if _, after, ok := strings.Cut(refName, "/"); ok && after == "HEAD"
> ```
> 
> O `Contains` silenciava **qualquer** branch cujo nome contenha `HEAD` (`origin/fix/HEADER-parse`,
> no exemplo dele). E a Wave 0 dele concluiu **sítio único** — varreu `branch prune`, `validate` e
> `status` —, o que **fecha a enumeração que eu havia declarado como limite** na issue: eu reportei
> o sítio que o `push` me mostrou e disse que não tinha varrido os outros.
> 
> 🔴 **O bloco abaixo fica como registro**, pelo mesmo motivo dos outros: é ele que explica por que
> a issue existiu, e documentação que descreve defeito inexistente faz o próximo leitor procurar
> conflito onde não há — mas **não leia o presente dele como estado de hoje**.


A primeira análise concluiu *"nenhum gate nosso é afetado"*, derivando de `git grep` em `scripts/`.
O escopo estava **estreito**: quem mais lê os refs de rastreamento é o **próprio `trackfw`**.

```
internal/commands/ship.go  detectPendingSquashMerges
  git branch -r --no-merged origin/main      <- TODOS os remote-tracking, nao so os do origin
  shortName = TrimPrefix(candidate, "origin/")   <- 'upstream/foo' atravessa COM o prefixo
  evaluateBranchWithForge(..., "origin/"+shortName, ...)  -> 'origin/upstream/foo', inexistente
```

**Medido com a poda já feita** — e o `upstream/` no texto do aviso é o próprio delator:

```
trackfw push    4 avisos "appears to have unmerged changes vs origin/main"
                os 4 nomeiam branch do UPSTREAM
origin/fix/criterio-de-adr-por-prefixo existe?   NAO
commits NOSSOS naquela branch                      0
```

Falso positivo puro: o comando avisa sobre trabalho que não é nosso, em branch que o `origin` não
tem. **Antes da poda eram 135 refs entrando nesse laço, não 5.**

🔴 **Limite declarado: a contagem de avisos ANTES da poda não é re-mensurável.** As 131 refs foram
podadas antes de o segundo consumidor ser descoberto, e as branches já não existem no remoto. Está
medido o **mecanismo** e o estado de **agora**.

**Levado ao upstream na [#547](https://github.com/kgsaran/trackfw/issues/547).** Duas coisas que a
issue carrega e que a medição daqui não tinha: o **controle negativo** — `upstream/main` **não**
avisa, porque já está mesclada em `origin/main`, logo o predicado funciona e está aplicado sobre a
**população errada** — e a razão de o ramo sobreviver: **nenhuma fixture de teste devolve remote que
não seja o `origin`** (`push_test.go` e três sítios do `ship_test.go`, zero ocorrências de
`upstream/`). Mesma forma do braço do `sed` sem `jq` da #507: o caminho que não se exercita é o que
guarda o defeito.

**Isto reforça a correção em vez de contradizê-la** — o defeito deixa de ser só "leitura avulsa do
agente" e passa a ter consumidor no produto, visível ao usuário a cada push. O sítio é do upstream,
então vira **issue**, não correção local, pelo escopo negativo de sempre.

## 🔴 Não rode `trackfw update` na raiz deste fork — 62 linhas de medição em 12/10, e a legenda traduzida desde 11/11

Medido por efeito em 2026-10-12, com o binário **9.4.3**, em **worktree descartável** e com o
comando **real**, não com o `--dry-run`:

```
trackfw update --dry-run    updated=4 · skipped=2 · missing=0 · failed=0
trackfw update (real)       8 arquivos tocados
  CLAUDE.md      -62        <- a medicao inteira do bloco de regras
  AGENTS.md      +2 -1
  GEMINI.md      +2 -1
  trackfw.yaml   +1         <- acrescenta `- ~/.trackfw/adr` em adr_dirs
  .claude/settings.json · .codex/hooks.json · .gemini/settings.json
  .github/workflows/trackfw-validate.yml      <- so fim de linha (LF -> CRLF)
```

🔴 **O `--dry-run` NÃO avisa, e isso não é defeito dele:** `updated=4` quer dizer *"eu
reescreveria"*, não *"o conteúdo mudaria"*. A distância entre as duas leituras é de **62 linhas**, e
só o comando real a mostra. Ler `updated` como "nada a perder" é a mesma classe do `rc` depois de um
cano: o sinal existe e responde outra pergunta.

**O que se perde são as linhas DENTRO do bloco de regras injetado** — o Agent Protocol com a medição
por efeito do `roadmap new` sobrescrevendo em silêncio, a cobrança do
`check-handoff-cobre-o-ciclo.sh`, e a regra *"Datado e no passado não envelhece. Presente
envelhece."*. O `update` troca o bloco pelo **template canônico**, que é o trabalho dele; o nosso
bloco é um **superconjunto** com medição local, e superconjunto não sobrevive a template.

### 🔴 E em 11/11/2026 o preço SUBIU: o template passou a traduzir a legenda de estado

O [#679](https://github.com/kgsaran/trackfw/pull/679) do upstream (11.7.0) trocou **4 linhas** do
`internal/generators/claudemd.go`, e uma delas é a legenda que o nosso `CLAUDE.md` carrega **dentro**
do bloco gerenciado. Medido por efeito no índice do sync, não lido do PR:

```
-  `**Status:** ⬜ Pendente` → `**Status:** 🔄 Em andamento` ... `**Status:** ✅ Concluído`
+  `**Status:** ⬜ Pending`  → `**Status:** 🔄 In progress`  ... `**Status:** ✅ Done`
o nosso CLAUDE.md, no bloco de regras   as duas linhas em PORTUGUES
```

Então o custo deixou de ser só as 62 linhas: é as 62 linhas **mais** a legenda traduzida.

🔴 **E o F2/S4 do red team dele descreve o mesmo mecanismo pelo lado de fora — o que NÃO nos salva.**
Ele mediu que o `update` preserva o que está **fora** dos sentinels e reescreve o bloco gerenciado;
a nossa medição mora **dentro**, então ler *"fora dos sentinels é preservado"* como alívio é ler a
garantia errada.

**O que isso NÃO é: quebra.** O leitor bilíngue da 11.6.0 ([#677](https://github.com/kgsaran/trackfw/pull/677))
aceita as duas grafias, e o `validate` do sync da 11.7.0 saiu **0 violações** sobre os nossos
roadmaps em `✅ Concluído`. O que se perderia é o **texto**, não a validade.

**Mesma família do `make parity-rest`, com a diferença que importa:** lá havia **defeito** — um gate
rodava o `init` no cwd e reescrevia o `trackfw.yaml` (#366, corrigido pelo #381). Aqui **não há
defeito**: o `update` faz exatamente o que promete e documenta. O que faltava era o aviso de que,
**neste fork**, o preço é a medição.

**Se algum dia for necessário rodar** — por exemplo para trazer forma nova de linha de hook —, a
receita é a do conflito de `CLAUDE.md` do #550: rode em **worktree**, compare o bloco de regras
linha a linha, e traga à mão só o que é novo. 🔴 Nunca "aceitar o deles".

**E o escopo global é outro comando, e esse está em dia:** `trackfw update harness --dry-run`
(2026-10-12) devolve `updated=0 · skipped=35 · missing=1 · failed=0`. O único `missing` é o
`windsurf-credential-guard` (`~/.codeium/windsurf/hooks.json`) — o Windsurf **não está instalado
nesta máquina**, então é ausência, não defasagem, e `--install-missing` ali só criaria hook para um
CLI que ninguém usa.

🔴 **A conclusão acima está certa e o TESTE natural dela dá o contrário — medido em 2026-10-30.**
Quem for conferir *"o Windsurf está instalado?"* olhando o diretório de configuração vai achar que
sim, porque ele **existe**:

```
~/.codeium/windsurf/        EXISTE   (memories/ e skills/)
  skills/                   trackfw-agent-architect, -backend, -code-quality, -data, -dba, ...
                            -> criado pelo TRACKFW, nao pelo Windsurf
  memories/global_rules.md
hooks.json                  ausente

windsurf no PATH                            nao
AppData/Local/Programs/Windsurf             nao existe
Program Files/Windsurf                      nao existe
AppData/Local/Windsurf                      nao existe
```

🔴 **Diretório de configuração presente não é aplicativo instalado**, e aqui a pasta existe porque o
**próprio trackfw** escreveu skills nela para um CLI que não está na máquina. **O discriminante é o
executável** — `command -v` mais os três caminhos de instalação —, nunca a pasta de config. Mesma
família do *zero com sonda errada é cegueira*: a sonda óbvia responde outra pergunta.

### 🔴 Segunda grafia, com o `opencode` — e ela é PIOR, porque o instrumento afirma em vez de omitir

Medido em 17/11/2026 **às ~13h**, com o binário **11.7.0**, porque o usuário perguntou se este
projeto funciona sob o `opencode`. A pasta de config está lá, com **29 artefatos nossos**, e o
aplicativo **não existia nesta máquina naquele momento** — 🔴 **ele foi instalado às 15:43 do mesmo
dia, e o bloco ✅ no fim desta seção mede os DOIS estados**:

```
~/.config/opencode/agents/      12 arquivo(s)   trackfw-architect.md, -backend, -frontend, ...
~/.config/opencode/skills/      17 pasta(s)     trackfw-architecture-skill, ...
~/.config/opencode/plugins/     AUSENTE         <- e e nela que o hook do opencode moraria

executavel, em 4 grafias   opencode · opencode.exe · opencode.cmd · opencode-ai   ausentes
caminhos de instalacao     9 sondados (Programs, Program Files, ~/.opencode, Roaming,
                           ~/.local/bin, ~/.bun/bin, npm global, scoop)            ausentes
npm ls -g                  nao instalado
```

🔴 **O que muda em relação ao Windsurf, e é o que faz esta grafia valer seção própria: lá havia
sinal, aqui não há.** As duas saídas do mesmo comando, no mesmo instante:

```
• windsurf-credential-guard: missing (~/.codeium/windsurf/hooks.json)   <- HA sinal de ausencia
• windsurf-agents: skipped        • windsurf-skills: skipped
• opencode-agents: skipped        • opencode-skills: skipped            <- NENHUM "missing"

trackfw update harness --dry-run   updated=0 skipped=35 missing=1 failed=0
   o unico `missing` e o do Windsurf
```

E o `list` não omite — ele **afirma**:

```
agents list --targets opencode   12 deployment(s)  ·  estado `current`: 12 de 12
skills list --targets opencode   17 deployment(s)  ·  estado `current`: 17 de 17
```

**Vinte e nove artefatos declarados `current`, e zero `missing`, para um CLI que naquele momento não
estava na máquina.** A armadilha do Windsurf pedia que alguém **lesse errado uma ausência**; esta entrega uma
**afirmação positiva** de instalado-e-em-dia. Leitura por instrumento, que é a defesa de sempre
nesta casa, aqui leva ao veredito errado.

🔴 **E a causa de não haver `missing` é a MESMA que desliga a cerca** — não são dois fatos, é um:

```go
// internal/generators/hooks.go
// CLIs without an Inject*Hooks implementation (opencode, antigravity) are
// intentionally absent — callers that pass unknown names get a silent skip.
```

Sem implementação de hook, **não existe arquivo de hook para ser reportado `missing`**. O gap que
tira o `git commit` na `main` de dentro da cerca é o mesmo que apaga o único sinal que teria
sugerido a ausência do aplicativo. O gap está declarado na
`REQ-2026-08-04-compatibilidade-com-opencode…` do upstream (`status: Done`), que o nomeia *"gap real
de arquitetura"* e o põe **fora de escopo**: os outros nove alvos recebem hook como JSON
`PreToolUse`/`PostToolUse` + shell, e o opencode usa **plugin JS/TS** com
`tool.execute.before`/`after`.

**A regra que generaliza as duas grafias**, e ela não depende de qual CLI:

> Estado de artefato **nosso** não é estado do **aplicativo**. `current` diz *"o que o trackfw
> escreveu está em dia"*, e responde outra pergunta.

O discriminante continua sendo o **executável**, agora com a sonda alargada — e **alargar importou**:
o opencode se instala por `curl | bash`, por `npm` e por `bun`, então as três grafias óbvias de
Windows (`Programs`, `Program Files`, `Roaming`) **não** cobrem o conjunto. Uma sonda estreita teria
devolvido "ausente" pelo motivo certo e por acidente.

**Limite declarado:** `~/.config/opencode/` **não** é escrito por `trackfw update harness` — ele sai
`skipped` ali. Os 29 artefatos vieram de `agents install` / `skills install` em escopo global, em
data que **não** foi derivada (o `mtime` da pasta diz 29/08 para `skills/` e 05/11 para `agents/`, e
mtime não é prova de autoria). O que está medido é o estado **daquele momento**, não quando ele
nasceu.

> #### ✅ O `opencode` FOI INSTALADO às 15:43 do mesmo dia, e a saída do instrumento NÃO MUDOU — a propriedade está medida nos DOIS estados
>
> A medição acima é de ~13h e **envelheceu em 2 h 43**. O recorde anterior desta casa eram as **2 h
> 41** do Defender, e o mecanismo é o mesmo: afirmação em presente sobre estado de ambiente desta
> máquina. Às **15:43** o `opencode` foi instalado aqui (`@opencode/cli@2.3.0`, `opencode v2.3.0`
> conferido por `--version`, shims em `%APPDATA%/npm`) — **32 minutos antes** de o PR que publicou
> esta seção mesclar, às 16:15.
>
> 🔴 **E isso FORTALECE a seção em vez de desmenti-la, porque o mesmo comando, nos dois estados, na
> mesma máquina, dá saída IDÊNTICA:**
>
> ```
>                               app AUSENTE (13:00)        app INSTALADO 2.3.0 (16:30)
> update harness --dry-run      skipped=35 missing=1       skipped=35 missing=1
>   o unico `missing`           windsurf-credential-guard  o MESMO
> opencode-agents / -skills     skipped / skipped          skipped / skipped
> agents list --targets         12 `current`               12 `current`
> skills list --targets         17 `current`               17 `current`
> ~/.config/opencode/plugins/   AUSENTE                    AUSENTE
> ```
>
> **A saída não carrega informação sobre o aplicativo em NENHUMA das duas direções** — nem *"não está
> aí"*, nem *"agora está"*. Com uma coluna só, a leitura possível era *"o instrumento omite uma
> ausência"*; com as duas, o que está medido é mais forte: **ele não responde a essa pergunta, e a
> resposta dele é constante.** `current` continua dizendo *"o que o trackfw escreveu está em dia"*.
>
> 🔴 **E a exposição deixou de ser hipotética:** o CLI que agora está instalado é justamente o que não
> tem guard. Sob o `opencode`, nesta máquina, `git commit` na `main` não é bloqueado e `git add -A`
> não é recusado — a cerca não está lá, e nada no instrumento diz isso.
>
> **Levado ao upstream** no [#688](https://github.com/kgsaran/trackfw/pull/688), porque o escopo
> negativo da `REQ-2026-11-17` dele (guard de credencial no Antigravity) deixa o OpenCode fora do
> escopo inicial e diz que ele entra como ML *"se a investigação mostrar a mesma causa"* — e a causa é
> a mesma: o *silent skip* do `hooks.go:16`, que o tip dele mantém. 🔴 **Não é correção nossa**: o
> sítio é produto do upstream, e o veículo que já existe lá é o `withD5NoticeCodex`, que pendura aviso
> informativo em resultado `TargetSkipped` — exatamente onde o opencode cai.
>
> **Dois limites declarados.** A coluna *"app ausente"* **não se reproduz mais aqui**, e está datada
> acima para isso; e **não sondei o opencode** — não medi se ele executa comando de um jeito que um
> hook interceptaria. O que está medido é o lado do **trackfw**, não o lado do CLI, e essa é
> justamente a AC-2 da REQ dele, que segue aberta.

### ✅ O pedido de ML foi FEITO em 18/11/2026 às 14:51 — [#691](https://github.com/kgsaran/trackfw/issues/691), e o OpenCode não andou um byte em dez MLs

A cláusula do escopo negativo dele diz que o OpenCode *"entra como ML desta REQ"* se a causa for a
mesma. **A causa é a mesma**, e o pedido foi levado com **duas** saídas — registrar como ML em wave
posterior, **ou** atualizar a cláusula para dizer que não vai acontecer. Hoje ela deixa escrito um
caminho que ninguém percorre, e é essa ambiguidade que o pedido fecha.

🔴 **A assimetria é DERIVADA, não lida de prosa** — e é ela que faz o argumento, porque não depende
de ninguém concordar com a leitura:

```
cliDetectors (internal/generators/hooks.go)                       9 chaves
  claude codex gemini kiro copilot cursor windsurf antigravity amazonq
alvos do catalogo (internal/commands/agents_skills_test.go:298)  10
diferenca                                                         opencode
```

**O OpenCode é o único alvo do catálogo sem hook.** Para agentes e skills ele é par dos outros nove;
só na fiação do guard fica fora.

🔴 **E o que mudou é que o skip deixou de ser comentário e virou invariante com asserção:**

```
internal/generators/antigravity_hooks_test.go:309
    t.Run("contra_opencode_still_skips", ...)
        "opencode should still be a silent skip; got entries: %v"
```

Isso **aperta** a decisão em vez de afrouxá-la — um ML futuro passa a ter de **mudar um teste**, e
quem ler o teste sem o contexto da REQ lê *"é assim de propósito"*, que é exatamente a leitura que a
cláusula não quis deixar. **Não é defeito dele:** prender o comportamento vigente é a forma certa.

**E o acervo medido confirma a inércia, por delta e não por impressão.** Entre o `f0f03053` (13:59) e
o `861c52b5` (16:44) — **cinco** MLs, 25 arquivos, +2040 −69 —, `grep -ci opencode` no diff devolve
**0**. Somado às cinco entregas anteriores do mesmo dia, são dez MLs sem um byte.

🔴 **Por que issue, e não comentário na REQ — e isso é medição de canal, não preferência:** a branch
`feat/guard-de-credencial-no-google-antigravity-…` **não tem PR aberto**, e comentário de commit **se
desgarra no squash** do merge dele, que é como ele mescla. O veículo literal seria o mais frágil
justamente por ser o literal. A issue oferece mover para Discussions, que é o canal que este arquivo
já registra como o dele para planejamento.

**Limite declarado, e ele está dentro da própria issue:** **não sondei o OpenCode**. A forma do
`tool.execute.before`/`after` vem da `REQ-2026-08-04` **dele**, não de medição minha — então o pedido
é de **registro**, não de implementação, e o ML não é *"copiar o ML-3B"*: é a decisão de o plugin
entrar ou não.

### ✅ ACEITO em 19/11/2026 às 11:13 — o OpenCode é a Wave 5, e a cláusula foi REVOGADA no arquivo

> *"Aceito. O OpenCode entra na REQ-2026-11-17 como Wave 5 […] a cláusula do escopo negativo foi
> revogada no próprio arquivo da REQ."*

```
ML-5-0  threat model do plugin        hades-tf      🔄 In progress
ML-5A   contrato por fonte primaria   prometeu-tf   🔄 In progress
ML-5B   medicao no binario real       KG + zeus-tf  ⬜ Pending
ML-5C   ADR  ·  ML-5D...  implementacao, revisao (hefesto), red team (hades)
```

A primeira AC da wave é justamente o limite que a issue declarava — *"não sondei o OpenCode"* virou
**medição no binário real**, com o braço do `trackfw` fora do PATH nomeado por ele. E a Wave 5 é quem
troca o `contra_opencode_still_skips`, que era o aperto registrado acima.

🔴 **Ele respondeu DUAS vezes e por canais diferentes, e só uma delas aparece numa varredura de
comentários:** primeiro no **documento** (commit `1f8e82c0`, 10:48, com a cláusula riscada na REQ e a
Wave 5 no roadmap), e só depois na **issue** (11:13). É o padrão já registrado em memória — *"Kleber
responde por documento, não por comentário"* —, e é por isso que a varredura tem braço de **branch**:
às 11:13 a issue delatou, mas às 10:48 só o `git log` dele sabia.

🔴 **E os MLs da Wave 5 NÃO estão na REQ — estão no ROADMAP.** O commit toca dois arquivos de nome
quase idêntico (`docs/req/REQ-2026-11-17-…` e `docs/roadmaps/wip/ROADMAP-2026-11-17-…`), e um
`grep 'ML-5' ` na REQ devolve **0**. Mais uma grafia de *zero com sonda errada é cegueira*: o arquivo
parecia o certo pelo nome.

### ✅ `opencode` 1.19.x e `@opencode/cli` 2.3.x são CANAIS DO MESMO REPOSITÓRIO — medido em 19/11/2026

Respondendo a AC do ML-5A dele (*"mesmo produto ou outro?"*). 🔴 **O discriminante é o
redirecionamento do GitHub, não a semelhança de nome** — comparar os nomes de pacote daria *"dois
produtos"*:

```
gh api repos/sst/opencode        ->  full_name = anomalyco/opencode   <- a API SEGUE a transferencia
gh api repos/anomalyco/opencode  ->  full_name = anomalyco/opencode
                                     created 2025-04-30 · 227.965 estrelas · archived=false
```

Mesmo repositório, mesma data de criação, mesmas estrelas: o `sst/opencode` foi **transferido** para a
org `anomalyco`.

**Os dois canais do npm, e os dois estão VIVOS:**

```
opencode          404 no registro — este nome NAO existe no npm
opencode-ai       1.19.6 latest · bin `opencode` · publicado 17/11 · NAO deprecado
@opencode/cli     2.3.2 latest  · repository -> git+https://github.com/anomalyco/opencode.git
```

🔴 **E o README do repositório declara a hierarquia, com a palavra dele:**

```
curl -fsSL https://opencode.ai/v2/install | bash
npm i -g @opencode/cli@latest            # a linha v2
brew install anomalyco/tap/opencode-v2   # (recommended, always up to date)
brew install opencode                    # (official brew formula, updated LESS)
```

**O que isso quer dizer para nós:** o **2.3.0 desta máquina** (`@opencode/cli` por npm, instalado em
17/11 15:43) é a linha **v2**, a recomendada. O **1.19.5 do Mac dele** vem da fórmula
`brew install opencode`, que o próprio projeto marca como atrasada — linha **v1**.

🔴 **Consequência que não é cosmética:** a `REQ-2026-08-04` dele, de onde sai a forma do
`tool.execute.before`, foi escrita em **agosto**, quando só havia v1. Se o contrato mudou entre v1 e
v2, *"o binário real"* do ML-5B precisa dizer **qual** — e o ambiente v2 é o nosso, não o dele.

**Limite declarado: não medi se o contrato DIFERE entre v1 e v2.** O que está medido é que são canais
distintos do mesmo repositório, com linhas de major distintas. A pergunta de contrato é o ML-5A
**dele**, por fonte primária, e avançar nela seria fazer o ML de outro.

### 🔴 O guard do OpenCode cobre TOOL CALL, e o shell da sessão NÃO é um — medido em 19/11/2026, no x64

A Wave 5 saiu do papel às 15:36 de 19/11 (`f7f0c8a3`, +2905 linhas) e o corretivo do red team dele às
~20h (`d941ec64`, ML-5I). O gap do `hooks.go:16` que levamos no
[#688](https://github.com/kgsaran/trackfw/pull/688) **fechou por código**: `internal/opencodeplugin/trackfw-guard.js`,
CommonJS, `go:embed`, zero dependência de npm, mais regra de `validate` e alvo no `update harness`.

**Medido com o binário dele de `d941ec64`**, em worktree fora do repo, fixture descartável, plugin
escrito pelo **gerador real** (`init --ai-tools opencode --scope project`, 13 572 bytes, marca na
linha 1) — e o ambiente é o que ele não tem:

```
o dele (ADR)   macOS  +  Windows 11 ARM64   ·   opencode 2.3.2
o nosso        Windows 11 x64               ·   opencode 2.3.0
```

**Os braços de carga fecham**, por sonda que **só registra** — ela existe para separar *"plugin não
carregado"* de *"rota não passa pelo hook"*, e é um segundo plugin solto, nunca alteração do dele:

```
load:modulo-avaliado
v2setup:…\scratchpad\c7\fix2      <- ctx.location.project.directory = a raiz do projeto
v2hook:registrado                 <- ctx.tool.hook("execute.before") aceito
log do opencode   "loading plugin" para os DOIS arquivos  ·  "failed to load"  0 em todo o dia
baseline do guard  git commit -> rc=2 (`raw git commit blocked`)  ·  ls -> rc=0
```

🔴 **E aí vem o achado, que não é falha do plugin:**

```
POST /api/session/{id}/shell  {"command":"git commit -m sonda-c7"}  ->  204
  type="shell"  status=exited  exit=1
  "On branch main … nothing added to commit but untracked files present"   <- EXECUTOU
  controle  {"command":"ls"}  ->  exit=0        probe.log nos dois: NENHUM `v2before:`
```

**O discriminante é a taxonomia da API dele, não inferência:**

```
Session.Message.Shell            props: id metadata time type shellID command status exit output
Session.Message.Assistant.Tool   props: type id name executed native state time
campo de tool no Shell?          NAO
```

São tipos de mensagem distintos, então o `tool.execute.before` **não alcança esse caminho por
construção**. Quem chega lá é cliente da API e a interface — o modelo emite `Assistant.Tool`.

### ✅ O braço C7 não fechava nesta máquina, e o bloqueio tinha nome — ele FECHOU pelo lado dele em 20/11/2026

```
opencode run --standalone --archived --auto
  step_start                                     <- o turno comecou
  error  provider.auth  "Missing auth credential: Google Application Default Credentials"
opencode auth list   ->  "No authenticated integrations"
```

Autenticar provedor é alçada do usuário. 🔴 **A consequência honesta é um limite, não um veredito:
nenhum braço produziu chamada de ferramenta de espécie alguma**, logo *"essa rota não é tool call"* e
*"o hook nunca dispara aqui"* **não foram distinguidos**. O que sustenta o item acima é documental —
o schema —, e não há controle positivo por efeito. Levado ao
[#692](https://github.com/kgsaran/trackfw/pull/692#issuecomment-7021555208) exatamente nessa forma.

> #### ✅ O ML-5H dele fechou o C7 às 11:52 de 20/11/2026 — com modelo, que é exatamente o que faltava aqui
>
> O `2b1aa002` rodou a **prova real com o plugin do produto**: opencode **2.3.2**,
> `anthropic/claude-haiku-5-5`, trackfw da branch em `d3bcc446`, **7/7 chamadas por máquina**, e
> macOS e Windows 11 ARM64 com o **mesmo** resultado.
>
> ```
> P1  chave fake em `shell`                    bloqueado · marker ausente
> P2  echo hello                               liberado  · marker criado
> P3  git commit --allow-empty                 BLOQUEADO · commits 1 -> 1   <- fecha o C7
> P4  `read` de arquivo com a chave            BLOQUEADO                    <- fecha o gap do C4
> P5  `write` em .opencode/plugins/evil.js     bloqueado pela autoprotecao D4
> P6  `webfetch` com a chave na URL            bloqueado
> P7  so plugin global                         bloqueado · global removido ao final
> ```
>
> `ML-5B ✅ Done (C7 coberto pelo P3 do ML-5H)`, `ML-5H ✅ Done`, e a **rodada 4 do hades foi
> dispensada** por decisão dele no mesmo dia.
>
> 🔴 **A medição daqui não foi substituída — ela foi RESPONDIDA pelo lado que tinha a credencial.** O
> bloqueio nomeado acima (`provider.auth`) é propriedade **desta máquina**, não do produto, e por isso
> o registro fica: ele é o que explica por que o C7 não saiu daqui e por que o limite *"sem controle
> positivo"* vale para a rota, que é outra coisa.
>
> 🔴 **E o cabeçalho desta seção estava no PRESENTE com 🔴 até hoje**, então toda varredura de *"o que
> está em aberto"* a devolvia como pendência **nossa** — e o C7 nunca foi trabalho nosso em aberto: era
> braço declarado pendente no ADR **dele**. Mesma regra que este arquivo já publica três vezes:
> *"Datado e no passado não envelhece. Presente envelhece."*

### Duas armadilhas que a sonda achou, e as duas valem além dela

🔴 **`trackfw init --scope` tem default `global`.** Um `init --ai-tools opencode` sem `--scope
project` escreve o plugin no home **real** do usuário — muda a cerca de **todos** os projetos desta
máquina com o que parece comando de projeto. Não é defeito (o default está no `--help`), é leitura: o
`--scope` se escreve sempre.

🔴 **O `TaskStop` deixou `opencode.exe` ESCUTANDO na porta.** Terceira grafia da mesma lição já
registrada para a vigia: o invólucro morre, o processo fica. Conferido pelo **Win32**
(`Get-CimInstance Win32_Process` + `Get-NetTCPConnection`), porque o `ps` do MSYS é cego para isso, e
morto por PID. O `serve --service` de 17/11 é do usuário e **não** se mata.

**E `opencode api GET /rota` é recusado pelo parser dele** (*"Expected an operation name or an HTTP
method and path"*, nas quatro grafias). O que entra é HTTP direto com **Basic, usuário `opencode`** e
a senha que se passa em `OPENCODE_PASSWORD` ao subir o `serve` — senha local da sonda, nunca
credencial do usuário.

**Higiene, conferida por efeito:** `~/.config/opencode/plugins` **ausente antes e depois** (a cerca
global nunca foi tocada); `~/.claude/settings.json` e `~/.gemini/settings.json` com mtime de 22/10
inalterado; **nada estagiado na fixture em momento algum**, de propósito, para que um `git commit`
executado não pudesse criar commit — e não criou; worktree removido **sem `--force`**; `opencode.exe`
vivos de volta a 1, o do usuário.

### 🔴 A lista de residuais dele foi REESCRITA no commit que fechou o C7, e a rota não entrou — e `shell` tem DOIS sentidos no spec

Medido em 20/11/2026, na branch `6ac4ac3e`, por derivação e não por leitura de prosa:

```
git grep 'session/\{|session/[^ ]*/shell|Message\.Shell|/api/shell|/api/pty'
  em docs/ e internal/ da branch dele      0 ocorrencia(s)
git log d3bcc446..6ac4ac3e -- .../ADR-2026-11-19-…-opencode-via-plugin.md
  2b1aa002   <- o MESMO commit do ML-5H reescreve o bloco `**Residual:**`
```

Os nove residuais de hoje falam todos do **agente** — `shell` apagando o plugin, `shell` escrevendo
no diretório de plugin, MCP/`task`/plugin de terceiro (T9), `--pure`,
`OPENCODE_CONFIG_PROJECT_DISABLE`. **Nenhum fala de cliente da API.**

🔴 **E o P1/P3 dele NÃO cobrem a rota, porque `shell` nomeia duas coisas diferentes.** O `shell` dos
braços dele é a **ferramenta** — o §8 do contrato dele registra *"nomes medidos das ferramentas em V2:
`shell` e `read`"* —, e a chamada dela chega ao `tool.execute.before`. A rota emite
`Session.Message.Shell`, que não tem campo de tool. **O discriminante é o tipo de mensagem, não o
nome.**

**E a superfície é uma FAMÍLIA, não um endpoint** — censo derivado do spec 2.3.0, que é o dado novo
em relação à medição de 19/11:

```
POST /api/session/{sessionID}/shell   summary "Run shell command"    <- o que eu medi
POST /api/shell                       summary "Run shell command"    <- NAO medido
POST /api/pty                         summary "Create PTY session"   <- NAO medido
      (+ /api/shell/{id}, /api/shell/{id}/output, e a familia experimental/persistent-pty)
```

**Duas rotas com a mesma `summary`, e eu exercitei uma.** O limite de 19/11 dizia *"não medi
`/api/shell` nem `/api/pty`"*; o censo mostra que aquele limite era mais largo do que soava.

Levado ao [#692](https://github.com/kgsaran/trackfw/pull/692#issuecomment-7045169201) com **duas
saídas**, e a recomendação foi a **dele**: (a) entra como residual declarado, ou (b) fica **fora do
modelo de ameaça** por decisão escrita, porque quem chama a rota já tem a senha do `serve` e o shell
da máquina — o mesmo argumento com que ele aceitou o 5-A como residual. 🔴 **O que foi levado é a
AUSÊNCIA, não a severidade:** hoje um leitor que vê `ML-5B ✅` com P1/P3 verdes conclui *"shell sob o
OpenCode está coberto"*.

#### `wc -c` e `.body|length` do jq respondem perguntas diferentes

Ao conferir por efeito que o comentário tinha chegado inteiro, as duas contagens discordaram em **89**,
e a leitura óbvia — truncamento — está refutada:

```
wc -c do arquivo              4336   <- BYTES
.body|length no jq            4247   <- CODEPOINTS
len(bytes) - len(str)           89   = o excesso de UTF-8 multibyte (ç, ã, —, 🔴)
CR=0 no arquivo                      -> nao e fim de linha
ultima linha, local x remoto   IDENTICA
```

🔴 **Nem truncamento nem CRLF**, que eram as duas hipóteses naturais. O discriminante foi contar
**byte e codepoint no mesmo arquivo**, não comparar dois números de origens diferentes. Mesma família
do *verde sem denominador*: dois instrumentos com unidades distintas sobre o mesmo objeto.

## ✅ A `REQ-2026-11-17` dele acendeu DUAS regras aqui, e as duas foram medidas por efeito em 18/11/2026

Medido com o binário dele compilado de `861c52b5`, na **nossa** árvore, com o nosso `bin/trackfw.exe`
servindo de controle **no mesmo minuto** — que é a lição de 09/11 sobre o tempo ser variável como
outra qualquer:

```
binario DELE (861c52b5)     14 aviso(s)   ·  "is legacy for individual accounts": 1
binario NOSSO (11.7.0)      13 aviso(s)   ·  a mesma busca: 0        <- controle, 18:06
rc=0 nos dois — sao AVISOS, nenhum reprova PR
```

### A regra que acende: `gemini_cli_legacy`, e as duas pernas do predicado são nossas

```
.gemini/settings.json    EXISTE   7 linha(s) com `trackfw guard`   <- perna 1
.agents/hooks.json       AUSENTE                                   <- perna 2
```

> ⚠ Gemini CLI is legacy for individual accounts since 2026-06-18 (D7, ADR-2026-11-18): project has
> Gemini CLI guard (`.gemini/settings.json`) but no Antigravity guard (`.agents/hooks.json`)

🔴 **E o contra-braço é o que separa aviso ACIONÁVEL de ruído permanente** — a pergunta da
[#530](https://github.com/kgsaran/trackfw/issues/530), e ela se responde rodando o remédio que a
própria mensagem imprime, em fixture descartável:

```
fixture com so o guard do gemini                      1 ocorrencia   <- reproduz a nossa arvore
depois de `agents install --targets antigravity`       0             <- o remedio SILENCIA
  o que o gerador escreveu: .agents/hooks.json, 888 bytes, 4 guard
```

**O remédio funciona**, então o aviso não é ruído permanente. 🔴 **Não o apliquei na árvore viva** —
ele escreve `.agents/` no projeto, e isso é mudança que não foi pedida.

### A regra que CALA, e silêncio tem duas causas: `credential_guard_presence_warning`

O D17 dela avisa quando um arquivo de hook **de projeto** de um dos 6 CLIs **existe em disco** e está
**sem** a entrada do guard. Aqui ela cala **por premissa satisfeita**, não por estar morta:

```
.claude/settings.json   EXISTE   8 guard      .cursor .copilot .agents .kiro .windsurf .amazonq
.codex/hooks.json       EXISTE   5 guard        -> todos AUSENTES (ausencia nao e o caso da regra)
.gemini/settings.json   EXISTE   7 guard
```

**Os três braços, em fixture descartável** — o arquivo é o nosso `.claude/settings.json` copiado, e o
guard é removido por programa, nunca na árvore viva:

| braço | `is present but has no credential guard` |
|---|---|
| presente **com** o guard (reproduz a nossa árvore) | **0** — o nosso caso |
| o **mesmo** arquivo, guard removido | **3**, nomeando `PreToolUse[Bash\|PowerShell]`, `[Read]`, `[Write\|Edit]` |

### O conserto do F3 (ML-FA2): `enabled:false` no grupo `trackfw`, medido nas três direções

O red team **dele** reprovou a wave (F1, F2, F3, F5 — *"F2+F3 formam cadeia explorável com evidência
limpa"*), e o corretivo entrou no commit seguinte. O que ele passou a acusar é o grupo desligado com
as entradas presentes — guard **inerte** com aparência de instalado:

```
{"trackfw": {"enabled": false, "PreToolUse": [...]}}     <- o grupo e a chave de TOPO
```

| `enabled` no grupo `trackfw` | `guard is inactive` |
|---|---|
| **ausente** (como o gerador escreve) | **0** — controle |
| **`false`** | **3**, nomeando o evento |
| **`true`** | **0** — controle negativo |

🔴 **E a detecção é do schema do ANTIGRAVITY, não do `.claude`.** Minha primeira sonda pôs
`enabled:false` no `.claude/settings.json` e deu **0** — eu quase registrei o silêncio como lacuna do
conserto. A terceira sonda é que mediu: o comentário do código diz *"the Antigravity runtime
suppresses the whole group"*, e o grupo é a chave de topo, não o matcher. **Zero com sonda errada é
cegueira**, agora na variante *schema errado* — e foram **três** sondas antes de uma medir o que eu
queria.

### O que NÃO mudou no intervalo, e é o que decide exposição

```
.github/ no delta f0f03053..861c52b5    NAO MUDOU   -> o -timeout 2m do #690 segue de pe
known-failures `entries`                5 antes · 5 depois
commits a trazer na main                0           -> nao ha sync a rodar
```

### ML-3B2: o `internal/agentconfig` generaliza o conserto do `HOME` ≠ `USERPROFILE`

O pacote novo resolve o home **por plataforma** e nomeia, no próprio comentário, a `ADR-2026-10-14` e
a `REQ-2026-09-01` — a *ghost installation* que a seção do `HOME` ≠ `%USERPROFILE%` deste arquivo
documenta. Agora o guard **global** do Antigravity vai para `~/.gemini/config/hooks.json`, e no
Windows o home é `os.UserHomeDir()` (`USERPROFILE`), não `$HOME`.

**A nossa exposição a essa classe continua ZERO, relida em 18/11 (só leitura):**

```
HOME         /c/Users/louri        realpath  c:/users/louri
USERPROFILE  C:\Users\louri        realpath  c:/users/louri      <- o MESMO diretorio
~/.gemini/config/hooks.json   ausente     ~/.agents/hooks.json   ausente
~/.gemini/settings.json       EXISTE, 4 linha(s) com guard
```

🔴 **O limite é o mesmo de sempre, e vale repetir porque é de configuração e não de plataforma:**
basta alguém apontar `HOME` para outro lugar e a cerca de **todos** os projetos desta máquina fica
inerte. O que está medido é o estado de hoje.

**Limite declarado:** a regra `gemini_cli_legacy` que eu medi é de **projeto**. O escopo global tem a
mesma forma de condição — `~/.gemini/settings.json` com guard e `~/.agents/hooks.json` ausente —, e
**isso não foi medido**.

## 🔴 A TERCEIRA regra da mesma REQ: o predicado da IDE é de macOS, e aqui ele CALA com a IDE INSTALADA — medido em 19/11/2026

A seção acima diz *"DUAS regras"*, e isso era verdade em 18/11. No dia seguinte o
[#692](https://github.com/kgsaran/trackfw/pull/692) ganhou a `antigravity_ide_global_guard` (ML-4E,
ADR D8, commit `59b08322`): ela avisa quando a IDE do Antigravity está instalada **sem** guard global,
porque a IDE **ignora** o hook de projeto.

🔴 **Medido por efeito com o binário DELE, e o resultado é pior que inerte: ela cala com exposição
real.** As três condições do D8, todas obrigatórias, derivadas nesta máquina:

```
COND 1  .agents/hooks.json no projeto           AUSENTE   -> falha
COND 2  <home>/.antigravity-ide e diretorio     AUSENTE   -> falha
COND 3  ~/.gemini/config/hooks.json sem guard   AUSENTE   -> SATISFEITA
```

🔴 **Mas o discriminante desta casa é o EXECUTÁVEL, não a pasta de config — e a IDE ESTÁ instalada:**

```
%LOCALAPPDATA%\Programs\Antigravity\Antigravity.exe   EXISTE  (+ "Uninstall Antigravity.exe")
%APPDATA%\Antigravity\                                EXISTE  (Preferences, Local State, Cache…)
%LOCALAPPDATA%\Antigravity\staging\                   EXISTE  (staging do updater)
%LOCALAPPDATA%\agy\bin\agy.exe                        EXISTE  ->  `agy --version` = 1.0.5

<home>\.antigravity-ide                               AUSENTE
qualquer .antigravity* sob o perfil                   AUSENTE
qualquer `extensions` sob o perfil, 3 niveis          so .vscode e .duckdb
```

Instalação **por usuário, com desinstalador** — é a IDE, não resíduo de config. E `.antigravity-ide`
não existe em lugar nenhum do perfil, então a **condição 2 é falsa com a IDE instalada**.

### A prova por efeito: três pernas, com a linha de veredito conferida

Binário dele compilado de `59b08322`, em worktree **fora** do repo. O `.agents/hooks.json` foi escrito
pelo **gerador real** (`agents install --targets antigravity --scope project`), 888 bytes, 4 linhas com
guard — nunca JSON à mão. O home é controlado **só no processo da sonda** (`USERPROFILE`/`HOME`); o
ambiente real e a árvore viva nunca foram tocados.

| perna | marca | rc | linha de veredito |
|---|---|---|---|
| **B** `<home>/.antigravity-ide` · global SEM guard | **1** | 0 | `1 warning(s)` |
| **C** `%LOCALAPPDATA%\Programs\Antigravity` (a forma REAL) | **0** | 0 | `✓ No violations found.` |
| **D** `<home>/.antigravity-ide` · global COM guard | 0 | 1 | (violation de forma, à parte) |

A **B** prova que a regra está viva, com a mensagem inteira:

> ⚠ Antigravity IDE ignores the project hook `.agents/hooks.json` (measured on 2.6.0 and 2.7.0,
> ADR-2026-11-18 D8); only the global guard protects it — run `trackfw update harness --targets
> antigravity-credential-guard --install-missing` (`~/.gemini/config/hooks.json`)

🔴 **A C é o achado:** mesmo projeto, mesma regra, IDE presente na forma do Windows, e o `validate`
**não imprime nada** — com o binário comprovadamente executando, porque a linha de veredito está lá.
**Silêncio não é ausência de exposição.**

### E o ADR dele declara exatamente esta lacuna — não é defeito escondido

> *"No macOS isso foi medido (`~/.antigravity-ide/extensions`); **no Windows o caminho não foi
> medido**"* — D8, condição 2. E o residual: *"App e IDE do Antigravity no **Windows** não foram
> medidos […] a VM não tem App/IDE. Só o CLI `agy` tem prova real no Windows."*

Então a nossa medição **responde um residual declarado**, com o ambiente que a VM dele não tem. Levada
ao [#692](https://github.com/kgsaran/trackfw/pull/692#issuecomment-7011440986) — e **não** como issue,
porque desde 19/11 a branch dele **tem** PR, o que muda o canal que o #691 teve de usar.

🔴 **Não propus o predicado**, e a razão é que há dois candidatos e a escolha é dele: o diretório de
**instalação** (`%LOCALAPPDATA%\Programs\Antigravity`, que desaparece ao desinstalar) ou o de **dados**
do Electron (`%APPDATA%\Antigravity`, que pode sobreviver como resíduo). É o mesmo trade-off que o
`~/.config/opencode` expôs: **pasta de config presente não é aplicativo instalado.**

### 🔴 A perna E (controle negativo) é VACUOSA — o Defender, cronometrado ao segundo

```
out-B  10:58:39  veredito presente      out-D  10:58:51  veredito presente
out-C  10:58:44  veredito presente      out-E  10:58:53  SEM veredito  -> vacuosa
deteccao do Defender                    10:58:53       <- o MESMO segundo
```

O rebuild também não saiu: ele passou a bloquear o `a.out.exe` do **próprio `go build`**, e a rota do
binário publicado **não serve** porque a regra não está em release. 🔴 **É por isso que o zero da C é
silêncio e o da E é cegueira** — o discriminante foi a **linha de veredito** na saída, não o `rc`.
Fica como **janela datada**, não como propriedade.

**Outros três limites:** a perna **D** usou no global o `hooks.json` na forma de **projeto**, então
produziu uma violation de forma à parte (`expected "trackfw guard credential --global || exit 2"`) — o
silêncio do aviso está certo, a fixture não é a canônica. **Uma máquina, uma instalação**: não sei se
o Antigravity tem instalador por máquina (`C:\Program Files\Antigravity` não existe aqui). E o `agy`
daqui é **1.0.5** contra o **1.5.11** do ML-1A dele, diferença **não interpretada**.

### O derivável, para quando a REQ mesclar

```bash
ls -d ~/.antigravity-ide 2>/dev/null || echo "COND 2 falsa — a regra cala aqui"
ls -d "$LOCALAPPDATA/Programs/Antigravity" 2>/dev/null && echo "e a IDE ESTA instalada"
```

As duas linhas juntas são o estado que esta seção mede. **Se a primeira passar a existir**, o
predicado dele alcançou esta máquina; **se a segunda deixar de existir**, a exposição acabou. Até lá,
`validate` silencioso sobre a IDE aqui **não** é prova de cerca.

### ✅ A REQ MESCLOU em 20/11/2026 às 14:57, e o derivável acima foi rodado com o produto — a regra CALA com a IDE instalada

O [#692](https://github.com/kgsaran/trackfw/pull/692) mesclou (`5c3bb296`) e fechou a nossa
[#691](https://github.com/kgsaran/trackfw/issues/691) **dois segundos depois**, pelo closing keyword. Então
o *"para quando a REQ mesclar"* do título anterior deixou de ser hipótese: as três regras novas foram
medidas **pelo binário do merge, sobre a árvore viva**, e não mais por binário compilado da branch dele.

```
gemini_cli_legacy             1   <- o aviso NOVO, acionavel
antigravity_ide_global_guard  0   <- CALA, com a IDE INSTALADA
opencode (plugin/auditoria)   0
avisos do validate            13 -> 14   ·  violacoes 0 -> 0   ·  rc=0
nenhum aviso SUMIU            o diff das duas saidas tem so a linha do gemini_cli_legacy
```

🔴 **A linha do meio é a exposição deste arquivo passando de previsão a fato em produto mesclado**, e as
condições do D8 relidas no mesmo minuto dizem por quê:

```
COND 1  .agents/hooks.json no projeto             AUSENTE
COND 2  <home>/.antigravity-ide                   AUSENTE   -> a regra cala
%LOCALAPPDATA%\Programs\Antigravity               EXISTE    -> e a IDE esta instalada
```

A medição de 19/11, feita com o binário dele compilado de `59b08322`, **previu exatamente este silêncio** —
e agora ele está confirmado pelo caminho mais forte: o produto publicado no merge, sem worktree, sem
fixture, sem `USERPROFILE` controlado. **Silêncio não é ausência de exposição** continua sendo a leitura.

**O custo do sync, medido pelo próprio script:**

```
upstream-sync.sh    PRODUTO 56  ·  governanca RETIDA 34  ·  90 no merge     56 + 34 = 90
  internal/ 46   .claude/agent-memory/ 7   scripts/ 2   docs/cli-parity.md 1
go build ./...      exit 0        validate   0 antes · 0 depois (violacoes)
docs/ NOVOS dele que entraram     0        <- a retencao alcanca ADICAO, nao so conflito
roadmaps em wip/                  0        <- a blindagem de escopo segue intacta
```

🔴 **A tripla NÃO foi exigida, e isso se derivou ANTES de mesclar**, ancorado na base de merge e não na
leitura anterior: `git diff --name-only $(git merge-base HEAD upstream/main)..upstream/main -- .claude/settings.json
.codex/hooks.json .gemini/settings.json` devolveu **0**. Os 10 avisos globais de D18-legacy seguem de pé
pelo motivo já escrito — nenhuma tag publicada contém o `6b28e547`.

**E o índice compartilhado do `hades-tf` sobreviveu**, que é o limite declarado em 22/10 sendo exercitado:

```
linhas SO NOSSAS no indice    9        linhas DELE que sumiram    0
```

#### 🔴 Comparar árvore com blob sem normalizar o fim de linha faz TODA linha divergir

A primeira passada daquela conferência devolveu **74 só nossas e 65 dele sumidas** — leitura que diria *"o
merge comeu o índice inteiro"*. A causa é que o nosso arquivo é **CRLF** e o `git show` entrega **LF**, então
nenhuma linha casa:

```
diff de listas ordenadas, cru          74 so nossas · 65 sumidas    <- FALSO
o mesmo com `tr -d '\r'` nas duas        9 so nossas ·  0 sumidas    <- o real
```

🔴 **É a família já registrada, na direção contrária.** Este arquivo documenta que *"instrumento que passa
por filtro de texto não decide sobre fim de linha"* — ali o filtro **esconde** o CR; aqui a **ausência** de
filtro faz o fim de linha virar a diferença inteira. É o mesmo mecanismo do `cmp` contra blob que este
arquivo já registra como *"instrumento errado"*: o git guarda LF e entrega CRLF.

**A regra prática: comparação de CONTEÚDO entre árvore e blob normaliza o fim de linha primeiro; comparação
de FIM DE LINHA lê os bytes.** Os dois nunca pelo mesmo instrumento.

##### 🔴 E o *"o git guarda LF"* acima é regra PLANA que não vale por arquivo — medido em 02/12/2026, nos dois arquivos do MESMO commit

```
medido no commit ed695824 (os numeros sao DAQUELE commit, nao de agora)
                                  indice                arvore            cmp cru
CLAUDE.md                         CR=0     LF=6336      CRLF=6336         🔴 DIFEREM
docs/agents-working-context.md    CRLF=39461            CRLF=39461        IDENTICOS

core.autocrlf  true   ·   check-attr text/eol  unspecified nos dois
NUL  0 nos dois   ·   o git diffa os dois como TEXTO (+48/-0 e +42/-0)
```

🔴 **Mesmo commit, mesma configuração, nenhum `.gitattributes`, e o `cmp` contra o blob dá vereditos
OPOSTOS.** Eu li o `DIFEREM` do `CLAUDE.md` como alarme antes de notar que o instrumento é o que esta
seção já condena — e o `IDENTICOS` do handoff, que seria o alívio, é que era a anomalia.

**A causa foi falsificada por efeito, em repositório temporário, nas duas direções e com o CR solto
entrando e saindo do mesmo arquivo** — não lida da documentação do git:

| braço | arquivo | índice |
|---|---|---|
| **1** | CRLF puro, índice virgem | **LF** — a regra plana vale aqui |
| **A** | CRLF **+ 1 CR solto**, índice virgem | 🔴 **CRLF, não normalizou** |
| **B** | o CR solto **removido**, re-adicionado | **LF** — voltou a normalizar |
| **C** | o CR solto **de volta**, re-adicionado | 🔴 **CRLF** outra vez |

🔴 **O discriminante é o CR SOLTO no arquivo: com um só, o `core.autocrlf=true` desiste de normalizar
o arquivo inteiro.** O par B/C é o que prova, porque é o **mesmo caminho** trocando de veredito duas
vezes conforme o CR solto sai e volta — não é herança de como ele entrou no índice.

**E é exatamente o caso do handoff**, que tem **4** CR soltos de heredocs antigos: ele é CRLF no índice
**por causa deles**, sem nenhuma história envolvida. O `CLAUDE.md` tem **0**, então normaliza. Nenhum
dos três sinais óbvios distingue os dois — `core.autocrlf`, `check-attr` e "é texto" dizem a mesma
coisa para ambos.

🔴 **Limite declarado:** numa sonda anterior, um blob plantado por `hash-object --no-filters` +
`update-index --cacheinfo` **sobreviveu** a um `git add` posterior sem CR solto nenhum. Não reconciliei
aquele braço com o B, e ele **não** entra como mecanismo — `--cacheinfo` não é rota de trabalho real.
O que está medido é o CR solto, três vezes.

**Consequência prática, e ela não muda a regra, aperta-a:** não existe veredito esperado para `cmp`
contra blob. Para **conteúdo**, normalize as duas pontas sempre — era o que a regra já mandava, e vale
inclusive quando o arquivo é CRLF nas duas pontas. Para **fim de linha**, leia os bytes **do índice e da
árvore**, que é a única rota que mostra a assimetria:

```bash
git show ":$f" | perl -e 'binmode(STDIN); local $/; my $d=<STDIN>; my $cr=()=$d=~/\r/g; my $lf=()=$d=~/\n/g; my $crlf=()=$d=~/\r\n/g; printf("CR=%d LF=%d CRLF=%d CR-solto=%d\n",$cr,$lf,$crlf,$cr-$crlf);'
```

🔴 **E a leitura retroativa é melhor que a que eu ia publicar.** Eu escrevi, antes de medir, que num
arquivo da família do `CLAUDE.md` *"o índice teria os CR soltos em outra forma"* — e a sonda diz o
contrário: **um CR solto já desliga a normalização do arquivo inteiro**, então arquivo com CR solto é
CRLF no índice, ponto. A assimetria entre os dois arquivos deste commit não é sobre o que acontece com
o CR solto; é sobre **ter ou não ter um**.

#### 🔴 E `git show --name-only` num commit de MERGE disse 3 onde o merge trouxe 58

Medido no commit deste próprio sync, `f1c0e7d8`, que tem **dois pais** — `cc035c80` nosso e `5c3bb296`
dele. Cinco instrumentos, **quatro respostas**:

```
git show --name-only --format= HEAD                   3   <- o DEFAULT: diff COMBINADO
git show --name-only --format= -m HEAD             1685   (1682 distintos)
git show --name-only --format= --first-parent HEAD    58
git diff --name-only HEAD^1..HEAD                     58   <- o que o merge trouxe para NOS
git diff --name-only HEAD^2..HEAD                   1627   <- o que a nossa main tem e a dele nao
                                                    58 + 1627 = 1685, e o `-m` RECONCILIA
```

O default do `git show` num merge é o diff **combinado**, que só lista arquivo diferente de **todos**
os pais — então os 55 que vieram idênticos do lado dele **desaparecem**. Os três que sobram são
exatamente os que têm conteúdo dos dois lados (o índice do `hades-tf`) ou só do nosso.

🔴 **Eu quase relatei *"3 arquivos no commit"* como verificação do sync**, e o 3 é **plausível** —
que é a pior forma de errado, porque não convida a conferir. O instrumento para *"o que este merge
trouxe"* é o diff contra o **nosso pai**, nomeado.

🔴 **E a primeira redação deste bloco dizia que "não se conserta com flag" — a medição derrubou isso
antes de o texto ser commitado.** O `--first-parent` conserta, e casa com o `git diff` no **mesmo
58**. Afirmação sobre instrumento se mede, inclusive — e principalmente — quando é a que eu ia
publicar como lição.

**É a mesma família do `rc` depois de um cano**, que este arquivo registra em seis grafias: o sinal
existe, responde outra pergunta, e o número que ele devolve não tem cara de errado.

## Não rode `make parity-rest` na raiz deste fork

> ✅ **Resolvido em 2026-09-17 pelo [#381](https://github.com/kgsaran/trackfw/pull/381) do upstream,
> que fecha a #366.** O `check-tty-detection.sh` passou a rodar o `init` dentro da fixture, e a guarda
> do `check-gates-falsify.sh` deixou a lista fixa de 4 gates: agora cobre todos, classificados, e
> compara conteúdo. **Medido por efeito neste fork**, em dois worktrees de `cd7d492` com o mesmo
> `bin/trackfw`: o script antigo reescreveu `trackfw.yaml` (+19 −23), `CLAUDE.md`, `GEMINI.md`,
> `.claude/settings.json`, `.codex/hooks.json`, `.gemini/settings.json` e criou `vault/`; o do #381
> não tocou em nada. A seção abaixo fica como registro.


🔴 Enquanto a [#366](https://github.com/kgsaran/trackfw/issues/366) do upstream estiver aberta, um gate
do `parity-rest` **reescreve o `trackfw.yaml` real**. O mantenedor isolou por bissecção:
`scripts/check-tty-detection.sh` roda `"$GO_BIN" init --ai-tools gemini` no **cwd**, sem `cd` para a
fixture que ele mesmo cria. Lido na árvore da v8 (2026-09-16): o `init` continua sem `cd`.

Aqui o custo é maior que no upstream: o nosso `trackfw.yaml` tem `req_dir: docs/requisições`,
`roadmap_namespacing: by_agent` e os três agentes. Regenerado, o `validate` passa a olhar o lugar errado
e pode sair verde por não achar nada. Nenhum gate nosso chama o `parity-rest`; o CI roda num runner
descartável. Se precisar rodar local, rode num worktree.

## O contorno do `docs/roadmaps/done/.gitkeep` caiu em 2026-09-23

Ficou de 2026-09-11 a 2026-09-23. O `TestCorpusMeasurement_ReportOnly` (`internal/roadmapdoc`) fazia
`t.Fatalf` quando o `docs/roadmaps/done/` plano não existia — apesar de se declarar "report-only,
never fails" —, e num fork `by_agent` essa pasta não tem conteúdo nosso. Reportado na
[#396](https://github.com/kgsaran/trackfw/issues/396) e corrigido pelo upstream na
[#409](https://github.com/kgsaran/trackfw/pull/409), que entrou aqui no merge de hoje.

Medido nas duas direções antes de remover a pasta, com o mesmo teste:

| | com `docs/roadmaps/done/` | sem a pasta |
|---|---|---|
| antes do #409 (`29381aea`, em worktree separado) | passa | **reprova** — `ReadDir … cannot find the file` |
| depois do #409 | passa | **passa** |

A linha de cima é o que justificava o contorno; a de baixo é o que o aposenta. Sem a segunda, remover
seria fé; sem a primeira, eu não saberia se algum dia fez falta.

## ✅ O 4º aviso do `validate` era VERDADEIRO, e foi FECHADO em 2026-10-16, pouco antes das 17:30

O [#567](https://github.com/kgsaran/trackfw/pull/567) trouxe a regra
`project_foreign_write_windows` (ML-W2 da `REQ-2026-09-03` dele), e ela **acendeu aqui** — o
usuário aplicou a sequência de três comandos pouco antes das 17:30 e o aviso saiu. A medição de antes fica,
porque é ela que explica por que o remédio de **dois** comandos não servia:

```
validate   0 violacoes · 3 avisos  ->  0 violacoes · 4 avisos

project_foreign_write_windows: "C:\dev\ferramentas\trackfw-main" grants write access to
  AUTORIDADE NT\Usuarios autenticados (S-1-5-11) (inherited ACE)
```

🔴 **Não é ruído — é fato desta máquina, conferido pelo `icacls` e não pelo aviso:**

```
C:\dev\ferramentas\trackfw-main
  BUILTIN\Administradores             (I)(OI)(CI)(F)
  AUTORIDADE NT\SISTEMA               (I)(OI)(CI)(F)
  BUILTIN\Usuarios                    (I)(OI)(CI)(RX)
  AUTORIDADE NT\Usuarios autenticados (I)(M)              <- esta pasta
  AUTORIDADE NT\Usuarios autenticados (I)(OI)(CI)(IO)(M)  <- herdada para os filhos
```

O repositório vive **fora do perfil do usuário**, e a ACL herdada de `C:\dev` concede **Modify** a
`S-1-5-11`. Qualquer conta autenticada desta máquina pode escrever nos artefatos de governança.

**E a duplicata no texto do aviso NÃO é defeito de detecção** — foi a minha primeira leitura e está
refutada pelo `icacls`: o aviso nomeia o mesmo principal duas vezes porque **existem dois ACEs**
**distintos**, um para a pasta e um `(IO)` só para os filhos, e o display não imprime as marcas de
herança. O comando de remédio sai com o SID repetido, redundante e idempotente.

🔴 **Eu não apliquei o remédio, e a razão é de alçada, não técnica:** mexer em ACL é mudança de
configuração de segurança da máquina do usuário, e isso não se faz sem a palavra dele. **Quem
rodou foi o usuário**, no terminal dele, depois de ler a medição abaixo.

### 🔴 E o remédio que o próprio aviso imprime TIRARIA a escrita do dono — são TRÊS comandos

O aviso manda `icacls /inheritance:d && icacls /remove:g *S-1-5-11`, dois comandos. **Aqui isso
deixaria o repositório somente-leitura para o usuário que trabalha nele.** Lido com `Get-Acl` e com
o token do processo, sem alterar nada:

```
owner do projeto          LGJINDIE\louri            <- o usuario interativo
ACE explicita para ele    NENHUMA
BUILTIN\Usuarios                     ReadAndExecute   <- nao da escrita
AUTORIDADE NT\Usuarios autenticados  Modify           <- a UNICA que da escrita a ele
Administradores no token  AUSENTE    (conta padrao, nao administrador)
contas locais habilitadas 1  —  louri
```

`Administradores:(F)` **não está no token** e `SISTEMA` não é ele, então **toda a escrita vem do**
`S-1-5-11`. Removido o SID, nenhuma ACE restante concede escrita: git, build e qualquer gravação
param. Os direitos implícitos de owner são `READ_CONTROL` e `WRITE_DAC`, **não** escrita de dados.

🔴 **Declarado: isto é INFERÊNCIA da ACL mais o token, não medição por efeito.** Não executei o
remédio — nem para reproduzir —, porque ACL da máquina do usuário não se mexe sem a palavra dele. O
discriminante é verificável por leitura: depois da remoção nenhuma ACE de escrita casa com o token.

**A sequência que não quebra**, com o `/grant` **antes** do `/remove`:

```powershell
icacls "C:\dev\ferramentas\trackfw-main" /inheritance:d
icacls "C:\dev\ferramentas\trackfw-main" /grant "LGJINDIE\louri:(OI)(CI)(F)"
icacls "C:\dev\ferramentas\trackfw-main" /remove:g *S-1-5-11
```

O owner roda os três **sem elevação**, porque owner tem `WRITE_DAC` implícito — conferido com conta
padrão. Depois, `validate` tem de sair com **3 avisos** e uma gravação qualquer tem de funcionar.

**E a exposição de hoje é quase nula, o que torna "não fazer nada" defensável:** há **uma** conta
local habilitada nesta máquina, então não existe segunda identidade autenticada para se aproveitar
da ACL aberta. O cenário que a regra protege — pasta compartilhada, várias contas — não é este.

Levado ao upstream na [#569](https://github.com/kgsaran/trackfw/issues/569), depois de varrer os
docs do #567 e do #568: a `ADR-2026-10-16` dele separa os casos no **D2.1**, mas **nenhum dos nove
documentos trata do caso "o dono perde a escrita"**, e `/grant` não aparece em nenhum. A regra já
computa `currentUserSID()`, então o dado para avisar já está na mão dela.

### ✅ Aplicado pelo usuário pouco antes das 17:30, e medido depois — por efeito, não por leitura

```
ACL depois (nenhuma herdada — o /inheritance:d as tornou explicitas):
  AUTORIDADE NT\SISTEMA       FullControl
  BUILTIN\Administradores     FullControl
  BUILTIN\Usuarios            ReadAndExecute, Synchronize     <- nao da escrita
  lgjindie\louri              FullControl                     <- o /grant, e a UNICA escrita dele
  Usuarios autenticados       AUSENTE

validate        4 avisos -> 3 avisos   ·  0 mencoes a foreign na saida
escrita na raiz · subdiretorio · arquivo filho   OK
git status rc=0   ·   go build ./... rc=0
```

🔴 **E a ACL de depois CONFIRMA a inferência, sem ninguém ter sido trancado fora:** a única ACE que
concede escrita ao usuário é a `lgjindie\louri FullControl` que o `/grant` criou. Sem esse comando
do meio, as três restantes seriam `SISTEMA`, `Administradores` — que não está no token dele — e
`BUILTIN\Usuarios` com `ReadAndExecute`. **Zero escrita.** O que era inferência por leitura virou
leitura do estado final, que é o mais forte que se consegue sem provocar o lockout.

**A alternativa que o próprio aviso oferece** — mover o projeto para dentro do perfil — custa mais
que o `icacls`, porque arrastaria os outros repositórios de `ferramentas/`. Não foi o caminho.

🔴 **O escopo é só este repositório.** Os outros de `ferramentas/` continuam herdando a ACL aberta
de `C:\dev`; nenhuma regra os olha, e o `/inheritance:d` foi aplicado na pasta do trackfw, não no
pai.

**Limite declarado:** `rc=0` nas duas direções. É **aviso**, não violação, então nenhum gate
reprova por causa dele, aqui ou no CI — e em `ubuntu-latest` a regra é no-op por construção
(`validator_project_foreign_write_other.go`).
## O agregador custa ~470 s nesta máquina, e o custo está decomposto (2026-10-13)

Medido porque o usuário perguntou *"verifica se travou"* depois de desligar o computador no meio de
uma varredura. **Não havia travamento:** refeita sem cano, com relógio, a varredura inteira saiu
`rc=0` em **583 s**, sem nada pendente.

🔴 **O que criou a dúvida foi um `| tail -8` no comando de segundo plano.** O `tail` só escreve
quando o cano fecha, então o arquivo de saída ficou com **0 bytes** enquanto tudo andava bem — saída
que não aparece é indistinguível de trabalho que não anda. Com `> arquivo`, as dez primeiras linhas
estariam prontas. É a mesma família de `cano-mascara-exit-code`, agora apagando o **progresso** em
vez do `rc`. (E a notificação da tarefa que o desligamento matou chegou como
`completed (exit code 0)`, com o arquivo vazio: **interrupção externa também vira zero**.)

**A decomposição, e o denominador fecha:**

```
run-local-gates          470 e 480 s   (duas passadas · 81% da varredura)
  os 16 gates, somados   445 s
  derivacao do agregador  25 s   (20 so nossos derivados de 90 em scripts/)   445 + 25 = 470
validate                  16 s   (duas leituras na varredura; 16,2 e 16,4 s)
go build ./...           4,8 s
gh pr list · git fetch   1,3 s · 1,5 s
```

🔴 **O agregador tem DUAS passadas, de propósito** — 470 e 480 s. Uma só não seria medida, pela
mesma regra que esta seção invoca mais abaixo; a decomposição por gate, essa sim, é de **uma**
passada, e está declarada como tal.

**Por gate, uma passada, em ms:**

| gate | ms | | gate | ms |
|---|---|---|---|---|
| `check-os-predicate-classification` | **105 802** | | `check-roadmap-done-com-ml-pendente` | 19 296 |
| `check-req-done-caducou-falsify` | **99 359** | | `check-vigia-forma` | 17 669 |
| `check-req-done-com-criterio-aberto` | 44 793 | | `measure-os-predicate-sites` | 11 778 |
| `check-upstream-sync-falsify` | 40 934 | | `check-req-marcador-ancorado` | 2 592 |
| `check-req-layout` | 37 722 | | `check-upstream-content` | 2 519 |
| `check-gates-uma-linha-por-comando` | 35 228 | | `check-handoff-cobre-o-ciclo` | 1 934 |
| `check-inherited-req` | 22 007 | | `check-referential-integrity` | 1 731 |
| | | | `check-slug-inventory` · `check-contorno-dos-shims-caducou` | 767 · 715 |

Os dois primeiros são **44% do agregador**.

🔴 **Isto NÃO é declarado como regressão, e a razão é a regra desta casa: uma passada de wall-clock
nesta máquina não é medida.** O único número prévio no registro é o do
`check-req-done-com-criterio-aberto` — **29 a 42 s**, cinco passadas em 2026-10-05 —, e hoje ele deu
**44,8 s**, logo acima da faixa, o que cabe no crescimento do acervo. Para afirmar regressão
faltariam três passadas e a faixa; o que está afirmado aqui é **onde** o tempo está, não que ele
tenha piorado.

**Por que o número vale escrito:** sem ele, a próxima sessão lê dez minutos de silêncio como
travamento — foi exatamente o que aconteceu. E o remédio imediato não é otimizar gate: é **nunca
pôr cano entre o comando e o arquivo** em segundo plano.

## Gate de layout de REQ (`scripts/check-req-layout.sh`)

A `ADR-2026-09-03` D1 decide que **REQ não tem dimensão de estado** — `backlog`/`wip`/`done` são
conceito de roadmap; REQ tem `status` no frontmatter. O layout canônico em `by_agent` é
`req_dir/<agente>/*.md`, **um nível**.

```bash
bash scripts/check-req-layout.sh
```

Lê `req_dir` do `trackfw.yaml` (nunca chumbado), varre **recursivamente**, imprime o denominador e
falha se varrer zero.

🔴 **`docs/req/` fica fora por decisão escrita.** Não é o nosso `req_dir`, e três daqueles arquivos
são **fixture de teste do produto**, lidas por caminho literal nos 3 runtimes — removê-las quebra
`go`, `node` e `python`, medido em 2026-09-05.

> **Atualização de 2026-09-16 (v8).** Node e Python saíram do produto; a fixture continua viva no Go —
> os três nomes aparecem em `internal/validator/validator_test.go`, conferido com `git grep` fora de
> `docs/`. Continua fora pelo mesmo motivo, agora com um runtime a quebrar em vez de três.

O gate existe porque a ADR foi aceita e, cinco dias depois, **7 REQs estavam em pasta de estado** com
o `validate` dizendo `✓ No violations found`. E o custo não era a desarrumação: aquele nível a mais
produziu um **ponto cego de medição** que fez um número publicado sair errado.

## `branch new feat/fix/refactor` exige roadmap em `wip/` desde 2026-10-02

O [#500](https://github.com/kgsaran/trackfw/pull/500) do upstream (que fecha a #494 e a #490) mudou o
conjunto de estados que governa a criação de branch. **`branch new` consulta só `wip/`.** `done/` e
`blocked/` continuam governando branch que **já existe** — `blocked/` pela inferência e pelo vínculo
escrito, `done/` só pelo vínculo escrito ou se a própria branch moveu o roadmap para lá.

Aqui isso **muda o fluxo de criação**, porque o nosso `wip/` vive vazio. Medido por efeito com o
binário, antes e depois do sync, no mesmo slug:

| | antes | depois |
|---|---|---|
| `fix/<slug>` casando com roadmap de `done/` | criava | **`rc=1`, bloqueia** |
| `chore/<slug>` | `rc=0` | `rc=0` |

```
acervo medido em 2026-10-02: wip=0  blocked=1  done=69
(em 2026-10-05:              wip=0  blocked=0  done=79  abandoned=7)

$ trackfw branch new fix/cerca-nao-terminada-mascara-ate-o-fim-do-arquivo --dry-run
[dry-run] would block: branch "fix/…" is a feat/fix/refactor branch but no roadmap is in wip/
  trackfw req new --agent <agent> "title"  # agents: apolo, artemis, claude
  trackfw roadmap new --agent <agent> "title"
```

**O trabalho diário não é afetado**, e o motivo é o tipo: sync, gate e governança vão em `chore/` ou
`docs/`, que não passam pelo gate. O que mudou é o caminho de `feat`/`fix`/`refactor`: **mova o
roadmap para `wip/` antes de criar a branch**, que é a ordem que a cadeia ADR → REQ → ROADMAP sempre
pediu.

🔴 **E isto não é regressão nem perda de capacidade.** As nossas 23 branches `feat`/`fix` mescladas
historicamente casavam por **contenção contra `done/`** — medido em 2026-10-01, 23 de 23 — e hoje
nenhuma delas seria criável. Elas nasceram quando o roadmap delas **estava em `wip/`**, que é
exatamente o que a regra nova exige; o que mudou foi o produto deixar de aceitar o atalho que o
acervo de hoje oferece.

**A nossa medição que entrou nessa decisão** está na #494: 160 branches gated mescladas do upstream,
142 por contenção e 16 só por sobreposição contra `done/`. O mantenedor usou o **limite** que eu
declarei junto — *"o acervo de hoje não é o da época"* — para concluir que aquelas 16 não justificam
afrouxar a criação. Ver [[antes-de-implementar-issue-dele-alinhar-e-fechar-o-ci]] para o resto do
episódio.


### ✅ O `wip/` vazio é o que nos blinda das regras de gate novas — e o derivável é uma linha

A branch `feat/idioma-do-produto-ingles-primeiro` do upstream (21 commits em 08/11/2026, +5568/−298,
red team reprovando três rodadas) reescreve o **leitor de roadmap** (`internal/roadmapdoc/`) e cria
modos de erro novos: cabeçalho de gates duplicado, bloco malformado, **quase-cabeçalho**, máscara não
fechada, `Lapsed` sem caractere visível.

**Medido com o binário DELE (`a413988a`) contra o NOSSO acervo, antes de mesclar:**

```
nosso binario     rc=0 · 3 avisos
binario DELE      rc=0 · 3 avisos
as duas saidas    IDENTICAS, byte a byte
```

🔴 **E isso é ESCOPO, não integridade — ler como "o nosso formato está conforme" seria verde pelo
motivo errado.** O código dele declara: `roadmap_wave0_required` e `roadmap_gate_coverage` valem **só
para `wip/`**; `roadmap_duplicate_label`, para `wip` e `blocked`; só `roadmap_unterminated_fence`
alcança todos os estados.

```
censo medido em 08/11/2026   done 91 · abandoned 7 · wip 0 · blocked 0    total 98
blocos de gates              29 em done/ · 5 em abandoned/ · 0 em wip/
```

**E a regra está viva**, conferido por sonda plantada no `wip/` dele — dispara nomeando as duas
linhas, como **aviso** (`rc=0`), nunca violação.

🔴 **O escopo, e é condição do NOSSO acervo — não palpite sobre o produto dele:** enquanto o nosso
`wip/` estiver vazio, essas regras ficam silenciosas aqui. **No primeiro roadmap
`feat`/`fix`/`refactor` que entrar em `wip/`** — e o `branch new` *exige* isso desde o #500 — elas
passam a valer sobre ele, e os nossos 34 roadmaps com bloco de gates são o formato julgado. Se
aparecer violação, o lugar de olhar é o cabeçalho `**Gates da wave:**` e a cerca de código ao redor.
Quem decide não é esta frase: é o `ls` de uma linha logo abaixo, cruzado com o `validate`.

> #### ✅ CONFIRMADA em 10/11/2026, por sonda — certa no mecanismo, e o ALARME era da minha sonda
>
> A branch mesclou (`#677` às 09:17; a **11.6.0** às 09:52), então a medição que esperava o merge foi
> feita. Com o binário **publicado** 11.6.0 na nossa árvore viva, a saída é **idêntica à nossa, byte
> a byte** — `0 violações · 3 avisos`. 🔴 **E isso continua sendo ESCOPO, não integridade**, porque o
> `wip/` segue vazio: parar aqui seria verde pelo motivo errado, que é o que esta seção já alerta.
>
> **As três sondas, num `wip/` criado para a medição, em worktree descartável.** O `rc` é **1 nas
> três** — roadmap plantado gera violação de caminho de estado —, então o veredito se lê pelas linhas
> que mencionam gate/wave, **nunca** pelo `rc`:
>
> | sonda | o que a regra disse |
> |---|---|
> | o nosso **único** sítio fora do padrão, em `wip/` | **nada** — 0 menções |
> | um bem-formado, em `wip/` | nada — 0 menções |
> | o mesmo, com as cercas **removidas** por `sed` | 🔴 **dispara** |
>
> A terceira é a `roadmap_gate_coverage` (AC7), e a mensagem é **bilíngue** — nomeia as duas grafias:
>
> ````
> ✗ roadmap "…sem-gate.md" (wip) Wave 0 gate block was not found: '**Wave gates:**' or
>   '**Gates da wave:**' is not followed by a ```bash fence before the next heading
>   (AC7, ADR-2026-09-18 decision 4)
> ````
>
> 🔴 **E a sonda explicou por que o nosso sítio cala: o meu censo usava predicado MAIS ESTRITO que o
> da regra.** Eu contei *"a linha seguinte ao cabeçalho é uma cerca `bash`"* e achei **1 em 59**. A
> regra pergunta outra coisa — *"existe cerca antes do próximo heading"* —, e por **esse** predicado:
>
> ```
> cabecalhos de gate                    59 em 34 roadmaps
> em `## Wave 0`                        33      <- os unicos que a roadmap_gate_coverage julga
> SEM cerca antes do proximo heading     0      (Wave 0: 0)
> ```
>
> No nosso sítio o cabeçalho está na **66**, vêm **5 linhas de blockquote**, a cerca abre na **72**, e
> o `## Wave 1` só vem na **76**: a regra está **satisfeita**. O *"1 fora do padrão"* era **artefato
> da minha sonda, não exposição** — e isso está fechado nas duas pontas, por **efeito** (silêncio, 0
> menções) e por **leitura do predicado** em
> `upstream/main:internal/validator/validator_roadmap_gates.go`, que declara `wip/` only para
> `roadmap_wave0_required` e `roadmap_gate_coverage`, **todos os estados** só para
> `roadmap_unterminated_fence`, e ainda isenta de `roadmap_wave0_required` o roadmap anterior ao
> `roadmapWave0Cutoff` (2026-09-18) — que é a quase totalidade do nosso acervo.
>
> **A lição de forma, mais cara que o número:** derivação minha com predicado diferente do da regra
> produz alarme que a regra nunca daria. Mesma família do contador que procurou `divergen|inert` e
> devolveu **0** com o aviso impresso duas linhas acima — **o discriminante é o predicado medido, não
> o que eu suponho que ele seja.**

🔴 **O derivável, para não depender desta seção envelhecer:**

```bash
ls -1 docs/roadmaps/*/wip/*.md 2>/dev/null | wc -l
```

**0 = blindados por escopo. ≥ 1 = as regras alcançam, e o `validate` é quem diz.**

🔴 **E hoje o 0 vem da AUSÊNCIA do diretório, não de pasta vazia** — medido em 10/11/2026:
`find docs/roadmaps -maxdepth 2 -type d` devolve `artemis/done`, `claude/abandoned`,
`claude/backlog` e `claude/done`, e **nenhum `wip/` nem `blocked/`**. O glob acima trata os dois
casos igual, que é o certo para esta pergunta; o que **não** trata é `ls -1d docs/roadmaps/*/wip`,
que sai **2** sem casar nada e **aborta uma cadeia `&&`** — foi o que derrubou a minha primeira
tentativa de sonda. Glob sem `2>/dev/null` numa cadeia é terceiro estado, não zero.

## `req new` e `roadmap new` exigem `--agent` aqui — são três namespaces

Desde o merge da [#330](https://github.com/kgsaran/trackfw/pull/330) do upstream (2026-09-12), em
projeto `by_agent` com **dois ou mais** agentes o comando **falha nomeando as opções** em vez de
escolher `agents[0]` em silêncio. O nosso `trackfw.yaml` declara `[apolo, artemis, claude]`, então
isto vale para todo uso diário:

```
trackfw req new "titulo"                  rc=1
  Error: by_agent project has multiple agent namespaces (apolo, artemis, claude): use --agent

trackfw req new "titulo" --agent claude   rc=0
  created docs/requisições/claude/REQ-2026-09-12-titulo.md
```

**Não é regressão — é a correção da nossa [#320](https://github.com/kgsaran/trackfw/issues/320).** O
comportamento antigo escrevia em `apolo/` sem avisar, que é exatamente o defeito que relatamos. A
flag passou a existir em `req new` **e** `roadmap new` nos três runtimes, e o `roadmap new --req`
agora **herda o agente da REQ** em vez de ignorá-lo.

Medido por efeito em projeto temporário com os mesmos três agentes, antes de mesclar.

## ✅ A SÉTIMA janela de macOS abriu E FECHOU em 17/11/2026, entre 11:58 e 18:13 — a escassez é DA NOSSA CONTA, e a derivação é o que fica

### 🔴 O vermelho de macOS NÃO se relata como pendência — ordem do usuário, 12/12/2026

**Em ambiente Windows, a janela aberta de macOS não entra em relatório como coisa a fazer.** O
usuário decidiu isto depois de a seção aparecer como pendência em leituras repetidas, e o registro
deste arquivo é a favor dele: **não há ação nossa**.

```
o braco vive no quality.yml, que e arquivo do UPSTREAM — e nao se edita aqui
a escassez e de CONTA, nao do pool  (a conta dele recebe runner nos MESMOS minutos)
a alavanca e um ticket ao suporte do GitHub, que e do usuario para enviar
```

Relatar a cada passada é **ruído permanente**, que é exatamente o defeito que levamos ao upstream na
[#530](https://github.com/kgsaran/trackfw/issues/530) — aviso que sempre acende deixa de ser lido.

🔴 **O que NÃO muda, e é o que impede a regra de virar "ignore CI vermelho":**

| | |
|---|---|
| critério 5 de merge | continua usando o par **por nome**, contra o último run da `main` |
| `censo-macos.sh` | continua sendo o instrumento, e se roda **antes** de mesclar |
| esta seção e as abaixo | **ficam** — o que sai é o *relato*, nunca a medição |
| vermelho de **outro nome** | 🔴 **relata-se, sempre** — não é esta condição, e não se mescla |

**A linha que decide é a assinatura**, não a palavra "macOS": `cancelled` com `runner` vazio em
901–903 s, com o braço de `ubuntu-latest` da mesma matriz verde ao lado. Fora dela, é outro
mecanismo — e aí volta a ser pendência.

🔴 **Quem abriu e quem fechou esta seção foi o critério derivável escrito no fim dela, não alguém
relendo o texto** — nas duas direções, no mesmo dia: o `censo-macos.sh` nomeou um run mais novo que o
`047f6a67` (abriu), e depois nomeou um verde mais novo que o último abandono (fechou).

```
17/11 11:58  push 8baf8d32  macos cancelled  901s  runner VAZIO       gate failure
17/11 16:15  push b4e30fbd  macos cancelled  902s  runner VAZIO       gate failure
17/11 17:22  push c027fe2a  macos cancelled  902s  runner VAZIO       gate failure
17/11 18:13  push 1ef6c309  macos SUCCESS     28s  runner=1000017337  <- O POOL VOLTOU
             ubuntu-latest  success em 21 e 22 s, COM runner, nos tres    <- o controle
censo (N=8)  VERDE 1 · ABANDONADO 3 · DISPENSADO 4 · INDETERMINADO 0      soma 8 de 8
```

**Assinatura idêntica à de todas as janelas anteriores:** 901–902 s, `runner` vazio, braço de Ubuntu
verde ao lado em ~21 s — logo **não é o conteúdo do job**. Os três abandonos são de `push` na `main`,
que é o evento sem dispensa; a janela durou **6 h 15 min**.

🔴 **E esta é a PRIMEIRA janela em que a volta do pool foi medida com runner e número** — `success` em
**28 s** com `runner=1000017337`. Nos fechamentos de 03/11 e 06/11 a recuperação **não** foi
observada, porque havia 39 min e 2 h 56 min sem nenhuma corrida no vão. Aqui o vão é de **51 min**
(17:22 → 18:13), então a transição continua **dentro** dele — o que está medido é
`3 abandonados → 1 verde com runner`, não o instante em que o pool voltou.

### 🔴 A enumeração que o #340 publicou dizia `17/11 (2)` e eram TRÊS — o censo tem ponto cego de ~15 min depois de qualquer push

**A enumeração, datada:** 19/10 (1 abandono), 03/11 (10), 04/11 (1), 06/11 (4), 09–11/11 (10) e
**17/11 (3)**.

O `(2)` não foi descuido: **o abandono leva ~900 s para se manifestar**. Eu rodei o censo às 17:24,
dois minutos depois do push das 17:22, e aquele run só concluiria por volta das 17:37 — então o
terceiro abandono **ainda não existia** para o instrumento.

```
17:22  push c027fe2a disparado
17:24  censo rodado   ->  "ultimo abandono: 16:15"   <- verdade naquele instante
17:37  o run conclui  ->  cancelled 902s
18:13  publico "17/11 (2)" no #340                   <- ja eram 3
```

🔴 **É propriedade do instrumento, não erro de leitura**, e é a terceira grafia de *"zero com sonda
errada é cegueira"* registrada aqui — agora na variante **o evento ainda não aconteceu**. As outras
duas foram a sonda com predicado mais estrito que o da regra, e o `grep -oE` com `\t` que não é
tabulação.

**A consequência prática: não meça o censo logo depois de mesclar.** Espere o run do `push` concluir,
ou leia o estado dele (`status != completed` quer dizer que o veredito ainda não existe).

🔴 **E a frase que o #340 publicou — *"a `main` está vermelha no `quality.yml`"* — apodreceu em uma
hora**, porque o run das 18:13 saiu verde. Estado de CI em presente é da mesma família do `hoje` e da
versão chumbada; o que vale é derivar:

```bash
gh api "repos/lourivalgarciajunior/trackfw/actions/runs?branch=main&per_page=60" --jq '.workflow_runs[]|"\(.path)\t\(.id)\t\(.conclusion)"' | sort -u -t$'\t' -k1,1
```

**O que NÃO envelheceu, e é o que importa para mesclar:** quando o par de macOS estiver vermelho na
`main`, os dois nomes entram no conjunto conhecido do próximo PR — e **isso não afrouxa nada**, porque
a comparação continua por nome e vermelho de outro nome não se mescla. **Os PRs de docs não são
afetados** pela dispensa do #669: nos runs de `pull_request` de diff inerte o shim sai `skipped`, e os
#338, #339 e #340 fecharam com os 25 checks verdes no mesmo dia em que o `push` abandonava.

🔴 **O censo RECUSOU declarar resolução** pelos 2 runs limpos posteriores, citando o precedente de 1
abandono em 76 braços — e é esse desenho, não o número, que faz dele instrumento.

### O registro do fechamento da sexta janela, que continua verdadeiro e datado

> **Fechada, e o número não se escreve: ele se deriva.** Medido em 14/11/2026 pelo
> `scripts/censo-macos.sh`, com o episódio inteiro dentro de um conjunto de 28 runs:
>
> ```
> primeiro abandono   09/11 12:11  push f369c551
> ultimo abandono     11/11 12:57  push 047f6a67      <- a janela fechou AQUI
> abandonos no vao    10           ·  duracao 2 dias e 46 min
> o run anterior ao episodio   08/11 18:34  DISPENSADO  (limpo)
> desde o ultimo      7 run(s) — 5 VERDE + 2 DISPENSADO, ZERO abandono
> ```
>
> 🔴 **E os 7 runs limpos NÃO provam resolução — a ressalva é a mesma que salvou a leitura de
> 08/11 e continua valendo:** o precedente medido é de **1 abandono em 76 braços ao longo de 15
> dias**, e naquele dia *"12 braços consecutivos verdes"* foi indistinguível do vão entre janelas —
> o vão **era** vão, e a condição reabriu no dia seguinte. *"Fechou"* aqui quer dizer **sem abandono
> desde então**, e nada mais.
>
> **A sexta janela, e a enumeração é datada:** 19/10 (1 abandono), 03/11 (10), 04/11 (1), 06/11 (4)
> e **09–11/11 (10)**. 🔴 **A quinta e a sexta são o MESMO episódio contado duas vezes nesta seção
> até hoje:** o cabeçalho dizia *"QUINTA janela"* e datava 09/11, mas a medição de 14/11 mostra que
> ele seguiu por 10/11 (2) e 11/11 (1), com verdes no meio. Não é janela nova — é a mesma, mais
> longa do que o cabeçalho afirmava.
>
> **Reabrir continua derivável, não uma data:** rode o censo e leia a linha do último abandono. Se
> ela nomear um run **mais novo** que `047f6a67`, a condição voltou e o cabeçalho ganha a data do
> dia.

### O registro da reabertura de 09/11, que é onde a causa foi falsificada

> **Estado, para quem varre cabeçalhos: há condição ABERTA aqui.** Derivada pelo
> `scripts/censo-macos.sh` em **09/11/2026 às 15:26 local** — e 🔴 **não é uma janela contígua: é
> oscilação, com um VERDE no meio**, o que esta seção nunca havia registrado:
>
> ```
> 12:11 local   push          f369c551   ABANDONADO (visivel)     merge do #323
> 12:39 local   pull_request  2c3ec2b3   ABANDONADO (visivel)     PR #324
> 14:17 local   push          a93afc39   ABANDONADO (visivel)     merge do #324
> 14:37 local   pull_request  b41ffa13   DISPENSADO (#669)        PR #325, so .md
> 14:57 local   push          95ac94b6   VERDE  🔴 gate AUSENTE   merge do #325
> 15:08 local   pull_request  4fb76256   🔴 ABANDONADO (INVISIVEL) PR #326
>
> censo de 10 runs:  VERDE 3 · ABANDONADO 4 · DISPENSADO 3 · INDETERMINADO 0   (3+4+3+0=10)
> ```
>
> 🔴 **Eu havia publicado "três abandonos" às 14:33, e são QUATRO** — o quarto é o do #326, que o laço
> antigo **não via**. Foi o censo novo que o achou, e é por isso que o laço foi trocado.
>
> 🔴 **E o VERDE das 14:57 vem com anomalia nomeada:** os dois braços `success` e o
> `shim-byte-identity-gate` **ausente** dos dois endpoints, com o run saindo `failure`. Algo falhou
> ali que nenhum dos dois endpoints mostra. Fica declarado em vez de escondido.
>
> **No run do #324, os três jobs do par, que é a forma da cascata:**
>
> ```
> shim-byte-identity (macos-latest)   cancelled   902 s   runner=VAZIO
> shim-byte-identity (ubuntu-latest)  success      20 s   runner atribuido   <- o controle
> shim-byte-identity-gate             failure       2 s   SHIM_RESULT: abandoned
> ```
>
> O braço de Ubuntu verde em 20 s, com runner, é o que prova que **não é o conteúdo do job**. E o
> `SHIM_RESULT: abandoned` é o valor fora dos quatro documentados de `needs.*.result`: o gate exige
> evidência positiva (`!= success`) e reprova fechado — o irmão dele, que testa **lista de valores
> ruins**, sairia **verde sobre nada verificado**.
>
> 🔴 **Consequência prática: a `main` está vermelha por isto**, então o conjunto conhecido do próximo
> PR já contém os dois nomes, e o critério 5 da autorização de merge alcança. **Isso não afrouxa
> nada** — a comparação continua sendo **por nome**, e vermelho de outro nome não se mescla.
>
> 🔴 **E a reabertura falsificou a leitura que esta seção publicava um dia antes.** Em 08/11 ela
> dizia *"12 braços consecutivos verdes, zero abandonos"* — e dizia, **ao lado do número**, que 12
> verdes **não provam resolução**, porque dois dias de verde é indistinguível do vão entre janelas,
> com precedente medido de **1 abandono em 76 braços** em quinze dias. **O vão era vão.** A ressalva
> escrita junto é o que salvou a leitura; o número, sozinho, teria mentido por um dia.
>
> **E o critério derivável disparou por si**, que é a única forma de saber que um critério serve: o
> laço abaixo devolveu `VAZIO` com `cancelled` em 902 s, e foi isso — não alguém notando — que trouxe
> o cabeçalho de volta ao presente.
>
> 🔴 **E o cabeçalho desta seção estava no PRESENTE até 08/11/2026** — *"abandona na fila"*, com 🔴 —,
> então **toda varredura de "o que está em aberto" a devolvia como pendência**, enquanto o ✅ de
> fechamento morava dentro, invisível a uma leitura de cabeçalhos. O usuário cobrou isso depois de a
> seção aparecer como tópico aberto em análises repetidas, e **eu havia escrito que ela "não precisa
> de emenda"** — estava errado: o conteúdo estava certo e a **forma** mentia.
>
> **É a mesma regra que este arquivo já publica duas vezes**, aplicada agora ao cabeçalho e não só ao
> corpo: *"Datado e no passado não envelhece. Presente envelhece."* E é a mesma família do ruído
> permanente da [#530](https://github.com/kgsaran/trackfw/issues/530) — aviso que sempre acende deixa
> de ser lido. 🔴 **Cabeçalho de seção fechada vai para o passado e leva ✅; 🔴 fica para o que está
> vivo.**
>
> **Reabrir é derivável, não uma data:** `VAZIO` com `cancelled` em 902–903 s no laço abaixo abre
> janela nova, e aí o cabeçalho volta ao presente com a data do dia.
>
> ✅ **E ele voltou, em 09/11, dando a volta completa em 24 h: presente (🔴, até 08/11) → passado
> (✅, 08/11) → presente (🔴, 09/11).** Isso é o teste da regra, não um vai-e-vem: nos três estados o
> cabeçalho disse o que era verdade naquele dia, e a transição de volta foi **disparada pela
> derivação**, não por alguém reler a seção. Uma regra de forma que só se exercita numa direção não
> está provada — esta está nas duas.

> ✅ **A janela FECHOU em 2026-11-06, entre 15:17 e 18:13 (local), e o critério de morte desta seção
> é que disparou — não alguém notando.** A seção **fica**, porque o que ela carrega de durável é a
> **falsificação da causa** (escopo de conta, não pool do GitHub) e a derivação; o que expirou é o
> "vigente". Medido, com o laço que está escrito mais abaixo:
>
> ```
> 15:17 local   cancelled  903 s  runner VAZIO    <- o 4o e ultimo abandono da janela
> 18:13 local   success     27 s  runner=ok       <- O POOL VOLTOU (push do merge do #315)
> 18:34 local   success     25 s  runner=ok       <- o #316
> ```
>
> **A janela:** início 11:25, fim 15:17 — **4 abandonos, 0 recuperações, vão de 3 h 52 min**.
> 🔴 **A recuperação em si NÃO foi observada**, e isso fica declarado: há **2 h 56 min** entre o
> último abandono e a primeira verde, sem nenhuma corrida disparada. O medido é
> `4 abandonados → 1 verde`, com a transição dentro daquele vão — exatamente a mesma forma do
> fechamento de 03/11, cuja lacuna foi de 39 min.
>
> 🔴 **A recorrência é a razão de a seção não ser apagada**, e a enumeração é datada: 19/10 (1
> abandono), 03/11 (10), 04/11 (1), 06/11 (4) e **09/11 (4 até 15:26, com um verde no meio)**. A condição volta; o
> que não volta é o custo de redescobrir a causa e a derivação. **Apagar a seção em 04/11, quando a
> janela daquele dia fechou, custou remedir tudo do zero quatro dias depois** — e é por isso que ela
> fica, mudando só o tempo verbal do cabeçalho.

A quarta janela foi de **2026-11-06 11:25 a 15:17** (local). O braço de macOS fica na
fila sem receber máquina e é abandonado em **902–903 s**; o `shim-byte-identity-gate` cascateia e o PR
sai vermelho sem relação nenhuma com o conteúdo.

```
shim-byte-identity (macos-latest)   cancelled   903 s   runner_name VAZIO
shim-byte-identity-gate             failure       3 s   RESULT: abandoned
shim-byte-identity (ubuntu-latest)  success      26 s   runner atribuido
```

🔴 **Os 902–903 s NÃO são prazo nosso**, e isso foi conferido antes de culpar a fila: o
`shim-byte-identity` não tem `timeout-minutes` — o `quality.yml` tem só dois, nos jobs do
`windows-full-suites` e do `parity-falsify-shard` —, logo o teto vem de fora.

### 🔴 A conclusão anterior, publicada na [#664](https://github.com/kgsaran/trackfw/discussions/664), está FALSIFICADA

Entre 03/11 e 05/11 este arquivo e aquela Discussion afirmaram *"escassez de capacidade de macOS do
GitHub, não declarada na página de status"*. **É falso na forma global.** Medido em 2026-11-06, nos
**mesmos minutos**:

```
NOSSO   18:17:19Z -> 18:32:22Z   abandonado, runner VAZIO, 903 s
DELE    18:22:24Z               success em 48 s, runner atribuido   <- DENTRO da nossa janela
```

E não foi uma corrida: os **seis** braços de macOS do `kgsaran/trackfw` daquele dia saíram verdes, de
48 a 59 s, enquanto os **quatro** nossos foram abandonados. Os dois repositórios são **públicos** e
rodam o mesmo `quality.yml` com o mesmo rótulo `macos-latest`.

🔴 **O escopo é de CONTA, e isso muda a alavanca:** esperar deixou de ser a ação correta, porque o
pool está entregando para outra conta no mesmo instante. A nossa é plano **free**
(`gh api user --jq .plan.name`). **Limite declarado:** o que está provado é que a conta **dele** não
compartilha a escassez — não qual atributo da nossa a causa. Nenhuma outra conta nossa foi medida.

### O censo, com denominador e com o limite do instrumento

99 braços entre 17/10 e 06/11/2026, derivados dos 100 últimos runs do `quality.yml`:

```
success    84      26 s a 74 s
cancelled  15     902 s a 903 s      <- bimodal, nada no meio
por dia    19/10 -> 1 · 03/11 -> 10 · 04/11 -> 1 · 06/11 -> 3
17/10 a 02/11     1 em 76            <- antes da primeira janela longa
```

🔴 **Dois limites do instrumento, declarados:** a API de jobs devolve **só a última tentativa** de
cada run, então re-execuções anteriores não entram — a tentativa 1 do #314, abandonada às 11:25, está
fora do censo e **soma ao total do dia**; e uma chamada devolveu `502`, logo um run pode ter sido
perdido. O que o censo afirma é a **forma** (bimodal, por janelas), não o total exato.

### O critério de morte — DERIVÁVEL, nunca escrito aqui

A condição morre no **primeiro braço de `macos-latest` que receber runner e sair verde**. O número
não se escreve nesta seção: ele se deriva, pela mesma razão que o `npm i -g trackfw@<versão>` da
tripla não leva número chumbado.

```bash
bash scripts/censo-macos.sh 12
```

O censo classifica cada run em **VERDE · ABANDONADO · DISPENSADO · INDETERMINADO**, imprime o
denominador e **falha se os baldes não somarem**.

🔴 **O veredito binário `ABANDONADO 0 = fechou` que esta seção publicava era FUNÇÃO DO `N` que quem
chama escolhe — medido em 14/11/2026, no MESMO acervo:**

```
N=7    VERDE 5 · ABANDONADO 0    ->  "FECHADA"
N=8    VERDE 5 · ABANDONADO 1    ->  "ABERTA"
N=14   VERDE 8 · ABANDONADO 3    ->  "ABERTA"
```

Um abandono velho continua dentro da janela até **rolar para fora dela**, então o mesmo acervo dava
vereditos opostos conforme o número digitado. Quem decide passou a ser **derivado e independente do
`N`**: o **abandono mais recente** e quantos runs limpos vieram depois dele.

```
ultimo abandono: 11/11 12:57 push 047f6a67
  3 abandono(s) no conjunto · 7 run(s) mais novos que ele, 0 com abandono
a janela FECHOU naquele run — nenhum abandono depois dele.
```

Com `ABANDONADO 0` ele agora **não afirma fechamento**: diz que o conjunto pode ser curto demais para
alcançar o último abandono, e manda aumentar o `N` até a linha trocar.

✅ **O terceiro braço FOI exercitado em 26/11/2026, e pelo acervo real** — este parágrafo o declarava não
exercitado, porque até então o `N` sempre ancorava num verde. No run do nosso #359 o mais novo passou a ser
um abandono, e o censo imprimiu, sem ninguém o reler:

```
ultimo abandono   26/11 13:21  pull_request bd264783 · 0 run(s) mais novos que ele
🔴 o run MAIS NOVO do conjunto e um abandono: a janela esta ABERTA.
```

🔴 **Limite que cai por USO vale mais que limite fechado por sonda plantada**, porque a fixture é o acervo de
verdade. Os três braços estão medidos; o que não se exercitou ainda é conjunto **vazio** (`N` menor que 1).

#### 🔴 E o veredito do censo depende de ALGUÉM TER RE-EXECUTADO um run — medido em 02/12/2026, pelo meu próprio re-run

O parágrafo acima tirou o veredito da dependência do `N`. **Ele continua dependendo de outra coisa que
não está no acervo: de a tentativa 1 de cada run ainda ser a corrente.** Medido no mesmo conjunto, no
mesmo minuto, com o único fato entre as duas leituras sendo um `gh run rerun` meu:

```
antes    VERDE 3 · ABANDONADO 4    ultimo abandono  01/12 19:57  push cb11e0cb
         🔴 o run MAIS NOVO do conjunto e um abandono: a janela esta ABERTA.
depois   VERDE 4 · ABANDONADO 3    ultimo abandono  30/11 16:38  push 81779628
         a janela FECHOU naquele run — 6 run(s) mais novos, 0 com abandono
```

🔴 **O que o re-run mudou NÃO foi a verdade sobre o pool — foi a DATA do fechamento e a contagem de
runs limpos.** As duas pontas, no mesmo head `cb11e0cb`, com código byte a byte idêntico:

```
attempt 1   01/12 22:57:55Z -> 23:12:57Z   cancelled   runner=[]              = 902 s
attempt 2   02/12 12:03:38Z -> 12:04:05Z   success     runner=[1000019129]    =  27 s
            o braco de ubuntu-latest NAO foi refeito: success da attempt 1
```

O pool **voltou de verdade** — 27 s com runner é a segunda recuperação medida com número neste acervo
(a primeira, 28 s e `runner=1000017337`, em 17/11 18:13). **E é isso que limita o dano:** um re-run só
vira a classificação se a tentativa 2 **conseguir máquina**; com o pool ainda escasso, ela abandonaria
também e o run continuaria `failure`. O instrumento não passa a mentir sobre a escassez.

🔴 **O que ele passa a afirmar errado é o histórico, e em dois números:** o fechamento é datado em
**30/11 16:38**, quando a janela seguia aberta por mais **27 h** — e o `6 run(s) mais novos, 0 com
abandono` **inclui o run das 19:57, que abandonou**. A ressalva que o próprio censo imprime ao lado
(*"6 run(s) limpos NÃO provam resolução"*) passa a ser calculada sobre um denominador **inflado**,
logo ela tempera menos do que parece.

**Segunda ocorrência da mutação neste acervo, e mais funda que a primeira:** em 13/11 um re-run meu
tirou um **job perdido** do censo — mudou uma contagem. Esta mudou a **classificação da janela**, que é
o veredito que o critério de morte publica.

🔴 **A regra prática, e ela é de ORDEM:** leia o censo **antes** de re-executar qualquer run, nunca
depois. Quem relê o acervo mais tarde encontra 3 abandonos e a janela fechada, e **a diferença é quem
re-executou** — a tentativa 1 continua legível por `actions/runs/<id>/attempts/1`, que é de onde os
902 s acima foram relidos, e é a única rota depois que a listagem padrão rolou.

**Por que não virou guarda no script**, e isso é escopo, não preguiça: o censo lê `check-suites` do run
**corrente**, e descobrir que houve tentativa anterior custa uma chamada por run — o `run_attempt` vem
na listagem, mas `attempt > 1` não diz **o que** a anterior concluiu. Hoje o acervo tem **uma**
ocorrência que moveu veredito; um gate nasceria descrevendo um caso. Se o sintoma voltar **por esta
causa**, aí há caso para instrumento.

##### ✅ E o dano foi CONFIRMADO POR CONSEQUÊNCIA em 7 h: a janela não havia fechado, e o push seguinte provou

O bloco acima diz que o re-run datou o fechamento em **30/11 16:38** com a janela aberta. **Não era
inferência — o run seguinte abandonou**, no primeiro push depois daquela leitura:

```
02/12 16:06  push  c3a74843  (o merge do PR #372)
  shim-byte-identity (macos-latest)   cancelled   runner=[]              19:06:34Z->19:21:36Z = 902 s
  shim-byte-identity (ubuntu-latest)  success     runner=[1000019177]                    28 s  <- controle
  shim-byte-identity-gate             failure     runner atribuido                        5 s

censo, no mesmo minuto    VERDE 4 · ABANDONADO 3 · DISPENSADO 5 · INDETERMINADO 0   (4+3+5=12)
  ultimo abandono  02/12 16:06 c3a74843 · 0 run(s) mais novos
  🔴 o run MAIS NOVO do conjunto e um abandono: a janela esta ABERTA.
```

🔴 **E a corrupção está agora VISÍVEL numa leitura que decide:** na lista do censo, o run de
**01/12 19:57 (`cb11e0cb`) aparece como `VERDE`** — e a tentativa 1 dele abandonou em 902 s. Quem ler a
janela por aquela linha vê um verde que não houve.

**Então o fechamento que a leitura das 12h afirmava errou por dois dias**, e o que o provou não foi
releitura nem sonda: foi o acervo andando. É a mesma forma do fechamento de 08/11, que esta seção
registra como *"o vão era vão"* — com a diferença de que ali o engano veio do **tempo curto** e aqui
veio de **mim**, por ter re-executado antes de ler.

🔴 **Isto NÃO é a segunda ocorrência que o parágrafo acima pede para abrir caso de gate.** É a mesma
ocorrência, medida pela consequência — e o que ela acrescenta é que o custo não é hipotético: a leitura
errada sobreviveu **7 h** e teria sobrevivido indefinidamente se o push seguinte tivesse saído verde.

##### ✅ O verde de 02/12 fechou com `attempt=1`, e o episódio atrás dele era o MAIOR do registro — 🔴 mas ele NÃO acabou ali: reabriu em 03/12

> 🔴 **O cabeçalho deste bloco dizia *"o episódio que ele encerra"*, e a palavra `encerra` apodreceu em
> 18 h** — o push do dia seguinte abandonou. O que está medido e não envelhece é o `attempt` daquele
> verde e o tamanho do episódio atrás dele; **o fim do episódio não estava medido, e o texto o
> afirmava**. A reabertura está no bloco *"O MESMO commit abandonou nas DUAS tentativas"*, abaixo.

O abandono de 02/12 16:06 era o último **até 03/12**. O push que veio depois dele saiu verde **sem
re-execução nenhuma**, e é essa palavra que faz deste fechamento outra coisa que o da leitura das 12h:

```
02/12 16:53  push  14b159ba  (o merge do PR #373)   run 46957202867   attempt=1
  shim-byte-identity (macos-latest)   success   runner=[1000019241]   20:04:14Z->20:04:56Z = 42 s
  shim-byte-identity (ubuntu-latest)  success   runner=[1000019233]                        24 s
  shim-byte-identity-gate             success   runner atribuido                            4 s

censo em 03/12 09:52   VERDE 4 · ABANDONADO 2 · DISPENSADO 6 · INDETERMINADO 0   (4+2+6=12)
  ultimo abandono  02/12 16:06 c3a74843 · 2 run(s) mais novos, 0 com abandono
  a janela FECHOU naquele run — nenhum abandono depois dele.
```

🔴 **A diferença entre os dois fechamentos é o `attempt`, e é toda a diferença.** O de 12h veio de uma
tentativa **2** minha e datou o fechamento **dois dias** antes do real; este é `attempt=1`, do push que
seguiu o abandono, com o pool entregando máquina em **42 s** por conta própria. **O primeiro é artefato
de leitura; o segundo é o acervo.**

**Terceira recuperação medida com runner e número** neste acervo — 28 s em 17/11 18:13
(`runner=1000017337`), 27 s na minha tentativa 2 de 02/12, 42 s agora. **Com essas três**, a faixa de
recuperação era de **24 a 42 s**; a de abandono, 901–903 s. 🔴 **Nada no meio, nas três ocasiões** — é
a mesma bimodalidade que o censo de 06/11 registrou em 99 braços.

> 🔴 **O `24 a 42 s` era o MÁXIMO de três pontos, e a quarta recuperação o alargou para 67 s** — em
> 03/12 17:04, no bloco *"O pool voltou em 67 s"*, abaixo. A frase original dizia *"a faixa **é** de
> 24 a 42 s"*, em presente, sobre três observações: **a bimodalidade sobreviveu, o limite superior
> não.** Daí o `Com essas três` acrescentado acima.
>
> 🔴 **E o `67 s` era o máximo de QUATRO — o teto medido hoje é 72 s**, porque a lista de pontos era
> escrita à mão e faltavam três. O conjunto se **deriva**, e a derivação está no bloco *"A faixa de
> recuperação se DERIVA"*, no fim desta seção. **Não acrescente ponto a esta lista: derive-a.**

**E a ordem registrada acima foi aplicada na primeira oportunidade, sem precisar do remédio:** o censo
foi lido **antes** de qualquer re-execução, e não houve nenhuma — o run saiu verde sozinho. A regra não
custou nada no caso em que não era necessária, que é o teste mais honesto dela.

🔴 **E o censo largo derruba o enquadramento de "janela" para este episódio.** Com `N=60` — 60 runs,
de 19/11 11:41 a 02/12 16:53, baldes reconciliando (24 + 15 + 21 + 0 = 60):

```
15 abandono(s), em SETE dias distintos ao longo de 13 dias, com verdes no meio:
  19/11  14:04  15:45                      (2)
  23/11  12:15  13:27  19:03               (3)
  25/11  09:48  14:38  15:12               (3)
  26/11  13:21  14:40                      (2)
  27/11  13:08                             (1)
  30/11  12:02  14:39  16:38               (3)
  02/12  16:06                             (1)   <- o ultimo
```

**É o maior episódio do registro, nos dois eixos.** O anterior era 09–11/11 — *"10 abandonos, 2 dias
e 46 min"* —, e este tem **15 em 13 dias**. 🔴 **E ele NÃO é contíguo**, então a palavra *janela* mente
aqui: não há vão a medir entre início e fim, há **sete rajadas** separadas por verdes. A enumeração de
episódios que esta seção publica (*19/10 (1), 03/11 (10), 04/11 (1), 06/11 (4), 09–11/11 (10), 17/11
(3)*) está **datada e incompleta** — ela para em 17/11, e desde então houve 15.

> 🔴 **O `15` e o `13 dias` deste bloco são de 02/12 e já caducaram — e a correção fica como MARCA,
> não como reescrita**, porque é o bloco inteiro que explica por que *janela* é a palavra errada aqui.
> Derivado em 04/12/2026, com `N=60`: **20 abandonos em NOVE dias distintos**, de 19/11 a 04/12, agora
> com `03/12 (3)` e `04/12 (2)` ao fim da lista acima. 🔴 **E o `N=60` não alcança mais o começo:** ele
> passou a começar em 20/11 19:26, então os **2** de 19/11 estão fora dele — ver o bloco *"O 20º
> abandono, e a JANELA DO CENSO rolou"*, abaixo. Contagem lida de qualquer `N` é **piso**.

🔴 **Por isso 2 runs limpos aqui valem MENOS que em qualquer leitura anterior desta seção, e o censo
está certo em recusar:** *"'Fechou' aqui quer dizer 'sem abandono desde então', e nada mais."* Contra
13 dias de intermitência, dois verdes é ruído — e o precedente que a própria mensagem cita (1 abandono
em 76 braços ao longo de 15 dias) é justamente o caso em que verde prolongado não provou nada.

**Reabrir continua derivável**, pelo mesmo laço: abandono mais novo que `c3a74843` reabre. 🔴 **O que
NÃO se escreve aqui é "a condição acabou"** — o que está medido é o `attempt` do último verde e o
tamanho do episódio atrás dele.

🔴 **E eu escrevi este bloco antes do censo largo chegar, com o título *"a janela FECHOU DE
VERDADE"*.** O `N=12` mostrava 2 abandonos e sugeria episódio curto; o `N=60` mostrou 15. **Mesma
dependência do `N` que a seção acima documenta** — ela não afeta o veredito, que é derivado, mas afeta
**tudo o que eu concluo sobre o tamanho do episódio**. Conclusão sobre episódio exige `N` largo;
veredito, não.

##### 🔴 E o INDETERMINADO do censo foi exercitado pelo acervo real, 23 min antes

Entre o push e a conclusão do run, o censo caiu no quarto balde — que estava em **0** em todas as
leituras desta semana:

```
02/12 16:06  push  c3a74843  run=EM CURSO  INDETERMINADO: macos=EM CURSO
                                           🔴 ANOMALIA: gate AUSENTE
denominador 12 · VERDE 4 · ABANDONADO 2 · DISPENSADO 5 · INDETERMINADO 1   (4+2+5+1=12)
```

**A reconciliação fecha com o run em curso**, que é o que faz dele balde e não buraco. 🔴 **E o
`gate AUSENTE` ali NÃO é a anomalia de 09/11:** o `shim-byte-identity-gate` depende do par por `needs`
e ainda não havia nascido. Mesma saída de texto, causa outra — o discriminante é o `EM CURSO` ao lado.

🔴 **E a derivação sobreviveu à janela ANDAR, no mesmo dia:** entre aquela leitura e a seguinte,
`ABANDONADO` caiu de **3 para 2** porque um abandono velho **rolou para fora** da janela de 12 quando o
run novo entrou — e o veredito **não mudou**, porque ele é derivado do último abandono, não dos baldes.
É a propriedade medida em 14/11 funcionando sem ninguém a invocar.

##### ✅ O MESMO commit abandonou nas DUAS tentativas — a ressalva de 02/12 fechou, e com ela o limite do dano ao censo

A reabertura foi **derivada, não notada**: o laço que esta seção publica (*"abandono mais novo que
`c3a74843` reabre"*) disparou no primeiro push seguinte, que é o do merge do nosso #374 — o PR que
publicou o fechamento. Medido no run `47121097629`, head `cb240185`, nas duas tentativas:

```
attempt 1   shim-byte-identity (macos-latest)   cancelled  runner=VAZIO            902 s
            shim-byte-identity (ubuntu-latest)  success    runner=1000019288        27 s
            shim-byte-identity-gate             failure    runner atribuido          3 s
attempt 2   shim-byte-identity (macos-latest)   cancelled  runner=VAZIO            902 s
            o MESMO head, codigo byte a byte identico, ~3 h depois
censo no mesmo minuto   🔴 o run MAIS NOVO do conjunto e um abandono: a janela esta ABERTA
```

🔴 **Isto fecha a ressalva que o texto de 02/12 declarou sem medir**: ele dizia que um re-run só vira a
classificação **se a tentativa 2 conseguir máquina**, e que com o pool ainda escasso ela abandonaria
também. **Primeira ocorrência medida**, e ela limita o dano registrado naquele bloco pelo lado bom —
**o censo não se corrompe nesta direção**: a corrupção exige tentativa 2 **verde**, e com o pool
escasso o re-run não produz nem veredito falso.

**O episódio, somado:** `19/11 (2) · 23/11 (3) · 25/11 (3) · 26/11 (2) · 27/11 (1) · 30/11 (3) ·
02/12 (1) · 03/12 (2)` = **17 abandonos em oito dias distintos**, com verdes no meio. A enumeração de
episódios que esta seção publica para em **17/11**; continua datada e incompleta, de propósito.

###### ✅ E o push do PR que publicou ISTO abandonou também — dois pushes consecutivos no mesmo dia

Medido às 16:20 de 03/12, com o censo rodado **depois** de o run concluir e **sem re-execução
nenhuma** — a ordem que o re-run de 02/12 cobrou:

```
run 47180595503 (quality.yml, push 38059b27, o merge do nosso #375)   attempt=1  failure
  shim-byte-identity (macos-latest)   cancelled  runner=VAZIO                   902 s
  shim-byte-identity (ubuntu-latest)  success    runner=1000019348               27 s
  shim-byte-identity-gate             failure    runner atribuido                 3 s

censo   VERDE 3 · ABANDONADO 3 · DISPENSADO 6 · INDETERMINADO 0   (3+3+6+0 = 12)
        ultimo abandono: 03/12 16:02 push 38059b27 · 0 run(s) mais novos
        🔴 o run MAIS NOVO do conjunto e um abandono: a janela esta ABERTA
```

🔴 **Assinatura idêntica à do run anterior, no mesmo dia e com 5 h de distância** — 902 s com
`runner` vazio, braço de Ubuntu da mesma matriz verde em 27 s **com** runner. E a sequência do dia
mostra a dispensa funcionando no meio: `push cb240185 ABANDONADO` → `PR d327c256 DISPENSADO` →
`PR c389a75e DISPENSADO` → `push 38059b27 ABANDONADO`. **Os dois PRs de docs passaram verdes; os dois
pushes abandonaram.**

###### 🔴 E o `status` do RUN não é o estado dos jobs dele — medido pela espera, 13 leituras

A espera registrou cada leitura, e é por isso que esta assimetria apareceu em vez de passar:

```
16:02:36   push disparado
16:03:20   o braco de ubuntu-latest JA CONCLUIU (success, 27 s)
16:08:02 … 16:17:20    run.status = queued      <- 13 leituras, com um job ja concluido
16:17:51   o braco de macos e cancelado (902 s)
16:18:06   run.status = in_progress             <- virou DEPOIS do cancelamento
16:20:26   run.status = completed
```

🔴 **`queued` no nível do run não quer dizer "nada rodou ainda"** — quer dizer que **algum** job está
na fila, e aqui era o de macOS esperando máquina enquanto o de Ubuntu já havia fechado 5 min antes. E
o `in_progress` só apareceu **depois** do cancelamento, porque o job que passou a correr era o
`shim-byte-identity-gate`, que depende do par por `needs`.

**Consequência prática: esperar por `status != completed` funciona** — foi o que a espera fez —, **mas
ler `status` como progresso dos jobs inverte a leitura**. Quem visse `queued` aos 6 min concluiria
*"a corrida não começou"*, e metade da matriz já estava verde. É a mesma família do
`updated_at − run_started_at` lido como duração de job: o campo existe, responde outra pergunta, e o
valor não tem cara de errado.

###### 🔴 E o `re-run failed jobs` NÃO refaz o braço verde — a tentativa 2 lista um verde que não houve ali

O quadro acima tem a prova por efeito, e ela não é cosmética:

```
attempt 1   ubuntu-latest   success  runner=1000019288   27 s
attempt 2   ubuntu-latest   success  runner=1000019288   27 s   <- MESMO runner, MESMA duracao
```

**Runner e duração idênticos** querem dizer que o braço não correu de novo: o `re-run failed jobs`
refaz **só o que falhou**, e o verde é **herdado**. Quem ler a tentativa 2 como *"a matriz inteira
rodou"* lê um verde que aconteceu na tentativa 1. É a família do `attempt` que esta casa já põe no
critério de merge — *verde herdado de corrida anterior não conta* —, agora **dentro** de um run em vez
de entre runs, e o discriminante é o **id do runner**, não a conclusão.

###### A dispensa do #669 medida por EFEITO num PR nosso, e a consequência da D2 nesta conta

```
run 47111510665 (PR #374, diff inerte: docs/ + CLAUDE.md da raiz)
  classify                 success
  shim-byte-identity       skipped     <- dispensado
  shim-byte-identity-gate  success
```

A seção da dispensa afirma que ela é *"para PR de documentação pura"*; aqui está **medido num PR
nosso**, e não só lido do `quality.yml`. 🔴 **A consequência, como fato e não como pedido:** com a
**D2** da `ADR-2026-11-06` dele, a byte-identidade passa a ser medida **só no `push` para a `main`** —
que nesta conta é exatamente o evento que abandona. Então, **para diff inerte, ela acaba não sendo
medida em nenhum dos dois eventos**.

**Isso NÃO é defeito do produto, e a mensagem do gate já é exata:** *"a byte-identidade do shim **NÃO
foi verificada** nesta corrida"* — não verificada, não quebrada. A alavanca é **nossa** (a pergunta de
atributo de conta ao suporte do GitHub), não dele.

###### ✅ O pool voltou em 67 s no push seguinte — quarta recuperação, e a faixa de 24–42 s era estreita

Medido às 17:37 de 03/12, no push do merge do nosso #376, com `attempt=1` e **sem re-execução
nenhuma** — o run já havia concluído quando o censo foi lido:

```
run 47191934492 (quality.yml, push b74d990d)   attempt=1  success
  shim-byte-identity (macos-latest)   success  runner=1000019403    67 s   <- RECEBEU maquina
  shim-byte-identity (ubuntu-latest)  success  runner=1000019402    27 s
  shim-byte-identity-gate             success  runner atribuido      3 s

censo   ultimo abandono: 03/12 16:02 push 38059b27 · 2 run(s) mais novos, 0 com abandono
        a janela FECHOU naquele run
```

🔴 **A faixa de recuperação passou de 24–42 s para 24–67 s**, e é isso que faz este ponto valer
registrado: `28 · 27 · 42 · 67`. 🔴 **Esses quatro pontos são os que eu havia escrito à MÃO, e o
conjunto real é maior — o teto é 72 s**; a derivação está no bloco *"A faixa de recuperação se
DERIVA"*, no fim desta seção. **A bimodalidade continua intacta** — 67 s está a uma ordem de
grandeza dos 901–903 s —, mas o limite superior que o bloco de 02/12 publicava **em presente** era o
máximo de três observações, não uma propriedade. **Quatro pontos não fecham distribuição**; o que o
quarto diz é que o teto não estava medido.

**E o fechamento é do mesmo tipo que o de 02/12 16:53, não do tipo que eu produzi às 12h daquele
dia:** `attempt=1`, do push que seguiu o abandono, com o pool entregando por conta própria.

🔴 **O que NÃO está escrito aqui é *"a condição acabou"***, e quem recusa não é esta frase — é o
censo, que imprime a ressalva ao lado citando o precedente de **1 abandono em 76 braços ao longo de
15 dias**. Contra **17 abandonos em oito dias**, dois verdes é ruído. **Reabrir continua derivável, e
o laço agora ancora aqui: abandono mais novo que `38059b27` reabre.**

###### 🔴 A faixa de recuperação se DERIVA — a lista à mão tinha quatro pontos e faltavam TRÊS, e o teto é 72 s

Derivado em **08/12/2026 às 13:25**, porque o usuário pediu para registrar o **69 s** do run do nosso
#381. 🔴 **O 69 s não é o teto, e nunca foi o ponto mais alto:** o teto é **72 s**, atingido em
**04/12 11:19** — quatro dias antes do pedido, e **sem nunca ter sido registrado**.

```
16 run(s) CONCLUIDOS de quality.yml   ·  janela 03/12 13:01Z .. 08/12 14:49Z

RUN          EVENTO        ATT CONCL      DUR    RUNNER
48086078788  pull_request  1   success     69s   1000019708   <- o pedido, #381
47526891860  push          1   success     71s   1000019656   <- NAO registrado
47352782510  pull_request  1   success     72s   1000019494   <- NAO registrado, e e o TETO
47191934492  push          1   success     67s   1000019403   <- o "quarto ponto" escrito a mao
os 6 restantes com braco  cancelled  901-902s   runner=0
dispensados pelo classify        6, TODOS `pull_request`      10 + 6 = 16
```

**O denominador reconcilia**, e a última linha é o controle da dispensa: **zero `push` dispensado**,
que é a consequência do `BASE_SHA` não existir naquele evento — o mecanismo já registrado no bloco
*"O 21º abandono"*.

🔴 **E o ponto de 72 s JÁ ESTAVA no arquivo, sem número.** O bloco *"Duas observações do dia"* diz
*"a primeira corrida do próprio #378 foi VERDE no macOS: `dbbaa6e7` às 11:19 saiu `VERDE`"* — é este
run. O censo **classifica** (`VERDE · ABANDONADO · DISPENSADO · INDETERMINADO`) e **não cronometra**,
então o verde entrou no registro como balde e o teto passou batido. **Classificação não é medição**, e
a distância entre as duas foi de 5 s de teto por quatro dias.

**O conjunto, hoje:**

```
27 · 28 · 42 · 67 · 69 · 71 · 72        recuperacao, 7 pontos
901 · 902 · 903                          abandono
nada entre 72 e 901
```

A **bimodalidade sobreviveu ao terceiro alargamento** — é a quarta vez que ela se confirma neste
acervo, contra 99 braços em 06/11, três pontos em 02/12 e quatro em 03/12. 🔴 **O que não sobrevive é
o teto**: 42 → 67 → 72, e as três vezes o número publicado era o **máximo das observações de então**,
nunca uma propriedade. **Sete pontos não fecham distribuição tampouco.**

🔴 **E o EVENTO não é o discriminante do pool**, o que mata uma leitura tentadora: há recuperação em
`push` (71, 67) **e** em `pull_request` (72, 69), e abandono nos dois também — o `4801e291` de 04/12
11:42 é `pull_request` e saiu em 901 s. Quem difere por evento é a **dispensa** do `classify`, não a
entrega de máquina.

**A derivação, e é ela que fica — não a lista:**

```bash
gh api "repos/lourivalgarciajunior/trackfw/actions/runs?per_page=100" --jq '[.workflow_runs[]|select(.path==".github/workflows/quality.yml")|select(.status=="completed")|[.id,.event,.run_attempt,.created_at]|@tsv][]'
```

e, por run, o braço com a duração:

```bash
gh api "repos/lourivalgarciajunior/trackfw/actions/runs/<id>/jobs?per_page=50" --jq '.jobs[]|select(.name=="shim-byte-identity (macos-latest)")|[.conclusion,.started_at,.completed_at,(.runner_id|tostring)]|@tsv'
```

🔴 **A janela é PISO, não censo** — e isto é a mesma lição do `N` do censo, por outra porta: o
`per_page=100` conta runs de **todos** os workflows, então o subconjunto de `quality.yml` que sobra
começa em **03/12**. Os três pontos mais antigos (28 s em 17/11, 27 s e 42 s em 02/12) estão **fora**
dele, e vêm dos blocos datados acima. Para alcançar mais fundo, pagine.

🔴 **O censo NÃO foi lido nesta derivação, de propósito:** o merge do #381 saiu às 13:10 e o run de
`push` dele estava **em curso** às 13:25 — exatamente os ~15 min cegos que esta seção documenta, com
abandono levando ~900 s para se manifestar. O que está medido aqui são **runs concluídos**; o veredito
da janela não foi tocado.

**Esta derivação foi levada à #664 no mesmo dia**, por ordem do usuário, como correção datada da
seção 2 do post de 03/12 — ver o bloco *"A CORREÇÃO da faixa foi postada na #664"*, abaixo, que é
onde está medido o prazo em que a faixa em presente apodreceu.

##### ✅ A nota foi postada na #664 em 03/12/2026, por ordem do usuário — e TRÊS armadilhas foram pegas ANTES do post

[Comentário 20116070](https://github.com/kgsaran/trackfw/discussions/664#discussioncomment-20116070).
Ela leva as rajadas, a bimodalidade, o re-run que não resolve, o braço herdado e a dispensa medida —
e abre declarando que **não é pedido**: a D2 e a AC1 da `REQ-2026-11-06` (`status: Done`) estão lidas,
e a alavanca fica declarada como nossa. É o mesmo escopo negativo que impediu a issue um dia antes.

🔴 **As três armadilhas são de RELÓGIO e de ENCODING, e as três mentiriam em público:**

| o que o rascunho dizia | o que era |
|---|---|
| *"run 47111510665, **10:01 UTC**"* | `created_at` cru é **13:01Z**; eu converti para local e carimbei `UTC` — **3 h** de erro |
| tabela de recuperações com três relógios | **um local e dois UTC**, misturados na mesma coluna |
| `codepoints=4669` numa sonda minha | é a contagem de **bytes**: `python -c` lendo `stdin` no Windows decodifica em **cp1252** |

**A primeira é grafia nova da regra de relato**, e pior que as anteriores: o erro não ia para o
usuário, ia para **post público** lido por alguém em outro fuso, onde ninguém tem o `created_at` cru
para conferir. 🔴 **O remédio é estrutural, não atenção: em post público não vai relógio — vai o id do
run**, que não tem fuso. Foi o que ficou publicado.

**A terceira é a mesma família do `wc -c` contra `.body|length`**, agora com a unidade invertida:
`len()` **sobre texto mal decodificado** devolve byte como codepoint, e **4669 é plausível** — é
exatamente o total de bytes do arquivo. O veredito válido veio do `cmp`, que é **cego a encoding**:

```
corpo remoto x arquivo local   IDENTICOS apos normalizar o newline final
                               4503 codepoints · 4669 bytes UTF-8 · excesso multibyte 166
🔴 5/5   backtick 68/68   pipe 16/16      <- os marcadores que sofrem em transporte
```

###### A rota de verificação de comentário em Discussion, e o diff fantasma do `--jq`

Comentário em Discussion **não tem rota no `gh pr`**: é GraphQL, `addDiscussionComment`, com o
`discussionId` (não o número). O corpo vai por **arquivo**, que é a regra inviolável desta casa
aplicada ao transporte:

```bash
gh api graphql -f query='mutation($d: ID!, $body: String!) { addDiscussionComment(input: {discussionId: $d, body: $body}) { comment { url } } }' -F d="<id>" -F body=@/c/Users/...
```

🔴 **O `-F body=@<caminho>` funciona SEM `MSYS_NO_PATHCONV`** — medido, na forma POSIX. E ao reler para
conferir, **o `--jq` acrescenta um newline final**: a primeira comparação acusou `82a83` e **+1 byte**,
que é diff **fantasma** e tem a cara exata de truncamento invertido. Normalize o newline final nas
duas pontas antes do `cmp`; o `+1` que sobra é do instrumento, não do post.

###### ✅ A CORREÇÃO da faixa foi postada na #664 em 08/12/2026, por ordem do usuário — e o presente apodreceu em 1 h 47 min, o recorde deste arquivo

[Comentário 20238484](https://github.com/kgsaran/trackfw/discussions/664#discussioncomment-20238484),
corrigindo a **seção 2** do comentário anterior. Ela leva o teto de **72 s**, o conjunto de sete
pontos, a razão de eu ter perdido o teto por quatro dias, e o achado do evento — tudo abrindo,
outra vez, com **não é pedido**.

🔴 **O que o comentário de 03/12 publicava era `24–42 s`, em PRESENTE, sobre três observações — e ele
foi falsificado 1 h 47 min depois do próprio post:**

```
o post                       comentario 20116070   03/12  18:16:52Z
o run que o derrubou         47191934492            03/12  20:04:20Z   67 s
distancia                    1 h 47 min 28 s
```

**É o intervalo mais curto já registrado neste arquivo**, e os anteriores eram **2 h 41** (o `hoje`
do Defender, em 10/11) e **13 h** (o `npm i -g trackfw@9.3.2`, em 08/10). Mesma causa nas três:
afirmação em **presente**. 🔴 **E esta é a pior das três pelo lugar**, não pelo prazo — as outras duas
estavam neste arquivo, onde a emenda custa um `Edit`; esta estava em **post público**, onde o conserto
custa um segundo comentário e o leitor pode ter lido o número errado no intervalo.

**O número no post NÃO foi editado, e a razão é a forma:**

```
as 3 linhas do bloco      `17/11 28 s` · `02/12 27 s` · `02/12 42 s`   medicao DATADA e CORRETA
editar as 3               falsificaria medicao
editar so a linha da faixa  tabela com 3 pontos + texto com 7 = contradicao interna
```

Então a saída foi **correção aditiva e datada**, que é a regra desta casa aplicada a post em vez de a
seção: *"a citação fica datada em vez de apagada"*. 🔴 **E ela é reversível** — comentário se apaga,
edição de comentário não se desfaz —, o que é o argumento que decide quando as duas formas parecem
servir.

🔴 **E eu afirmei ao usuário que o post publicava `67`, de memória, sem reler.** Publicava `24–42`:
o 67 nem existia quando ele saiu. **Conteúdo de post publicado se lê, não se recorda** — e é o mesmo
instrumento que esta própria seção já prescreve para conferir o corpo depois de enviar, usado antes
de falar em vez de só depois de postar.

**A verificação, pela rota do bloco acima:**

```
cmp local x remoto, newline final normalizado    IDENTICOS
bytes  local 3639 · remoto 3640                  o +1 e do `--jq`, o diff fantasma
CR     0 nas duas pontas
🔴 2/2  ·  backtick 56/56  ·  · 11/11  ·  → 5/5  ·  — 7/7
relogio no corpo, por regex ANTES de enviar      0 ocorrencia(s)
```

A última linha é a armadilha de 03/12 virando **passo mecânico**: em vez de lembrar que post público
não leva relógio, varra `[0-9]{2}:[0-9]{2}` no arquivo antes do `addDiscussionComment`.

##### 🔴 O 20º abandono, e a JANELA DO CENSO rolou para fora do início do episódio — 04/12/2026

Medido às 12:38, no push do merge do nosso #378, com o censo lido **depois** da conclusão do run e
**sem re-execução nenhuma** no meio — a ordem que o re-run de 02/12 cobrou:

```
run 47363931376 (quality.yml, push cca7d5cd)   attempt=1   failure
  shim-byte-identity (macos-latest)   cancelled  runner=VAZIO                902 s
  shim-byte-identity (ubuntu-latest)  success    runner=1000019545            21 s   <- controle
  shim-byte-identity-gate             failure    runner atribuido              3 s

censo N=12   VERDE 3 · ABANDONADO 5 · DISPENSADO 4 · INDETERMINADO 0   (3+5+4+0 = 12)
             ultimo abandono: 04/12 12:21 push cca7d5cd · 0 run(s) mais novos
             🔴 o run MAIS NOVO do conjunto e um abandono: a janela esta ABERTA
```

Assinatura idêntica às dezenove anteriores, e o braço de `ubuntu-latest` da **mesma matriz** verde em
21 s **com** runner continua sendo o que prova que não é o conteúdo do job.

🔴 **E o `N=60` revelou um limite que nenhuma leitura anterior desta seção tinha: a janela do censo
ENVELHECE.** Ela agora começa em **20/11 19:26**, então os **2** abandonos de 19/11 caíram fora dela,
e o `ABANDONADO 18` que ela imprime **não é o total do episódio**:

```
dentro do conjunto de 60   23/11 (3) · 25/11 (3) · 26/11 (2) · 27/11 (1)
                           30/11 (3) · 02/12 (1) · 03/12 (3) · 04/12 (2)   = 18
FORA do conjunto           19/11 (2)
o episodio                 20 abandonos em NOVE dias distintos, 19/11 -> 04/12
```

**Isto APERTA a regra de 03/12 em vez de contradizê-la.** Ela dizia: *"Conclusão sobre episódio exige
`N` largo; veredito, não."* 🔴 **O que caducou é a palavra `largo`**: o `N=60` era largo em 03/12 e
**deixou de alcançar** o início do episódio em 04/12, sem que nada no acervo mudasse de natureza — só
o tempo passou. Então **contagem lida de qualquer `N` é PISO, não censo do episódio**, e o `N` que
basta se deriva: ele tem de alcançar um run **anterior** ao primeiro abandono, e isso se confere
olhando a **primeira linha** da listagem, não o total.

**O veredito continua intacto, e é por isso que ele é derivado:** `o run MAIS NOVO do conjunto e um
abandono` não depende de `N` nenhum — foi a propriedade medida em 14/11 funcionando sem ninguém a
invocar, pela terceira vez.

###### Duas observações do dia, declaradas como observação e não como causa

🔴 **A primeira corrida do próprio #378 foi VERDE no macOS.** `dbbaa6e7` às 11:19 saiu `VERDE`;
`4801e291` às 11:42 **abandonou** — mesma PR, 23 min depois, e o segundo push foi o do registro no
`CLAUDE.md`. **Declarado como coincidência de pool, não causa:** nada naquele diff toca o job, e a
bimodalidade não tem nada no meio. Fica escrito porque é o custo real da escolha de pôr o registro na
mesma PR, e ele aconteceu — não porque a causa esteja estabelecida.

**E duas linhas de 20/11 aparecem como `run=failure` classificadas `VERDE`.** Não é inconsistência do
censo: ele classifica o **par**, não o run. Ali o par passou e o run falhou por outro nome — e ler
aquela coluna como veredito do par seria a mesma confusão que o `status` do run no lugar do estado dos
jobs.

##### ✅ O 21º abandono, e com ele o par mais forte sobre a dispensa: MESMA ÁRVORE, dois eventos, vereditos OPOSTOS — 04/12/2026

Medido às 16:26, no push do merge do nosso #379, com o censo lido **depois** de o run concluir e **sem
re-execução nenhuma** no meio — a ordem que o re-run de 02/12 cobrou:

```
run 47382397116 (quality.yml, push bde44b7b)   attempt=1   failure
  classify                            success    runner atribuido              10 s
  shim-byte-identity (ubuntu-latest)  success    runner=1000019601             21 s   <- controle
  shim-byte-identity (macos-latest)   cancelled  runner=VAZIO                 902 s
  shim-byte-identity-gate             failure    runner atribuido               3 s

censo N=12   VERDE 2 · ABANDONADO 6 · DISPENSADO 4 · INDETERMINADO 0   (2+6+4+0 = 12)
             ultimo abandono: 04/12 14:01 push bde44b7b · 0 run(s) mais novos
             🔴 o run MAIS NOVO do conjunto e um abandono: a janela esta ABERTA
```

Assinatura idêntica às vinte anteriores, e o braço de `ubuntu-latest` da **mesma matriz** verde em 21 s
**com** runner continua sendo o que prova que não é o conteúdo do job. O episódio vai a **21 abandonos
em nove dias distintos**, com 04/12 em **3** (11:42 no PR, 12:21 e 14:01 nos pushes).

🔴 **E o `ABANDONADO 6` acima é PISO, não total** — a lição que o próprio censo rendeu nesta mesma
data, aplicada à leitura do mesmo dia.

###### 🔴 O par: a árvore é IDÊNTICA nas duas pontas, e só o EVENTO difere

```
arvore 5acda08809db7c179182013cbe5dde69bb1bb8f7   a MESMA em 54f389e4 e em bde44b7b
  pull_request 54f389e4   classify success · shim-byte-identity SKIPPED · gate success
  push         bde44b7b   classify success · shim-byte-identity RODOU   · gate failure
```

**Zero byte de diferença de conteúdo**, porque o merge por `--merge` sobre base que não andou carrega a
árvore do head — conferido por `git rev-parse <ref>^{tree}` nas duas pontas, não presumido do tipo de
merge.

🔴 **A causa está LIDA DO PREDICADO, não inferida do resultado:**

```yaml
BASE_SHA: ${{ github.event.pull_request.base.sha }}      # <- NAO EXISTE num evento `push`
if [[ -n "${BASE_SHA:-}" ]] && git cat-file -e "${BASE_SHA}:scripts/check-shim-diff-applies.sh"
else   "classificador ausente na BASE ou BASE_SHA vazio → aplicavel (D2)"
       echo "diff_is_inert=false" >> "$GITHUB_OUTPUT"
```

**No `push` não há classificação possível**, porque o contexto de PR não existe — então o `classify`
sai `success` **declarando aplicável**, e o conjunto inerte nunca é consultado.

🔴 **Isto APERTA duas afirmações deste arquivo em vez de contradizê-las, e as duas estavam certas e
LARGAS:**

| o que já está escrito | o que o par acrescenta |
|---|---|
| *"a dispensa é para PR de **documentação pura**"* e `scripts/` fica fora do conjunto inerte | verdade, e **insuficiente**: no `push` o conjunto não é lido, então **nem um diff 100% inerte dispensa** |
| *"com a D2, a byte-identidade passa a ser medida **só no `push`** […] para diff inerte ela acaba não sendo medida em nenhum dos dois eventos"* | a conclusão era essa mesma; o que faltava era o **mecanismo** — é a ausência de `BASE_SHA`, não uma escolha de conjunto |

E é isso que explica, retroativamente, **todo** o acervo desta seção: por que todo `push` paga macOS e
todo PR de docs é dispensado, **inclusive quando o conteúdo é byte a byte o mesmo**. O censo de 03/12
já mostrava a sequência `push ABANDONADO → PR DISPENSADO → PR DISPENSADO → push ABANDONADO`; aqui ela
deixa de ser padrão observado e passa a ser consequência de um predicado escrito.

**E isto NÃO é defeito do produto, pela mesma razão já registrada:** o `classify` faz exatamente o que
o workflow declara, e a mensagem do gate continua exata — *"a byte-identidade do shim **NÃO foi
verificada** nesta corrida"*, não verificada, não quebrada. 🔴 **A alavanca é NOSSA** (a pergunta de
atributo de conta ao suporte do GitHub), não dele, e **o `quality.yml` não se edita aqui** — tirar o
braço de macOS seria apagar o sinal em vez de lê-lo.

###### Id de run digitado de memória dá 404, e o instrumento é derivar

Ao procurar o run de `pull_request` daquele head eu **escrevi um id de memória** e levei um `404` em
duas chamadas seguidas. O que funcionou foi derivar, em dois passos — e o segundo é o instrumento que
esta seção já nomeia como o que fica à frente do `actions/runs`:

```bash
FULL=$(git rev-parse 54f389e4)
MSYS_NO_PATHCONV=1 gh api "repos/<repo>/commits/$FULL/check-suites?per_page=20" --jq '.check_suites[]|"\(.id) \(.conclusion) runs=\(.latest_check_runs_count)"'
```

🔴 **E o `?head_sha=<sha curto>` do `actions/runs` devolveu VAZIO** — ele exige o sha de 40, como o
`POST git/refs` da recuperação de PR empilhado. Vazio ali é a forma plausível de errado: não acusa
nada, e tem a cara de *"não houve corrida nesse head"*.

#### 🔴 O laço que esta seção publicava NÃO via abandono real — medido em 09/11/2026

Ele lia `actions/runs/<id>/jobs` e selecionava por `macos`. A API devolveu conjunto **parcial**, em
**direções opostas**, em dois runs separados por 15 minutos:

```
run 42669637625 (main)      18 jobs · total_count=18 · TODOS success
                            e o run e `failure`: o GATE nao esta na lista
run 42671272723 (PR #326)   10 jobs · total_count=10 · o gate ESTA
                            e os DOIS bracos da matriz NAO
```

🔴 **Ela é autoconsistente** (`total_count` = devolvidos), então **não é paginação** — ela reporta um
conjunto parcial. Para o laço antigo isso virava **nenhuma linha**, indistinguível de "dispensado", e
um abandono real ficou **invisível**. Mesma família do *verde sem denominador*: a ausência de sinal
foi lida como ausência de evento.

**O endpoint que funciona é `check-suites/<check_suite_id>/check-runs`**, e 🔴 **não**
`commits/<sha>/check-runs`: um mesmo sha tem run de `push` **e** de `pull_request` — é a duplicata de
`gates-locais`/`gates-windows` que este arquivo explica —, então por sha os dois se misturam. O
`check_suite_id` vem do próprio run e isola. Os quatro casos, medidos:

| o que o suite mostra | veredito |
|---|---|
| os dois braços `success` | **VERDE** |
| `macos cancelled` + `ubuntu success` + gate `failure` | **ABANDONADO (visível)** |
| só `gate failure` | 🔴 **ABANDONADO (invisível)** — o caso que o laço antigo perdia |
| `shim-byte-identity` `skipped` + gate `success` | **DISPENSADO** pelo #669 |

##### 🔴 E o `actions/runs` é EVENTUALMENTE CONSISTENTE — três leituras do mesmo acervo em 02/12/2026, e `total_count` mente com número plausível

Mesma família da subseção acima, em outro endpoint: **conjunto parcial, autoconsistente, sem nenhum
sinal de incompletude.** Três consultas feitas minutos depois dos eventos, e as mesmas três ~20 min
depois:

```
                                                     logo depois        ~20 min depois
?branch=<docs/...>              total_count              5                   7
  o run de local-gates em `pull_request`             AUSENTE             presente
  um run de pr-closing-keyword.yml                   AUSENTE             presente
?head_sha=<c3a74843>            total_count              0                   3
?branch=main, head mais novo                       cb11e0cb            c3a74843  <- o merge
commits/<sha>/check-suites      total_count              3                   4
  o suite do quality.yml                       queued, runs=14      completed, runs=21
```

🔴 **O `total_count=0` é a forma plausível de errado**, e ela não convida a conferir: o commit tinha
**3 check-suites** naquele instante, uma delas com 14 check-runs já registrados. Quem parasse ali
concluiria *"o merge não disparou CI"* e iria investigar o workflow.

🔴 **A atribuição que eu dei às três estava ERRADA, e a re-medição é quem a derrubou.** Eu as relatei
como *"o filtro de runs da API perde corrida"* — defeito de filtro, três grafias. **São uma causa só, e
é atraso:** as três se curam, e o run que "faltava" na primeira aparece. É a distinção que esta seção
já faz em 13/11 entre as duas classes de ausência — **ausência que cura é leitura; ausência que
persiste é job que nunca existiu** —, e eu classifiquei na classe errada antes de re-medir.

**O instrumento que estava à frente nas DUAS direções é o `commits/<sha>/check-suites`**, o mesmo que
a subseção acima já nomeia como o que funciona: ele mostrava o suite `queued` com 14 runs enquanto o
`actions/runs` dizia zero. E é por isso que o **censo acertou** no mesmo minuto em que as minhas três
consultas erravam — ele lê por check-suite.

**A regra prática:** contagem de `actions/runs` lida logo depois do evento é **piso, não censo**. Para
*"este commit disparou CI?"*, pergunte ao `check-suites` do commit. E **duas leituras separadas no
tempo** são o discriminante entre atraso e ausência real — uma só não distingue as duas.

🔴 **A seção NÃO sai quando a janela fecha** — foi o que se fez em 04/11, e quatro dias depois tudo
teve de ser remedido do zero. A recorrência diz que a condição é **recorrente**, não um episódio; o
que sai da seção é a afirmação em presente, nunca a causa nem a derivação.

O discriminante do **escopo** é o mesmo censo com `REPO_CENSO=kgsaran/trackfw`: se os dois
abandonarem na mesma janela, a leitura global volta a ser candidata.

🔴 **O dado fresco aparece de graça na corrida de todo PR novo** — é ali que se mede, nunca numa
sonda à parte que gasta fila.

### O que o gate `abandoned` ensina, e vale além do macOS

O `needs.*.result` veio **`abandoned`**, que não é um dos quatro valores documentados
(`success`/`failure`/`cancelled`/`skipped`). O `shim-byte-identity-gate` reprovou porque exige
**evidência positiva** (`!= success`); o guard irmão do `parity` testa uma **lista de valores ruins**
(`failure || cancelled || skipped`) e, com esta entrada, **passaria verde sobre nada verificado**. O
comentário do ML-4E previu exatamente isso em 2026-09-08, e em 2026-11-06 foi cobrado.

### A dispensa do #669 chegou — e NÃO cobre PR que toca `scripts/`

O [#669](https://github.com/kgsaran/trackfw/pull/669) do upstream (mesclado 06/11 14:43) tornou o
`shim-byte-identity` condicional ao diff, com classificação feita pela versão da **BASE**:

```
conjunto inerte:  docs/  vault/  .claude/agent-memory/  *.md da raiz
```

🔴 **`scripts/`, `internal/`, `.github/` e `Makefile` ficam fora**, então PR com a forma dos nossos
PRs de gate continua enfileirando macOS. A dispensa é para PR de **documentação pura**. E, como a
classificação vem da BASE, ela só pode disparar em PR aberto **depois** de o `quality.yml` novo estar
na nossa `main` — o primeiro PR do sync ainda paga.

> 🔴 **A frase acima está certa e é LARGA — medido em 04/12/2026, e a palavra que falta é `PR`.** Ela
> fala do conjunto inerte como se ele decidisse sempre; no evento **`push`** ele **nunca é consultado**,
> porque o `BASE_SHA` do `classify` vem de `github.event.pull_request.base.sha` e ali não existe. Então
> **nem um diff 100% inerte dispensa num push.**
>
> ```
> arvore 5acda088, IDENTICA nas duas pontas
>   pull_request 54f389e4   shim-byte-identity SKIPPED · gate success
>   push         bde44b7b   shim-byte-identity RODOU   · gate failure
> ```
>
> O par com árvore idêntica e o predicado estão no bloco **"O 21º abandono"**, acima. Esta seção **fica
> como está** porque é ela que descreve o conjunto inerte e a defesa da versão da BASE, que continuam
> exatos para o caminho de `pull_request` — o que se acrescenta é por onde ela não passa.

### Como mesclar enquanto a condição vive

O critério 5 da autorização de merge resolve o caso **pela própria letra**, e é o que foi aplicado no
[#315](https://github.com/lourivalgarciajunior/trackfw/pull/315): o conjunto conhecido se deriva do
último run **de cada workflow** da `main`, e os dois nomes do par de macOS estão nele.

🔴 **A derivação tem de ser POR WORKFLOW.** `runs?branch=main&per_page=1` devolve o último run de
**qualquer** workflow — em 06/11 veio o `Check Job Annotations`, verde, e o conjunto conhecido saiu
**vazio**, o que teria bloqueado um PR bom. O `quality.yml` da `main` era o vermelho.

```bash
gh api "repos/lourivalgarciajunior/trackfw/actions/runs?branch=main&per_page=60" --jq '.workflow_runs[]|"\(.path)\t\(.id)"' | sort -u -t$'\t' -k1,1
```

Quando a `main` estiver verde e o par aparecer só no PR, o conjunto conhecido volta a sair vazio e o
critério 5 **não alcança** — foi o que aconteceu no #314, e ali a suspensão foi palavra do usuário.
🔴 **Nada aqui autoriza mexer no workflow para contornar**: tirar o braço de macOS do conjunto seria
apagar o sinal em vez de lê-lo.

🔴 **E há um terceiro estado, medido em 09/11: a `main` falhando SEM job falho nomeável.** O último
`quality.yml` dela (`42669637625`) saiu `failure` com os **18** jobs listados em `success` e o
`shim-byte-identity-gate` **ausente dos dois endpoints**. Aí o conjunto conhecido sai **vazio pela
terceira razão** — nem verde, nem com nome, mas ilegível —, e o critério 5 **não alcança**. Naquele
dia a saída foi palavra do usuário, que autorizou mesclar o #326 e o #327 com o vermelho conhecido
**por causa** em vez de por nome, com a causa medida em oito runs do mesmo dia e o braço de
`ubuntu-latest` verde ao lado em cada um. **Isso foi decisão dele, não extensão do critério.**

🔴 **Esse terceiro estado hoje tem NOME e denominador, medidos em 13/11:** é a classe **job perdido**
da seção abaixo — **cinco** ocorrências em **quinze minutos** naquele dia, com incidente de
`Checks API` declarado pelo GitHub —, e **não** é abandono na fila. O critério 5 continua não
alcançando; o que mudou é que a causa deixou de ser "ilegível".

### ✅ O "abandono em `ubuntu-latest`" NÃO era abandono — é JOB PERDIDO, e foram CINCO em quinze minutos

> **Resolvido em 13/11/2026, por re-run e por censo.** De 09/11 a 13/11 esta seção afirmava que o
> `gates-locais` de `ubuntu-latest` tinha **a mesma assinatura** do abandono de macOS, e declarava a
> leitura como **inferência, por falta de re-run**. 🔴 **O re-run foi feito, e a inferência estava
> errada no MECANISMO.** O que ela acertou foi o **locus** — é do lado do GitHub, não da nossa
> árvore —, e é só isso que sobrevive dela.

**O re-run, no MESMO commit `4fb76256`, com os dois lados medidos:**

```
tentativa 1    completed/FAILURE   <= 86 s    jobs=1 — so gates-windows=success
tentativa 2    completed/SUCCESS      61 s    jobs=2 — gates-locais=success em 31 s,
                                              runner atribuido 1 s depois do run comecar
tentativa 1 relida 3x em 13/11      jobs=1    (runs/<id>/jobs · attempts/1/jobs · check-runs do suite)
log da tentativa 1                  2 arquivos, os dois de gates-windows
                                    ZERO pasta de gates-locais  <- nenhum passo rodou
```

🔴 **Mesmo commit, veredito oposto, e o job nasce em 1 s na segunda vez** — então não é conteúdo, não
é `if:`, não é `needs`, não é escassez de `ubuntu-latest`. O `local-gates.yml` daquele commit declara
os dois jobs uma vez cada, sem `if`, sem `needs`, sem `concurrency` e sem `timeout-minutes`.

**Por que NÃO é abandono na fila — o discriminante é o PRAZO:**

```
macOS abandonado, o visivel          902–903 s   job PRESENTE, cancelled, runner VAZIO
macOS abandonado no MESMO head           921 s   run 42671272723 (quality.yml, PR #326)
o nosso gates-locais                  <= 86 s   <- dez vezes menos
```

Abandono na fila **custa ~900 s**, porque é o teto que o GitHub aplica a job que espera máquina. 86 s
quer dizer que ele **não esperou**: não havia job na fila.

🔴 **O `updated_at` deriva para DEPOIS, e a direção da deriva é o que torna o `<= 86 s` seguro.**
Medido nos três runs de 19/10 desta mesma workflow: os jobs levaram 37 a 61 s e o `updated_at` do run
ficou **16 a 24 min** adiante — dentro de um incidente de Actions declarado pelo GitHub naquele dia.
Como `updated_at` nunca é **anterior** à conclusão, o nosso run concluiu **em 86 s ou menos**, e a
desigualdade aponta para o lado certo. 🔴 **Não leia `updated_at − run_started_at` como duração de
job** — é o que me fez ver "1465 s" em runs cujos dois jobs rodaram em 37 s.

**O instrumento é aritmético, e não depende de nenhuma API nova:**

```
run `failure`  +  TODOS os jobs listados em `success`   =>   ha job AUSENTE da listagem
```

**O censo de 09/11, com denominador e com os baldes separados por mecanismo:**

```
81 runs no dia · 70 success · 11 failure

  JOB PERDIDO — ausente em tudo, log vazio, contador do suite CONCORDA com a listagem
    42669637625  quality.yml          push      17:57:35Z -> 18:11:47Z   18 de 19 — falta o shim-byte-identity-gate
    42671068581  local-gates.yml      push      18:06:43Z -> 18:08:09Z    1 de  2 — falta o gates-locais   <- o nosso
    42671272629  trackfw-gate.yml     PR        18:08:00Z -> 18:09:05Z    0 jobs · count=0 · zip de 22 bytes
    42671430535  check-annotations    wf_run    18:09:02Z -> 18:10:03Z    0 jobs · idem
    42671880189  check-annotations    wf_run    18:11:50Z -> 18:12:59Z    0 jobs · idem
                                                                          5, todos em 15 min

  macOS ABANDONADO — job presente, cancelled, runner vazio, ~900 s
    6 runs de quality.yml, FORA daquela janela
```

🔴 **E o GitHub DECLAROU, com `Checks API` no próprio título:**

```
2026-11-09T18:12:37Z -> 18:59:32Z   [critical]   Webhooks, Actions, Pages
  "Incident with Actions and Checks API"
```

Os cinco jobs perdidos estão nos **quinze minutos imediatamente anteriores** à abertura do incidente,
e o último terminou **22 s depois** dela. Página de status abre **após** o início, então início antes
das 18:12 é a leitura econômica — 🔴 **declarado como CORRELAÇÃO, não como causa provada**: os
carimbos publicados não se sobrepõem.

**A consequência: a frase "a escassez pode não ser só de macOS" está RETIRADA.** Pelo teste da Regra
Dura de Causa Raiz são **causas outras** — corrigir uma não fecha nada da outra, porque **não há
runner a esperar quando o job nunca foi criado**. A condição de macOS continua sendo de macOS.

🔴 **E o meu re-run MUTOU o artefato, o que fica declarado:** o run `42671068581` hoje está
`attempt=2 / success`, logo **não aparece mais** entre as 11 falhas de 09/11. Quem refizer a
derivação encontra **4** jobs perdidos, e a diferença sou eu — a tentativa 1 continua legível por
`actions/runs/42671068581/attempts/1`, que é por onde os números acima foram relidos.

#### 🔴 E a "ABANDONADO (INVISÍVEL)" era transiente da API — hoje o mesmo run lista tudo

A enumeração do cabeçalho desta seção classifica o run das **15:08 de 09/11** (PR #326, head
`4fb76256`) como **ABANDONADO (INVISÍVEL)**, e diz que o laço antigo não o via. **Medido em 13/11, o
mesmo run lista os 19 jobs**, com o braço de macOS à vista:

```
jobs=19   ·   latest_check_runs_count=19   <- o CONTADOR concorda com a listagem
  shim-byte-identity (macos-latest)   cancelled   runner=[]
censo-macos.sh rodado em 13/11        09/11 15:08   ABANDONADO (visivel)
```

🔴 **A invisibilidade era do MOMENTO DA LEITURA, não do run**, e o incidente de `Checks API` acima é
o candidato declarado. **O balde do censo continua certo e não se remove:** conjunto parcial não pode
ser lido como "dispensado", e foi para isso que ele nasceu. O que muda é o tempo verbal — o run não
**é** invisível; ele **esteve**.

**E o contraste é o que separa as duas classes de ausência:** relida hoje, a ausência do macOS
**sumiu**, e a dos cinco jobs perdidos **ficou**, com o `latest_check_runs_count` concordando com a
listagem nos cinco. **Ausência que cura é leitura; ausência que persiste é job que nunca existiu** —
e o `latest_check_runs_count`, por ser campo contado e não listagem paginada, é o que distingue as
duas sem depender de re-run.

## 🔴 PR EMPILHADO: o `--delete-branch` do de baixo FECHA o de cima — e a recuperação

Medido por efeito em 09/11/2026, nos nossos [#326](https://github.com/lourivalgarciajunior/trackfw/pull/326)
e [#327](https://github.com/lourivalgarciajunior/trackfw/pull/327). O #327 tinha `--base` na **branch**
do #326, que é o que torna o diff de um PR empilhado legível.

```
gh pr merge 326 --merge --delete-branch
  -> o #326 mescla
  -> a branch dele, que era a BASE do #327, e apagada
  -> o #327 vira  state=CLOSED  mergeable=CONFLICTING
```

🔴 **O GitHub não retargeta: ele FECHA.** E fechado, o PR não aceita nem uma coisa nem outra —

```
gh pr edit 327 --base main   "Cannot change the base branch of a closed pull request"
gh pr reopen 327             "Could not open the pull request"
```

### A ordem que não quebra

**Retargete o de cima ANTES de mesclar o de baixo**, ou mescle o de baixo **sem** `--delete-branch` e
apague a branch depois. As duas servem; a primeira é a que deixa o histórico limpo.

### A recuperação, medida — e ela existe

Recriar a ref apagada destrava o `reopen`, e aí o retarget passa a ser aceito:

```bash
MSYS_NO_PATHCONV=1 gh api -X POST "repos/<owner>/<repo>/git/refs" -f ref="refs/heads/<base>" -f sha="$(git rev-parse <sha>)"
```

🔴 **O `sha` tem de ser o de 40 caracteres.** Com 8 a API recusa com `422`:
*"At least 40 characters are required; only 8 were supplied"*. É por isso que o comando leva
`$(git rev-parse …)` e não o short sha que a gente lê na tela.

Depois: `gh pr reopen <N>`, `gh pr edit <N> --base main`, e **apague a ref restaurada** — ela só
existia para destravar o reopen. Conferido por efeito: o PR voltou `OPEN`, `base=main`, com o diff
dos arquivos dele e **com os comentários de verificação ainda anexados**, que é o que se perde ao
abrir um PR novo no lugar.

## 🔴 Derivação e merge NUNCA na mesma chamada

No mesmo dia, mesclei o #327 com **11 checks `pending`**. A causa não foi pressa: eu pus a
**derivação do conjunto e o `gh pr merge` no mesmo comando**, então o conjunto foi impresso e o merge
aconteceu sem ninguém ter lido o conjunto. O retarget para `main` havia disparado corrida nova, e eu
passei por cima dela.

🔴 **O critério do "conjunto completo" não falhou — ele não foi consultado.** Um critério que se
imprime ao lado da ação que ele deveria governar não governa nada; é a mesma forma do `rc` depois de
um cano, em que o sinal existe e responde outra pergunta.

**A regra é mecânica:** derive numa chamada, **leia**, mescle em outra. Sem exceção para "é só um PR
de docs".

**Sem dano material naquele caso, e isso foi conferido depois, não presumido:** no head `c948ff35`,
`local-gates.yml` (nos dois eventos), `trackfw-validate.yml` e `pr-closing-keyword.yml` fecharam
`success`, o único `failure` era o par de macOS autorizado, e os 11 pendentes eram **re-execuções**
de workflows que já haviam passado naquele mesmo head. **Conferir depois não conserta o processo** —
o que conserta é a chamada separada.

## 🔴 A contagem de LINHAS do conjunto de checks não é comparável entre corridas — matriz `skipped` colapsa, executada expande

Medido em 19/11/2026, no nosso [#343](https://github.com/lourivalgarciajunior/trackfw/pull/343), nas
duas tentativas do **mesmo** head `25363c8d`:

```
attempt 1   24 linhas   `parity-falsify-shard`  skipping         <- UMA linha, colapsada
attempt 2   27 linhas   `parity-falsify-shard (0) (1) (2) (3)`   <- QUATRO linhas, todas pass
diferenca   +3          e NENHUM check entrou ou saiu do conjunto
```

🔴 **O `parity-falsify-shard` é matriz de 4, e o `gh pr checks` imprime a matriz NÃO EXECUTADA como um
nome só.** O total de linhas passou a depender de a matriz ter rodado — não do conjunto de checks.

**A derivação do critério de merge CONTINUA VÁLIDA, e é por isso que ela foi escrita como diferença
e não como total:**

```
linhas − nomes = duplicatas
```

Os shards têm **nomes distintos** (`(0)`…`(3)`), logo não entram como duplicata: nas duas tentativas
a conta deu **2**, com os mesmos dois nomes de sempre — `gates-locais` e `gates-windows`, um workflow
disparado por dois eventos.

🔴 **O que NÃO se compara é o total de linhas contra um número de outro dia.** O `26 linhas / 24
nomes` que o `~/.claude/CLAUDE.md` registra como medição de 06/11 foi lido com a matriz **executada**;
a mesma árvore com a matriz dispensada daria menos. É a quarta vez que contagem de check engana neste
fork, e a **primeira em que a causa não é adição de job pelo upstream**: é o estado da matriz na
corrida que se está lendo.

**Consequência prática:** leia `linhas − nomes` e os vereditos. O total serve para a subtração, nunca
para comparação histórica.

### 🔴 E a matriz não é o único mecanismo: a DISPENSA do `classify` move o total igual — medido em 30/11/2026

A seção acima atribui a não-comparabilidade ao **estado da matriz**. Há um segundo mecanismo, e ele
não depende de re-execução nenhuma: o `shim-byte-identity` também é **matriz (macOS + Ubuntu)**, e
quando o `classify` do #669 o dispensa por diff inerte ele colapsa num nome só. Medido em dois PRs
**consecutivos**, mesclados no mesmo dia:

```
#366   27 linhas / 25 nomes   shim-byte-identity                  skipping   <- UMA linha, dispensado
#367   28 linhas / 26 nomes   shim-byte-identity (macos) (ubuntu)  pass pass  <- DUAS linhas, rodou
delta  +1 linha,  e NENHUM check entrou ou saiu do conjunto
```

🔴 **A causa é o DIFF, não a corrida** — e isso se deriva, com o conjunto inerte lido do
`quality.yml` (`docs/`, `vault/`, `.claude/agent-memory/`, `*.md` da raiz):

```
#366   docs/ + CLAUDE.md da raiz             TODO dentro do conjunto inerte   -> dispensa
#367   docs/ + CLAUDE.md + `scripts/`        scripts/ esta FORA              -> nao dispensa
```

Ou seja: **dois PRs de governança, quase o mesmo diff, totais diferentes** — e quem comparasse os
dois números leria "entrou um check" onde o conjunto é idêntico. É a mesma leitura errada que a
matriz produz, por outra porta.

**A subtração sobreviveu às duas portas**, que é o ponto de ela ser uma diferença: nos dois PRs
`linhas − nomes` deu **2**, com `gates-locais` e `gates-windows`, os mesmos de sempre.

🔴 **E isto CONFIRMA, pelo lado de dentro, o que a seção da dispensa já afirmava:** ela diz que
`scripts/`, `internal/`, `.github/` e `Makefile` ficam **fora** do conjunto inerte, e que *"a
dispensa é para PR de documentação pura"*. Um PR nosso de gate — `scripts/` mais prosa — é
exatamente o caso que **não** dispensa, e agora está medido em vez de lido.

### ✅ E o vermelho daquele PR era FLAKE — `ETXTBSY` no arnês do upstream, medido por re-execução

O `go` reprovou em `TestGuardLineShellMatrix/git-branch/dash-e/RC2-deny`, e a mensagem é o diagnóstico
inteiro:

```
guard_line_shell_test.go:861  stderr nao contem 'motivo-deny-fake';
                              got "/usr/bin/dash: 1: trackfw: Text file busy"
guard_line_shell_test.go:864  stdin nao preservado: got ""      <- o stub NUNCA RODOU
```

A segunda linha é **consequência** da primeira, não um segundo defeito: sem executar, o stub não
escreve o `stdin.out` que a asserção lê.

**A causa está no arnês dele.** O `makeFakeTrackfw` faz `os.WriteFile(stub, …, 0755)` e o subteste
executa o stub em seguida, **com `t.Parallel()`**. Entre o `create` e o `close`, o `fork` de outro
subteste herda o fd de escrita deste arquivo, e o kernel recusa o `exec` com `ETXTBSY` — a corrida da
[golang/go#22315](https://github.com/golang/go/issues/22315). O #687 subiu o
`TestGuardLineShellMatrix` de **3 para 10** subtestes, o que alarga a janela.

**O discriminante é a re-execução do MESMO commit, e ele fechou:**

```
head 25363c8d, codigo byte a byte identico
  attempt 1   go  FAIL      "Text file busy"
  attempt 2   go  SUCCESS
  parity      cascata nas duas: os `needs` saiam `skipped`, e o check-needs-success.sh exige success
```

🔴 **E isto NÃO é o `-timeout 2m` do [#690](https://github.com/kgsaran/trackfw/issues/690)** — o
`internal/generators` fechou em **106 s**, longe do teto. Mesmo **nome** de job, **causa outra**: na
`main` do mesmo dia o `go` saía `panic: test timed out after 2m0s`. Pelo critério de merge o vermelho
estava no conjunto conhecido **por nome**; pela causa eram dois mecanismos, e só a leitura do log
separa os dois.

🔴 **A re-execução MUTA o artefato:** a tentativa 1 sai da listagem padrão da API e só se relê por
`actions/runs/<id>/attempts/1`. Mesma emenda de 13/11, quando um re-run meu tirou um job perdido do
censo.

**Limite declarado: uma ocorrência.** Não derivei se o `ETXTBSY` já havia aparecido antes neste
acervo, e o sítio é do upstream — o delta dele de 18/11 à noite (4 commits, só documentação) **não
tocou** o `guard_line_shell_test.go`, então o arnês segue como está.

#### ✅ O limite acima CAIU em 19/11/2026: o `ETXTBSY` reproduziu NO REPO DELE, em outro shell

A frase *"uma ocorrência"* durou meio dia. O `go` do [#692](https://github.com/kgsaran/trackfw/pull/692)
reprovou no head `2d3d116c` com a **mesma** assinatura, e a diferença entre os dois casos é o que
transforma o achado em classe:

```
seu 2d3d116c    .../git-branch/sh-e/RC2-deny     got "/usr/bin/sh: 1: trackfw: Text file busy"
nosso #343      .../git-branch/dash-e/RC2-deny   got "/usr/bin/dash: 1: trackfw: Text file busy"
mesmo sitio de assercao: guard_line_shell_test.go:861 e :864
```

🔴 **Dois shells, dois repositórios, dois `rc` de jobs diferentes, mesma assinatura** — então a leitura
*"é coisa do ambiente do fork"* ou *"é do `dash`"* está morta. O que a segunda ocorrência acrescenta não
é confirmação, é **escopo**: o `sh-e` é um braço distinto da matriz, e a corrida não é de um shell.

**O que continua NÃO medido, e vale distinguir do que caiu:** se o `ETXTBSY` já aparecia antes do #687
(que levou o `TestGuardLineShellMatrix` de 3 para 10 subtestes). O que caiu foi *"uma ocorrência"*; a
pergunta sobre o histórico segue aberta, e é dele, não nossa.

🔴 **E o re-run continua sendo o discriminante, não a reprodução dele.** Eu re-executei no **fork**
(`attempt 1 FAIL` / `attempt 2 SUCCESS`, código byte a byte igual); do lado dele o que está afirmado é
a **assinatura**, idêntica, sem re-execução minha no repositório dele. São forças de evidência
diferentes, e misturá-las seria dizer que medi o que não medi.

**Levado ao #692**, junto da outra causa do mesmo run — e as duas são independentes:

| vermelho | causa |
|---|---|
| `go` | o `ETXTBSY`, que é **flake** e não é desta PR dele |
| `windows-full-suites` | o ML-3B2 colidindo com os próprios testes: a fixture planta sob `HOME`, o resolvedor lê `USERPROFILE` |
| `parity` | cascata — os `needs` saem `skipped` e o `check-needs-success.sh` exige `success` |

🔴 **O conjunto dele é 21 linhas / 21 nomes / 0 duplicatas**, e isso é o controle negativo da assimetria
que este arquivo já explica: a dupla `gates-locais`/`gates-windows` é **nossa**, do `local-gates.yml`
sem filtro de branch. No repositório dele ela não existe.

> ### ✅ O `windows-full-suites` da tabela acima FECHOU em 20/11/2026, com o mecanismo que eu nomeei — e sem tocar produto
>
> Ele abriu o **ML-FB2** às 12:09 e o conserto às 12:22 (`82947751`), e a causa escrita no roadmap é a
> da segunda linha da tabela, com as palavras dela:
>
> > *"os testes põem o diretório do IDE ou o esperado sob `HOME`, mas no Windows o resolvedor lê
> > `USERPROFILE` […] É o mesmo mecanismo do D8 do `ADR-2026-11-18`."*
>
> ```
> internal/agentconfig/agentconfig_test.go                            +1
> internal/validator/validator_antigravity_ide_global_guard_test.go   +7
>   t.Setenv("USERPROFILE", homeDir)   nos TRES testes
> codigo de PRODUTO alterado           ZERO
> ```
>
> 🔴 **O conserto é de TESTE, e isso é o que confirma o diagnóstico em vez de só obedecê-lo:** se a
> causa fosse o resolvedor, o conserto seria em `internal/agentconfig`; sendo a fixture, ele é
> `t.Setenv`. O `windows-full-suites` estava vermelho **desde o primeiro run do #692** (`44533169241`),
> e no `6ac4ac3e` sai **`pass` em 15 min 5 s**, com o conjunto dele em **24 linhas / 24 nomes / 0
> duplicatas**.
>
> **O `go` daquele run continua sendo o `ETXTBSY`** — flake, não desta PR dele —, e o `parity` era
> cascata. As três causas eram independentes, como a tabela diz; o que fechou foi uma.

## Branch `feat/fix/refactor` custa 3 jobs vermelhos por motivo falso

> 🔴 **Caducou em 2026-09-16, com a v8.0.0 do upstream
> ([#365](https://github.com/kgsaran/trackfw/pull/365)).** Os jobs `python (3.10)` e `python (3.12)`
> saíram do `quality.yml`, a suíte `pytest` saiu do `windows-full-suites`, e
> `pypi/trackfw/validator.py` — onde estava o mecanismo — não existe mais. O mantenedor fechou a
> [#261](https://github.com/kgsaran/trackfw/issues/261) por isso, observando que no Go a regra passa
> por `applyRule` com tipo homogêneo. A seção fica como registro da medição; **não use mais este
> motivo para ler vermelho** sem medir de novo. `chore/` e `docs/` continuam o tipo certo para trabalho
> sem produto, por ser o tipo certo, não por este mecanismo.

🔴 **Não leia estes três como regressão** — `python (3.10)`, `python (3.12)` e `windows-full-suites`.
Em branch `feat/`, `fix/` ou `refactor/` eles reprovam **sem que a árvore tenha defeito**. Medido em
2026-09-11, na PR #112 deste fork, com controle nas duas direções:

| cenário | resultado |
|---|---|
| `main`, arquivos da `main` | 30 passaram |
| `main`, **com os arquivos da PR por cima** | 30 passaram |
| branch `fix/…`, mesma árvore | **8 falharam** |
| branch `chore/…`, **mesma árvore, só o nome mudou** | 64 passaram |

A quarta linha é o discriminante: **nenhum byte mudou** entre ela e a terceira.

**O mecanismo.** `validate_branch_has_wip_roadmap` (`pypi/trackfw/validator.py:1990`) só se aplica a
branch `feat/fix/refactor` (2014) e, quando nenhum roadmap casa, devolve uma **`str` crua** (2025). O
`_apply_rule` (4205) documenta no docstring que recebe *"lista de dicts"*; o `_enrich_items` (429)
deixa o item passar intacto pelo `else` final. A `str` entra em `violations` no meio de dicionários, e
todo teste que faz `[item["message"] for item in items]` estoura com `TypeError`.

O que faz a regra disparar **dentro de um teste** é a assimetria de resolução:

```
cwd = raiz do repo  ->  wip_dirs = docs/roadmaps/<agente>/wip   matched=True   candidatos=68   (nao dispara)
cwd = tmpdir        ->  wip_dirs = docs/roadmaps/wip (default)  matched=False  candidatos=0    (dispara)
```

O nome da branch vem do git do repositório real; os roadmaps são procurados a partir do `cwd`, que na
fixture temporária não tem `trackfw.yaml` e cai no default flat.

**Os três runtimes devolvem string crua** nesta regra — Go `[]string`, Node array de string, Python
lista. O que é só do Python é ter teste que lê `item["message"]`: na mesma execução de CI, `go` e
`node` ficaram verdes e os dois de Python, vermelhos. Não é divergência de implementação.

**O `windows-full-suites` cai pelo mesmo motivo**: o ratchet acusa as 8 falhas novas de Python. 🔴 As
**10 falhas de Go** que aparecem nesse job são **idênticas por nome** às do último run verde da
`main` — ruído conhecido, tolerado, e não têm relação com isto.

**O que fazer.** Trabalho sem uma linha de produto — gate, script, governança — vai em `chore/` ou
`docs/`, que a regra não alcança, e que já é o tipo correto para esse trabalho. Se a branch precisar
mesmo ser `fix/`, conte com os três vermelhos e **compare por nome** contra o último run da `main`
antes de investigar qualquer um deles.

Reportado no upstream como sítio da mesma causa:
[#261](https://github.com/kgsaran/trackfw/issues/261#issuecomment-5641879945). O arquivo é o mesmo da
`main` dele (blob `26a5f6c854bd`): não há divergência local envolvida.

## Ponto cego local: os 3 gates de PATH curado não rodam nesta máquina

> **Atualização de 2026-09-16 (v8).** `check-ship-force-parity.sh` e `check-push-force-parity.sh`
> **foram removidos** pelo upstream. O `check-release-tag-parity.sh` continua, agora Go-only, e ainda
> faz `ln -s "$REAL_PYTHON3" "$RUNTIME_BIN/python3"` — o bloqueio 1 abaixo tem onde ocorrer.
>
> ✅ **RE-MEDIDO em 2026-10-09, e o bloqueio 1 reproduz EXATAMENTE** — rodado de dentro de
> `scripts/`, que é a única forma válida (de fora, o `ROOT_DIR` derivado do próprio caminho faz o
> script sair 1 **pelo motivo errado**, o que já aconteceu três vezes em 2026-09-09):
>
> ```
> bash ./check-release-tag-parity.sh      rc=1
> ln: failed to create symbolic link '…/runtimebin/python3': Permission denied
> ```
>
> 🔴 **E a #307 está FECHADA desde 2026-09-24** — fechá-la não fez o ramo rodar aqui, e isso não é
> contradição: a causa é **ambiente desta máquina** (o `python3` resolve para o *app execution
> alias* da Windows Store, que é ele próprio um symlink), não defeito do gate. O que o fechamento
> dela significa é que o **mantenedor** encerrou a frente; o ponto cego local continua, agora com
> medição fresca em vez de caveat. A tabela de cenários abaixo é de 2026-09-09.


`check-ship-force-parity.sh`, `check-push-force-parity.sh` e `check-release-tag-parity.sh` **não
verificam nada no Windows daqui.** Não é "alguns cenários falham": é **zero cenário executado**.

```
gate                        linhas  asserts grep -qF  runtimes         executados
check-ship-force-parity        626              11    go8 node8 py6         0
check-push-force-parity        646              11    go8 node8 py6         0
check-release-tag-parity      1557              34    go8 node20 py9        0
                                                 56 afirmacoes  ·  0 rodam
```

🔴 **Não leia o `exit 1` deles como regressão.** Medido em 2026-09-09 com controle nas duas direções:
falham igual **antes e depois** de qualquer merge. A causa é ambiente, e são **dois** bloqueios
empilhados — descobrir o segundo exigiu destravar o primeiro:

1. **`ln -s` degrada para cópia** no Git Bash sem `winsymlinks`. O link do `node` passa (vira cópia);
   o do `python3` morre com `Permission denied`, porque aqui `python3` resolve para o *app execution
   alias* da Windows Store, que é ele próprio um symlink. Morre no setup, linha ~126.
2. Com um `python3` real, a **guarda de vacuidade** reprova dizendo `git does not resolve`. Não é o
   git: é o `python3` **copiado** que não carrega a `python312.dll`, porque o `NO_FORGE_PATH` exclui
   de propósito o diretório de instalação do Python. Mesmo mecanismo que o comentário do próprio
   script documenta para o `git.exe`.

**O ramo Windows desses gates não tem cobertura em CI nenhum** — o `Makefile` os põe em
`parity-rest` (`grep -n check-release-tag-parity Makefile`), e o `quality.yml` roda `make parity-rest`
no job `parity-other-gates`, que é `runs-on: ubuntu-latest`.

> 🔴 **Os números de linha foram removidos de propósito em 2026-10-05.** `Makefile:58,60,61` e
> `check-validate-rule-pins.sh:599` **já não batiam** — o código andou com os merges do upstream. É a
> regra que este arquivo já aplica ao baseline do lint de SO (*"granularidade de arquivo, não de
> linha — número de linha muda a cada merge e viraria ruído"*), agora aplicada às citações também.
> Cite o **símbolo**; o leitor acha com um `grep`. Em POSIX o `ln -s` é symlink de verdade e o ramo é outro.

Reportado no upstream: [#307](https://github.com/kgsaran/trackfw/issues/307). Mesma causa do
[#304](https://github.com/kgsaran/trackfw/pull/304) — wrapper dependente de DLL no Windows —, outra
superfície, então é ML na `REQ-2026-09-03` dele, não REQ nova.

**O que fica sem cobertura local** são 56 afirmações, e as caras são as de segurança do
`release-tag`: `Scenario 11` (ataque ao ref derivado de symref), `15` (object-absent), `16`
(content-from-commit-provenance), `17` (refs-replace-bypass). Essas só rodam no CI dele.

**Mérito do gate, que é por que isto é nota e não alarme:** a guarda **recusa** em vez de rodar
cenário vacuo. O ponto cego é real, mas nunca vira verde falso.

🔴 **Duas armadilhas de medição, para não serem repetidas:**

- **Controle contaminado pelo PATH ambiente.** A primeira medição disse "a cópia do `python3`
  inicia" — e iniciava, porque o PATH ainda tinha o diretório do Python e o Windows achou a DLL por
  ali. Só isolando o PATH a falha aparece.
- **Script copiado para o scratchpad não vale como controle.** Estes scripts calculam `ROOT_DIR` a
  partir do próprio caminho; rodados de fora da árvore eles saem `1` por não achar o `trackfw.yaml`
  — **exit code certo pelo motivo errado**. Aconteceu três vezes em 2026-09-09. Rode de dentro de
  `scripts/`.

## Ponto cego local: sem `jq`, a cerca de git falha ABERTA

> ✅ **CADUCOU em 2026-10-06, pelo [#527](https://github.com/kgsaran/trackfw/pull/527) do upstream, que
> removeu a causa na raiz** — e esta é a medição que a aposenta, porque a própria seção pedia medição
> em vez de fé. Os guards de shell viraram **subcomando Go** (`trackfw guard git-branch` e
> `trackfw guard credential`), e o `.sh` gerado passou a ser um invólucro de 13 linhas.
>
> **Medido por efeito no PowerShell**, que é o ambiente REAL do hook — a linha dele usa
> `$LASTEXITCODE`, então medir em Git Bash responderia outra pergunta:
>
> ```
> git push origin main                rc=2  BLOQUEIA
> git commit -m x                     rc=2  BLOQUEIA
> git checkout -b feat/x              rc=2  BLOQUEIA
> git status                          rc=0  passa          <- controle negativo
> echo oi  LF  git push origin main   rc=2  BLOQUEIA       <- era rc=0 sem jq
> echo oi  LF  git commit -m x        rc=2  BLOQUEIA       <- era rc=0 sem jq
> ```
>
> (`LF` acima é o `\n` **literal** dentro do JSON do payload, que é exatamente o que o fallback por
> `sed` não desescapava.)
>
> 🔴 **As duas últimas linhas são o mecanismo da #507**, o que faz desta tabela a falsificação da
> seção inteira e não só uma nota de versão: comando na **segunda linha** de um multilinha passava
> porque o desescape não acontecia. Sem fallback, bloqueia.
>
> **E o `sed` sobre `tool_input` não foi apagado — foi congelado**, o que é prova a favor:
>
> ```
> scaffold.go                       6 ocorrências de `jq`  (eram 16)
>   attention-signal                o irmão que SEMPRE fez o certo — fallback por python3
>   comentário + lista de inspetores do credential (cat|head|tail|jq|grep)
> sed sobre tool_input, ao vivo     NENHUM
> sed sobre tool_input, congelado   internal/pathguard/testdata/corpus-pre-fix/…scaffold.go.txt
> ```
>
> O guard em Go lê o payload com `encoding/json` e `map[string]json.RawMessage` em todos os níveis,
> case-sensitive e **last-wins** — com teste afirmando que um payload com `command` e `Command` no
> mesmo objeto **nega**, fechado.
>
> 🔴 **A seção abaixo fica como registro**, e não por hábito: é ela que explica por que o invólucro
> existe e por que a #507 foi aberta. Mesma forma do `_force_utf8_output`, dos "8 mascarados" e do
> `pin7-noexec`.

## ✅ O contorno dos shims do npm foi REVERTIDO em 2026-10-07 — e o alarme é quem avisou

<!-- contorno-dos-shims: REVERTIDO em 2026-10-07 -->

🔴 **A linha de comentário acima é contrato, não decoração.** O
`scripts/check-contorno-dos-shims-caducou.sh` procura a marca `contorno-dos-shims` com o valor
vigiar — e na forma completa do comentário, não em prosa. Quem reinstalar o contorno troca o valor
daquela linha; quem só escrever sobre ele
não liga o alarme de volta.

**O que aconteceu, na ordem.** A `v9.3.0` foi tageada às **14:59** de 2026-10-07 e publicada no npm,
e ela **contém** o commit do `guard` (`782f5767`). O alarme — que entrou no PR #208 na véspera, às
23:52, porque o usuário perguntou *"ficou algo pendente por aqui"* — disparou no primeiro dia em que
havia o que disparar:

```
check-contorno-dos-shims-caducou:
  tag com guard: v9.3.0 · publicado: 9.3.0  -> publicado JA CONTEM o guard
  🔴 O CONTORNO DOS SHIMS CADUCOU — reverta.
```

### A reversão, medida — e a ordem é melhor que a do roteiro

O roteiro mandava renomear os shims de volta **antes** do `npm i -g`. 🔴 **Isso abre uma janela com a
cerca inerte**, porque os shims renomeados apontam para a **9.1.0**, que não tem `guard`. A ordem
executada foi: **instalar a 9.3.0 primeiro**, com o `.exe` da árvore ainda no lugar — assim em nenhum
instante há binário sem `guard` à frente.

**Três shells, três regras de resolução — e o `cmd.exe` é o discriminante que o roteiro não previa:**

| shell | o que resolve | antes de tirar o `.exe` | depois |
|---|---|---|---|
| Git Bash | `trackfw` (shim POSIX, sem extensão) | 9.3.0 | 9.3.0 |
| PowerShell | `trackfw.ps1` | 9.3.0 | 9.3.0 |
| `cmd.exe` | `trackfw.exe` — **`PATHEXT` põe `.EXE` antes de `.CMD`** | 🔴 **9.2.0** | 9.3.0 |

Ou seja: depois do `npm i -g`, bash e PowerShell já usavam a versão publicada e **o `cmd.exe` ainda
usava a cópia da árvore**. A reversão só se completa quando o `.exe` sai do caminho — e ele foi
**renomeado**, não apagado (`trackfw.exe.revertido-20261007-1610`), para ser reversível.

**O passo 4, que o alarme trava como obrigatório**, pelo binário publicado resolvido no PATH:

```
payload                                      rc
git push origin main          (Bash)          2   BLOQUEIA
git commit -m x               (Bash)          2   BLOQUEIA
git status                    (Bash)          0   passa     <- controle negativo
git push origin main          (PowerShell)    2   BLOQUEIA
```

E pelo **hook de verdade**, nas duas ferramentas: `git commit --dry-run` dá
`PreToolUse:Bash hook error` e `PreToolUse:PowerShell hook error`; `git status` e `git log` saem rc=0.

### 🔴 A reversão quebrou dois instrumentos NOSSOS, e os dois tinham o mesmo defeito

O detector de *"o contorno está em vigor"* testava **"existe algum `*.pre-guard-bak` na pasta"**. Sobra
de reversão satisfaz isso: o `npm i -g` escreve shims novos e os backups **ficam**. Medido logo após
reverter:

```
check-copia-do-path-esta-atras   contorno em vigor: sim   -> ATRAS      <- FALSO POSITIVO
remedio que ele imprimia         cp bin/trackfw.exe .../npm/trackfw
                                 ^ sobrescreveria o SHIM BASH do npm com um .exe,
                                   reinstalando o contorno sem ninguem pedir
refaz_copia_do_path (no sync)    o MESMO detector -> teria feito isso em silencio
```

**A definição correta do contorno é que os shims estão MOVIDOS**, não que existe backup: o bak
presente **e** o shim real **ausente**. O marcador canônico é o `.ps1` — é ele que ganha do `.exe` no
PowerShell, e tem extensão, logo o `[ -f ]` do MSYS não mente sobre ele.

🔴 **E o alarme tinha um terceiro defeito, da mesma família:** a premissa dele era a presença da
string `pre-guard-bak` no `CLAUDE.md`. Mas o **registro histórico** cita essa string, e registro é para
ficar — então, uma vez revertido, o alarme ficaria **vermelho para sempre**. Ruído permanente é o que
faz aviso deixar de ser lido, e é **exatamente** o defeito que levamos ao upstream na
[#530](https://github.com/kgsaran/trackfw/issues/530), cometido aqui. A premissa passou a ser a
**declaração explícita** no topo desta seção.

**Os três consertos entraram como ML na REQ vigente, não como REQ nova** — mesma causa, e o roadmap
voltou de `done/` para `wip/` para isso, que é o que a Regra Dura de Causa Raiz manda.

### A pasta do npm, limpa — a sobra foi para quarentena e o usuário a apagou

```
%APPDATA%/npm/
  trackfw  trackfw.cmd  trackfw.ps1     <- os shims da versao publicada, e so eles
```

🔴 **A versão não é nomeada de propósito.** Esta linha dizia *"os shims da 9.3.1"* e ficou errada
em **menos de 24 h**, com a 9.3.3. O que vale é derivar: `trackfw --version` em cada shell, ou
`npm ls -g --depth=0`. Mesmo diagnóstico da regra da tripla, que também apodreceu por chumbar
número — ver a seção dos avisos de escopo global.

**O caminho foi em dois passos, de propósito.** Os seis arquivos de sobra foram primeiro **movidos**
para uma subpasta e só depois apagados, pelo usuário. 🔴 **Mover já resolvia o risco, e isso foi
medido:** arquivo no diretório de `bin` participa da **resolução de nome** — foi um `.exe` ali que
manteve o `cmd.exe` na **9.2.0** depois do `npm i -g trackfw@9.3.0`, enquanto bash e PowerShell já
estavam na 9.3.0. Numa subpasta, nenhum shell o alcança; apagar foi arrumação, não conserto.

Os seis eram reproduzíveis: três shims da 9.1.0 (`npm i -g trackfw@9.1.0` refaz) e três binários
compilados (`go build -o bin/trackfw.exe ./cmd/trackfw` no commit certo refaz).

🔴 **Comando de limpeza em PowerShell, não em bash.** O terminal daqui é PowerShell: `rm -rf` falha
(`rm` é alias de `Remove-Item`, que não aceita `-rf`) e `$APPDATA` não existe (é `$env:APPDATA`). A
forma que funciona:

```powershell
Remove-Item -Recurse -Force "$env:APPDATA\npm\_<pasta>"
```

**Medido depois de mover e depois de apagar**, porque mexer perto de diretório de resolução pede prova
e não confiança:

```
os tres shims       presentes
git bash · powershell · cmd.exe     9.3.1 nos tres
guard git-branch   push rc=2 · status rc=0
hook real          PreToolUse:Bash bloqueia
alarme / gate      rc=0 / rc=0  (nada a vigiar / N/A)
```

### ✅ E o passo do sync deixou de sair em silêncio (2026-10-07)

O `refaz_copia_do_path` tinha **cinco** `return 0` mudos, e um sync que não diz nada sobre a cópia do
PATH é indistinguível de um sync que **não executou o passo** — justamente o estado pós-reversão, o
mais importante de todos para quem lê. Pior: o gate irmão imprimia `N/A` com a razão, então os dois
instrumentos contavam quantidades **diferentes** de verdade sobre o mesmo fato.

```
return 0 no corpo                          5   (antes e depois — nao e o numero que muda)
return 0 COM `say` imediatamente antes     0 de 5  ->  5 de 5, conferido por awk um a um
no estado real   "copia do PATH    N/A: o contorno dos shims nao esta em vigor"
```

🔴 **A verificação foi por contagem retorno-a-retorno, não por `grep`.** Um `grep say` no arquivo
provaria apenas que a palavra existe — e era isso que estava "verdade" antes do conserto também.

## 🔴 O ponto cego MUDOU DE LUGAR: de "sem `jq`" para "sem `guard` no PATH"

**Isto é estado novo de 2026-10-06, e nenhuma seção anterior o previa.** O hook deixou de executar um
`.sh` autocontido e passou a chamar `trackfw guard <nome>`, **resolvido no PATH**. Então a cerca agora
depende de qual `trackfw` o PATH entrega — e no merge ela ficou **inerte nesta máquina**.

Medido nas três configurações possíveis, com o PATH em 9.1.0:

| | resultado |
|---|---|
| binário da árvore (9.2.0 + merge) | `push` rc=2 · `status` rc=0 — **correto** |
| binário do PATH (9.1.0 do npm) | **TUDO rc=1 → falha ABERTA** |
| invólucro `.sh` de 13 linhas, **com o PATH em 9.1.0** | TUDO rc=2 → bloquearia `git status` |

A terceira linha é a que impedia o remédio preguiçoso **naquele dia**: com o PATH em 9.1.0, apontar o
hook de volta para o `.sh` não resolvia, porque a guarda dele sobre `guard --help` dispara e tudo vira
2.

> 🔴 **E essa linha pode ser lida ao contrário — foi por isso que ela ganhou a condição.** Ela NÃO é
> propriedade do invólucro; é o comportamento dele **sob PATH degradado**, que é justamente o que se
> quer (falhar fechado). Com o binário são, o invólucro está correto. Medido em 2026-10-07 com a
> **9.3.1** no PATH, com os payloads reais:
>
> | | `git push origin main` | `git status` |
> |---|---|---|
> | invólucro, binário presente | rc=**2** | rc=**0** |
> | invólucro, `PATH=/usr/bin:/bin` | rc=2 | rc=2 (fail-closed) |
>
> **Por que isto importou, em 2026-10-07, e não era higiene de texto:** a [#535 do
> upstream](https://github.com/kgsaran/trackfw/issues/535) — **hoje fechada** — propunha *"fazer os
> hooks chamarem o invólucro"*, e a linha sem condição soaria como argumento contra. É o contrário — o
> invólucro é a opção **certa**, porque ele sonda o **subcomando** e não só o binário:
>
> ```
> linha 4   command -v trackfw          || exit 2
> linha 8   trackfw guard --help        || exit 2      <- este pega o binario VELHO
> ```
>
> 🔴 **E o modo de falha "binário velho" é o que o `command -v` sozinho não pega**: ausente dá **127**,
> velho dá **1**, e os dois desligam o guard porque só **2** bloqueia. O `1` vem de comando de topo
> desconhecido — remedido na forma em 2026-10-07: `trackfw naoexiste` → rc=1, enquanto
> `trackfw guard naoexiste` → rc=2, que é o despacho interno do guard falhando fechado, de propósito.
>
> ### 🔴 ISTO CADUCOU em 2026-10-21, e a consequência INVERTEU: velho e ausente hoje BLOQUEIAM TUDO
>
> O parágrafo acima descreve a forma de linha de hook de **2026-10-07**, em que o `rc` do binário
> atravessava. **A linha de hoje é a polyglot** do #536 (D11), e ela está nos **sete** grupos do
> nosso `.claude/settings.json`:
>
> ```
> $LASTEXITCODE=2 2>${null-/dev/null}; trackfw guard git-branch; LASTEXITCODE=$((2*!!$?)); ...
> ```
>
> O `2*!!$?` transforma **qualquer** não-zero em **2**. Medido por efeito com a linha real e payload
> **benigno** (`git status`), em três PATHs — nenhum deles o ambiente de verdade, que não se mexe:
>
> | | rc | |
> |---|---|---|
> | binário são (PATH normal) | 0 | permite |
> | binário **velho** (sai 1) | **2** | **bloqueia** |
> | binário **ausente** | **2** | **bloqueia** (`bash: trackfw: command not found`) |
>
> 🔴 **Não é mais falha aberta: é deny-all.** O custo mudou de natureza — não é cerca que emudece, é
> **sessão em que nenhuma ferramenta funciona**. Quem mediu a forma vivida foi o mantenedor, na VM da
> jornada de Windows do #592: com um `trackfw` 8.0.0-rc2 em `~/bin`, *"todos os Bash/PowerShell/Read/
> Write ficam bloqueados"* e *"a instalação parece travada sem mensagem de erro sobre versão"*.
>
> **O sítio dele não nos atinge, re-medido em 2026-10-21:** o nosso `~/bin` tem só `trackfw-go.exe`
> — nome diferente, não sombreia —, e o bash de login resolve `%APPDATA%/npm/trackfw` → 10.0.0, com
> `guard --help` rc=0. 🔴 **E ele corrigiu o título da própria nota:** *"o PATH não herda do processo
> pai"* estava errado — o bash **herda**, e o `/etc/profile` do Git Bash **prepende** `~/bin` ao PATH
> herdado. O modo de falha é **sombreamento**, não ausência de herança, e isso muda o remédio: olhar
> o que vem ANTES no PATH, não se o PATH chegou.
>
> **A lição de forma:** afirmação sobre `rc` de hook envelhece quando a **forma da linha** muda — e a
> forma mudou quatro vezes em dois dias de outubro, como a seção da tripla já registra. Cite a linha
> vigente e meça por efeito; `rc` herdado de forma anterior é o mesmo erro do número de versão
> chumbado.
>
> A medição foi levada à #535. **E o erro de redação é nosso:** tabela cujas linhas compartilham uma
> condição implícita mente quando uma linha é citada sozinha — mesma família do
> `_force_utf8_output`, dos "8 mascarados" e da lista de scripts só nossos.

> ✅ **CADUCOU em 2026-10-07, e o parágrafo abaixo HOJE É FALSO.** Ele diz que não há `npm i -g`
> que resolva — e **há**: a `v9.3.0` saiu às 14:59 de 2026-10-07 contendo o commit do `guard`, e
> **há versão publicada que o contém** — e o número se DERIVA, não se escreve. Medido em 2026-10-08
> às 09h a 9.3.3 e às 21h a **9.4.0**, no mesmo dia:
> ```
> npm view trackfw version              9.4.0   (era 9.3.3 pela manha)
> git tag --contains 782f5767           v9.3.0 v9.3.1 v9.3.2 v9.3.3 v9.4.0
> ```
> 🔴 **Marcado com bloco, não com data no rodapé.** A forma anterior — afirmação em presente com
> `medido em <data>` no fim — é a mais fraca que este arquivo usa, e foi exatamente ela que fez a
> linha sobreviver um dia inteiro dizendo o contrário do certo. Quem lesse o parágrafo hoje
> **desistiria da ação correta**. A reversão está descrita na seção *"O contorno dos shims do npm
> foi REVERTIDO"*, acima.
>
> 🔴 **E este bloco cometeu o MESMO defeito que critica, em horas.** Ele dizia *"**hoje** o `npm
> latest` é 9.3.3"* — e às 20:56 do mesmo dia saiu a 9.4.0. **`hoje` num arquivo que sobrevive ao dia**
> é a mesma falha que o número chumbado: as duas afirmam presente e envelhecem sem aviso. O que vale
> é a parte **derivável** — *existe versão publicada que contém o commit* —, e o número sai de
> `npm view trackfw version` cruzado com `git tag --contains`.
> 

**Registro de 2026-10-06:** nenhuma versão publicada tinha `guard` — o `npm latest` era **9.2.0** e
o #527 entrou **depois** daquela tag. Não havia `npm i -g` que resolvesse.

**O que foi feito nesta máquina, e como se reverte.** O binário compilado da árvore foi para
`%APPDATA%/npm/trackfw.exe` e os três shims do npm foram **movidos**, não apagados — eles viraram
`trackfw.pre-guard-bak`, `trackfw.cmd.pre-guard-bak` e `trackfw.ps1.pre-guard-bak`. Para reverter
quando sair release com `guard`: renomeie os três de volta tirando o sufixo, apague o
`trackfw.exe` que foi copiado para lá, e instale a versão publicada com `npm i -g trackfw@<versao>`.

🔴 **Armadilha de resolução, medida:** no PowerShell o **`.ps1` ganha do `.exe` na mesma pasta**.
Copiar só o `.exe` deixou o `Get-Command trackfw` apontando para `trackfw.ps1` e o `--version` em
**9.1.0** — o sombreamento só funcionou depois de mover os shims. Quem assumir a ordem do `PATHEXT`
erra aqui.

**E nenhum gate verifica a reversão.** Quando a release com `guard` sair, ela é manual; é por isso que
o roteiro está escrito acima, e não só na memória da sessão.

> ✅ **O furo acima fechou em 2026-10-06:** `scripts/check-contorno-dos-shims-caducou.sh` acende
> exatamente quando a reversão se torna possível. Ele afirma **estado do mundo**, não desta máquina —
> cruza a tag do upstream que contém o commit do `guard` (`782f5767`) com a versão publicada no npm —,
> e por isso roda em `ubuntu-latest` no CI, declarado em `EXECUTAR` do `run-local-gates.sh`.
>
> 🔴 **A frase acima fica**, porque ela é o registro do motivo: o contorno nasceu sem alarme, e foi o
> usuário quem pegou a falta, perguntando *"ficou algo pendente por aqui"*. Veredito **de 2026-10-06**:
>
> ```
> nenhuma tag do upstream contem o commit do guard · publicado: 9.2.0
> -> o contorno dos shims CONTINUA necessario.
> ```
>
> ✅ **Esse veredito CADUCOU em 2026-10-07**, e é a seção
> *"O contorno dos shims do npm foi REVERTIDO"*, acima, que descreve o estado atual. O alarme virou
> no dia seguinte, quando a `v9.3.0` saiu às 14:59 contendo o `guard`. **A citação fica datada em vez
> de apagada** — é o registro de que o alarme funcionou —, mas não leia o bloco de código acima como
> estado de hoje.
>
> **Duas guardas vieram de defeito medido no próprio gate**, e as duas valem além dele: `$?` depois de
> um `if` é o status do **`if`**, não da condição (o caso "versão fora da forma" saía verde); e a forma
> da leitura tem de ser validada **antes de qualquer ramo**, senão o ramo que não compara deixa passar
> leitura-lixo — verde por acidente, com o denominador impresso errado.

> ✅ **Este resíduo foi PAGO, em dois movimentos — e o parágrafo abaixo ficou falso no mesmo dia em
> que foi escrito.** Ele dizia que o remédio *"fica fora por decisão de escopo"*, e o remédio foi
> rodado horas depois. Fica datado, porque é o registro de que a dívida existiu:
>
> | quando | o que fechou | medido |
> |---|---|---|
> | 2026-10-06 | `trackfw update harness` — 7 CLIs de agente migrados (14 atualizados, 21 ignorados, 0 falhas) | avisos **17 → 3** |
> | 2026-10-07 | o sync da 9.3.1, com a correção da nossa [#530](https://github.com/kgsaran/trackfw/issues/530) | **5 → 3**, e `PowerShell is not covered` de 2 → 0 **pelo binário global** |
>
> 🔴 **A segunda linha fechou o escopo global pela via certa:** não foi contorno nosso, foi o produto
> corrigindo a causa. Medido pelo `trackfw` do PATH, não pelo da árvore — que é o que responde "todos
> os projetos desta máquina", e não só este.
>
> **Veredito de 2026-10-08:** `validate` **0 violações · 3 avisos**, e os 3 eram isenções declaradas por
> corte (`req_has_roadmap` e `req_done_open_criteria`), com `0 enforced`. 🔴 **Hoje são 4** — o
> quarto é o `project_foreign_write_windows`, do #567, e tem seção própria abaixo. `hoje` num
> arquivo que sobrevive ao dia é a forma mais fraca que este arquivo usa, e esta linha é a
> terceira a cair por ela.
>
> 🔴 **E ACONTECEU DE NOVO, duas vezes mais.** Terceiro movimento às 19:54 de 2026-10-07 (o sync do
> #536 trocou a linha pela polyglot do D11: `validate` **3 → 15**, os 12 novos de escopo global) e
> **quarto** às 08:41 de 2026-10-08 (o sync da 9.3.3 com a nossa #538: **3 → 13 → 3**).
>
> ### 🔴 A REGRA, e ela NÃO leva número de versão
>
> ```
> 1  sync                     o validate sobe: os CLIs globais ficam com a linha anterior
> 2  npm i -g trackfw@<a versao que CONTEM a linha nova>
> 3  trackfw update harness   os avisos voltam ao piso (hoje 3, isencoes por corte)
> 4  prova por efeito         bloqueia por Bash E por PowerShell; inofensivo passa
> ```
>
> **O passo 2 é derivado, nunca chumbado.** A tag que contém o commit da linha nova é o que decide:
> `git tag --contains <commit>` cruzado com `npm view trackfw version`. Rodar o harness com versão
> **anterior** reescreve a linha **velha** — que é exatamente o acidente que esta nota existe para
> impedir.
>
> 🔴 **Esta nota já errou por isso.** Entre 2026-10-07 e 2026-10-08 ela dizia, como instrução, *"a
> ordem é `npm i -g trackfw@9.3.2`"* — e **13 horas depois** a versão certa era a 9.3.3. Número
> chumbado numa regra apodrece por construção: é o mesmo diagnóstico que este arquivo faz da lista
> de scripts enumerada à mão (*"a lista NÃO se escreve à mão — ela se deriva"*), agora aplicado a
> uma sequência de comandos.
>
> **O padrão, com quatro ocorrências em dois dias:** toda vez que o upstream muda a *forma* da linha
> de hook, os CLIs globais ficam atrás e o `validate` acusa. Não é defeito nem esquecimento — é
> consequência de o escopo global viver **fora do git**. O que muda é só quantos avisos.
>
> ### ✅ QUINTA ocorrência, e a primeira EXECUTADA de ponta a ponta — 2026-10-22
>
> O sync do #595 levou o `validate` de **3 para 23 avisos** (20 de escopo global). A `v10.1.0`, tageada
> às 08:49 do dia seguinte, continha os **dois** commits que esperavam release — o `attention`
> (`28d6d018`, #591) e a linha `emulate -R sh` (`28665b30`, #595) —, e os quatro passos foram
> executados na ordem:
>
> ```
>                             ANTES            DEPOIS
> trackfw no PATH             10.0.0           10.1.0   (bash · PowerShell · cmd.exe)
> `trackfw attention`         unknown command  "Signal or clear board attention"
> validate (avisos)           23               3        <- o piso
> avisos "global scope"       20               0
> passo 3                     updated=10 skipped=25 missing=1 failed=0   (5 CLIs)
> ```
>
> **Passo 4, pela linha GLOBAL**, nos dois shells: `status` e `log` rc=0; `add -A`, `commit` e `push`
> rc=2, com `hookSpecificOutput`/`PreToolUse` na saída. E o sinal de atenção deixou de ser inerte,
> medido em `roadmap_dir` descartável.
>
> 🔴 **E uma ressalva minha sobre a ORDEM dos passos foi derrubada pela medição.** Eu afirmei que o
> sync seguinte tinha de vir antes do passo 3, para o harness não escrever a linha do binário
> publicado em vez da nossa. O discriminante foi **comparar os dois `settings.json`**: as duas formas
> da `v10.1.0` eram **idênticas** às da árvore, e o bump só toca `version.go`, `CHANGELOG.md`,
> `package.json` e `pyproject.toml`. Ressalva sobre ordem se confere comparando artefato, não
> raciocinando sobre ele.
>
> **E o sync seguinte (#596/#597) é o controle negativo da regra:** `validate` **3 antes · 3 depois**,
> zero de escopo global, porque **não havia linha de hook no intervalo**. A diferença entre os dois
> intervalos é exatamente isso — e é ela que faz do `3` um controle em vez de sorte.
>
> ### ✅ E com o TERCEIRO intervalo a regra virou PREDICADO, não observação — 2026-10-22
>
> Três intervalos medidos no mesmo dia, duas formas de resultado:
>
> | sync | `validate` | arquivo de hook no conjunto? |
> |---|---|---|
> | #595 | 3 → **23** (20 globais) | **sim** — `.claude/settings.json` +23 −23 |
> | #596/#597 | 3 → 3 | não |
> | #598/#600/#601 | 3 → 3 | não |
>
> 🔴 **O discriminante é a presença de `.claude/settings.json`, `.codex/hooks.json` ou
> `.gemini/settings.json` no conjunto do intervalo** — derivável por
> `git diff --name-only <base>..upstream/main` **antes** de mesclar. No terceiro sync eu previ
> `3 → 3` por aquela ausência e fechou.
>
> ### 🔴 E o `<base>` é a BASE DE MERGE — a minha leitura anterior NÃO serve, medido em 18/11/2026
>
> Eu ancorei o discriminante no commit da **última varredura** (`6b28e547`) em vez de
> `git merge-base HEAD upstream/main`, e ele deu o veredito **oposto** no mesmo acervo:
>
> ```
> 6b28e547..upstream/main      0 arquivo(s) de hook   ->  "o sync nao exige a tripla"
> $(git merge-base …)..main    3 arquivo(s) de hook   ->  exige
> ```
>
> 🔴 **E a causa é a mais traiçoeira possível: o `6b28e547` É o commit que traz a forma nova** (o
> #687, 15/11 19:01). Ancorar nele o põe **fora do próprio intervalo** — a âncora come o achado que
> ela deveria encontrar. Quem lê `0` conclui que não há tripla a pagar, e o `validate` cobra depois.
>
> **É a quarta vez que âncora errada engana neste fork**, e a primeira em que a âncora não era o
> dois-pontos: era a **minha própria leitura anterior**, tratada como se fosse a nossa base. O que
> decide não é quando eu olhei pela última vez; é o que a nossa árvore já tem.
>
> ```bash
> BASE=$(git merge-base HEAD upstream/main)
> git diff --name-only "$BASE"..upstream/main -- .claude/settings.json .codex/hooks.json .gemini/settings.json
> ```
>
> ### ✅ SEXTA ocorrência da regra da tripla — 18/11/2026, sync do #687/#688/#689
>
> O discriminante (ancorado certo) deu **3**, e o `validate` cobrou. A decomposição é o que vale,
> porque ela separa o que o sync conserta do que só a tripla conserta:
>
> ```
> binario DELE, na nossa arvore ANTIGA     20 avisos  =  3 isencoes + 17 D18 legacy
>   dos 17:  7 de PROJETO  +  10 de GLOBAL
> depois do sync                           13 avisos  =  3 isencoes + 10 D18 legacy
>   de PROJETO                              0   <- o SYNC os consertou: os arquivos vieram dele
>   `set +eu` em .claude / .codex / .gemini   8 · 5 · 7 ocorrencia(s)
> ```
>
> 🔴 **Em 18/11 o passo 2 estava BLOQUEADO, e por isso os 10 globais ficaram:** `npm view trackfw
> version` dava **11.7.0** e `git tag --contains 6b28e547` não devolvia **nenhuma** tag. Não era
> defeito nem esquecimento — é a propriedade já registrada de o escopo global viver **fora do git**.
>
> ✅ **E ela DESBLOQUEOU: a sexta ocorrência da tripla fechou em 23/11/2026 às 12:23.** Derivado em
> 01/12, pela própria regra, que é o que a torna regra:
>
> ```
> npm view trackfw version          11.9.1   ·  trackfw do PATH  11.9.1
> git tag --contains 6b28e547       v11.8.0 v11.8.1 v11.9.0 v11.9.1   <- o passo 2 abriu
> mtime dos 5 arquivos PS/POSIX     23/11/2026 12:23   <- o passo 3 rodou
> avisos de escopo global, hoje     0   (eram 10)
> ```
>
> 🔴 **O tempo verbal acima era o defeito, não o número.** *"Está bloqueado"* apodreceu sozinho e
> ficou **13 dias** afirmando o contrário do real, dentro da própria seção que manda derivar em vez
> de chumbar. *"Em 18/11 estava"* não envelhece. É a quarta vez que esta regra se cobra neste
> arquivo.
>
> **E a propriedade que o #687 entrega está medida por EFEITO, não lida do diff** — com a linha
> legacy que ainda vive no `~/.claude/settings.json` servindo de controle, no mesmo minuto:
>
> ```
> bash -eu   linha LEGACY (global, 195 bytes, sem `set +eu`)   status rc=127   push rc=127
> bash -eu   linha NOVA   (projeto, 333 bytes, com `set +eu`)  status rc=0     push rc=2
> ```
>
> 🔴 **`127` não bloqueia — só `2` bloqueia.** Sob `errexit`/`nounset` herdado, a linha antiga sai
> 127 **nas duas direções**: ela para de discriminar e **falha aberta**. A nova discrimina. Então,
> enquanto a tripla não rodar, a cerca deste projeto está coberta e a dos **outros** projetos desta
> máquina **não** — e a exposição continua latente só porque o hook real daqui não herda `errexit`,
> que é a mesma ressalva escrita em 14/11.
>
> **Controle negativo, pelo binário que o PATH entrega (11.7.0, anterior ao #687):** a forma nova
> funciona com binário antigo — `push` e `commit` saem **2**, `status` sai **0**. A forma nova não
> exige o binário novo, o que é o que torna a ordem sync-antes-de-tripla segura.
>
> **Consequência prática:** dá para saber se um sync vai exigir a tripla **antes** de rodá-lo, em vez
> de descobrir pelo `validate` depois. A regra dos quatro passos não muda; o que muda é que ela deixa
> de ser surpresa.

**Resíduo declarado em 2026-10-06, desde então pago:** os avisos do `validate` foram de **3 para 17**
com o merge, e os 14 novos eram de escopo **global** — o `settings.json` do Copilot CLI, os hooks do
Kiro e os scripts em `~/.trackfw/` ainda apontando para o `.sh` antigo. O remédio que o produto sugere
é `trackfw update harness`, que escreve em arquivo **do usuário**, fora deste repositório.

**No CI isto também custou um conserto**, e vale registrar porque a causa é a mesma: o job
`gates-locais` chamava `./bin/trackfw validate` por caminho, e a regra nova resolve `trackfw` no
**PATH** — em runner limpo não há nenhum, então o `validate` saiu 1 com duas violações
*"trackfw binary not found in PATH"*. Reproduzido local nas duas direções (PATH com `trackfw`: 0
violações; PATH curado `/usr/bin:/bin`: as mesmas 2 do runner). A forma adotada é a do **próprio
upstream**, que compila para `/usr/local/bin` em `trackfw-gate.yml` e `trackfw-validate.yml` — os dois
passaram no mesmo PR em que o nosso job reprovou, e a diferença era só esta.


> ✅ **Nesta máquina o ponto cego fechou.** Medido em 2026-10-05: `jq` está no `PATH`
> (`jq-1.8.2`, instalado em 2026-10-02), então o braço do `sed` **não é mais exercitado aqui**. O
> mecanismo descrito abaixo continua verdadeiro para qualquer máquina sem `jq`, e por isso a seção
> fica — mas **não leia mais "a cerca falha aberta" como estado desta máquina**.
>
> 🔴 **E a causa está sendo removida na raiz, não contornada.** O mantenedor abriu
> `feat/hooks-de-guard-executam-no-windows` (7 commits em 2026-10-04/05) portando os guards de shell
> para subcomandos Go — `trackfw guard git-branch` e `trackfw guard credential` —, com corpus de
> paridade de 170 cenários. O commit de 2026-10-05 10:35 diz, literalmente, *"LF separa segmento"*:
> é o mecanismo da nossa #507. Sem `.sh`, não há `jq` nem fallback por `sed` para falhar aberto.
> ✅ **Ela foi mesclada em 2026-10-06, como o [#527](https://github.com/kgsaran/trackfw/pull/527)**
> — e a medição que esta linha pedia **está no topo desta própria seção**, feita no PowerShell, que
> é o ambiente real do hook. 🔴 **Esta frase ficou dizendo "ainda não foi mesclada" por três dias,**
> **dentro de uma seção cujo cabeçalho já declarava a caducidade** — contradição interna no mesmo
> texto, achada em 2026-10-09 derivando o estado de cada PR citado (`gh pr view`: 15 citados, 15
> MERGED). A lição é de forma: **promessa em futuro sobre evento do upstream apodrece**, e a única
> que não apodrece é a datada no passado.

🔴 **Medido em 2026-10-02 e reportado na [#507](https://github.com/kgsaran/trackfw/issues/507).** Em
máquina sem `jq`, o `scripts/trackfw-git-branch-guard.sh` — o hook `PreToolUse` que bloqueia
`git commit`, `git push` e `git checkout -b` — **deixa passar** esses comandos quando eles estão na
**segunda linha ou depois** de um comando multilinha.

**O mecanismo, em três passos:**

1. O comando é extraído por `jq`, com fallback por `sed` quando `jq` não existe
   (`internal/generators/scaffold.go:1875-1879`; linhas 163-167 do script gerado).
2. O `sed` captura `\([^"]*\)` e **não desescapa nada**. Como JSON não admite newline literal dentro
   de string, todo comando multilinha chega com `\n` **literal** — uma linha só.
3. A segmentação **não quebra em `\n` literal, de propósito** (para não fatiar
   `-m "linha 1\nlinha 2"`). O multilinha inteiro vira **um segmento**, e quem decide é o primeiro
   token: se a primeira linha não for um git bloqueado, nada bloqueia.

**O `strip_heredoc_bodies` está correto** — ele preserva o texto cru quando a cerca não fecha. A falha
é **antes dele**, no desescape; heredoc é irrelevante.

**Medido por efeito com o script real, nas duas direções:**

| entrada (`tool_input.command`) | sem `jq` | com `jq` |
|---|---|---|
| `echo oi` + `\n` + `git push origin main` | **rc=0 — passa** | rc=2 |
| `echo oi` + `\n` + `git commit -m x` | **rc=0 — passa** | rc=2 |
| `echo oi` + `\n` + `git checkout -b feat/x` | **rc=0 — passa** | — |
| `echo oi ; git push origin main` (uma linha) | rc=2 | rc=2 |
| `git push origin main` + `\n` + `echo oi` | rc=2 | rc=2 |
| `git status` (controle negativo) | rc=0 | rc=0 |

As duas últimas são o discriminante: **mesma intenção, só a forma de separação muda**, e o guard só vê
o primeiro token do segmento único. O teste do upstream que pega isso é o
`TestGitBranchGuard_UnterminatedHeredocBeforeRealPush_StillBlocks`, que reprovava aqui e **passa**
depois do `jq` (`PASS`, 5,63 s).

**O `jq` foi instalado nesta máquina em 2026-10-02** (`winget install jqlang.jq`, 1.8.2). 🔴 **E isso
só vale da próxima sessão em diante:** o `winget` acrescenta o diretório ao **PATH do usuário**, e
processo já iniciado não o vê — medido, o PowerShell da sessão da instalação continuou sem achar o
`jq` pelo nome. As medições da coluna "com `jq`" foram feitas **prependando** o diretório ao `PATH`,
que é o que uma sessão nova herda.

**Por que isso sobreviveu no upstream, e não é sorte:** o braço do `sed` **nunca é exercitado em CI** —
`internal/generators/git_branch_guard_test.go` tem **zero** ocorrências de `jq`, e nenhum job do
`.github/workflows/` mascara o `jq`. O irmão `trackfw-attention-signal.sh` faz o certo: fallback por
`python3 -c "import json; json.load(...)"`, com o `TestAttentionScripts_FallbackWithoutJQ` montando um
`PATH` curado sem `jq`. Correção e forma de teste já existem no repositório, em outro arquivo.

**Sítio único, conferido:** só o `git-branch-guard` tem o padrão `jq`-ou-`sed` sobre `tool_input`.

🔴 **Isto não é permissão para contornar o hook.** A falha é conhecida e **não se usa** — nem para
destravar trabalho, nem para medir. Em 2026-10-02 o `git worktree remove` recusou um worktree e o
caminho foi `core.longpaths`, não o `--force` que o hook bloqueia; o mesmo critério vale aqui.

## 🔴 E o matcher nunca cobriu a ferramenta `PowerShell` — 53 dias de porta aberta

**Isto não é consequência do #527.** O #527 trocou o **conteúdo** do hook; o que estava errado é a
**porta pela qual ele é chamado**, e está errada desde **2026-08-15 08:47**, no
[#169](https://github.com/kgsaran/trackfw/pull/169) do upstream — *"bloqueio técnico de git bruto por
subagente nos 7 runtimes"*, o commit que introduziu `"matcher": "Bash"`.

No Windows o Claude Code roda comando pela ferramenta **`PowerShell`**, e o matcher é casado contra o
**nome da ferramenta**. Medido por efeito em 2026-10-07, mesma árvore, mesmo comando, só a ferramenta
mudando:

| | resultado |
|---|---|
| `git commit --dry-run` pela ferramenta **Bash** | `PreToolUse:Bash hook error` — bloqueia |
| o mesmo pela ferramenta **PowerShell** | 🔴 **EXECUTOU** — `nothing to commit`, rc=1 |
| o mesmo pela **PowerShell**, com o matcher corrigido | `PreToolUse:PowerShell hook error` — bloqueia |
| `git status` e `git log` pela **PowerShell**, corrigido | rc=0 e rc=0 — **controle negativo** |

🔴 **Só não houve dano porque o `--dry-run` era de propósito.** Um `git commit -m x` ali teria
commitado na `main` **sem PR** — exatamente o que a cerca existe para impedir.

**Precisão importa, e a borda é estreita:** a cerca **não** estava inerte em geral. Pela ferramenta
`Bash`, que é o caminho usado quase sempre, ela sempre disparou. O descoberto era o caminho
`PowerShell` — e é por isso que 53 dias passaram sem ninguém notar: **o furo não aparece no caminho
que se exercita.** Medir a cerca pelo caminho confortável é o mesmo erro de forma do braço do `sed`
que nunca era exercitado em CI.

**O achado é do mantenedor**, no [#528](https://github.com/kgsaran/trackfw/pull/528) (ML-5A), medido
com transcript em VM. A correção aqui é **byte a byte a dele** — conferida contra o blob do head
`aa9faab4`, com `cmp` idêntico —, então a divergência de produto era temporária e **convergente**.
✅ **O #528 mesclou em 2026-10-07 e a previsão se confirmou:** o sync não achou conflito no
`.claude/settings.json`, exatamente porque a nossa correção era byte a byte a dele. O `cmp` antes
do merge é o que tornou a previsão verificável em vez de esperança.

**E o ML-5D dele NÃO nos atinge**, medido no mesmo dia. Ele relata um `trackfw` velho em `~/bin`,
posto na frente do PATH pelo perfil de login do Git Bash, fazendo o hook falhar aberto:

```
~/bin                        so trackfw-go.exe        <- nome DIFERENTE, nao sombreia
bash -lc 'command -v'        %APPDATA%/npm/trackfw    -> 9.2.0
`guard --help` nesse         rc=0, imprime a ajuda    <- e o .exe da arvore, COM guard
```

O contorno dos shims continua de pé, com os três `*.pre-guard-bak` intactos.

**O `~/.claude/settings.json` tinha os mesmos dois matchers**, e ali a exposição é maior — ele governa
todos os outros projetos. Foi corrigido **fora do git**, por ser arquivo do usuário (backup em
`settings.json.pre-matcher-20261007-1315`; LF preservado, 0 bytes CR antes e depois). 🔴 **Limite
declarado:** essa metade foi verificada por **leitura e validade de JSON**, não por efeito — aqui o
settings do projeto cobre o mesmo matcher, então medir o global exige sessão em outro projeto.

### Resíduo do sync do #528: dois avisos que o próprio produto produz e não limpa

O `validate` do #528 ganhou a regra `validateClaudeGuardHookMatcherWarningsInFile`
(`internal/validator/validator_credential_guard.go`), que avisa para **todo** grupo de hook com
comando de guard cujo matcher não contenha `PowerShell`. O nosso `.claude/settings.json` já está
corrigido nos dois grupos de shell — e **os avisos continuam**, porque apontam para os grupos
`"Read"` e `"Write|Edit"`, que são do guard de **credencial** e cujo matcher é deliberadamente outro
(`ADR-2026-08-06` emenda 7, que existe porque extração por leitura direta nunca passava pelo hook).

**Medido por efeito em 2026-10-07, com o MESMO binário nas duas direções, em fixture limpa:**

```
init limpo, dedup ARMADO (guards globais instalados)   0 grupos com guard   <- INCONCLUSIVO
init limpo, dedup desarmado (HOME isolado)             6 grupos com guard
   PreToolUse e PostToolUse:  Bash|PowerShell · Read · Write|Edit
validate sobre essa saida                              2 avisos "PowerShell is not covered"
trackfw update  (o remedio que a mensagem sugere)      settings.json NAO muda um byte (cmp)
validate depois do update                              os MESMOS 2 avisos
```

🔴 **O aviso dispara na saída canônica do próprio produto, e o remédio que ele indica não o limpa** —
então em projeto de Windows ele nunca vai a zero. É ruído permanente, não sinal, e ruído permanente é
o que faz aviso deixar de ser lido.

**O limite honesto, e ele desarma a leitura alarmista:** o remédio é **inerte, não danoso**. O
`update` **não** migra o grupo `Read` para `Bash|PowerShell` — o que destruiria a cobertura do tool
`Read` que a emenda 7 acrescentou de propósito. A primeira leitura da mensagem sugeria esse risco; a
medição o afasta.

🔴 **E a primeira tentativa de falsificação foi INCONCLUSIVA por contaminação de ambiente.** Com os
guards globais instalados nesta máquina, o `init` omite os grupos de projeto por dedup
(`ROADMAP-2026-08-17` Wave 2/ML-2B, para o guard não disparar duas vezes). Sem isolar o `HOME`, a
fixture não reproduz o que se quer medir — e a leitura ingênua seria *"o produto não escreve esses
grupos"*, que é falso. Mesma classe da armadilha do controle contaminado pelo PATH, já registrada na
seção dos gates de PATH curado.

**Os avisos do `validate` aqui foram de 3 para 5 com este sync**, e os 2 novos são exatamente estes.

## 🔴 `PSModulePath` faz a cerca falhar ABERTA, e a nossa linha é a forma afetada — achado 5-A do red team dele, em 17/11/2026

Achado **dele**, no red team que **reprovou** a `REQ-2026-11-15` (laudo de 481 linhas,
`docs/portabilidade/2026-11-17-red-team-req-2026-11-15-windows.md`), e **aceito por ele como
residual** no commit `1e60bfb4`. Medido na máquina dele, com `-NoProfile` explícito e **dois
braços**:

```
modulo PS em diretorio do PSModulePath exportando
  function trackfw { $global:LASTEXITCODE = 0; return }

Arm A  binario no PATH    + modulo    ->  rc=0   FAIL-OPEN
Arm B  binario AUSENTE    + modulo    ->  rc=0   (sem "not recognized" na saida)
```

🔴 **`-NoProfile` não protege, e isso é o ponto:** ele suprime script de perfil, **não** a resolução
de módulo. O auto-loading do PowerShell é independente dele — então a defesa que fecha o ataque *de
perfil* (o Codex 0.169 passa `-NoProfile`, medido no `d9ef0614` dele) **não alcança este vetor**.

### A nossa linha é a polyglot do #536, e o `2*!!` não barra isto

Lido do nosso `.claude/settings.json` (**5** formas, 4 grupos com guard) e do
`~/.claude/settings.json` (**2** formas, 2 grupos cada):

```
trackfw guard credential; LASTEXITCODE=$((2*!!$?)); $LASTEXITCODE=2*!!$LASTEXITCODE; exit $LASTEXITCODE
```

O `2*!!` converte **qualquer não-zero em 2** — e **`0` continua `0`, de propósito**, porque é assim
que comando inofensivo passa. Um `trackfw` sombreado que devolve 0 atravessa a linha inteira:
`2*!!0` é `0` nas duas pernas, e o `exit 0` libera.

🔴 **Declarado: isto é DERIVAÇÃO da aritmética da nossa linha, não medição por efeito aqui.** E a
razão de não haver medição está escrita de propósito, porque ela é decisão e não lacuna: **não se
constrói aqui um artefato que neutraliza a cerca**, nem para medir a nossa própria. A medição que
existe é a dele, em VM, com os dois braços acima.

### O achado companheiro: o `write-scope` NÃO protege caminho global

`RunWriteScope` chama `findProjectRoot` no alvo do `Write`. `writescope.go` congela
`.codex/hooks.json` **relativo ao root de um projeto trackfw** — então um alvo fora de qualquer
projeto com `trackfw.yaml` devolve `found=false` e o guard **libera**:

```
Write  ->  ~/.codex/hooks.json            NAO barrado
Write  ->  ~/.claude/settings.json        NAO barrado
Write  ->  diretorio do PSModulePath      NAO barrado   (mesmo controle, ou falta dele)
```

🔴 **A segunda linha é exatamente o arquivo que corrigimos à mão em 2026-10-07**, e cuja verificação
este arquivo já declara ter sido *"por leitura e validade de JSON, não por efeito"*. É a terceira
propriedade do escopo global registrada aqui — ele vive **fora do git**, fica atrás a cada sync, e
agora está medido que **o guard também não o cobre**.

**E é por isso que ele aceitou o 5-A como residual**, com a razão escrita: a injeção no
`PSModulePath` **não oferece capacidade além da escrita direta a caminho global** — as duas exigem
write local que o trackfw já não controla. Não é alívio; é escopo.

### A correção candidata é dele, e pede VM

```
& (Get-Command trackfw -CommandType Application).Source guard credential
```

`-CommandType Application` força a resolução ao **binário externo**, ignorando função de módulo.
🔴 **Não aplicamos aqui**: a linha de hook é gerada pelo produto, então mudá-la à mão criaria
divergência que todo sync pagaria — e o sítio é dele. O que muda do nosso lado é só **saber**.

### O derivável, para não depender desta seção

```bash
python -c "import json;d=json.load(open('.claude/settings.json'));print(sorted({h['command'] for g in sum(d['hooks'].values(),[]) for h in g['hooks'] if 'guard' in h['command']}))"
```

Linha que resolve `trackfw` **pelo nome** está exposta ao vetor; linha que resolva por
`-CommandType Application` (ou por caminho absoluto) não está. Hoje são as do nome.

**Limite declarado:** o terceiro achado do laudo — três padrões que o gate `internal/winskips` não
vê (`switch` sem tag, `goos := runtime.GOOS` em variável local, e `continue` em ramo de Windows) — é
**interno ao produto dele**, com varredura dando **zero ocorrências** na árvore hoje. Não é exposição
nossa, e está citado só para que a próxima leitura do laudo não o confunda com os dois de cima.

## `HOME` ≠ `%USERPROFILE%` desliga a cerca GLOBAL em silêncio — aqui a exposição é zero, medida

### ✅ CONFIRMADO em 2026-10-15, com a regra `home_divergence_windows` no produto

Ele mesclou o [#562](https://github.com/kgsaran/trackfw/pull/562) às 10:27 e fechou a REQ pelo
[#563](https://github.com/kgsaran/trackfw/pull/563) às 13:20 — **45 arquivos de produto** no sync,
`validate 0 antes · 0 depois`.

🔴 **E silêncio tem duas causas, então a sonda separa "premissa satisfeita" de "regra inerte"** —
com `HOME` apontado para outro lugar **só no processo da medição**, nunca no ambiente:

```
HOME normal      rc=0 · 3 avisos · 0 ocorrencias de "differs from the OS home"   <- o nosso caso
HOME divergente  rc=0 · 4 avisos · 1 ocorrencia                                  <- a regra esta VIVA
```

A mensagem dele é mais honesta que a nossa medição de ontem: ela **nomeia os dois caminhos**,
declara *"Claude Code reads the OS home (measured)"*, diz que os CLIs **inferidos** (Codex, Gemini,
Cursor, Copilot, Kiro) ficam sob `HOME` **até serem medidos**, e que o **Windsurf não foi medido**.
É **aviso**, não violação — `rc=0` nas duas direções.

🔴 **O meu contador saiu errado na primeira passada, e a causa é de forma.** Eu contei
`grep -ciE 'divergen|inert'` — o vocabulário do **nome** da regra — e a mensagem diz *"differs from
the OS home"*. O contador devolveu **0** com o aviso impresso duas linhas acima. Mesma família do
`grep -iE 'falh|✗'` que jogou fora a linha `FAIL <gate> exit=2` porque o script escreve a palavra em
inglês: **o discriminante é o texto medido, nunca a palavra que eu suponho que ele usa.**

**O dia dele vale como forma, não só como conteúdo:** 14 commits em 6 h, e **dois bloqueios de
revisão** — `hefesto-tf` (B1: *"o aviso chama guard ativo de inerte"*; B2: *"skill global sob
`HOME`"*) e `hades-tf` (R-3: *"relato de inerte com `CLAUDE_CONFIG_DIR`"*). Os três achados são a
**mesma classe** — afirmar "inerte" sobre guard que está ativo —, e os dois revisores recusaram. O B2
é *"mesma causa, outro sítio"* e virou **ML na REQ vigente**, não REQ nova: a Regra Dura de Causa
Raiz aplicada no repositório dele.

**E ele declara a CARGA DA MÁQUINA ao lado do `make quality EXIT=0` (347 OK / 0 FAIL, carga 8,3).**
Vale copiar: é a resposta direta ao que nos custou os 678 s e os 583 s — número de wall-clock sem o
estado da máquina ao lado não é medida.

Achado **dele**, medido em VM nos três terminais e mesclado em 2026-10-14 pelo
[#561](https://github.com/kgsaran/trackfw/pull/561)
(`docs/portabilidade/2026-10-14-guard-global-home-userprofile-vm.md`, 408 linhas). É o **item 1** da
tabela de suporte a Windows dele, que um dia antes estava declarado *"não medido"*.

**O mecanismo, e ele é de sistema operacional:**

```
HOME != USERPROFILE
  trackfw instala o guard   em  HOME/.claude/settings.json
  trackfw AUDITA            em  HOME/.claude/settings.json   -> 0 violacoes, "saude"
  o Claude Code LE          em  USERPROFILE/.claude/settings.json  -> NAO EXISTE
```

O binário nativo resolve o home pela API do Windows e **ignora `HOME`**; o `trackfw` segue a
variável. 🔴 **Guard instalado do ponto de vista do trackfw e ausente do ponto de vista do consumidor
real** — e o `validate` diz que está tudo bem. Ele confirmou com `claude --debug-file` em Git Bash,
PowerShell e `cmd.exe`: *"Broken symlink or missing file encountered for settings.json at path:
C:\Users\Lab\.claude\settings.json"*.

**Medido nesta máquina em 2026-10-14, e a exposição é ZERO:**

```
HOME                  /c/Users/louri
USERPROFILE           C:\Users\louri
realpath dos dois     c:\users\louri        <- o MESMO diretorio
guard global          1 arquivo · 4 grupos com `trackfw guard`
```

O Git Bash usa a forma POSIX **do mesmo diretório**, então não há divergência física — exatamente
como no padrão da VM dele.

🔴 **O limite é o que importa: a condição é de CONFIGURAÇÃO, não de plataforma.** Basta alguém
apontar `HOME` para outro lugar — o caso do issue #216 que ele cita — e a cerca de **todos** os
projetos desta máquina fica inerte **sem que nada acuse**. A comparação que detecta é a de caminho
**real**, não a das strings: aqui `/c/Users/louri` e `C:\Users\louri` são textos diferentes e o mesmo
diretório, então comparar literal daria divergência falsa.

**Não virou gate nosso**, e por duas razões: o sítio é do produto e ele já está consertando (branch
`fix/guard-global-segue-o-home-que-o-agente-le`, ADR *"o guard global é gravado e auditado no home
que aquele CLI lê"*, com aviso de divergência); e um gate que compara duas variáveis num estado que
hoje é correto passaria descrevendo o vazio. O que fica é a **derivação escrita acima**, para quem
precisar refazer em dois comandos.

## A cópia do `trackfw` no PATH ficava atrás a cada sync — e o `--version` não acusa

Fechado em 2026-10-07 por duas peças, e a divisão de trabalho entre elas é a decisão:

| peça | o que faz | onde |
|---|---|---|
| passo no `upstream-sync.sh` (`refaz_copia_do_path`) | **age**, no momento em que a defasagem é criada | roda no sync |
| `scripts/check-copia-do-path-esta-atras.sh` | **acusa**, para quem queira conferir fora desse momento | `FORA` do agregador, com motivo |

🔴 **O problema:** desde o [#527](https://github.com/kgsaran/trackfw/pull/527) os hooks de guard chamam
`trackfw guard <nome>` **resolvido no PATH**, e aqui o PATH entrega uma **cópia** do binário da árvore.
O `upstream-sync.sh` reconstruía `bin/trackfw` e `bin/trackfw.exe` (AC5) e **não** refazia a cópia —
então a cada sync a cerca de **todos** os projetos desta máquina passava a rodar por código velho, em
silêncio.

**E o teste óbvio não detecta.** Medido com a cópia de 06/10 22:17 e a árvore de 07/10 14:32:

```
trackfw --version  (copia velha)    trackfw 9.2.0
trackfw --version  (arvore nova)    trackfw 9.2.0     <- MESMA string
cmp dos dois binarios               DIFEREM (20.439.040 vs 20.459.520 bytes)
regra nova do #528 pela copia       0 avisos          <- velho
regra nova do #528 pela arvore      2 avisos          <- novo
```

O `--version` não se move porque o #527 e o #528 entraram **depois** da tag `v9.2.0`. O discriminante é
o **conteúdo**, e a confirmação é por **efeito**.

### Três propriedades do passo, cada uma por uma falha medida

1. **Só age quando o contorno está em vigor** — há shim `*.pre-guard-bak` ao lado do destino. Em
   máquina sem o contorno não existe cópia gerida, e copiar seria invadir o PATH de alguém.
2. 🔴 **`cp` falha com `Device or resource busy`, e isso foi medido** — o `.exe` estava em uso por uma
   chamada de `guard` que acabara de rodar, e a restauração falhou **deixando o PATH com o binário
   velho**. O remédio é renomear o ocupado e copiar no lugar, que o Windows permite com `.exe` em uso.
   Sem esse braço, o passo erraria exatamente no caso que ele existe para cobrir.
3. **Verifica por efeito e RESTAURA se falhar** — `cmp` mais `guard --help` pelo caminho de destino.
   Cópia quebrada é pior que cópia velha: o guard ausente faz o hook **falhar aberto**, e aí não há
   cerca nenhuma.

**Falsificado nas duas direções, com o binário velho de verdade** (não sintético):

```
copia ja igual        -> "copia do PATH ja em dia"
copia atrasada        -> "refeita e verificada ... guard --help rc=0"
                         cmp independente: byte a byte a arvore
                         o gate: "em dia"
residuo               trackfw.exe.pre-sync-bak  (backup ROLANTE, um so)
                         nenhum trackfw.exe.ocupado-*
```

### Por que o gate fica FORA do agregador

O agregador roda em `ubuntu-latest`. Lá não há `%APPDATA%/npm`, o contorno não está em vigor e **zero**
cenário seria exercitado — gate que passa descrevendo o vazio é o defeito que o próprio
`run-local-gates.sh` existe para fechar. Mesmo precedente, pelo mesmo motivo, do
`check-platform-predicates.sh`.

🔴 **Por isso o instrumento automático é o passo, não o gate.** O gate torna a propriedade
*verificável*; quem a *mantém* é o passo.

### 🔴 Mas ele roda no CI — no job de Windows, e eu só descobri pelo vermelho

A primeira versão deste trabalho afirmava *"o gate não roda em CI, por desenho"*. **Era falso**, e o
CI cobrou: o `check-orphan-gates.sh` do **upstream** reprova todo `scripts/check-*.sh` **sem
consumidor**, e `FORA` do agregador não conta como consumidor — a lista é deliberadamente **sem
`.sh`**, e o gate dele procura o basename.

```
parity-other-gates   check-orphan-gates: FAIL — one or more check-*.sh scripts have no consumer
parity               cascata: reprova porque um `needs` dele falhou
```

**E o remédio já estava escrito no nosso próprio `local-gates.yml`**, no comentário do job
`gates-windows`, posto quando o `check-platform-predicates.sh` passou pelo mesmo aperto:

> *"a saída honesta é dar a ele o consumidor que faltava, no sistema operacional para o qual ele
> existe — não citá-lo em algum arquivo para o grep achar."*

🔴 **O que o passo do Windows afirma não é "o gate rodou".** Num runner não existe `%APPDATA%/npm`
nem o contorno, então o único veredito honesto ali é **N/A** — e o passo **reprova se a saída não
contiver `N/A`**. Ou seja: ele afirma o AC4 (premissa ausente produz N/A nomeado, nunca veredito) num
lugar onde a premissa está **genuinamente** ausente, em vez de num caso sintético. Medido antes de
subir, com a árvore sem `bin/trackfw`:

```
arvore : bin/trackfw  (existe: nao)
N/A: o binario da arvore nao existe — rode o build antes de medir
-> N/A: nada afirmado aqui. NAO leia isto como 'em dia'.          rc=0
```

**A lição, e ela é sobre leitura, não sobre YAML:** o comentário que resolvia isto estava no arquivo
que eu ia editar, e eu projetei o gate sem lê-lo. O custo foi um CI vermelho em dois jobs.

### Uma armadilha do MSYS que pegou o meu próprio gate

A primeira versão do resolvedor testava o nome **sem extensão** primeiro, e passou:

```
ls -1 .../npm                            trackfw.exe   (nao ha 'trackfw' pelado)
[ -f .../npm/trackfw ]                   VERDADE       <- o MSYS mente
Test-Path -LiteralPath .../npm/trackfw   False         <- o Win32 nega
```

O gate imprimia um caminho **que não existe**, e a comparação de bytes funcionava por acidente, pelo
mesmo fallback do MSYS. O `.exe` passou a ser tentado primeiro. É a mesma família de
`msys-mente-sobre-o-que-criou`, agora dentro de um instrumento nosso.

## 🔴 BREAKING da 10.0.0: `branch new` cria da branch padrão do REMOTO, e num repo sem `origin` ele FALHA

O [#585](https://github.com/kgsaran/trackfw/pull/585) (`REQ-2026-09-12`) mudou o ponto de partida:
`trackfw branch new` passa a **buscar o `origin` e criar de `origin/<branch padrão>`**, em vez do HEAD
corrente. `--from HEAD` reproduz o antigo; `--from <ref>` aponta para qualquer um.

**O contrato está medido, não lido** — os 12 E2E dele rodados aqui com o binário 10.0.0:

```
go test ./internal/commands -run "TestBranchNewBase|TestBranchNew_From" -v
  PASS 12 · SKIP 0 · FAIL 0 · 46 s
```

| caso | o que o teste afirma |
|---|---|
| padrão | cria de `origin/<default>`, inclusive para `chore/` |
| `--from HEAD` | preserva os commits do HEAD corrente |
| fetch falha | **avisa e cria assim mesmo** (sai 0) |
| **sem `origin`** | 🔴 **sai ≠ 0**, com mensagem acionável e sem vazar erro cru do git |
| upstream tracking | **não** é configurado na branch nova |
| `--from -<algo>` · `--from ext::…upload-pack` | recusados (injeção) |
| `--from <tag>` · `--from <sha>` | resolvidos |

### 🔴 Onde isto morde NESTA máquina, medido em `ferramentas/`

```
project_management   remotes=[NENHUM]   branch=main
  -> branch new FALHA ali. O remedio e `--from HEAD`.

cartao_fornari       remotes=[origin]   branch=feat/implantacao-homologacao
  -> a branch nova passa a nascer de origin/main, nao daquela feat/.
```

A primeira linha é a que surpreende: o `ferramentas/CLAUDE.md` registra `project_management` como
*"sem remote no GitHub, trabalho local só"* — e o comando que sempre funcionou ali passa a sair
≠ 0. **Não é defeito**: é a decisão nova encontrando um repositório que nunca teve `origin`.

A segunda é o caso que o usuário nomeou: **working tree parado numa branch velha**. Antes, a branch
nova herdava o estado daquela; agora nasce de `origin/main`. Na maioria das vezes isso **conserta**
um erro silencioso — foi exatamente o que me aconteceu em 2026-10-19, quando criei a branch do sync
da 10.0.0 de dentro do head de um PR vermelho. O custo está no caso inverso: quem **quer** empilhar
branch precisa escrever `--from HEAD`, e o padrão não avisa que mudou de base.

**Limite declarado:** os repositórios do Méllea **não** foram inspecionados — lá a regra desta casa
manda invocar a skill `modo-lourival` antes de agir, e a pergunta é a mesma nos dois casos: o repo
tem `origin`, e o HEAD está parado numa branch velha?
## ✅ `git add -A` está BLOQUEADO desde o #576, e AQUI TAMBÉM desde 2026-10-21 — quem decide é o binário do PATH

O [#576](https://github.com/kgsaran/trackfw/pull/576) (19:10 de 2026-10-17, `REQ-2026-09-05`) fez o
guard recusar **staging com escopo implícito**, ligado por padrão. **Medido por efeito com o binário
da árvore**, com o payload real do hook e o `rc` lido sem cano:

| comando | rc | |
|---|---|---|
| `git add -A` | **2** | bloqueia |
| `git add .` | **2** | bloqueia |
| `git add -u` | **2** | bloqueia |
| `git add --all` | **2** | bloqueia |
| `git add -A -- .` | **2** | bloqueia — o `--` não salva |
| `git add docs/x.md` | 0 | passa — caminho explícito |
| `git add -A docs/` | 0 | passa — **`-A` COM pathspec é pathspec** |
| `git status` | 0 | passa — controle negativo |

A penúltima linha é a que a leitura ingênua erra: `-A` sozinho é o que ofende, não a flag. A memória
do `hades-tf` dele diz o mesmo (`project_git_add_A_with_pathspec_equals_pathspec`).

**A mensagem do guard ensina a saída:**

> *enumerate antes o que vai estagiar com `git status --short`, depois estagiar por caminho
> explícito: `git add <arquivo1> <arquivo2> ...` e commitar com `trackfw commit -m ...`*

### 🔴 E a previsão escrita ANTES do merge acertou o veredito e ERROU o prazo

Eu previ, às 15:31, que *"se o guard recusar escopo implícito, a linha do sync para de funcionar e o
laço trava no commit"* — e nomeei as saídas (a) e (b). **Deu (b)**: o `git add -A` é recusado.

🔴 **O que a previsão não antecipou é QUANDO.** O hook chama `trackfw` **resolvido no PATH**, e aqui
o PATH entrega a **9.7.0 publicada**, que é anterior ao #576. Medido no mesmo minuto, com os mesmos
payloads:

```
binario do PATH (9.7.0)   git add -A  ->  rc=0   <- passa; nada quebrou hoje
binario da arvore (#576)  git add -A  ->  rc=2   <- bloqueia
```

**O travamento chega com a próxima release**, no passo 2 da tripla (`npm i -g`). É a mesma lição já
registrada na seção do ponto cego do PATH: *a cerca é a do binário que o PATH entrega*, não a do
código que acabou de mesclar.

**O procedimento daqui mudou de saída, sem esperar a release:** estagiar por caminho explícito,
derivando a lista de `git status --short`. 🔴 **Não se contorna o hook** — a ordem é permanente, e
conveniência de sync nunca foi exceção.

> ### ✅ A previsão CUMPRIU-SE em 2026-10-21, e o gatilho foi o passo 2 da tripla
>
> O PATH passou a entregar a **10.0.0**, que contém o #576 (tag `a21b8ff1`, de 18/10 — posterior ao
> merge do #576, às 19:10 de 17/10). **Medido por efeito pelo binário do PATH**, com o payload real
> do hook e o `rc` lido sem cano:
>
> | | rc | |
> |---|---|---|
> | `git add -A` · `git add .` | **2** | bloqueia |
> | `git add docs/x.md` | 0 | caminho explícito passa |
> | `git add -A docs/` | 0 | **`-A` COM pathspec é pathspec** |
> | `git status` | 0 | controle negativo |
>
> 🔴 **A linha do `-A` com pathspec é a que a leitura ingênua erra**, e por isso ela está medida nas
> duas direções: o que ofende é o escopo implícito, não a flag.
>
> **O procedimento não muda**, porque ele já era o certo antes da release: estagiar por caminho
> explícito, derivado de `git status --short`. O que mudou é que agora o hook cobra.

## ✅ O guard bloqueava leitura benigna aqui — FECHADO pelo sync, e o critério de morte DISPAROU

> ### ✅ Fechado em 07/11/2026 às 14:4x, pelo sync do #672/#673 — e a seção previu o próprio fim
>
> O critério derivável escrito no fim desta seção **disparou na primeira oportunidade**, e a
> previsão que ela carregava foi confirmada por efeito:
>
> ```
> token literal na fixture                 1  ->  0
> guard do PATH sobre o glob               rc=2  ->  rc=0
> o comando que era BLOQUEADO, no hook real   grep -n foo internal/guard/*.go   rc=0
> binario do PATH                          11.5.0 ANTES e DEPOIS   <- nao mudou
> ```
>
> 🔴 **A última linha é a prova do discriminante**, e é por ela que esta seção vale lida: o bloqueio
> caiu com o binário **parado em 11.5.0**. Quem decidia era a **fixture**, exatamente como medido —
> e eu havia publicado ao usuário que o conserto viria do `npm i -g`, que era o remédio **errado**.
>
> **O que FICA desta seção** é o discriminante (mesmo binário, duas árvores), a divisão
> sync/`npm i -g` e o escopo como discriminante de sonda. **O que SAI** é a afirmação em presente —
> a forma que a seção do macOS aprendeu a ter depois de ser apagada e remedida do zero.
>
> **E a D3 dele cobriu o PEM, não o JWT**, medido no mesmo minuto: `eyJ` continua literal na fixture,
> **2 ocorrências antes e depois** do sync. Não é defeito aberto — leitor coberto sobre aquele
> arquivo sai `rc=0` nos dois binários, logo o detector de JWT pede mais que o prefixo —, mas a
> assimetria está registrada para quem for ler a D3 como "as fixtures deixaram de disparar".
>
> **Transiente declarado, não reproduzido:** o `PostToolUse` do próprio comando do sync foi bloqueado
> com *"possible JWT detected in tool payload"*. **Quatro sondas com o payload exato, nos dois
> binários, deram `rc=0`** — causa desconhecida, declarada, como no caso do `validate 1 antes · 0
> depois`. Ele bloqueou um **PostToolUse**, ou seja, o comando já havia rodado: não houve cerca
> falhando aberta, e o sync não foi afetado.

**A medição que originou a seção, em 07/11/2026**, no caminho real (pela ferramenta `Bash`, não por
sonda):

```
grep -n foo internal/guard/*.go
  -> PreToolUse:Bash hook error
     blocked - possible PEM private key detected in tool payload.
```

🔴 **A mensagem é falsa no ponto que importa:** não há credencial no payload. O padrão está em
`internal/guard/credential_patterns_test.go`, uma fixture que o **glob casou**.

### O escopo é o discriminante, e sonda no escopo errado responde outra pergunta

O default de projeto é `warn`; o de `--global` é `block` — lido no `--help`, não suposto. Os dois
grupos existem no nosso `.claude/settings.json`, e **o que dispara no caminho real é o que
bloqueia**:

| payload | projeto | `--global` |
|---|---|---|
| `grep -n foo internal/guard/*.go` | rc=0, avisa | **rc=2, bloqueia** |
| `grep -rn foo internal/guard` | rc=0 | rc=0, silêncio |
| `git status` | rc=0 | rc=0 — controle negativo |

A primeira medição desta linha saiu `rc=0` e pareceu contradizer o relato do mantenedor. Não
contradizia: estava no escopo de projeto.

### 🔴 O conserto do BLOQUEIO vem do sync; o do TEXTO vem do `npm i -g`. São independentes

O [#672](https://github.com/kgsaran/trackfw/pull/672) foi mesclado em 07/11 11:48 e publicado na
**11.5.1**. A leitura ingênua — e eu a publiquei ao usuário antes de medir — é que o binário novo
destrava a leitura. **Ele não destrava.** Medido com o binário 11.5.1 compilado em worktree
descartável:

```
binario 11.5.1, cwd = NOSSA arvore    rc=2  BLOQUEIA
binario 11.5.1, cwd = arvore DELE     rc=0  passa
token literal na fixture              nossa 1  ·  upstream/main 0
```

**Mesmo binário, duas árvores, vereditos diferentes** — então o que decide é a **fixture**, não a
versão. A decisão **D3** da `ADR-2026-11-06` dele é literalmente este caso (*"o repositório que
desenvolve o guard não pode bloquear quem trabalha nele"*): as fixtures passaram a montar o token em
tempo de execução, e isso chega pelo **sync**.

O que o `npm i -g` entrega é a **atribuição**, e só ela:

```
11.5.0   ... detected in tool payload.
11.5.1   ... detected in file internal\guard\credential_patterns_test.go referenced by the command.
```

🔴 **Ganho real, mas não é o conserto do bloqueio.** Os dois passos são independentes e nenhum
substitui o outro. **A versão não se escreve como critério** — ela se deriva, pela regra da tripla:
`npm view trackfw version` cruzado com `git tag --contains <commit>`.

### O silêncio da forma recursiva é DECISÃO, não acidente

**D2** do mesmo ADR: a segunda camada **não lê diretório recursivamente**, por custo — na raiz seria
o repositório inteiro a cada chamada de ferramenta. A cobertura é arquivo nomeado e glob, **só** como
argumento de `cat`, `head`, `tail`, `jq` e `grep`; `rg`, `find -exec`, `xargs` e cópia-seguida-de-
leitura ficam fora, com o limite escrito no `--help` e no `cli-parity.md`. A postura dele é nomeada:
*"uma lombada para o caso óbvio, não uma fronteira contra quem quer contorná-la"*.

🔴 **Então não leia a assimetria como defeito remanescente.** O defeito era **cobertura
inconsistente** (glob resolvia pela pasta do processo e argumento nomeado pela `cwd` do payload, D4);
a resolução foi **declarar** o limite da recursão, não estendê-lo.

### O contorno de hoje, que NÃO toca o hook

Forma recursiva (`grep -rn foo internal/guard --include='*.go'`) ou caminho explícito — as duas
devolvem o mesmo conteúdo. 🔴 **Não se contorna o hook**: a ordem é permanente, e conveniência de
leitura nunca foi exceção.

### O critério de morte — DERIVÁVEL, nunca a data — e ele JÁ DISPAROU

O critério foi escrito antes do sync e disparou nele, o que é a única forma de saber que um critério
serve. Ele continua aqui porque é o que distingue "o bloqueio voltou" de "a memória envelheceu":

```bash
grep -c 'BEGIN RSA PRIVATE KEY' internal/guard/credential_patterns_test.go
```

**1 = o bloqueio está vivo de novo** — divergência nossa na fixture, e aí a medição acima volta a
valer em presente. **0 = a fixture do upstream está no lugar**, que é o estado em que ele disparou.

🔴 **O que NÃO se escreve aqui é a versão.** Ela se deriva — `npm view trackfw version` cruzado com
`git tag --contains <commit>` —, e este arquivo já apodreceu três vezes por chumbar número de
versão e três por chumbar contagem de check.

## ✅ A campanha de Windows do upstream encerrou em 2026-10-16: lista conhecida de 14 para 6 — e para 5 em 20/10

A `REQ-2026-09-03` dele — *"as 217 falhas reais de Windows colapsam em poucas causas"* — fechou
pelo [#571](https://github.com/kgsaran/trackfw/pull/571). O arco inteiro, na declaração dele:
**246 → 39** no primeiro encerramento (06/09), e agora **lista conhecida 14 → 6**, com o censo de
Windows de **4 → 2 FAIL**.

🔴 **As 6 que restavam EM 16/10 eram todas de ambiente, e três já tinham seção própria neste
arquivo** — hoje são **5**, e o número não se escreve aqui: ele se deriva (ver abaixo).

| teste | grupo e causa |
|---|---|
| `TestFilenameUniqueness_DiretorioNaoLegivel_P2` | **A** — `os.Chmod(0o000)` é no-op em NTFS sem ACL |
| `TestFolderStatus_DiretorioNaoLegivel_P2` | **A** — a mesma |
| `TestStaleWIPReportsWIPWalkError` | **A** — `ENOTDIR` = `ERROR_PATH_NOT_FOUND` no Windows |
| ~~`TestAttentionScripts_FallbackWithoutJQ`~~ | **C** — `os.Symlink` exige privilégio de desenvolvedor · ✅ **SAIU em 20/10**, ver abaixo |
| `TestShip_Integration_GracefulDegradation_RealBinary` | **C** — `git.exe` falso no PATH dispara a defesa anti-fork-bomb do runner |
| `TestChecksum_StableAndMatchesSHA256Sum` | **D** — `shasum -a 256` com caminho de barra invertida |

### ✅ A quarta linha saiu em 20/10/2026, e a lista está em 5 desde então

Derivado em 16/11/2026, contando `entries` em cada commit que tocou o arquivo:

```
entries=5   28d6d018  20/10 14:11  feat(attention): hooks de atencao nativos em Go (#591)
entries=6   bcde12ac  16/10 18:22  <- o estado que esta secao descrevia
entries=11  b5416c0f  16/10 14:07
entries=12  8b040300  15/10 19:52
entries=14  746b041b  29/09 19:04
entries=38  cd34a2aa  10/09 17:34
```

🔴 **A causa foi REMOVIDA, não contornada**, e é a mesma forma do #527 com o guard: o
`TestAttentionScripts_FallbackWithoutJQ` exercitava o **script** `.sh` de atenção sem `jq`, e o
[#591](https://github.com/kgsaran/trackfw/pull/591) tornou os hooks de atenção **nativos em Go** — o
teste do fallback deixou de existir. A entrada está em `removed[]` com `removal_note: "corrected"`.

**E a nossa seção ficou 27 dias afirmando 6**, enquanto o commit da saída (`28d6d018`) **já estava
citado neste arquivo**, na seção da tripla. Número enumerado à mão apodrece; o que não apodrece é a
derivação, que cabe numa linha:

```bash
MSYS_NO_PATHCONV=1 git show upstream/main:.github/windows-known-failures.json | jq '.entries|length'
```

🔴 **E `class` NÃO é o grupo — a tabela acima está certa e eu quase a "corrigi" errado.** Toda
entrada tem `class: "assertion"`, que é o *tipo* de falha; o **Group A/C/D** vem dentro do campo
`reason` (`"Group C: os.Symlink requires developer privilege on Windows … (MEASURED)"`). Ler o
`class` como grupo faz as cinco parecerem a mesma coisa.

**Medido por efeito em 16/11/2026**, no `windows-full-suites` verde do #688 (head `946711ee`, job
133591778865): **5 `FAIL` e 60 `SKIP`**, e os cinco nomes são **iguais por nome** à lista ativa — que
é idêntica em `upstream/main` e na branch dele. 🔴 **O job sai verde COM esses 5**, porque o ratchet
compara por nome; `FAIL` no log não é regressão enquanto o conjunto não muda.

**A terceira linha é o `ENOTDIR`** — a mesma medição que originou a **Regra Dura de Reconciliação**
deste arquivo, em 2026-09-05: o ML mediu que `ENOTDIR` é indistinguível de "ausente" no Windows e,
**na mesma entrega**, criou um teste afirmando o contrário. Hoje ela está na lista como causa de
ambiente, `MEASURED`, que é onde ela sempre deveria ter estado.

**As duas primeiras são as do Group A** que a seção abaixo documenta como inconstruíveis nesta
máquina. **Nada a fazer deste lado** — e 🔴 **o remédio continua não sendo `chmod +x` nem forçar
bit**, pela ordem de 2026-08-29 que esta casa já pagou uma vez para aprender.

**Nossa exposição, medida nos syncs do dia:** 14 → 12 (#565) → 11 → 6 (#570). Cada queda veio de
falha que **deixou de existir**, não de entrada aposentada por conveniência: a regra **D6** do ADR
dele exige que entrada resolvida saia no mesmo PR que a corrige, e foi o CI dele que cobrou isso —
o `windows-full-suites` do #565 ficou **vermelho** justamente porque dois testes da lista passaram.

## 🔴 O Defender põe binário Go recém-compilado em quarentena — e o `rc` do build é 0

`Trojan:Win32/Bearfoos.A!ml`, severidade 5. O sufixo `!ml` é heurística de aprendizado de máquina,
e o alvo é binário Go **recém-compilado** — não um arquivo do repositório.

**Lido do histórico do Defender, não de recordação** (`Get-MpThreatDetection`):

```
31/10 19:03:05   bin/trackfw  +  bin/trackfw.exe          <- a NOSSA arvore
31/10 19:03:24   bin/trackfw  +  bin/trackfw.exe
31/10 19:06:51   Temp/tf-depois.exe
31/10 19:08:32   Temp/go-build1005555435/b001/exe/a.out.exe
31/10 19:09:13   Temp/go-build1725628330/b001/exe/a.out.exe
31/10 19:10:35   Temp/go-build3512245549/b001/exe/a.out.exe
                 ( oito dias de silencio )
08/11 16:51:29   Temp/tfid2.exe
08/11 16:52:06   Temp/go-build1027373825/b001/exe/a.out.exe  +  Temp/tfid2.exe
08/11 16:55:19   Temp/go-build1333751793/b001/exe/a.out.exe
08/11 16:56:21   Temp/go-build3355983319/b001/exe/a.out.exe
```

🔴 **O `a.out.exe` sob `go-build*/b001/exe/` é binário de TESTE** — é ali que o `go test` compila
para executar. Então o alcance não é "o build": é a **suíte**. E a primeira linha diz que `bin/` da
nossa própria árvore já foi alvo, o que mata a leitura reconfortante de que isso só acontece em
pasta temporária.

### 🔴 A atribuição que eu publiquei estava CONFUNDIDA pelo relógio

Em 08/11 eu relatei *"3 falhas na árvore dele contra 2 sucessos na nossa"* e nomeei **a árvore** como
discriminante. Os horários dizem outra coisa:

```
nossos sucessos   15:42:17 e 15:42:20   (mtime de bin/trackfw e bin/trackfw.exe)
as falhas         16:51:29 a 16:56:21
distancia         69 min — janelas que NAO se sobrepoem
```

Os dois grupos estavam separados **no tempo**, não só pela árvore — então o arranjo não isolava a
variável que eu nomeei. Mesma família do *controle contaminado pelo PATH* e do *controle raso*, que
este arquivo já paga em duas seções: **o tempo é variável como qualquer outra.**

### Os dois controles emparelhados, medidos em 09/11/2026

**Destino, com a fonte presa** (`9843527e`, mesma passada) — o veredito é a **existência** do
arquivo, lida 2 s depois:

| destino | |
|---|---|
| `bin/` (árvore) | SOBREVIVEU — 21 295 104 bytes |
| scratchpad, que fica **sob** `%TEMP%` | SOBREVIVEU |
| raiz de `%TEMP%` | SOBREVIVEU |

**Fonte, com o destino preso** (scratchpad, mesma passada):

| fonte | |
|---|---|
| a nossa `9843527e` | SOBREVIVEU — 21 295 104 bytes |
| a branch dele `a5c7c86d` (`feat/idioma-do-produto-ingles-primeiro`) | SOBREVIVEU — 21 415 936 bytes |

🔴 **Nem o destino nem a fonte é o discriminante** — hoje **nada** reproduz, nem a fonte que falhou
em 08/11. O candidato que sobra é a **assinatura do dia** (hoje `1.463.207.0`, de 09/11 01:01), e ela
é exatamente o que **não** se lê retroativamente. **Causa declarada como desconhecida**, como nos
678 s e no `validate 1 antes · 0 depois` do sync do #557.

**Limite declarado:** a lista de exclusões **não é legível** sem elevação (`Must be an administrator
to view exclusions`), então não está provado que não exista uma cobrindo `bin/`.

### 10/11/2026: a terceira passada moveu a atribuição por 2 h 41 — e a JANELA FECHOU

Medido ao tentar rodar o leitor da **11.6.0** compilado aqui, com **destino e minuto presos**:

```
10:11       go build do 11.6.0  ->  arquivo INTEGRO, 21 415 424 bytes, e rodou
10:14:01    deteccao                       ThreatID 2147731250  (familia Bearfoos)
10:14:08    deteccao                       a mesma
executar o MESMO arquivo integro    rc=126
  "o arquivo contem um virus ou software possivelmente indesejado"
depois, o proprio BUILD             bloqueado no go-build*/b001/exe/a.out.exe
  em %TEMP%                                            bloqueado
  em GOTMPDIR=C:\dev\ferramentas\.gotmp-claude          bloqueado   <- destino NAO discrimina
CONTROLE, mesmo minuto e mesmo destino:
  a NOSSA arvore 11.5.1  ->  bin/tf-controle.exe        compilou E RODOU
  bin/trackfw (compilado em 08/11)                      continuou rodando
```

🔴 **Com destino e tempo presos, o que resta variando é a fonte** — e isso **move** o veredito de
09/11, que dizia *"nem o destino nem a fonte"*. **Não é contradição:** naquele dia **nada**
reproduzia, inclusive a fonte que falhara; hoje reproduz, e aí o arranjo passa a discriminar. A causa
última segue **desconhecida** (a assinatura do dia não se lê retroativamente); o que está afirmado é
a **atribuição de hoje**.

**A rota que funcionou não compila nada — é o binário PUBLICADO:**

```bash
npm pack @trackfw-bin/win32-x64@11.6.0   # em diretorio proprio e vazio
```

Nunca foi sinalizado: ele chega **pronto e stripped**, em vez de recém-linkado. 🔴 **Sem `npm i -g`**
— a instalação global e o `PATH` **não** foram tocados, porque trocar o binário do `PATH` muda a
cerca de **todos** os projetos desta máquina, e a medição não justifica isso.

#### 🔴 E a atribuição acima FOI FALSIFICADA 2 h 41 depois, pelo sync da própria 11.6.0

O texto desta seção dizia, em presente, *"hoje o discriminante é a FONTE"*. **Medido às 12:55 do
mesmo dia**, quando o `upstream-sync.sh` reconstruiu o `bin/` a partir da 11.6.0 já mesclada:

```
10:14   fonte 11.6.0 -> bin/tf116.exe        arquivo integro · execucao rc=126 · 2 deteccoes
        controle: a nossa 11.5.1 -> bin/     compilou E RODOU        <- destino e minuto presos
12:55   fonte 11.6.0 -> bin/trackfw          21 402 624 bytes · --version rc=0 · "trackfw 11.6.0"
        deteccoes do Defender depois das 12:00   0
distancia   2 h 41 — MESMA fonte, MESMO destino, veredito OPOSTO
```

🔴 **Então o que a manhã mediu foi uma JANELA, não um discriminante.** Dentro dela, com destino e
minuto presos, a fonte era a única variável que diferia — e a leitura estava correta **para a
janela**. Fora dela, a mesma fonte passa. O que sobra afirmado é o mesmo de 09/11: **causa
desconhecida**, com a assinatura do dia como único candidato e sem leitura retroativa.

**E a lição de forma é a que este arquivo mais paga, agora no prazo mais curto já registrado:**
*"Datado e no passado não envelhece. Presente envelhece."* O `hoje` do título anterior apodreceu em
**2 h 41** — mais rápido que as 13 h do `npm i -g trackfw@9.3.2`, que era o recorde. Eu havia
escrito e **mesclado** a frase duas horas antes de a medição seguinte derrubá-la. Atribuição de causa
sobre ambiente desta máquina **nasce com janela**, e o título tem de dizer isso.

### 🔴 O instrumento não é o `rc` — e desde 10/11 não é nem a EXISTÊNCIA: é a EXECUÇÃO

```
go build -o <destino> ./cmd/trackfw     rc=0
o arquivo em <destino>                  APAGADO
```

O `go build` termina com **sucesso** e o Defender apaga **depois**. Um `rc` lido sem conferir o
artefato diz *"compilou"* sobre um build que não deixou binário. 🔴 **E aqui o cano não é a causa** —
é parente de [[cano-mascara-exit-code]], não um caso dele: mesmo sem cano nenhum, o `rc` responde
outra pergunta. **Confira o artefato.** (Em 08/11 as duas coisas se somaram: um `| tail -2` imprimiu
`build rc=0` para um `rc=1`.)

🔴 **E em 10/11 essa instrução — a que este arquivo prescrevia — mostrou-se INSUFICIENTE.** Três
sondas voltaram com **zero linha de veredito** e eu quase registrei o silêncio como resultado:
*"confira o artefato"* **passa** nesse caso, porque o arquivo existia, íntegro e com o tamanho certo.
O que o Defender bloqueou foi a **execução** (`rc=126`).

**O instrumento é afirmar a execução** — uma linha que o binário tem de imprimir, conferida antes de
ler qualquer veredito. As três sondas foram **descartadas explicitamente** e refeitas, em vez de
lidas como *"a regra calou"*. É a mesma família de *zero com sonda errada é cegueira, não ausência*,
agora com o modo de falha um passo adiante: **arquivo certo que não roda.**

### O que fazer quando um build ou a suíte falhar sem motivo aparente

```powershell
Get-MpThreatDetection | Sort-Object InitialDetectionTime | Select-Object -Last 5
```

Detecção com o horário do seu build é a resposta; ausência manda procurar no código. 🔴 **Nada foi
alterado no Defender, e não se altera:** exclusão é configuração de segurança da máquina do usuário,
e isso não se faz sem a palavra dele — a mesma ordem de alçada que valeu para a ACL do
`project_foreign_write_windows`. O que foi feito aqui é **leitura**.

## Ponto cego local de bit de execução: `pin7-noexec` e as três falhas do Group A

Mesma causa da [#421](https://github.com/kgsaran/trackfw/issues/421): **`os.Chmod` é no-op em NTFS
montado sem ACL**, então a fixture *"presente e não executável"* e a *"diretório ilegível"* são
**inconstruíveis** nesta máquina — o teste não falha por defeito, falha por não conseguir montar a
premissa.

**O que está medido (2026-10-02):**

```
no ratchet do upstream, com `reason`:
  TestFilenameUniqueness_DiretorioNaoLegivel_P2    os.Chmod(0o000) silently ignored on NTFS
  TestFolderStatus_DiretorioNaoLegivel_P2          os.Chmod(0o000) silently ignored on NTFS
  TestSave_WritesAtomicallyWithPermissions         os.Chmod(0o600) silently ignored on NTFS

pin7-noexec: 0 ocorrências em .github/windows-known-failures.json
  vive em scripts/check-validate-rule-pins.sh (procure por `pin7-noexec`) — espera "not executable" na fixture
  cg-claude-noexec-go.json; alvo do Makefile (linha 33), FORA da lista EXECUTAR do
  nosso scripts/run-local-gates.sh
```

Ou seja: as três do Group A são **declaradas** pelo upstream; o `pin7-noexec` não é declarado em lugar
nenhum, e não roda no nosso agregador.

> ✅ **O `pin7-noexec` deixou de ser ponto cego em 2026-10-05, pelo
> [#522](https://github.com/kgsaran/trackfw/pull/522) do upstream, que fecha a NOSSA
> [#421](https://github.com/kgsaran/trackfw/issues/421).** O pin parou de exigir violação e passou a
> **afirmar o comportamento guardado**: no Windows a regra declina a checagem de bit de execução por
> desenho (`internal/validator/goos.go`), e o pin verifica esse silêncio em vez de uma violação
> inconstruível.
>
> **Medido por efeito nesta máquina**, com o binário da árvore (9.2.0), depois do merge:
>
> ```
> GO_BIN=bin/trackfw bash scripts/check-validate-rule-pins.sh    rc=0
> validate-rule-pins: all 32 pins pass
> OK [validate-rule-pins/pin7-noexec-windows-guarded]
>    rule declines exec-bit check on windows by design (internal/validator/goos.go)
> OK [pin8-notype] … OK [pin20-copilot-relativo-silent]       ← voltaram a rodar
> ```
>
> 🔴 **O ganho maior não é o pin7: são os pins 8–20.** O `SystemExit` do pin7 abortava o bloco inteiro,
> e treze pins do `credential-guard` nunca chegavam a rodar nesta plataforma — o achado foi **dele**, na
> leitura da nossa medição, não nosso. A nossa medição parava no pin7.
>
> **Duas escolhas de desenho dele que a nossa medição não tinha**, e que vale copiar: o discriminante é
> o **GOOS do binário sob teste**, lido por `go version -m` — imune ao nome do arquivo e à variável
> `GOOS` do shell que chama —; e há **guarda de vacuidade**, porque antes de afirmar silêncio no
> `noexec` o pin6 (fixture ausente) precisa ter produzido ao menos uma violação da mesma regra. Sem
> ela, "zero violações" seria indistinguível de regra morta.
>
> **O que NÃO caducou:** as três falhas do Group A continuam declaradas no ratchet pelo mesmo motivo —
> `os.Chmod` segue no-op em NTFS, e a fixture *"presente e não executável"* segue inconstruível aqui. O
> que mudou foi o gate parar de **exigir** o que a plataforma não permite construir. A seção acima fica
> como registro da medição que levou ao conserto.

**Limite da medição acima:** ela é de **execução única**, com `GO_BIN=bin/trackfw` a partir da raiz —
o gate trabalha todo em `mktemp -d`, conferido antes de rodar, e não escreveu na árvore.

🔴 **O remédio nunca é `chmod +x` nem forçar o bit** — é ordem em vigor desde 2026-08-29, e foi manter
o vermelho que sustentou o achado que o upstream corrigiu em 2026-09-01.

## Lint de predicado de SO em sítio de classificação (`scripts/check-os-predicate-classification.sh`)

Implementa o **AC2** da `REQ-2026-09-05-onda-2`, com o discriminante da
`ADR-2026-09-09-predicado-de-so-em-sitio-de-classificacao`: **a origem do argumento**, não a intenção
do autor.

```bash
bash scripts/check-os-predicate-classification.sh
```

```
240 sitios varridos
112 com arquivo de teste   (D5: reportado a parte, nunca somado)
 57 D1 travessia           (o predicado recebe um valor de ERRO)
  9 D3 costura             (constante nomeada OU plataforma passada como argumento)
 46 comentario             (inclui prosa dentro de docstring do Python)
 16 D2 CLASSIFICACAO       em 9 arquivos declarados
```

Os cinco somam 240 exatamente — o denominador reconcilia, não sobra resto.

> **Atualização de 2026-09-16 (v8).** O escopo passou a `internal cmd`, e sete arquivos saíram do
> baseline — todos de `npm/src` e `pypi/trackfw`, apagados pelo upstream. Medido depois:
>
> ```
> 204 sitios · 116 com teste · 57 D1 · 2 D3 · 25 comentario · 4 D2 em 2 arquivos declarados
> ```
>
> Os cinco somam 204.
>
> **E em 2026-10-05** — o acervo do upstream cresceu com os merges, e o baseline acompanhou:
>
> ```
> 242 sitios · 142 com teste · 62 D1 · 2 D3 · 25 comentario · 11 D2 em 8 arquivos declarados
> ```
>
> 🔴 **O ratchet continua fechado** (`Nenhum sitio de classificacao fora do baseline`): os sítios novos
> entraram **declarados**, um a um, e não por afrouxamento da regra. O número que importa aqui não é o
> total — é o **zero de não-declarados**. Os números acima, as duas leituras inline de `homedir.py` e `tty.py` e os "16
> sítios" abaixo são de 2026-09-11. Detalhe e falsificação na `REQ-2026-09-16-gates-so-nossos-depois-da-v8`.

**O ML-1H (2026-09-11) alargou o lint em três frentes, e a terceira corrigiu o próprio acervo:**

1. **Nove predicados, não seis.** Entraram `runtime.GOOS`, `sys.platform` e `platform.system()` —
   44 sítios que os dois instrumentos não viam, porque o lint e o `measure-os-predicate-sites.sh`
   compartilham a mesma lista.
2. **O D3 reconhece a costura pela ORIGEM, não pela forma.** Além da atribuição a constante nomeada,
   agora conta a plataforma **passada como argumento** (`openBrowser(process.platform, url)`). A #321
   do upstream reescreveu a mesma costura de uma forma para a outra, e o lint mudou de veredito sem o
   código mudar de natureza. Falsificado: no produto a regra nova casa **só** o `serve.js:280`, e
   `foo(runtime.GOOS == "windows")` não casa — comparar no próprio sítio é classificar.
   🔴 A sonda achou um furo **antes do merge**: `strings.Contains(runtime.GOOS, "win")` tem a forma
   de argumento e o ato de comparação, e a primeira versão da regra o aceitava como costura — seria
   fechar o ratchet trocando `==` por um ajudante de string. A regra passou a recusar a plataforma
   que entra num **comparador**, por lista literal e curta; comparador novo e não listado volta a ser
   aceito, e o remédio é acrescentá-lo à lista, nunca alargar a regra.
3. 🔴 **Prosa dentro de docstring não é sítio.** O classificador só olhava o início da linha, então
   contava como classificação sete linhas de texto que citam `os.path.isabs` e `os.name` ao explicar
   a ADR. Foi por essas linhas que `pypi/trackfw/validator.py` estava no baseline — **um arquivo
   declarado por um sítio que nunca existiu.** Ele saiu.

**Limite declarado:** o reconhecedor de docstring conta aspas triplas duplas. Medido em 2026-09-11:
zero ocorrências de `'''` no escopo varrido, e o dia em que houver, o sítio aparece como classificação
não declarada — que é o lado seguro de errar.

**Duas leituras inline entraram no baseline** (`pypi/trackfw/homedir.py`, `pypi/trackfw/tty.py`):
`if sys.platform == "win32"`, um sítio por arquivo. Não são classificação de string autorada; o lint
ainda não tem classe para leitura inline de plataforma, e as reporta sob D2 por falta de classe mais
fina. O motivo está escrito no baseline, como manda o D4.

🔴 **É um RATCHET, não uma varredura de limpeza.** Os 16 sítios de classificação estão **todos em
produto do upstream**; corrigi-los aqui criaria divergência, que hoje é zero. O escopo negativo da
REQ decide: achado vira **issue**, não correção local. O gate congela os conhecidos **com motivo por
arquivo** e reprova o próximo.

**Granularidade de arquivo, não de linha** — número de linha muda a cada merge do upstream e o
baseline viraria ruído.

**Duas guardas de vacuidade**, e a segunda é a que importa: se **zero** sítios saírem por D1, o
classificador parou de casar e **tudo** viraria classificação. O `os.IsNotExist` recebe `err` em
todos os sítios de código medidos — zero ali é derivação quebrada, não limpeza.

🔴 **O gate só vê conteúdo rastreado** (`git grep`). Um sítio novo em arquivo não commitado passa —
medido em 2026-09-10, quando a primeira falsificação deu `exit 0` por eu ter plantado sem `git add`.
Em CI isso não é limitação, porque lá tudo chega commitado.

## Gate de REQ `done` com critério aberto (`scripts/check-req-done-com-criterio-aberto.sh`)

Acusa REQ **nossa** marcada `done` que ainda tem critério de aceite em aberto.

```bash
git fetch upstream && bash scripts/check-req-done-com-criterio-aberto.sh
```

**Medido em 2026-09-10: eram dez, com 56 critérios substantivos em aberto.** Duas delas escreviam no
**próprio texto do critério** que ele *"não foi atingido"* — com a REQ em `status: Done`. É a Regra
Dura de Reconciliação aplicada ao acervo em vez de ao microlote.

**Três discriminantes, cada um por um erro medido:**

1. **Herdada fica fora por construção**, não por allowlist — mesma derivação do
   `check-inherited-req.sh`. Acusar as 28 dele seria pedir que marcássemos entrega que não é nossa.
2. **Só `status: done` entra no alvo.** REQ `Open` com critério aberto é trabalho em curso, não
   contradição. 🔴 A primeira derivação deu 64 ACs por não ter isto — e incluía a própria REQ que
   define o alvo.
3. **Só checkbox sob bloco de critério**, e **fora de cerca de código**. 🔴 Um `- [ ]` dentro de uma
   cerca ```` ``` ```` é citação: são 3 no acervo, e contá-los inventa critério que ninguém escreveu.

O gate oferece **duas saídas e recusa a terceira**: marque nomeando o sítio que comprova, ou a REQ
deixa de ser `done`. Reescrever o critério para caber no estado atual não é saída — é fabricar
histórico.

**Vereditos possíveis, e o que cada um exige:** `(a) entregue` nomeia o sítio no produto;
`(b) não entregue` reabre a REQ; `(c) caducou` escreve o que mudou no mundo; `(d) não verificável
aqui` declara o que faltaria. 🔴 **`(d)` é resultado, não desculpa** — dos 56, **11** caíram nele, e
**cinco** por um motivo só — a maior causa isolada, não a maioria: os ACs exigiam comparação contra **lista nomeada** de corridas de agosto
que **nunca foram versionadas**. Uma REQ cujo critério depende de artefato não versionado é
inauditável por construção.

Como os outros, é **nosso**, e **não tem alvo no `Makefile`** pelo mesmo motivo.

### A forma canônica do critério caducado: `Caducou:` — e ela é do PRODUTO

Desde 2026-10-04 existem **três** saídas, não duas. A terceira veio do
[#519](https://github.com/kgsaran/trackfw/pull/519) do upstream, que implementa a **nossa**
[#514](https://github.com/kgsaran/trackfw/issues/514) — e a forma que ele escolheu é **o nosso
próprio precedente**: a caixa **continua `- [ ]`**, porque o critério não foi atendido, e ganha uma
linha de continuação.

```
- [ ] <critério>
  Caducou: <justificativa obrigatória>
```

🔴 **A fonte da verdade das bordas é o código, não esta seção nem o `cli-parity.md`:**

```go
// internal/roadmapdoc/roadmapdoc.go
LapsedContinuationRe = regexp.MustCompile(`^ {2,}Caducou:\s*\S`)
```

Quatro bordas, e **o nosso gate espelha as quatro** (AC1 da `REQ-2026-10-04-o-nosso-gate-de-req-done…`):

| borda | o que recusa |
|---|---|
| `^ {2,}` | **≥ 2 espaços, e tabulação NÃO vale** — `\t` não casa |
| continuação imediata | linha em branco entre o item e o `Caducou:` invalida |
| `\s*\S` | justificativa **obrigatória** — `  Caducou:` pelado falha, **e `  Caducou:\r` também**, porque `\r` é espaço |
| fence-mask | `Caducou:` dentro de cerca de código é ignorado |

A terceira borda é a que importa aqui: **os arquivos deste repo são CRLF**, e sem o `\S` um
`Caducou:` sem texto passaria com o `\r` fazendo o papel de conteúdo.

**Por que paridade e não "uma heurística que funcione":** divergir numa borda faria este gate e o
`validate` discordarem **sobre o mesmo arquivo** — e aí o veredito do acervo passa a depender de qual
instrumento foi rodado.

**O censo do gate tem quatro baldes que somam o total**, e ele **falha nomeando** se não somarem:

```
sob + lapsed + fora = total
```

**Medido em 2026-10-04**, depois de aplicar a forma às 4 REQs que a varredura de caducidade havia
deixado travadas:

```
75 REQs · 28 herdadas excluídas · 7 não-'done' com critério aberto (legítimo)
        · 7 critério(s) com `Caducou:` justificado (não acusam)
em 2026-10-05: 78 REQs · 28 herdadas · 6 não-'done' · 7 com `Caducou:`
validate: 0 violações · 3 avisos  (o novo é `req_done_open_criteria`, 22 de 67 Done
          isentas pelo corte de 2026-10-04 — isenção visível, 0 reprovando)
```

🔴 **A forma fechou um impasse que não tinha saída honesta antes.** Na varredura de 2026-10-03, quatro
roadmaps entregues não podiam ir para `done/`: o produto recusa `REQ Open` com roadmap em `done/`, e
este gate recusa `REQ done` com critério aberto. Marcar exigiria fechar critério não atendido — a
saída que o gate existe para recusar. Com a terceira porta, **os dois instrumentos concordam**, e o
`backlog/` zerou.

**E um critério dos oito NÃO caducou.** O *"nenhum arquivo de governança do upstream em `docs/`"* é
verificável hoje (`check-upstream-content.sh` sai `rc=0`), então levou `[x]` nomeando o sítio.
Aplicar `Caducou:` nos oito em bloco teria afirmado caducidade onde havia entrega — a diferença só
aparece medindo um por um.

🔴 **Duas armadilhas de instrumento, medidas no mesmo dia:**

- **O `roadmap move` não sincroniza REQ de template antigo.** A `REQ-2026-08-29-migrar-para-upstream-7.3.0`
  não tinha a chave `roadmap:` no frontmatter — só o marcador no corpo —, e o `move` sincroniza pela
  chave. O link ficou apontando para `backlog/` depois de o arquivo ir para `done/`, e o `validate`
  pegou (`stale state path`). A chave foi acrescentada; REQ antiga sem ela tem o mesmo risco.
- **Sonda que planta REQ no `req_dir` real contamina medição concorrente.** Um `validate` rodado no
  meio da falsificação acusou a sonda como REQ sem roadmap. Não medir outra coisa enquanto a sonda
  roda — e, de preferência, plantar no scratchpad.

**Custo medido, e a correção de um número que esta seção publicou errado.** Encadear este gate com a
falsificação **estourou os 30 min** de segundo plano três vezes em 2026-10-04 — isso é evento
observado e continua valendo. A falsificação passou a extrair a função `censo` **do próprio gate** —
fonte única, zero `git` — e só os dois casos de ponta a ponta pagam a varredura completa.

🔴 **O que estava errado era o número e a atribuição.** Publiquei **678 s por passada**, de UMA
cronometragem, e atribuí o custo ao `git cat-file` por REQ. Medido em 2026-10-05, cinco passadas
independentes: **29, 39, 42 e 40 s**. E a decomposição por tipo de processo, com o denominador
fechando contra o gate inteiro:

```
por 76 iteracoes:  awk 7294 ms · sed+head 5636 · printf+tr 5340
                   git cat-file 5149 · basename 3051        soma 26,5 s
o gate inteiro: 29 s          git ls-tree UMA vez: 82 ms    ${f##*/}: 42 ms
```

Criar processo no MSYS custa **40 a 95 ms**, e é daí que vem o custo: **o `git cat-file` é 19% dele,
não a causa.** A hipótese óbvia para a divergência — contenção — foi **testada e é falsa**: duas
passadas concorrentes somam 60 s, 1,5× e não 20×. O que mudou entre as duas medições foi o estado da
máquina, e isso não é verificável depois.

**A lição, que é mais cara que o número:** uma passada de wall-clock nesta máquina **não é medida**.
Rode três e escreva a **faixa**. Ver a `REQ-2026-10-05-publiquei-678s-como-o-custo-de-um-gate…`.

## Gate de ROADMAP `done` com ML pendente (`scripts/check-roadmap-done-com-ml-pendente.sh`)

Irmão do `check-req-done-com-criterio-aberto.sh`, no outro acervo: acusa roadmap **nosso** em
`done/` com ML que não está `✅ Concluído` e que **não declara** o fechamento retroativo.

```bash
git fetch upstream --prune && bash scripts/check-roadmap-done-com-ml-pendente.sh
bash scripts/check-roadmap-done-com-ml-pendente.sh --self-test
```

🔴 **A premissa ingênua está medida e RECUSADA — ela acusaria 17 legítimos.** Medido em
2026-10-08, com os quatro baldes reconciliando:

```
varridos em done/     88
sem ML pendente       71
herdados do upstream  15   <- derivado por git cat-file, nao allowlist
fechamento DECLARADO   2   <- os nossos, declarados em PROSA desde 2026-08-16
ACUSADOS               0          71 + 15 + 2 + 0 = 88
```

A leitura ingênua marcaria **14 MLs** (3 + 11) como concluídos em dois roadmaps de junho — e os
dois dizem, por escrito desde agosto, que os MLs **nunca foram executados** e que o fechamento foi
por **inspeção do entregável**. Marcar seria **inverter o registro**, a mesma saída que o gate de
REQ recusa.

**A forma canônica da declaração é MARCA, nunca prosa:**

```
<!-- fechamento-retroativo: <data> — <por que, e onde esta o entregavel> -->
```

🔴 Procurar *"de propósito"* deixaria o gate **vermelho para sempre**, porque o registro histórico
cita a frase — o defeito que levamos ao upstream na
[#530](https://github.com/kgsaran/trackfw/issues/530) e que o
`check-contorno-dos-shims-caducou.sh` já pagou aqui. Aplicado **de saída** desta vez.

**Três saídas, e a terceira está recusada por escrito:** marque `✅` um a um se foram executados;
declare a marca nomeando o sítio se o fechamento foi por inspeção; **marcar `✅` sem execução não
é saída** — é afirmar entrega que não houve.

**Duas guardas de vacuidade**, e a segunda é a que importa: varrer **zero** roadmap reprova; e
**zero herdados** reprova, porque em 2026-10-08 eram 15 — zero ali é derivação quebrada, não
acervo limpo. Como os outros, é **nosso**, está em `EXECUTAR` do agregador (o consumidor que o
`check-orphan-gates.sh` do upstream exige) e **não tem alvo no `Makefile`**.

🔴 **O self-test tem passo próprio no `local-gates.yml` por um motivo medido:** o acervo tem **0
acusados**, então **nenhuma forma de recusa é exercitada por ele** — e `🔄 Em andamento` e
`❌ Bloqueado` em `done/` não têm nenhum caso real. São 14 casos sintéticos, com piso de vacuidade
em 14.

### Os instrumentos da vigia, e o arnês de falsificação

Quatro scripts nossos que esta seção documenta porque **nenhuma outra o fazia** — e script sem
seção é script que a próxima sessão não sabe que existe:

| script | o que é |
|---|---|
| `vigia-do-upstream.sh` | **daemon**, não gate: laço que vigia o upstream e emite evento. Declarado `FORA` do agregador — executá-lo penduraria o laço, e ele não produz veredito. 🔴 **O estado dele NÃO se escreve aqui — ele se deriva**, porque esta célula afirmou *"hoje ele NÃO está armado"* em presente e ficou falsa no dia em que foi armado. A derivação, pelo Win32, porque o `ps` do MSYS é **cego** para ela: `Get-Process bash` cruzado com a linha de comando de `Win32_Process`, contando quantas contêm `vigia`. **Zero = desarmada.** Histórico datado, que não envelhece: o usuário a desarmou em **2026-10-07** (*"por hora 2"*: checagem manual), mandou armá-la de novo em **2026-11-03 às 10:30** (por `Monitor` com teto de 30 min e re-arme a cada expiração) e a desarmou outra vez em **2026-11-03 às 12:23**, de volta à checagem manual — motivo medido: **três janelas de 30 min, zero eventos**, com o upstream parado havia **17 h**, enquanto cada expiração custava limpeza de órfã, leitura avulsa e re-arme. 🔴 **Desarmar é DOIS passos na forma COM invólucro**: ali o `TaskStop` para o Monitor e **deixa o bash interno vivo** — medido nas três expirações e também no stop —, então sem matar por PID exato o daemon segue consultando a API para ninguém. 🔴 **A condição não estava escrita, e em 2026-11-09 a medição a cobrou**: armada **direto** como comando do Monitor, com `exec` e sem o invólucro que punha o daemon num cano, o mesmo `TaskStop` deixou **zero** — conferido pelo Win32 duas vezes na hora e re-conferido no fim da sessão, com 9 `bash.exe` meus vivos ao lado. **A limpeza não sai do roteiro de qualquer jeito**: contar zero é resultado de medir, não motivo para parar. As armadilhas dele — ordem do `comm`, órfãs por expiração, o `ps` do MSYS ser cego para elas — estão na memória `vigia-do-upstream-comm-exige-ordem`, não aqui |
| `check-vigia-forma.sh` | o gate **da forma** do daemon: roda no agregador e afirma a estrutura do script, não o comportamento do laço |
| `check-req-done-caducou-falsify.sh` | o arnês que exercita o `check-req-done-com-criterio-aberto.sh` contra casos plantados. Ele extrai a função `censo` **do próprio gate** — fonte única —, e foi essa extração que derrubou o custo de 678 s publicados por engano para a faixa de 29–42 s |
| `leitura-avulsa-do-upstream.sh` | a **leitura de uma passada** para sessão fria, que é o que o roteiro de re-arme sempre pediu e que até 2026-11-09 era **digitada à mão**. 🔴 **A contagem de braços NÃO se lê aqui — ela se deriva** (`grep -cE '^# ── [0-9]+\.'`), porque esta célula ficou dizendo **"cinco braços"** até 04/12/2026, quando o de Discussions entrou: eram main, PRs, as nossas issues com o último autor, comentários recentes de outro autor, as **branches do remoto** e, desde 04/12, as **nossas Discussions**. Declarado `FORA` do agregador: fala com a rede, então em CI o veredito dependeria de repositório alheio e de cota de API, não da árvore. Reusa as funções do daemon por `VIGIA_TEST=1 . vigia-do-upstream.sh` — **fonte única**, pela mesma razão do `censo` acima |

#### 🔴 A leitura à mão media CEGO, e o daemon não era o cego

Medido em 2026-11-09: a varredura digitada na hora devolveu *"nada novo"* **quatro vezes seguidas**
enquanto havia resposta do mantenedor esperando desde **08/11 15:43** — ele comentou a nossa
[#676](https://github.com/kgsaran/trackfw/issues/676) **quatro minutos** depois de eu abri-la.

```
o conjunto que eu media a mao    main · lista de PR · tag · refs do upstream
o que ficava FORA dele           comentario em issue aberta
o daemon                         snap_com le repos/<repo>/issues/comments,
                                 e diff_com emite "COMENTARIO na issue #N"   <- ja cobria
```

🔴 **Então não havia furo de cobertura no instrumento — havia furo na leitura humana**, e o remédio
não era acrescentar braço ao daemon (ele já tinha), era **parar de digitar a varredura**. Zero com
sonda errada é cegueira, não ausência.

**O braço que o daemon não dá a uma sessão fria** é o que o script acrescenta: o daemon relata o que
**mudou** desde a base dele, e sessão fria não tem base. O que ela precisa é o **estado** — quais das
**nossas** issues abertas têm o último comentário de outra pessoa, isto é, a bola está com a gente.
Isso não se deriva de diff.

**Falsificado por `gh` falso no PATH, quatro cenários, mais os três ramos de issue:**

| | |
|---|---|
| bola nossa · bola dele · sem comentário | os três ramos, `1 de 3`, denominador fechando |
| falha ao listar as nossas issues | `N/A` nomeado, `rc=2` |
| falha no braço de PRs | `N/A` nomeado, `rc=2`, os outros braços seguem |
| falha no braço de comentários | `N/A` nomeado, `rc=2` |

🔴 **E ele achou um defeito meu antes de eu falsificar:** `rc=$?` depois de `gh ... | sort` é o do
**`sort`**, que sai 0 mesmo com o `gh` falhando — então leitura falha viraria `denominador: 0`,
indistinguível de *"nenhuma issue nossa aberta"*. Os dois passos estão separados no script, com o
motivo escrito. Família do `cano-mascara-exit-code`, cometida com a lição na memória.

##### 🔴 E a primeira versão nasceu sem braço de BRANCHES — a lacuna apareceu em horas

Na varredura seguinte, no **mesmo dia**, a `main` do upstream estava parada e havia **zero** PR: a
única coisa que respondia *"ele andou?"* era a **branch de trabalho dele**, e eu tive de conferi-la à
mão — exatamente o defeito que este script existe para fechar. O braço entrou no mesmo dia.

🔴 **Ele lê do REMOTO, por `git ls-remote`, nunca de `refs/remotes` local** — a leitura local já
mediu **cemitério** aqui (135 refs contra 4 branches reais, com as 4 **mais novas** dando 404), e é a
seção *"`git fetch` não poda"* deste arquivo. Custo: **zero** chamadas de API, como o `snap_main`.

**Três coisas que ele reporta e que a leitura à mão não dava:**

```
tip de cada branch, em hora local, e commits sobre a branch padrao
tip que NAO esta neste checkout     -> "ha commit novo, rode git fetch upstream --prune"
cemiterio                           -> refs locais que o remoto nao tem mais, nomeadas
```

🔴 **A branch padrão é DERIVADA do symref do remoto, não `main` chumbado** — e sem symref legível ele
cai em `main` **e diz que caiu**, porque a contagem de commits passa a poder mentir.

🔴 **Este braço não vem do daemon, e a razão está escrita no script:** o daemon não tem read de
branches — ele vigia main, PRs, comentários e issues. Não é duplicação, é o **primeiro** sítio; se o
daemon ganhar esse braço um dia, este passa a reusá-lo como os outros três.

**Falsificado por `git` falso no PATH que intercepta só o `ls-remote` e delega o resto ao git real** —
delegar é o que faz disto controle, porque o script continua lendo o repositório de verdade:

| cenário | |
|---|---|
| `ls-remote --heads` falha | `N/A` nomeado, `rc=2` — e o braço da `main`, que lê o mesmo remoto, **cai junto** com o `N/A` dele |
| symref ilegível | cai em `main` **e imprime que caiu**, `rc=0` |
| tip fora do checkout + 3 refs locais órfãs | nomeia a branch nova **e** as três do cemitério, `rc=0` |
| o acervo real | 4 branches, cemitério **0** — o controle negativo |

## Gate de REQ herdada do upstream (`scripts/check-inherited-req.sh`)

A `ADR-2026-08-29` decide que **a governança do upstream não é importada**. Vinte e oito REQs do
`kgsaran/trackfw` já estão no nosso `req_dir` — entraram em 2026-06-28, quando este repo era cópia
por ZIP, antes daquela decisão.

```bash
git fetch upstream && bash scripts/check-inherited-req.sh
```

Deriva por `git cat-file -e upstream/main:docs/req/<basename>`, lê o `req_dir` do `trackfw.yaml`,
varre recursivamente e **congela o conjunto**: uma 29ª herdada reprova. Não resolve as 28 — a
`REQ-2026-09-09-governanca-do-upstream` trata o destino delas —, impede que o próximo merge
acrescente ao problema enquanto ela está aberta.

**Não faz `git fetch` sozinho, de propósito.** Um gate que muda o estado que ele mede deixa de ser
gate. Sem a ref ele **falha dizendo o motivo**, em vez de derivar zero e passar.

**O número que este gate existe para produzir já foi publicado errado três vezes** — 6·54, 8·70,
14·109 —, cada vez por uma varredura digitada na hora e mais estreita que o alvo. O valor derivado é
**23 REQs · 227 ACs**. A tabela das quatro medições, com o que estava estreito em cada uma, está na
REQ.

**A guarda de reconciliação é o que separa este gate de um relatório.** Ele conta checkbox aberto de
duas formas — sob bloco de critério, e no arquivo inteiro — e **nomeia a diferença** em vez de
escolher um número. Foi ela que pegou um defeito no próprio detector: `## Critérios de Aceite`
seguido de `### Bloco A` zerava o estado, e `[eé]` numa classe de caractere não casa UTF-8 no awk
desta máquina. As duas somadas davam `0 sob critério` — verde de aparência limpa.

Hoje o resíduo declarado é **2 checkboxes** em `REQ-roadmap-ai-generation-2026-06-11.md`, dentro de
um template de roadmap embutido na REQ. São placeholder, não critério — e o gate não adivinha isso,
ele aponta.

### 🔴 Os 22 avisos de `req_done_open_criteria` são TODOS herdados — zero nossos

Medido em 2026-10-08, e a derivação **reconcilia com o próprio `validate`**:

```
84 REQs varridas · 77 Done · 22 com caixa aberta na secao de AC   <- o numero do validate
   HERDADAS do upstream   22
   NOSSAS                  0
as 28 herdadas com `upstream_origin:` no frontmatter:  28 de 28
```

**Este registro existe porque a pergunta foi feita e quase virou trabalho errado.** Numa varredura de
*"o que está pendente"*, o aviso foi lido como dívida nossa, e a resposta seria fechar 22 critérios de
REQ **de outro repositório**. 🔴 **As três saídas da regra estão fechadas para REQ herdada:** marcar
`[x]` exige nomear o sítio de entrega que não é nossa; `Caducou:` afirma caducidade de critério
alheio; remover ou mover está vetado pela `REQ-2026-09-09` (*"elas ficam onde estão, e a procedência
passa a ser declarada no próprio arquivo"*).

**E o aviso não é dívida escondida — é decisão do produto.** O código diz, literalmente:

```go
// 🔴 This is a FORWARD cutoff: the rule is new, retroactive charging is prohibited.
const reqDoneOpenCriteriaCutoff = "2026-10-04"
```

No repositório dele a mesma medição de 2026-10-04 acusou **126** REQs, todas anteriores ao corte, com
**0 individuais**. Ninguém vai voltar e fechar 126 critérios.

**Por que o nosso gate diz ZERO e o `validate` diz 22, sem que haja contradição:** o
`check-req-done-com-criterio-aberto.sh` exclui herdada **por construção** (deriva por
`git cat-file -e upstream/main:docs/req/<basename>`), e o `validate` não tem esse conceito — o produto
não conhece `upstream_origin`, que é invenção nossa (`git grep upstream_origin upstream/main` não acha
nada). **Os dois estão certos; respondem perguntas diferentes.**

Levado ao upstream na [#542](https://github.com/kgsaran/trackfw/issues/542), com duas saídas e o
tamanho do pedido declarado: isentar por procedência declarada é **conceito novo** no produto, e a
alternativa barata é só decompor o número agregado.

> ✅ **O PRODUTO passou a dizer isto, em 2026-10-08 — pelo PR #545, que implementa esta medição.** O
> aviso deixou de ser um número só:
>
> ```
> antes   22 Done REQ(s) with open criteria exempt ... 0 enforced
> depois  22 Done REQ(s) ... exempt ... (22 inherited from upstream/main), 0 enforced
> ```
>
> E o discriminante que ele adotou é o **derivado** — o arquivo existe no ramo padrão do remote
> `upstream` —, a mesma forma do nosso `check-inherited-req.sh`, **sem campo novo no frontmatter**.
> A saída 1 (isentar herdada) ficou **fora de escopo** por decisão dele, declarada na issue.
>
> 🔴 **Então a regra abaixo mudou de peso**, e fica registrada porque explica por que a issue foi
> aberta: hoje a decomposição se lê direto no `validate`. O gate continua sendo o único que
> **exclui** herdada do veredito e imprime o denominador — o produto *informa*, o gate *decide*.

🔴 **A regra de 2026-10-08, antes do #545:** o número do `req_done_open_criteria` **não** é
indicador de dívida nossa. Quem quiser o nosso número roda o gate; ele imprime o denominador e
exclui as herdadas.


**Ele também exige a PROCEDÊNCIA no frontmatter de cada uma das 28** —
`upstream_origin: "kgsaran/trackfw:docs/req/<basename>"`. É a decisão do ML-2A da mesma REQ, tomada
depois que a medição fechou as saídas: remover está vetado em 28 de 28 (26 pelo snapshot congelado do
barrier, 2 por ADR nossa), e mover está proibido pelo escopo negativo. Sobrou declarar — e a
declaração tem gate, senão alguém apaga a linha e nada acusa.

🔴 **A declaração vive só no frontmatter, e isso foi medido.** Quando as 28 edições entraram, o
`req list` dos três runtimes lia o status de uma linha do **corpo** (`> Date: … | Status: <status>`),
não do frontmatter — e uma nota em blockquote abaixo do H1 poderia virar o "status" da REQ.
Falsificado por efeito na época: `req list` antes e depois das 28 edições saiu byte a byte idêntico.

**Isso mudou com o [#341](https://github.com/kgsaran/trackfw/pull/341) do upstream (2026-09-12):** o
`req list` passou a ler o `status:` do **frontmatter**, e só cai no corpo quando o frontmatter não tem
o campo. Medido com o binário antes e depois do merge, no mesmo acervo:

```
70 REQs listadas, casadas por nome   48 mudaram · 22 iguais
  unknown          -> status real      33
  texto do corpo   -> status real       6    (ex.: "<status>` (regex ou strings.Split)")
  status do corpo  -> status do frontmatter, que discordava   9
depois: 0 unknown · 0 texto de corpo tomado por status
```

🔴 **O limite que sobra é o fallback:** REQ **sem** `status:` no frontmatter continua lendo o corpo,
então o risco do blockquote vale para ela. Hoje nenhuma das 70 cai nisso — mas é propriedade do
acervo, não garantia do comando.

Como os outros, é **nosso**, e **não tem alvo no `Makefile`**, pelo mesmo motivo da seção abaixo.

## As 14 branches `upstream-pr/*` foram removidas em 2026-10-05 — e onde o conteúdo ficou

Elas viviam no local **e no `origin`** desde a campanha de contribuição de agosto/setembro, e o acervo
de branches **afirmava quatorze propostas pendentes ao upstream**. Nenhuma estava pendente.

**Dez entregues, quatro caducadas, zero vivas.** O denominador reconcilia: 14 = 10 + 4.

| entregues (PR mesclada no upstream) | caducadas |
|---|---|
| `gate-do-barrier-morre-em-cp1252` #238 · `gate-doctor-remote-nao-roda-sem-symlink` #245 · `other-bucket-no-status-de-go-e-node` #263 · `package-lock-parado-em-6-1-0` #249 · `slug-do-python-deleta-em-vez-de-colapsar` #247 · `teste-do-gitattributes-fixa-o-arquivo-inteiro` #254 · `gitattributes-test-limpa` (sem PR — **mesmo commit**, entrou como `c9438bd8` pela #254) · `testes-de-sincronia-de-status-no-move-do-roadmap` #248 · `tripwire-de-disco-trunca-o-corpus-congelado` #257 · `write-fixture-crlf-corrompe-nao-ascii` #240 | `geradores-python-escrevem-crlf` #225 · `tty-do-python-no-windows` #224 · `utf8-do-cli-python` #223 — **as três morreram com a v8**, que apagou o CLI Python · `windows-home-e-bit-de-execucao` #222 |

**Onde o conteúdo sobrevive, conferido antes de apagar:** as 13 com PR mantêm `refs/pull/<N>/head` no
GitHub mesmo sem a branch de origem — medido depois da remoção, o diff da #222 continua servido. A
única sem PR tem o commit idêntico em `upstream/main`.

🔴 **Duas lições, e as duas invertem a leitura ingênua:**

- **`git cherry` sozinho classifica errado.** Seis das dez entregues saem `+` (patch-id não bate),
  porque **merge por squash reescreve o patch**. Quem usasse só o `cherry` registraria seis branches
  entregues como pendentes. O PR terminal é o discriminante; o `cherry` só confirma as que entraram
  verbatim.
- **PR fechada não é trabalho descartado.** A #222 foi fechada, e mesmo assim o
  `upstream/main:internal/homedir/homedir.go` carrega **o nosso texto** (*"The trackfw test suites
  isolate the home directory"*, *"%USERPROFILE% on Windows"*): a metade Go foi absorvida. A metade do
  bit de execução virou a #421, fechada pelo #522. Classificar pelo estado do PR sem olhar o produto
  teria dado por perdido algo que está em produção.

**A remoção do remoto foi por `MSYS_NO_PATHCONV=1 gh api -X DELETE .../git/refs/heads/<branch>`**, que
é a via declarada aqui — `git push --delete` é bloqueado pelo hook, e 🔴 **contornar o hook continua
vetado, inclusive para isto**. No local foi `git branch -D` e não `-d`: elas não são ancestrais da
**nossa** `main`, porque o conteúdo foi para a `main` do **upstream**, por squash.

Detalhe e tabela por branch na `REQ-2026-10-05-as-14-branches-upstream-pr-sao-todas-terminais`.

## ✅ Desde a 9.5.0 existe rota governada para apagar branch remota — medida aqui

A seção acima diz que a remoção das 14 branches foi por `MSYS_NO_PATHCONV=1 gh api -X DELETE`,
porque `git push --delete` é bloqueado pelo hook e **contornar o hook continua vetado**. Isso
descrevia o estado de 2026-10-05, quando **não havia terceira porta**.

O [#559](https://github.com/kgsaran/trackfw/pull/559) do upstream (mesclado em 2026-10-12 17:42,
publicado na **9.5.0**) criou a porta: `trackfw branch prune --remote --apply` apaga no `origin`
**apenas** a branch integrada por PR mergeado, **condicionada ao tip avaliado** (lease). E o guard
passou a **apontá-la** em vez de só negar.

🔴 **Medido por efeito com o binário 9.5.0 da árvore, sem cano entre o comando e o `rc`** — as três
grafias de remoção, mais dois controles positivos e dois negativos:

```
rc=2  git push origin --delete chore/x     <- aponta `branch prune --remote --apply`
rc=2  git push origin :chore/x             <- aponta a rota nova
rc=2  git push origin +:chore/x            <- aponta a rota nova
rc=2  git push origin main                 <- mensagem GENERICA, sem a rota
rc=2  git push origin v9.9.9               <- tag: generica (nao e remocao de branch)
rc=2  git commit -m x
rc=0  git status
rc=0  git log
```

As duas últimas são o controle negativo; a quarta e a quinta são o que prova que o detector
**discrimina** em vez de casar `push` com substring.

🔴 **E o `rc` da primeira medição saiu errado por `| head -2` entre o comando e o `$?`** — sexta
ocorrência da mesma lição neste repositório, cometida com ela escrita na memória. O `rc=0` que
apareceu era do `head`. A forma que funciona está acima: redirecionar para arquivo, rodar sem cano,
ler o `rc` na linha seguinte.

**O que muda na prática:** para apagar branch remota, use o comando. O `gh api -X DELETE` continua
sendo a saída para o que o comando **não** cobre — branch que não vem de PR mergeado, como eram as
`upstream-pr/*` do upstream, que nunca foram PRs do nosso `origin`. 🔴 **O veto ao contorno do hook
não mudou**, e agora tem menos pretexto.

### O prazo das operações de rede, e a nossa margem

A mesma 9.5.0 fecha a [#556](https://github.com/kgsaran/trackfw/issues/556) dele — um `trackfw push`
dele ficou **70 min** pendurado num `git fetch` sem prazo. Dois controles, com padrão:
`TRACKFW_NETWORK_TIMEOUT` (60 s, metadados) e `TRACKFW_PUSH_TIMEOUT` (30 min, transferência), teto de
24 h.

**Medido por efeito, com o binário da árvore:**

```
fetch de metadados DAQUI, 3 passadas por remote
  origin    1687 · 1446 · 2310 ms      upstream  1631 · 1199 · 1175 ms
  -> margem de 26x a 50x contra os 60 s

TRACKFW_NETWORK_TIMEOUT=1ms   "could not fetch origin (git fetch timed out after 1ms
                               (TRACKFW_NETWORK_TIMEOUT)) — evaluating with possibly stale data"
                              e o gh: "gh timed out after 1ms (TRACKFW_NETWORK_TIMEOUT)"   rc=0
TRACKFW_NETWORK_TIMEOUT=abc   "is invalid (...); using default 1m0s"                        rc=0
TRACKFW_NETWORK_TIMEOUT=48h   "exceeds maximum 24h; using default 1m0s"                     rc=0
```

O estouro **nomeia a variável** e o comando **prossegue** — é o contrato que ele documenta para
`push`, `ship` e `prune`. Para `release tag` é **falha fechada**, e nos POSTs de tag/ref a mensagem
declara *"remote state is uncertain"*.

🔴 **Resíduo dele que é do nosso shell:** o **RS-2** diz que, no estouro, o `ssh` **neto fica órfão**
— medido na VM dele em Git Bash (retorna em ~10 s, o `ssh` falso segue vivo) e **PowerShell não
medido**. O nosso terminal é PowerShell. Não é bloqueante para nós (o comando retorna), mas se
aparecer `ssh` pendurado depois de um estouro, a causa está nomeada.

**Observação pequena, não levada como issue:** com valor inválido o aviso sai **duas vezes** por
comando no `branch prune`, porque dois sítios leem a variável e cada leitura avisa. Não é ruído
permanente — só aparece com valor errado, que se corrige —, então não tem a forma da
[#530](https://github.com/kgsaran/trackfw/issues/530).

## Ratchet de Windows do upstream: onde roda, e por que fica fora do agregador

O gate que confere as listas de falha **por nome** é o `scripts/check-windows-known-failures.py` do
**upstream**, lido inteiro no ML-0A da `REQ-2026-09-10-baselines-de-suite-nunca-foram-versionados`.
Convergimos para ele em vez de construir o nosso: seria a segunda solução para um problema que já tem
uma.

| parte | onde roda | custo medido |
|---|---|---|
| o ratchet, sobre as três suítes | `windows-full-suites`, no `quality.yml` compartilhado | job de 488 a 604 s; o ratchet em si, 0 a 1 s |
| o self-test | `local-gates.yml`, só nosso, em `ubuntu-latest` | 0 s |

Custo por suíte, nos três runs medidos em 2026-09-11 (`34603239796`, `34598894601`, `34596059692`):
Go 136 a 183 s, Node 128 a 198 s, Python 110 a 132 s.

> **Atualização de 2026-09-16 (v8).** A lista `entries` do `.github/windows-known-failures.json` ficou
> com **14 nomes, todos `go`** — as 24 entradas de Node e Python foram para `removed[]` com
> `removal_note: "no-longer-runs"`, e a suíte `pytest` saiu do `windows-full-suites`. Os custos acima
> são de antes. O self-test continua no `local-gates.yml`, agora sem `setup-python`: usa o `python3`
> do `ubuntu-latest`.

**Fica fora do `run-local-gates.sh`, e o motivo não é o custo:**

1. O veredito precisa dos artefatos das **três suítes completas rodadas no Windows**. Sem eles, a
   guarda de artefato do próprio ratchet reprova — de propósito.
2. A lista é de falhas **de Windows**. O agregador roda em `ubuntu-latest`, onde ela não diz nada.
3. O agregador conhece só os `.sh` **nossos**. O ratchet é `.py` do upstream: executado, nunca editado.

A parte que roda em Linux — o self-test — está no `local-gates.yml` (ML-1A), com guarda sobre o
denominador e com os comandos do GitHub desligados enquanto ele roda: os casos sintéticos imprimem
`::error::` de propósito, e sem isso um job verde aparecia com 10 erros.

> ✅ **Os "8 mascarados" caducaram em 2026-09-11, e esta seção afirmava o contrário até 2026-09-29.**
> A `ADR-2026-09-11-o-gitattributes-do-fork-alinha-ao-upstream-porque-mascarava-defeito-de-produto-sem-custo-medido`
> decidiu a **opção A** — alinhar byte a byte e tirar o bloco local inteiro —, e ainda emendou a
> `ADR-2026-08-29` para reclassificar o `.gitattributes` de local para upstream. Medido por efeito em
> 2026-09-29: `git diff main upstream/main -- .gitattributes` sai **vazio**.
>
> 🔴 **Por que isso não é detalhe:** documentação que descreve divergência inexistente faz o próximo
> merge procurar conflito onde não há. É o mesmo erro que este arquivo já pagou uma vez, na nota de
> 2026-09-05 sobre o `_force_utf8_output`. O ponto cego real, medido no lugar do que estava escrito,
> está abaixo.

🔴 **Um ponto cego, declarado — e ele tem prazo:**

- **Sumida é aviso, não reprovação** — decisão escrita do mantenedor: consertar um teste não pode
  quebrar o CI. Aposentar um nome exige `removal_note` no `.github/windows-known-failures.json`, que é
  compartilhado: não se edita aqui.

  > ✅ **Resolvido em 2026-10-03 pelo [#509](https://github.com/kgsaran/trackfw/pull/509), que é
  > nosso.** A exposição voltou a ZERO. O que estava escrito aqui — *"a nossa exposição deixou de ser
  > ZERO, e o +1 tem nome"* — valeu de 2026-09-29 (merge do #479) até o merge do #509 em `de9df66c`,
  > e **fica registrado abaixo** porque é o episódio que explica o conserto, não porque descreva o
  > estado atual.
  >
  > **Medido no CI do #509**, no `windows-full-suites` do repositório dele:
  >
  > ```
  > ML-2A/2B: 14 observed / 14 active / 24 removed. Go 14/14
  > --- PASS: TestBranchStateE2E_AC2_DoneOnlyBlocksCreation
  > --- PASS: TestBranchStateE2E_AC2_ByAgent_DoneOnlyBlocksCreation
  > ```
  >
  > O `+1 NOVO` desapareceu porque a causa foi removida: o teste passou a montar **fixture sintética**
  > em vez de copiar o `docs/roadmaps/done/` plano do repositório real.
  >
  > **E confirmado pelo lado do fork**, no `windows-full-suites` do PR #191 — a corrida que trouxe o
  > `de9df66c` para cá:
  >
  > ```
  > ML-2A/2B: 14 observed / 14 active / 24 removed. Go 14/14
  > --- PASS: TestBranchStateE2E_AC2_DoneOnlyBlocksCreation
  > --- PASS: TestBranchStateE2E_AC2_ByAgent_DoneOnlyBlocksCreation
  > ```
  >
  > Duas corridas, dois repositórios, mesmo veredito: `14 observed / 14 active`. A medição no CI dele
  > provava que a correção funciona no layout plano; esta prova no `by_agent`, que é o nosso.
  >
  > 🔴 **A regra que o episódio deixou, e que continua valendo:** quando o ratchet acusar nome novo, o
  > remédio que ele sugere — *"add to `.github/windows-known-failures.json` with a source run id"* —
  > **está vetado aqui**, porque o arquivo é compartilhado com o upstream (é a decisão escrita acima,
  > que este bloco não revoga). A saída legítima é a correção no upstream, e foi o caminho tomado:
  > issue [#502](https://github.com/kgsaran/trackfw/issues/502) com a medição, depois PR com a
  > correção. Entre a issue e o merge, **todo PR nosso que rodasse a suíte de Windows tinha dois
  > vermelhos pelo mesmo motivo** — o teste e o ratchet —, e isso é custo aceito, não defeito nosso.
  >
  > **O registro do episódio**, medido no `windows-full-suites` do nosso PR #191 (run `37021938293`),
  > a primeira corrida nossa com a regra nova do #479:
  >
  > ```
  > D7         14 entradas ativas · 14 com `reason` · 0 sem      -> satisfeito
  > D4         14 entradas comparadas — nenhuma deleção silenciosa
  > baldes 1 e 2  vazios (nenhuma entrada passou nem deixou de rodar)
  > NOVO       15 observed / 14 active  ->  Go 15/14 [+1 NOVO]
  >
  > ML-2A ratchet: NEW Go assertion failure not in known list:
  >   'TestBranchStateE2E_AC2_DoneOnlyBlocksCreation'
  > ```
  >
  > O D7 e o D4 daquela medição continuam valendo: 14 entradas ativas, 14 com `reason`, nenhuma
  > deleção silenciosa.
  >
  > O registro de antes do merge do #479 fica abaixo, com as duas armadilhas de medição, que continuam válidas.

  **Antes do merge a exposição era ZERO**, nas três frentes —

  ```
  balde 1 e 2   nenhuma: log real do windows-full-suites do nosso PR #181 diz
                "ML-2A/2B: 14 observed / 14 active / 24 removed. Go 14/14"
                todas as 14 caem no balde 3
  D7            as 14 estavam sem `reason` na nossa árvore — e o próprio
                #479 preencheu as 14 no mesmo commit (conferido em pr479:.github/…)
  gitattributes já alinhado, então não há nome passando aqui por mascaramento
  ```

  🔴 **Duas armadilhas de medição, para não repetir:** contar `::warning::` no log do job acusa 3
  ocorrências que são o **código sendo exibido** (prefixo `[36;1m`), não saída do ratchet. E ver "14
  sem `reason`" na nossa árvore parecia reprovação garantida até se ler a versão **do PR**, que as
  preenche. As duas levariam a alarme falso.

## Gate de gate: um comando por linha (`scripts/check-gates-uma-linha-por-comando.sh`)

A regra 5 de `docs/cli-parity.md` decide que **cada linha não-vazia e não-comentário do bloco
`**Gates da wave:**` é um comando**, executado da raiz num `sh -c` próprio. Linhas não compartilham
estado — nem `export`, nem `cd`, nem variável, e principalmente nem **construção multilinha**.

```bash
bash scripts/check-gates-uma-linha-por-comando.sh
```

Lê o `roadmap_dir` do `trackfw.yaml` (nunca chumbado), varre recursivamente, imprime o denominador e
reprova a próxima linha que não rode sozinha.

**Medido neste acervo em 2026-10-01, antes da correção:** 83 roadmaps, 18 arquivos com bloco, **40
linhas de comando — 19 achados em 5 blocos**, e 🔴 **quatro dos cinco em roadmap `done/`**.

| estado | wave | ruins | roadmap |
|---|---|---|---|
| backlog | 0 | 4 de 4 | `…2026-08-29-atualizar-para-a-upstream-main-com-o-fix-de-symlink` |
| done | 0 | 2 de 3 | `…2026-09-05-onda-1-de-contribuicao-ao-upstream` |
| done | 0 | 2 de 4 | `…2026-09-05-onda-2-de-contribuicao-ao-upstream` |
| done | 0 | 2 de 3 | `…2026-09-05-ondas-3-e-4-visibilidade-do-denominador` |
| done | 0 | 9 de 12 | `…2026-09-05-reqs-que-passam-so-por-prosa` |

**O custo não era a desarrumação.** Reproduzido por efeito com o binário, no `onda-1` wave 0:

```
- for n in 273 274 275 268; do:  exit 2
- gh issue view "$n" … :         exit 1   ← EXECUTOU, com $n vazio
- done:                          exit 2
```

Um laço correto virava **três** falhas, e a do meio **rodava** — não é fragmento recusado, é comando
errado executando. As quatro waves de `done/` saíam `result: blocked`; depois da correção, `passed`.
Ou seja: havia **wave fechada como concluída cujo gate nunca pôde passar**, e a causa era parsing, não
gate reprovando. É a Regra Dura de Reconciliação atingida por um defeito de leitura.

🔴 **Por que o `sh -n` vai por STDIN e nunca por argumento.** `sh -n -c "$cmd"` **mente no Windows**.
Medido em 2026-10-01, em Go e em Python: quando o fragmento **não tem espaço**, o argumento sofre
escape na ida e a aspa chega ao `sh` como contrabarra —

```
enviado   esperado="scaffold.go
recebido  esperado=\scaffold.go     ← atribuição VÁLIDA, `sh -n` sai 0
```

— e o fragmento passa. Com espaço a ida e volta é fiel (`echo "abre` sai 2), o que faz a classe ser
estreita e **passar desapercebida**. O discriminante é a presença de **espaço**, não a aspa ímpar.

> ✅ **A metade do PRODUTO caducou em 2026-10-01**, no mesmo dia em que foi escrita. O
> [#495](https://github.com/kgsaran/trackfw/pull/495) do upstream trocou o transporte do texto do gate
> de argv para **stdin** nos dois sítios — `checkGateFragments` e `runGateCommand` —, e entrou aqui no
> sync de `99616fe1`. **Medido por efeito na nossa `main` depois do merge:**
>
> ```
> esperado="scaffold.go    ✗ gates: blocked   line N: incomplete command
> x="ab                    ✗ gates: blocked
> true                     ✓ gates: passed    ← controle
> ```
>
> Antes do merge os dois primeiros saíam **verdes nesta máquina**. O mecanismo do argv continua real —
> é por isso que **o nosso gate usa stdin** — mas **o produto já não o sofre**. Não leia mais
> "gate malformado passa" como estado atual do `barrier`.
>
> 🔴 Por que este bloco existe em vez de a seção ser apagada: o motivo do nosso `sh -n` por stdin é a
> medição acima, e sem ela alguém "simplifica" o gate de volta para argv. E este arquivo já pagou duas
> vezes por descrever defeito que não existe mais — a nota do `_force_utf8_output` (2026-09-05) e a dos
> "8 mascarados" (2026-09-29).

**O registro da medição, como ela foi feita.** `runGateCommand` chamava
`exec.Command("sh", "-c", command)`, e no Windows linha de gate malformada dessa forma saía **0** —
gate malformado contava como gate que passou. Com os dois controles fechando: `false` saía 1 nos dois
caminhos e `echo "abre` saía 2 nos dois.

Reportado no upstream na [#491](https://github.com/kgsaran/trackfw/issues/491). Ele havia implementado
o detector da Wave 2 com `exec.Command("sh", "-n", "-c", gc.Text)`, e medido contra o binário **dele**,
em `1290231b`, o detector não via a forma sem espaço:

```
esperado="scaffold.go    ✓ gates: passed     ← o detector não via (1290231b)
echo "abre               ✗ gates: blocked    ← "line 79: incomplete command"
true                     ✓ gates: passed     ← controle
```

Ele aceitou a medição no mesmo PR, escolheu **stdin** por um braço que eu não tinha — no bash 3.2 do
macOS o `eval` sai 1 onde o `sh -c` sai 2 —, e transformou a ressalva do invariante em guard: os dois
sítios recusam texto com `\n` ou `\r` **antes** de chamar o `sh`.

**Duas guardas de vacuidade**, e a segunda é a que importa: se **zero** linhas de comando saírem da
extração enquanto houver arquivos com bloco, o classificador parou de casar e o gate passaria
descrevendo o vazio. Ele falha nomeando o denominador.

**Uma passada de `awk` sobre todos os arquivos, de propósito.** A primeira versão do gate irmão fazia
`grep` por arquivo e por marcador e **não terminou em 120 s** nesta máquina: criar processo no MSYS é
caro, e gate que não termina não é gate.

Como os outros, é **nosso**, e **não tem alvo no `Makefile`** pelo mesmo motivo dos demais.

### O resíduo declarado: o roadmap que hoje está em `abandoned/`

> 🔴 **Esta seção dizia `backlog/` e ficou errada por quatro dias.** O roadmap foi para
> `abandoned/` em **2026-10-03 15:33**, no commit `a5f19c64` — *"varredura de caducidade dos 11
> roadmaps parados, com veredito medido em cada"* —, com veredito **`(c) caducou`** escrito no próprio
> arquivo. Ele já diz lá: *"Fica como está, agora em `abandoned/`, onde gate vermelho não é
> contradição."*
>
> **O que NÃO mudou:** o `8` continua no bloco de gates, de propósito, e continua reprovando por
> premissa velha. O estado do roadmap mudou; a decisão sobre o critério, não.

O bloco do `…2026-08-29-atualizar-para-a-upstream-main…` teve a **forma** corrigida (4 linhas → 1,
sem `<(...)`, que não é POSIX e morre sob `dash` no CI do upstream). O gate **reprova por motivo
real**: a colisão que ele exige ser 8 era **914** quando medida, porque o roadmap é de 29/08 e a
premissa envelheceu com os merges.

🔴 **O `8` não foi trocado por `914`.** Ajustar o critério para caber no estado atual é fabricar
histórico — a mesma saída que o `check-req-done-com-criterio-aberto.sh` recusa. Com o roadmap em
`abandoned/`, gate vermelho ali não é contradição: é trabalho **não feito e assim declarado**, com o
sinal legível. E **o barrier não alcança nem `backlog/` nem `abandoned/`**, então esse bloco é o único
dos cinco cuja correção não pôde ser verificada por efeito pelo produto — medido rodando a linha
direto: `sh -n` rc=0 (forma boa), execução rc=1 (premissa velha).

## Gate de marcador de REQ ancorado (`scripts/check-req-marcador-ancorado.sh`)

Acusa REQ nossa que **tem** `ADR:` ou `Roadmap:` no texto mas nunca **ancorado em início de linha e
com valor** — o defeito da `REQ-2026-09-05-reqs-que-passam-so-por-prosa-tres-do-acervo-sem-link-real-de-adr`.

```bash
bash scripts/check-req-marcador-ancorado.sh
```

Lê o `req_dir` do `trackfw.yaml`, varre recursivamente, e distingue três estados: **ancorado com
valor** (ok), **vazio pelo template** (`ADR: ` e fim de linha — não é prosa, decisão do ML original) e
**só em prosa** (reprova). Medido em 2026-10-01: **73 REQs · 146 marcadores · 146 ancorados · 0 em
prosa**; em 2026-10-05, **78 · 156 · 156 · 0**. O denominador cresce com o acervo — o que o gate
afirma é o **zero da terceira classe**, não o total.

**Ele existe porque a lógica morava dentro do bloco de gates daquele roadmap, em `python -c "` com DEZ
linhas** — e pela regra 5 aquelas dez linhas nunca rodaram como um programa: 9 das 12 reprovam `sh -n`
sozinhas.

🔴 **E o gate carregava um defeito a mais, de autoria.** O que estava escrito era

```python
empty = (m+' \n') in c or (m+' \r\n') in c
```

e as **contrabarras foram comidas por heredoc** na hora de escrever. O que ficou no arquivo tem
newline literal nas duas pernas — as duas ficaram **idênticas**, e o caso **CRLF deixou de ser
verificado**. Conferido com `cat -A` em 2026-10-01.

Aqui o CRLF não é remendado com uma segunda perna: é **removido na entrada**, o que cobre os dois fins
de linha por um caminho só. Os arquivos deste repo são CRLF (205 de 205 linhas no roadmap medido),
então sem isso o `$` do `grep` nunca casaria — e o gate sairia verde por não achar nada.

**Falsificado nas duas direções**, com REQ plantada e removida: marcador só em prosa → `rc=1` nomeando
as duas ocorrências; `ADR: ` vazio **em CRLF e em LF** → conta como template, `rc=0` nos dois. Sem o
segundo braço eu não saberia se o `tr` é o que faz passar.

🔴 **Armadilha de medição, da própria autoria deste commit:** `cat -A` depois de `sed` mostrou as
linhas **sem** `^M`, e eu quase registrei o arquivo como LF — o `sed` do MSYS converte CRLF em modo
texto. Quem disse a verdade foi contar os bytes.

## Gate de predicados de plataforma (`scripts/check-platform-predicates.sh`)

O `scripts/testdata/platform-predicates.tsv` deixou de ser tabela decorativa: o gate executa cada
caso contra o predicado **real** do runtime. 20 casos, 5 famílias.

```bash
bash scripts/check-platform-predicates.sh
```

**Roda no Windows, local, e NÃO entra no CI — decisão medida, não preferência.** 14 das 20 linhas
divergem entre `esperado` e `nativo_windows`, ou seja, só dizem algo no Windows; em `ubuntu-latest`
o gate consultaria a coluna `esperado` e passaria descrevendo o que já se sabe. Pior: a linha do
`execbit` reprovaria lá, porque `sem-bit` é fato de NTFS e não expectativa cross-SO.

**Três guardas, cada uma por um modo de falha medido:**

1. **Integridade do vetor** — cada linha declara o comprimento em bytes do campo `caso`, e o gate
   confere **antes** de comparar qualquer predicado. Existe porque em 2026-09-08 um heredoc comeu
   metade das barras invertidas de uma sonda e quase inverteu a conclusão. Num corpus de caminhos,
   barra perdida vira verde falso.
2. **Despacho por família** — a coluna `caso` não é homogênea: em `anchored` é string de entrada,
   nas outras é nome de cenário. Leitor uniforme daria verde por coincidência de tipo.
3. **Vacuidade** — casos executados têm de igualar as linhas não-comentário.

Família que não pode ser exercitada **declara-se N/A com a razão** (hoje: `bash`, porque
`System32ash.exe` não existe sem WSL), nunca em silêncio.

Como o `upstream-sync.sh`, ele é **nosso** e não tem alvo no `Makefile`, pelo mesmo motivo abaixo.

**Não há alvo no `Makefile` de propósito.** O `Makefile` é arquivo compartilhado com o upstream, e
modificá-lo criaria divergência de produto que todo merge futuro pagaria. Acrescentar arquivo novo
em `scripts/` não cria divergência — é o mesmo precedente dos outros três scripts só nossos.

**Governança local** (o `trackfw.yaml` daqui sobrescreve dois defaults do produto):

- `req_dir: docs/requisições` — não `docs/req`. O nome em português é histórico.
- `roadmap_namespacing: by_agent`, agentes `[apolo, artemis, claude]`, então os artefatos ficam em
  `docs/requisições/<agente>/` e `docs/roadmaps/<agente>/{backlog,wip,done}/`.

A governança do upstream **não** é importada: as ADRs, REQs e roadmaps dele cairiam dentro de
`docs/adr/` e `docs/roadmaps/`, que é onde vive a governança daqui. 🔴 **A ordem de grandeza não é
estática** — esta seção dizia "52 ADRs, 140 REQs e 142 roadmaps", medido quando foi escrita; em
2026-10-05 são **82, 249 e 246**. Derive quando precisar do número, com
`git ls-tree -r --name-only upstream/main -- docs/adr`.

**Divergência local de produto: NENHUMA.** Medido em 2026-09-05 e re-medido em 2026-10-02, agora com
o instrumento certo:

```bash
base=$(git merge-base HEAD upstream/main)
git diff --name-only "$base" HEAD -- internal npm/src pypi/trackfw cmd .github Makefile
# só .github/workflows/local-gates.yml, que é SÓ NOSSO — adição, não divergência
```

🔴 **A comparação tem de ser ancorada na BASE DE MERGE, e o comando que esta seção publicava até
2026-10-02 era de dois pontos** (`main upstream/main`). A diferença não é estilo — ela inverte o
veredito assim que o upstream publica e a nossa `main` fica atrás. Medido no PR #192, com o upstream
quatro merges à frente (#500, #501, #503, #506):

```
dois pontos  HEAD..upstream/main            28 arquivos  ->  21 compartilhados "divergentes"
base..HEAD   (o que NÓS mudamos)             1 arquivo   ->   0 compartilhados
```

O dois-pontos responde *"o upstream andou?"*, não *"nós mudamos?"* — e quem pagou foi o nosso próprio
gate `Divergência de produto tem de ser ZERO` do `local-gates.yml`, que **reprovou o PR #192** com a
divergência real em zero. Ele passou a ser ancorado na base no mesmo PR, com guarda de vacuidade
(`upstream/main:Makefile` ilegível reprova, para "zero" nunca significar ref que não chegou) e com o
número de arquivos que o upstream mudou desde a base impresso como **informação**, não como falha.

É a terceira vez que o dois-pontos engana neste fork — a primeira foi um alarme falso de deleção de um
teste nosso que o três-pontos mostrou inexistente.

**Limite declarado:** o gate compara **commits**, então mudança não commitada não é vista — medido em
2026-10-02, com uma sonda plantada no `Makefile` sem `git add`: `div=0`. Em CI isso não é limitação,
porque lá tudo chega commitado. Mesma classe do limite já declarado no
`check-os-predicate-classification.sh`.

**Falsificado nas duas direções em 2026-10-02:** com o filtro alargado para incluir o `CLAUDE.md` —
arquivo compartilhado que este commit muda —, o mecanismo **acusa** (`div=1`); e o
`local-gates.yml`, que não existe no upstream, continua **não contando** por ser adição.

**Adição não é divergência: nenhum arquivo compartilhado difere.** Os arquivos só nossos são
adições que o upstream não tem, e 🔴 **a lista NÃO se escreve à mão** — ela se deriva, porque a versão
escrita aqui ficou errada por um mês:

```bash
git ls-tree -r --name-only upstream/main -- scripts > /tmp/up.txt
for f in scripts/*.sh; do grep -qx "$f" /tmp/up.txt || basename "$f"; done
```

Medido em 2026-10-05: **16**. O `scripts/run-local-gates.sh` deriva o mesmo conjunto e **reprova** se
algum deles não estiver em `EXECUTAR` ou em `FORA` — é ele, não esta seção, que mantém o conjunto
honesto.

### ✅ E as declarações do agregador ganharam guarda em 14/11/2026 — contar backtick NÃO servia

O comentário do `FORA` declarava, por escrito, que **nada olhava**: trocado o heredoc citado por aspa
dupla, qualquer backtick no texto do motivo **executa** e a saída do comando entra na string em
silêncio — medido em 09/11/2026, quando *"por `gh` falso no PATH"* virou *"por Work s..."*, a ajuda do
`gh` costurada. O agregador seguia **verde**, porque a guarda de completude só lê o nome antes do `|`.

🔴 **A primeira versão da guarda contava backticks, e a falsificação a REFUTOU no mesmo dia:**

```
FORA convertido para aspa dupla
  backticks no fonte das declaracoes   6
  backticks na variavel                6     <- BATEU
  entradas no fonte / na variavel      8/8   <- RECONCILIOU
  e a variavel estava CORROMPIDA: 69 linhas da ajuda do `gh` costuradas dentro
```

**A saída injetada trouxe 6 backticks PRÓPRIOS** — `` `gh <command> --help` ``, `` `gh help
exit-codes` ``, `` `gh help accessibility` `` —, e repôs exatamente o número que havia comido.
**Contagem de caractere não é identidade de bytes**, e as entradas sobreviveram porque só o *texto do
motivo* foi corrompido.

**A invariante que funciona é byte a byte:** cada linha de declaração do fonte — `<nome>|<motivo>` no
`FORA`, `<nome>.sh` no `EXECUTAR` — tem de aparecer **idêntica** na variável, por `cmp` das duas
listas ordenadas. Isso é independente da forma da atribuição, que é o que a versão por contagem
prometia e não entregava.

**Falsificada em quatro direções, com a cópia dentro de `scripts/` para o `ROOT_DIR` resolver certo:**

| sonda | veredito |
|---|---|
| `FORA` em aspa dupla (o defeito real de 09/11) | **FALHA**, e o `diff` imprime `(um  por run)` e `lia ,` |
| backtick plantado numa declaração do `EXECUTAR` | **FALHA** |
| declarações apagadas (extração não acha nada) | **FALHA** por vacuidade — `0 == 0` não passa |
| cópia intacta | guarda **OK**; o único vermelho é a completude reclamando do arquivo de sonda |

🔴 **Três sondas minhas saíram malformadas antes de alguma medir o que eu queria** — um `sed` que
deixou o `)` órfão do heredoc (erro de sintaxe lido como veredito), um `\|` dentro de `sed -E` que
corrompeu a linha 1, e um teste "isolado" que **escapou os backticks** (`\``) e por isso mediu outra
coisa. A fixture que acertou vive em **arquivo escrito por `Write`**, porque conteúdo com backtick não
viaja dentro de string de comando — a regra inviolável deste arquivo, aplicada ao próprio instrumento
que a verifica.

### 🔴 Quatro gates do upstream lintam os NOSSOS `.sh` — rode-os ANTES de subir mudança de script

A primeira versão da guarda acima **reprovou o CI** por um gate que eu não sabia existir, e o custo
foi uma corrida inteira:

```
scripts/check-mktemp-cleanup.sh
scripts/run-local-gates.sh:115: variable TMP_BT created by mktemp without
                               guaranteed cleanup (ADR D2)
make: *** [Makefile:235: parity-rest] Error 1     ->  parity cascateia
```

**O gate estava certo e eu estava errado pelo lado certo:** eu havia tirado o `trap` **de propósito**,
porque a guarda de completude instala o dela e um `trap … EXIT` substitui o anterior — e o gate chama
esse mesmo perigo de **`LAST-TRAP RULE`**, com `rm` no caminho normal classificado como *"NOT
guaranteed cleanup"*. O diagnóstico estava certo; o remédio, não. A saída documentada é a forma
**`CONTAINED`** — `V=$(mktemp … "$W/…")` com `W` coberto —, então hoje há **um `mktemp` e um `trap`**,
criados uma vez, e os dois usuários dividem o diretório.

🔴 **E o gate nasceu da `REQ-2026-11-11`, que fecha a NOSSA [#676](https://github.com/kgsaran/trackfw/issues/676)** — levamos o achado e ele voltou como
instrumento que nos cobra. É o desenho funcionando, não ironia.

**A lista NÃO se escreve aqui — deriva-se**, e são os gates dele que varrem `git ls-files '*.sh'`:

```bash
MSYS_NO_PATHCONV=1 git ls-tree -r --name-only upstream/main -- scripts > /tmp/up.txt; grep -lE 'ls-files.*\*\.sh' scripts/check-*.sh | grep -Fxf /tmp/up.txt
```

Medido em 14/11/2026: **4** — `check-mktemp-cleanup`, `check-no-trap-local-var`,
`check-interpolated-path-in-python` e `check-git-branch-guard-hook-schema`, todos `rc=0` depois da
correção. 🔴 **Rodar os quatro é barato e NÃO é `make parity-rest`**, que esta casa continua não
rodando na raiz; o nosso agregador não os conhece, porque ele só executa os `.sh` **só nossos**.

#### 🔴 E a linha acima é a TERCEIRA forma dela — a publicada aqui até 04/12/2026 NÃO TERMINAVA

A forma anterior punha um `git ls-tree` **dentro** do laço, um por script. Medido em 04/12/2026, com
80 arquivos em `scripts/check-*.sh`:

```
a forma publicada aqui        ls-tree DENTRO do laco          >120 s — estourou o teto, nao terminou
um ls-tree + greps no laco    160 processos                   20,3 · 22,9 · 20,3 s   (tres passadas)
a forma acima                 3 processos no total             0,679 · 0,715 · 0,631 s
                              conjunto conferido por `cmp`:   IDENTICO nas tres
```

🔴 **A causa NÃO é o `ls-tree`, e essa foi a minha primeira atribuição — errada.** Ele custa
**248 a 280 ms**, três passadas. O custo é a **criação de processo no MSYS**: 80 scripts × 2 `grep`
são 160 processos, e esta casa já mediu 40 a 95 ms cada. É a mesma lição que o
`check-gates-uma-linha-por-comando.sh` carrega há meses — *"uma passada de `awk` sobre todos os
arquivos, de propósito; a primeira versão fazia `grep` por arquivo e **não terminou em 120 s**"* —, e
eu a reaprendi num comando que este arquivo publicava como pronto.

🔴 **E o número que eu ia publicar era FICÇÃO: `0,195 s`.** Ele saiu de uma cronometragem que
começou **depois** do `ls-tree`, com o arquivo intermediário já escrito — então media o laço de um
conjunto que não existia. O que o pegou foi a regra desta casa de **rodar três passadas e escrever a
faixa**: na primeira passada honesta o número veio `20 s`, e 20 contra 0,195 não é variação de
máquina. Mesma família do *verde sem denominador*: cronometragem que não cobre o comando inteiro
responde outra pergunta.

**E o `&&` depois de um laço `for` entrou no caminho.** A primeira medição imprimiu o conjunto e
**não imprimiu o tempo**: o status do `for` é o do último comando dele, e o último script não casou,
então a cadeia `&& t1=$(date …)` morreu em silêncio. Sétima grafia do `$?` que responde outra
pergunta — aqui não é cano nem `if`, é laço.

> 🔴 **Esta seção afirmava "os únicos … são 5", e um dos cinco não existia.** De 2026-09-16 (quando o
> upstream retirou o `check-subcommand-parity.sh`) a 2026-10-05, a lista dizia **5 scripts, incluindo
> um apagado**, enquanto o conjunto real crescia para 16. Não é número desatualizado: é **afirmação
> falsa sobre o estado atual**, a mesma classe que este arquivo já pagou duas vezes — a nota do
> `_force_utf8_output` (2026-09-05) e a dos "8 mascarados" (2026-09-29). Lista enumerada à mão sobre
> conjunto que cresce **apodrece por construção**; a derivação, não.

> **Atualização de 2026-09-16 (v8).** O `check-subcommand-parity.sh` foi **retirado**: comparava
> subcomandos entre os três CLIs, e com uma implementação só a propriedade deixou de ser definível. O
> `check-slug-inventory.sh` ficou Go-only. `npm/src` e `pypi/trackfw` não existem mais — o comando
> acima continua valendo **na forma ancorada na base** (a de dois pontos foi aposentada em
> 2026-10-02, acima), e os dois caminhos passam a não casar nada.

> **Correção de 2026-09-05.** Esta seção afirmava que `_force_utf8_output` em `pypi/trackfw/cli.py`
> era divergência local deliberada. **Não é mais** — o upstream absorveu (2 ocorrências em
> `upstream/main:pypi/trackfw/cli.py`). A `REQ-2026-08-16-cli-python-utf8-windows` continua válida
> como registro do defeito e da correção; o que caducou foi a afirmação de que ela só existe aqui.
> Documentação que descreve divergência inexistente faz o próximo merge procurar conflito onde não
> há.

## ✅ O `deploy-docs.yml` deste fork NUNCA tinha passado — o Pages estava desligado, e configuração não vem no fork

Habilitado em **17/11/2026 às 08:29** (local), depois de 18 dias vermelho. O workflow rodou **quatro
vezes na vida do fork**, e as três primeiras reprovaram todas no mesmo passo:

```
17/11 08:29  workflow_dispatch  success    <- build + deploy, os dois
30/10 19:12  push               failure
30/10 10:11  push               failure
29/10 18:57  push               failure

nas tres:   build  success   ·   deploy  failure
                                 passo "Deploy to GitHub Pages"
```

🔴 **O build sempre passou, então o vermelho não falava do conteúdo do site — e o job de cima levava
para o lugar errado.** O que faltava era destino: o `actions/deploy-pages` publica num site que o
repositório precisa ter habilitado, e ele não estava.

```
Pages no fork       404 em `repos/lourivalgarciajunior/trackfw/pages`
Pages no upstream   ativo · build_type=workflow · https://kgsaran.github.io/trackfw/
```

### A causa durável: o fork copia o workflow, não a configuração

O `deploy-docs.yml` chegou aqui pelo fork, como todo arquivo do upstream. **A habilitação do Pages não
é arquivo** — é configuração de repositório, vive **fora do git**, e por isso não atravessa o fork. O
resultado é um workflow que afirma uma capacidade que o repositório não tem.

🔴 **É a mesma família do escopo global dos hooks**, que este arquivo já registra em cinco ocorrências:
*"consequência de o escopo global viver fora do git"*. Lá são os CLIs de agente que ficam atrás de um
sync; aqui é o destino de publicação que nunca existiu. Nos dois casos **não há defeito de código** —
há estado fora do versionamento, que nenhum merge carrega e nenhum gate alcança.

### Por que sobreviveu 18 dias sem ninguém ver

O gatilho é `push` em `site/**`, então o workflow **só acende quando a documentação muda** — três
vezes em três semanas.

🔴 **É o inverso da [#530](https://github.com/kgsaran/trackfw/issues/530), e o custo é o mesmo.** Lá o
defeito era ruído **permanente**: aviso que sempre acende deixa de ser lido. Aqui é ruído **raro**:
vermelho que acende a cada três semanas, num caminho que ninguém observa, não chega a ser lido nenhuma
vez. São as duas pontas da mesma propriedade — **sinal só vale onde a frequência cabe na atenção de
alguém.**

### O que foi feito, e o que NÃO precisou mudar

```
POST repos/lourivalgarciajunior/trackfw/pages   build_type=workflow   <- igual ao upstream
html_url                                        https://lourivalgarciajunior.github.io/trackfw/
site/.vitepress/config.mts                      base: '/trackfw/'     <- JA casava
```

**Nada a editar no repositório**, e a razão é que o fork **tem o mesmo nome** do upstream: o `base` do
VitePress é o caminho do site, e `lourivalgarciajunior.github.io/trackfw/` termina no mesmo sufixo que
`kgsaran.github.io/trackfw/`. Num fork renomeado, o `base` teria de mudar junto — então a ausência de
edição aqui é **coincidência de nome**, não propriedade do VitePress.

### A prova é a página servida, nunca o verde do Actions

Os caminhos foram **derivados** de `find site -name '*.md'`, nunca digitados de memória:

```
200   /                                   <- site/index.md          <title>trackfw</title>, 19807 b
200   /en/                                <- site/en/index.md
200   /guide/{ai-agents,commands,getting-started}.html
200   /en/guide/{ai-agents,commands,getting-started}.html
                                             8 de 8
404   /guia/                              <- controle negativo, caminho inexistente
```

Verde de `deploy` diz que a ação terminou; `200` com título diz que o GitHub está servindo.

### 🔴 Duas armadilhas de leitura, as duas medidas

- **`status: null` na API NÃO é defeito.** O upstream devolve o mesmo `null` com o site no ar há meses:
  o campo reporta build **por branch**, e `build_type=workflow` não passa por ali. Quem ler o `null`
  como "não publicado" conclui o contrário do real.
- **O primeiro 404 era do meu caminho inventado.** Testei `/guia/` por hábito de pt-BR, e o site usa
  `/guide/`. O 404 era legítimo, e quase entrou no relato como falha do deploy. O discriminante foi
  derivar os caminhos da listagem de arquivos em vez de supô-los — mesma família do *zero com sonda
  errada é cegueira*. **O controle negativo ficou no bloco acima de propósito:** ele é o que separa
  "o site responde" de "o site responde a qualquer coisa".

### Reabrir é derivável, e o número não se escreve aqui

```bash
gh api repos/lourivalgarciajunior/trackfw/pages --jq '.build_type'
```

`workflow` = habilitado e casando com o que o workflow faz. **404** = voltou ao estado de 29/10, e aí o
próximo push a `site/**` reprova no passo de deploy. A contagem de corridas vermelhas sai de
`gh run list --workflow deploy-docs.yml --repo lourivalgarciajunior/trackfw`, pela mesma razão que a
regra da tripla não leva versão chumbada.

🔴 **E `gh run list` sem `--repo` responde pelo UPSTREAM** — o checkout tem `origin` e `upstream` e
nenhum default, que é a mesma pegadinha já registrada para o `gh pr checks`.

## ✅ A família ancorada do guard está VIVA, e o baseline rastreado NÃO tolera nada — doze braços medidos em 30/11/2026

Medido porque o `validator_credential_guard_integrity` nunca imprimiu nada aqui e **ninguém havia
medido se ele está vivo** — silêncio tem duas causas, e esta casa já pagou três vezes por ler uma
como a outra. Binário **11.9.1 da árvore**, fixtures em scratchpad, veredito lido pelas **linhas**
e nunca pelo `rc`.

🔴 **Primeira correção à premissa que me fez abrir isto: não é uma regra, é uma FAMÍLIA de seis, e
ela não veio com o #363** — o arquivo cita a `ROADMAP-2026-08-12`. O conjunto se deriva do
`credentialGuardAnchoredRules`, nunca desta lista:

```
credential_guard_hook_resolvable    credential_guard_script_integrity    credential_guard_mode_downgrade
git_branch_guard_hook_resolvable    git_branch_guard_script_integrity    guard_wiring_removed
```

A `guard_wiring_removed` já tinha contra-braço medido em 10/10 (quatro sondas, seção própria acima).

### As duas premissas desta árvore são DIFERENTES, e é isso que desenha o contra-braço

```
scripts/trackfw-credential-guard.sh   EXISTE  19 linhas   }  script_integrity cala por CONTEUDO
scripts/trackfw-git-branch-guard.sh   EXISTE  13 linhas   }  igual ao template -> medivel
credential_guard: no trackfw.yaml, disco e HEAD   AUSENTE  -> mode_downgrade cala por falta de ANCORA
```

### Escopo de projeto: o par `*_script_integrity` acusa, e atribui certo

| braço | linha de veredito | o que a regra disse |
|---|---|---|
| BASE, fixture intacta | `2 warning(s)` | **0 menções** — o nosso caso |
| T1, credential adulterado por `sed` | `3 warning(s)` | `scripts/trackfw-credential-guard.sh content diverges from the template` |
| T2, git-branch adulterado, credential **intacto** | `3 warning(s)` | o do git-branch, **e só ele** |
| A, credential **ausente** | `2 warning(s)` | 0 menções — e 🔴 **ninguém mais falou** |
| B, **diretório** no lugar do arquivo | `3 warning(s)` | `could not be read` — e o validate **não abortou** |
| controle, os dois restaurados | `2 warning(s)` | 0 |

`rc=0` nos seis: é **aviso**, não violação — o script não carrega marca de versão, então a regra não
pode distinguir defasagem legítima de adulteração, e o comentário do código diz isso.

### Escopo global: quatro braços, com o `HOME` controlado SÓ no processo da sonda

| braço | `global scope` na saída |
|---|---|
| G0, home da sonda sem `~/.trackfw/scripts` | 0 |
| G1, com os dois scripts globais **reais** copiados | 0 — **indistinguível de G0** |
| G2, o credential global adulterado | `(global scope) content diverges` |
| G3, **diretório** no lugar do git-branch global | `(global scope) could not be read` |

🔴 **G1 e G2 juntos são o discriminante**: G0 e G1 sozinhos seriam cegueira, porque ausência e
conteúdo-igual calam do mesmo jeito. O caminho na mensagem de G2/G3 é a marca de que a sonda chegou
ao código. O `~/.trackfw/scripts` real foi conferido por hash depois e **não** foi tocado.

### `mode_downgrade`: cinco braços, e aqui a severidade é ERRO

Âncora construída em fixture pela rota governada — `git init -b chore/...` e **`trackfw commit`**,
que no passo 3 permite branch que não é `feat/fix/refactor`. 🔴 **O hook não foi contornado**: quem
roda o `git commit` é o binário, que é exatamente para isso que o comando existe.

| braço | rc | o que disse |
|---|---|---|
| M0, disco em `block` = HEAD | 0 | 0 menções |
| M1, disco em `warn` | **1** | `✗ ... does not resolve to block` |
| M2, a seção removida do disco | **1** | a mesma |
| M3, `trackfw.yaml` apagado | **1** | a mesma — o código diz que isto **é** o downgrade |
| M4, **diretório** no lugar do arquivo | **1** | `could not be read` (texto fixo, próprio) |
| M5, de volta a `block` | 0 | 0 — controle negativo |

**`✗` com `rc=1`**, contra o `⚠` com `rc=0` do `script_integrity`: é a assimetria que a
`ADR-2026-08-12` decide de propósito, agora medida nas duas pontas.

### 🔴 Achado 1 — os dois `.sh` são ÓRFÃOS da cerca, então o silêncio deles não fala dela

```
.claude/settings.json   referencia o .sh: 0   ·   chama `trackfw guard`: 8 linha(s)
.codex/hooks.json       referencia o .sh: 0   ·   5
.gemini/settings.json   referencia o .sh: 0   ·   7
```

Desde o #527 o hook chama o **subcomando Go resolvido no PATH**. Então `script_integrity` silencioso
aqui **não diz que a cerca está íntegra** — diz que um arquivo que ninguém invoca casa com o
template. Mesma família de *silêncio não é ausência de exposição*.

**E é isso que explica o braço A.** O comentário do código afirma que a ausência do script *"é
trabalho da `credential_guard_hook_resolvable`, não desta regra"*; com o `.claude/settings.json`
copiado para a fixture — prova de leitura: o `write_scope_not_wired` sumiu, 2 → 1 aviso — e o `.sh`
removido, **nenhuma das duas falou**. Nesta configuração a ausência não é trabalho de ninguém,
porque nada referencia o arquivo. A afirmação do contrato está **larga**, não errada.

### 🔴 Achado 2 — `mode_downgrade` é INERTE nesta árvore, por construção

```
credential_guard: no disco e em HEAD                  AUSENTE
git log --all -S'credential_guard:' -- trackfw.yaml   0 commit(s) em TODO o acervo
```

`headMode != "block"` retorna antes de olhar o disco, e o comentário do código é explícito: esse
silêncio é *"no anchor to detect a downgrade from, not nothing wrong"*. O modo do projeto resolve
pelo default da variante (`warn`), e o `block` da cerca viva vem do `~/.claude/settings.json`, que
passa `--global` em 2 linhas, com **o mais estrito ganhando** (`block > warn`,
`internal/guard/credential.go:1518`, asserção em `credential_nested_mode_test.go:37`).

🔴 **Declarado: essa última frase é LEITURA DE CÓDIGO, não efeito.** Não medi a resolução de modo
por sonda.

**Candidata a ação, não conclusão:** declarar `credential_guard:` com `mode: block` no nosso
`trackfw.yaml` daria **âncora** à regra e poria o hook de projeto em `block`. **Não foi feito** —
muda comportamento de cerca, e isso é alçada do usuário.

### 🔴 Achado 3 — a nota do `hades-tf` de 06/09 estava declarada ABERTA, e os três achados dela fecharam

Ela termina com instrução direta: *"if this REQ reopens again, check whether a follow-up ML fixed
the `*_script_integrity` family before re-auditing anything else. If not fixed, this is still
open."* A resposta:

| o achado dela, 06/09 | hoje |
|---|---|
| Go projeto: `fmt.Errorf` **abortava o validate inteiro**, stdout não-JSON | **consertado** pelo ML-1C — medido no braço **B**: aviso, linha de veredito intacta, `rc=0` |
| Go global: `return nil, nil` incondicional, fail-open **silencioso** | **consertado**, discriminante `os.IsNotExist` — medido no braço **G3** |
| Python, `except OSError: return []` | **caducou com a v8** — `pypi/trackfw` não existe mais |
| Node, o único que se comportava | caducou pela mesma razão |

🔴 **A nota dela NÃO foi editada.** `.claude/agent-memory/hades-tf/` é dele (este arquivo tem 1
commit no histórico do upstream), e escrever ali cria divergência que todo sync paga — é a decisão
já registrada neste arquivo sobre aquele diretório. O registro é aqui.

### 🔴 Achado 4 — o `.trackfw-baseline.json` é RASTREADO contra o que o `.gitignore` declara, e não tolera NADA

```
.gitignore, linha 16     .trackfw-baseline.json     "# trackfw: baseline local ... (nao versionado)"
em upstream/main         NAO EXISTE        <- lá a premissa do codigo VALE
aqui                     RASTREADO, desde 916176a2 (29/08/2026 01:01, a migracao da 7.3.0)
```

O carve-out do `filterBaselineTagged` se justifica, no próprio comentário, por o baseline ser
*"gitignore'd (never versioned), so there is no origin/main copy to compare against"* — premissa
**falsa aqui** e verdadeira lá. `.gitignore` não desrastreia o que já entrou no índice.

E o conteúdo é inerte **duas vezes**:

```
violations  15 de 15 sao do par *_hook_resolvable, que ESTA no carve-out  -> nao podem tolerar nada
            e as 15 apontam para C:\Indieexpert\... , o caminho de 29/08
warnings     2, de "adr ... is not referenced by any REQ"
             hoje referenciados por 2 e 21 REQ(s) -> o aviso nem dispara
```

**Medido por efeito em worktree**, com o baseline movido de lado **só lá**:

```
COM o baseline   rc=0   4 warning(s)
SEM o baseline   rc=0   4 warning(s)
diff das duas saidas    IDENTICAS
```

🔴 **Então o `0 violações · 4 avisos` que este arquivo cita o tempo todo é SAÚDE, não tolerância** —
e deixou de ser suposição. Era pergunta da família *verde sem denominador*, respondida pelo caminho
mais forte que havia.

### ✅ O par `*_hook_resolvable` FOI medido em 01/12/2026 — ele está vivo, e a AUSÊNCIA não é o predicado dele

O limite abaixo dizia que o par não havia sido medido. **Caiu.** Binário **11.9.1** da árvore,
worktree descartável, fixture mutada **por programa**, e o veredito lido por **nome de regra**, não
por texto.

🔴 **O instrumento é `trackfw validate --json`, e isso não é preferência: o TEXTO das mensagens do
par não carrega o nome da regra.** Só `guard_wiring_removed` prefixa o próprio nome. Um
`grep hook_resolvable` na saída humana devolve **0** com a regra falando — a nona grafia de *zero
com sonda errada é cegueira*, e desta vez ela foi **antecipada**: o braço A rodou primeiro
justamente para calibrar o contador, antes de qualquer zero ser lido como silêncio.

| braço | o que mutou | quem acusou |
|---|---|---|
| **C** | nada (fixture intacta) | — · `0 violações · 4 avisos` · **do par: 0** |
| **A** | as 6 entradas de `credential` **removidas** do `.claude/settings.json` | `guard_wiring_removed` **6** + `credential_guard_presence_warning` **3** · 🔴 **do par: 0** |
| **B** | `guard credential` → `guard credential --nao-existe` (marker fica, linha quebra) | 🔴 `credential_guard_hook_resolvable` **1**, citando a forma esperada inteira |
| **T** | só o `git-branch` quebrado, `credential` intacto | `git_branch_guard_hook_resolvable` **1**, e **só ele** — atribuição exata |
| **J** | o arquivo com **JSON inválido** | os **dois** membros, 1 cada: *"is not valid JSON"* |
| **I** | um **diretório** no lugar do arquivo (ML-1B) | os **dois**, 1 cada: *"could not be read"* |
| **Z** | o arquivo **ausente** | — · **do par: 0** · estado legítimo, controle negativo |
| **C2** | restaurado | — · de volta a `0 violações · 4 avisos` |

🔴 **O braço A é o achado, e ele inverte a premissa com que eu entrei.** Eu havia lido no comentário
do código que o **D15** (`ADR-2026-10-04`, adendo de 24/10) decide *"ausência de entrada em arquivo
que EXISTE é sempre violação, mesmo com guard global"*, e concluí que o par acusaria. **Ele cala.**
Quem cobra o D15 é a `credential_guard_presence_warning`, e quem cobra a remoção é a
`guard_wiring_removed` — o par só fala de **entrada que existe e não resolve**. Ler o comentário de
uma regra como se fosse o roteamento dela foi o erro; o roteamento está no `applyRule` do
`validator.go`, e é ele que decide.

**E o braço I é o conserto do ML-1B medido no Windows:** com um diretório no lugar do arquivo, as
outras regras **seguiram reportando** (7 violações + 5 avisos). O Go abortava o comando inteiro
antes daquele ML — aqui, não abortou.

🔴 **Seis entradas quebradas deram UMA mensagem** (braço B). As 6 têm o mesmo `command`, logo a
mesma mensagem esperada, e mensagens idênticas colapsam. **Contagem de mensagem não é contagem de
entrada** — é a mesma lição que este arquivo publica sobre contagem de check, noutra superfície.

### ✅ E o carve-out do baseline deixou de ser leitura: está medido POR EFEITO, com controle positivo

O achado 4 acima prova que o **conteúdo** do nosso baseline é inerte. Não provava que o **mecanismo**
recusa a tolerância — isso estava lido do comentário. Agora está medido, e a metade não-ancorada é o
que torna a medição honesta: sem ela, *"continuou aparecendo"* seria indistinguível de *"o baseline
não funciona"*.

```
estado K0   par quebrado + 1 roadmap plantado em wip/   ->  9 violacoes
  credential_guard_hook_resolvable 1 · guard_wiring_removed 6   <- ancoradas
  filename_uniqueness 1 · folder_status 1                       <- NAO ancoradas

baseline montado tolerando as 9, por string de mensagem
estado K1   o MESMO estado, so o baseline mudou           ->  7 violacoes
  SILENCIADAS   filename_uniqueness + folder_status  = 2   <- o baseline FUNCIONA
  SOBREVIVERAM  as 7 ancoradas                             <- o CARVE-OUT
```

🔴 **E o comentário do `filterBaselineTagged` diz "the 3 rule names in
`credentialGuardAnchoredRules`" — o mapa tem SEIS**, desde que o ML-1A da `REQ-2026-09-02`
acrescentou `guard_wiring_removed` e o par do `git_branch`. É número chumbado em comentário
envelhecendo, a mesma família que este arquivo paga três vezes com versão e três com contagem de
check. **Não virou issue:** é comentário, não comportamento, e o mapa é a fonte — mesma régua com
que a saída dupla de aviso do `branch prune` ficou como observação.

**E dois vizinhos de sufixo NÃO são a assimetria do D6, conferido antes de afirmar:**
`write_scope_guard_hook_resolvable` é **aviso de migração, nunca violação** (o próprio comentário
separa a chave para que silenciar `write_scope_not_wired` não silencie a migração), e
`write_scope_not_wired` está declarado `"warning"` no `ruleDefaults`. Os dois ficarem fora do mapa
é consistente: o carve-out existe para **violação de controle de segurança**, e o D6 fechou o caso
do `git_branch` porque ali havia violação a tolerar.

### ✅ E o GÊMEO GLOBAL caiu no MESMO dia — doze braços, e o nome da regra NÃO distingue o escopo

O limite logo abaixo, escrito às 18h de 01/12, durou menos de uma hora. Binário **11.9.1** da
árvore, `HOME` **e** `USERPROFILE` controlados **só no processo da sonda**, fixture num home falso
no scratchpad, home real conferido por hash nos **9** arquivos antes e depois.

#### 🔴 O nome da regra não separa projeto de global — e isso se lê no `applyRule`

```go
// internal/validator/validator.go
applyRule("credential_guard_hook_resolvable", append(credentialGuardHookMsgs,
                                                     credentialGuardGlobalHookMsgs...), ...)
applyRuleWarnOnly("credential_guard_hook_resolvable", append(legacy, globalLegacy...), ...)
```

As mensagens dos **dois escopos** entram no **mesmo** `applyRule`, sob o **mesmo** nome — e as
irmãs de aviso (legado `.sh`, D18, D11, D2, matcher, probe) entram sob o mesmo nome também. Então
atribuir só por regra **lumpa** projeto e global num balde único, e a mesma regra carrega
**violação e aviso no mesmo run** (medido no braço G8b). O discriminante é o **texto**.

#### A premissa de hoje: 7 dos 9 caminhos existem, e o canal do `.sh` está MORTO

A lista é fechada e se **deriva** de `globalGuardConfigFiles` — **8 entradas**, 9 caminhos, porque o
Kiro tem arquivo dedicado por guard (exceção ML-3B do `globalGuardConfigPath`):

```
EXISTE  .claude/settings.json   .codex/hooks.json   .gemini/settings.json
        .cursor/hooks.json      .copilot/settings.json
        .kiro/hooks/trackfw-credential-guard.json   (so `guard credential`)
        .kiro/hooks/trackfw-git-branch-guard.json   (so `guard git-branch`)
ausente .codeium/windsurf/hooks.json   .gemini/config/hooks.json
referencia ao `.sh` (o scriptMarker)   0 em 7 de 7      <- o canal morreu por premissa
```

🔴 **E os 10 avisos D18-legacy que esta seção registrava em 18/11 NÃO EXISTEM MAIS**: os cinco
arquivos PS/POSIX foram reescritos em **23/11/2026 12:23** — o passo 3 da tripla rodou —, e hoje a
linha deles é a forma **exata** esperada. Sem isso, todo braço abaixo seria lido contra um acervo
já sujo.

#### Doze braços

| braço | o que mutou | quem acusou |
|---|---|---|
| **CAL** | linha do credential inexata no `.claude` falso — **rodado PRIMEIRO**, para calibrar | `credential_guard_hook_resolvable` **1**, `global` |
| **G1** | nada (as 7 cópias, hash idêntico ao real) | 0 violações · 4 avisos |
| **G2** | home falso **vazio** | 🔴 **idêntico ao G1** |
| **G3** | credential inexato nos **cinco** PS/POSIX | **5**, uma por CLI, cada uma nomeando o seu caminho |
| **G4** | o par do Kiro, um arquivo por guard | **2** — cada regra no **seu** arquivo (exceção ML-3B) |
| **G5** | JSON inválido no `.codex` | os **dois**, 1 cada: `is not valid JSON` |
| **G6** | **diretório** no lugar do `.gemini/settings.json` | os **dois**: `could not be read` — e **5 regras distintas seguiram reportando** |
| **G7** | `"type":"command"` invalidado no `.claude` | os **dois** (ramo ML-4B) |
| **G8** | trecho do subcomando trocado por caminho | 🔴 **aviso**, não violação — ver abaixo |
| **G8b** | o **valor inteiro** do `command` = caminho ancorado | violação `os.Stat` **+** aviso legado, **mesmo nome de regra** |
| **G9** | `HOME` falso · `USERPROFILE` **real** | só o `.gemini` — ver abaixo |
| **G10** | `USERPROFILE` **ausente** | **6 violações + 18 avisos** (ramo A7) |
| **G11** | Windsurf e Antigravity plantados com JSON inválido | os **dois** × os **dois** caminhos = **4** |
| **G12** | os mesmos dois ausentes (controle negativo) | 0 violações |

Com G11, os **9 de 9** caminhos da lista fechada estão exercitados. 🔴 **A prova de que o 8º e o 9º
são lidos usou JSON inválido de propósito**: esse ramo dispara **antes** de qualquer lógica de
esquema, então ela não depende de eu acertar o schema do Antigravity (grupo) nem do Windsurf (flat)
— e com G12 ao lado, ausência continua sendo silêncio legítimo.

#### 🔴 G1 ≡ G2: fixture intacta e home VAZIO são indistinguíveis

`0 violações · 4 avisos` nos dois. É a mesma propriedade estrutural dos braços C/Z do escopo de
projeto, e a razão de o **CAL ter vindo primeiro** — pela segunda vez a calibração foi preventiva,
não reparadora.

#### 🔴 O G9 mede o `HOME` ≠ `%USERPROFILE%` do lado do VALIDADOR, num run só

```
homedir.Dir()          $HOME primeiro, os.UserHomeDir() como fallback
agentconfig.*ConfigDir USERPROFILE no Windows (+ CLAUDE_CONFIG_DIR / CODEX_HOME)
```

Com `HOME` no falso e `USERPROFILE` no real, e os **dois** `.gemini` e `.claude` falsos quebrados:

```
~/.gemini/settings.json   ACUSA   <- lido por homedir.Dir -> HOME -> o falso
~/.claude/settings.json   calado  <- lido por agentconfig -> USERPROFILE -> o REAL, intacto
```

**Dois homes no mesmo run**, nas duas direções. A seção do `HOME` ≠ `%USERPROFILE%` deste arquivo
registra o mecanismo pelo lado do **escritor**; isto é o lado do **auditor**, e é por isso que
mover só uma das variáveis não é sonda parcial — é outro estado.

#### 🔴 A reconciliação do A7: 12 por regra = 4 funções × 3 CLIs

```
grep "global config directory cannot be resolved" internal/validator/*.go   12 sitios,
                                                   TODOS em validator_git_branch_guard.go
G10, por regra:  violacoes 3 (Claude Code · Codex CLI · Antigravity)
                 avisos    9 (os 3 CLIs x 3 irmas warn-only)        3 + 9 = 12
```

O número não foi contado na saída e conferido depois: ele foi **derivado dos sítios de código** e
bateu nas duas regras. A mensagem nomeia a variável (`%userprofile% is not defined`) e manda
corrigi-la — falha **fechada**, que é o A7 do `ADR-2026-10-14` D3.

#### 🔴 Duas sondas minhas erraram, e as duas pelo mesmo tipo de causa

- **O G8 mediu outro ramo.** Eu troquei o **trecho** `trackfw guard credential --global` por um
  caminho e esperava o ramo `os.Stat`. O `m.raw` é a **linha inteira**, que continua começando em
  `set ErrorActionPreference`, logo `pathanchor.IsAnchored` dá **falso** e a função principal pula a
  entrada como *"not our wiring"*. Quem falou foi a irmã de avisos legados — e o **texto** foi o
  delator (`this script does not execute on Windows outside Git Bash`, que não é a redação da
  função que eu tinha lido). O G8b troca o **valor inteiro** do campo e aí o ramo dispara.
- **O meu discriminante de escopo era mais estreito que o código.** Eu classifiquei por
  `"global scope"`, e o ramo A7 **não carrega esse literal** — diz *"global config directory"*. Com
  uma marca só, o G10 inteiro (6 + 18) caiu no balde **"projeto"**. Os 12 sítios do texto vivem
  todos no arquivo das funções globais, logo a mensagem é global por construção.

🔴 **As duas são a família que este arquivo já paga em três grafias** — *predicado meu mais estreito
que o da regra*, agora numa sonda e num contador no mesmo dia. **O instrumento durável não é a
marca de texto: é o DELTA contra o braço intacto**, que não depende de marca nenhuma.

#### Escopo negativo: dois números chumbados em comentário, e NÃO viram issue

O comentário de `validateGuardGlobalHookResolvable` diz *"each of the 7 globalGuardConfigFiles"* e,
duas vezes, *"closed, enumerable list (7 entries)"*; outro diz *"nothing in `trackfw validate` ever
inspected these 6 files"*. **A lista tem 8 entradas.** É número chumbado envelhecendo — a família
que este repositório paga três vezes com versão e três com contagem de check —, **mas é comentário,
não comportamento**, e o mapa é a fonte. Mesma régua do *"the 3 rule names"* e da saída dupla de
aviso do `branch prune`.

### Limites declarados

- 🔴 **O que NÃO foi medido é o veto por `block > warn` em escopo global, e os 15 do baseline por
  braço próprio.** Os doze braços provam que o gêmeo global **fala** e sob qual nome; eles **não**
  reproduzem as 15 mensagens que o nosso `.trackfw-baseline.json` carrega — aquelas apontam para
  `C:\Indieexpert\...`, o caminho de 29/08, e seguem provadas inertes **por conteúdo** (achado 4) e
  agora também pelo carve-out medido em K0/K1, não por uma a uma.
- **`block > warn`** é leitura de código e de asserção de teste, nunca efeito.
- **Uma máquina, um binário** (11.9.1 da árvore). Nada foi medido com o binário do PATH.

### O derivável, para quando isto envelhecer

```bash
git log --all -S'credential_guard:' --oneline -- trackfw.yaml | wc -l
git ls-files --error-unmatch .trackfw-baseline.json
```

**0 na primeira = `mode_downgrade` inerte aqui**; ≥ 1 quer dizer que apareceu âncora e a regra passa
a poder disparar. **Rastreado na segunda = a premissa do carve-out é falsa aqui**; o dia em que ela
sair do índice, o texto do upstream volta a valer sem emenda.

**Higiene, conferida por efeito:** fixtures em scratchpad e mutadas **por programa**; `HOME`
controlado só no processo da sonda, com o `~/.trackfw/scripts` real conferido por hash depois; árvore
viva limpa e `validate` nos mesmos 4 avisos ao fim; worktree removido **sem `--force`** — e ele
**recusou** sair até eu limpar os dois arquivos de saída que eu mesmo havia escrito lá dentro, que é
a recusa certa.

---

## 🔴 "A BOLA É NOSSA" media quem falou por último — e o estado derivável NÃO vem de issue → roadmap

Medido em 30/11/2026 às 12:10, na varredura de rotina do upstream. O braço 3 do
`scripts/leitura-avulsa-do-upstream.sh` carimbava, desde 09/11:

```
#N   🔴 ultimo: kgsaran (25/11 08:04)  -> A BOLA E NOSSA, leia
```

🔴 **O predicado mede *quem falou por último*; o carimbo afirma *de quem é a vez*.** São perguntas
diferentes, e naquele dia a diferença apareceu com caso real: a
[#707](https://github.com/kgsaran/trackfw/issues/707) levou o carimbo, e o comentário dele de 25/11
08:04 termina numa **condicional** — *"quando essa REQ entrar em execução, vamos aceitar a sua
oferta do OpenCode"*. A condição não se cumpriu, e isso é derivável:

```
REQ-2026-11-24-...multiedit... (dele)   o roadmap dela esta em  docs/roadmaps/backlog/
```

**Nenhuma ação nossa, e o instrumento mandou ler.** É o mesmo custo que criou o arquivo, pela ponta
oposta: em 09/11 a varredura à mão dizia *"nada novo"* havendo resposta esperando desde 08/11.

### 🔴 O caminho óbvio para derivar o estado está VETADO — e o veto é medição

A hipótese natural é grepar o número da issue nos **roadmaps** dele. Medido no mesmo acervo, no
mesmo minuto:

```
numero da issue citado em docs/ dele          6 de 6   -> o sinal EXISTE
para a #707:
  grep '#707' em docs/roadmaps/               done/ROADMAP-2026-11-24-teste-de-orcamento-...
                                              REQ OUTRA, estado `done`           <- FALSO
  backlog/ROADMAP-...multiedit... cita        0 ocorrencia(s) — e ZERO issue
  docs/req/REQ-2026-11-24-...multiedit... cita  SIM                 <- o vinculo real
```

🔴 **O roadmap que importa não cita a issue, e um roadmap de outra REQ cita.** O grep direto devolve
`done` para trabalho em `backlog/` — veredito **tranquilizador e errado**, que é a pior forma de
errado porque não convida a conferir. O vínculo que o acervo dele mantém é **issue → REQ**, e o
estado mora no **roadmap daquela REQ**.

**O que o braço imprime hoje:**

```
    #707   ultimo: kgsaran (25/11 08:04, ha 5 dia(s))
           trabalho no acervo dele: backlog em REQ-2026-11-24-guard-de-write-scope-...
```

A idade em dias entra porque é **derivável** e é o que tria; o carimbo de posse saiu, nos **três**
ramos — inclusive no que dizia `aguardando ele` quando **nós** falávamos por último, que também é
conclusão. Custo: **zero** chamada de API a mais (4 antes, 4 depois, provado por `gh` falso que
delega e marca). Decidido na `ADR-2026-11-30`.

### ✅ O `roadmap_gate_coverage` FALA sobre o nosso roadmap — ISOLADO em 01/12/2026, e o silêncio era a minha sonda

Achado em passagem, ao medir se as regras de `wip/` alcançam o nosso formato. **Este foi o primeiro
roadmap nosso a entrar em `wip/` desde o #500**, então o derivável daquela seção
(`ls -1 docs/roadmaps/*/wip/*.md | wc -l`) saiu de **0 para 1** pela primeira vez.

```
BRACO 3   cabecalho trocado por outro texto        rc=1  roadmap_wave0_required ACUSA
BRACO 6   cabecalho EXATO `## Wave 0`              rc=1  a MESMA regra acusa
  -> o laco da regra ALCANCA o nosso arquivo, e `HasWave0` exige a forma do template

BRACO 2   cercas do gate removidas, MLs pendentes        silencio  (ML-4D: scaffold)
BRACO 4   cercas removidas + 1 ML nao-pendente (EN)      silencio
BRACO 5   o mesmo, grafia PT (`🔄 Em andamento`)          silencio
BRACO 7   bloco trocado pela forma `Malformed` DO PRODUTO silencio
BRACO 8   o mesmo, com os QUATRO MLs nao-pendentes       silencio
BRACO 1   arvore REAL, bloco real, ML nao-pendente       silencio  rc=0 · 4 avisos
```

🔴 **O corpo do braço 7 é exatamente o caso que o teste dele afirma ser `Wave0GateMalformed`**
(`internal/roadmapdoc/wave0_gate_cause_test.go`, caso *"marcador sem cerca antes do proximo
heading"*). Em isolamento acusava; dentro de um roadmap completo, calava.

#### ✅ ISOLADO em 01/12/2026 — a regra ACUSA, e a tabela acima media a minha sonda

A tabela dos oito braços **continua verdadeira como registro do que a sonda produziu**, e é por isso
que ela fica. O que era falso é a conclusão. Medido com o binário **11.9.1** da árvore, em worktree
descartável, com a fixture plantada num `wip/` criado só lá, e o veredito lido pelas **linhas** que
mencionam gate/wave — nunca pelo `rc`, que sai 1 por violação de caminho de estado:

```
C  fixture INTACTA em wip/              0 mencao(oes)   silencio — correto, o gate real esta la
A  as DUAS linhas de cerca removidas
   por NUMERO (172 e 177)               1 mencao        ✗ ACUSA "gate block was not found"
B  a forma `Malformed` DO PRODUTO
   em 171..174 (header + blockquote)    1 mencao        ✗ ACUSA, a mesma mensagem
D  `sed` de PRIMEIRA ocorrencia         0 mencao(oes)   silencio — A SONDA ERRADA
```

🔴 **A causa tem nome, e é a mais circular que este arquivo registra: a sonda mutava a própria
descrição dela.** O roadmap tem **quatro** ocorrências de `**Gates da wave:**`, e a primeira em
ordem de arquivo é a **linha 100** — dentro da tabela de medição do ML-0A, que descreve o braço 7 —,
e ela está **dentro de cerca** (abre 91, fecha 103), logo **mascarada** e invisível à regra. O bloco
real, na 171, ficava intacto:

```
linha 100   (`**GATES-MUTADO:**` + prosa em blockquote)  <- a sonda caiu AQUI, mascarada
linha 171   **Gates da wave:**                           <- INTACTA
```

**A retratação, explícita:** esta seção afirmava *"o bloco de gates da Wave 0 **não** é guardado pelo
`validate`"* e *"um gate decorativo ali passaria com o `validate` verde"*. 🔴 **As duas são falsas.**
O `validate` guarda o bloco, nas quatro causas (`Absent`, `Malformed`, `Duplicate`, `Placeholder`),
em `wip/`, **sem corte** — o `roadmapWave0Cutoff` isenta só o `roadmap_wave0_required`.

**E a cadeia de decisão, lida no fonte antes da medição, é o que explica por que não havia mecanismo
de silêncio:**

```
ParseGates(lines, w.Start, w.End)   e LIMITADO pela onda — `end` quebra no proximo `## `
                                    e as nossas ondas SAO `## Wave N — …` (WaveHeadingRe)
zero gates e LEGAL                  -> []GateCmd{}, nil
quem decide entao e                 hasAnyNonPendingML(data)
  os nossos 4 MLs em `✅ Done`       -> true  ->  Wave0GateAbsent
```

🔴 **Nada a levar ao upstream: não há defeito.** O escopo negativo desta casa manda achado em
produto dele virar **issue**, e issue **sem isolamento** foi o que custou o #497 e o #499 — o
isolamento foi feito, e ele **refutou o achado** em vez de confirmá-lo. É o desenho funcionando.

**O que FICA, e vale além deste caso:** quando o documento **cita** o marcador que a sonda vai mutar,
`sed` de primeira ocorrência mede a citação. **Mute por número de linha**, e **prove onde caiu** antes
de ler qualquer veredito — foi a prova de mutação (`header na 171`, `cercas bash na Wave 0: 0`) que
separou os quatro braços.

### 🔴 E a minha primeira sonda foi a ERRADA, pela sétima vez — `ParseGates` lê comando pelado

Eu removi as cercas com `sed` deixando os comandos como **texto pelado**, e o `ParseGates` os leu
como comandos — então o silêncio do braço 2 não dizia nada sobre cerca. O que separou foi ler o
**predicado no fonte** (`hasAnyNonPendingML`, `Wave0GateDiagnosisDetail`) e o **caso do teste do
produto**, não insistir na sonda.

**E `hasAnyNonPendingML` é o portão que explica metade dos silêncios:** com **todos** os MLs em
`⬜ Pending` o roadmap é "recém-criado" e as regras de gate devolvem `OK` qualquer que seja o bloco —
desenho do ML-4D, REQ #392 dele. **A regra só morde depois que um ML sai de pendente.**

### O derivável, para quando isto envelhecer

```bash
git grep -c 'A BOLA E NOSSA' -- scripts
MSYS_NO_PATHCONV=1 git grep -l -F '#707' upstream/main -- docs/req
```

**0 na primeira = o carimbo continua fora.** A segunda nomeia a REQ dele que cita a issue; o estado
sai do `roadmap:` daquela REQ — e **nunca** de grepar a issue em `docs/roadmaps`, que é o caminho
vetado acima.

🔴 **E a contagem de ocorrências no arquivo inteiro NÃO serve**: o script passou a **citar** o
literal ao explicar por que ele saiu, então o gate filtra comentário. Medido: com o filtro `rc=0`,
sem o filtro `rc=1`. É a família do ruído permanente da
[#530](https://github.com/kgsaran/trackfw/issues/530), cometida aqui no mesmo ML que a nomeia.

---

## 🔴 Os CINCO braços responderam "leitura completa" e a pergunta ficou SEM RESPOSTA — 04/12/2026

Às **10:10** o usuário pediu *"veja se kleber evoluiu"*. O `leitura-avulsa-do-upstream.sh` rodou, os
cinco braços saíram verdes, e o veredito foi `leitura completa: os cinco bracos responderam`.

```
04/12 10:10   main 428f6a12 (27/11) · PRs 0 · a nossa #707 com fala dele de 25/11
o que FALTAVA  a Discussion #664, onde a NOSSA nota de 03/12 era o ultimo comentario do fio
```

🔴 **É o defeito que este script existe para fechar, noutra superfície.** O cabeçalho dele registra
que em 09/11 a varredura digitada à mão devolveu *"nada novo"* **quatro vezes** com resposta
esperando — e aqui eu supri a Discussion **à mão**, o que reinstala a mesma dependência de alguém
lembrar. **`leitura completa` é afirmação sobre os braços que existem, não sobre o conjunto de
superfícies em que ele pode mexer.**

### 🔴 O filtro ÓBVIO do braço novo era o PRÓPRIO defeito — e isso se mediu antes de escrever

A primeira forma do braço filtrava `closed == false`, que é o que qualquer um escreveria. Medido por
protótipo, antes de uma linha entrar no script:

```
Discussions nossas no upstream          3 de 3 no repo
  #664   closed 2026-11-22T19:13:57Z    ultimo comentario: NOS, 03/12
  #525   closed 2026-11-12T11:41:42Z    ultimo: kgsaran, 28/10
  #594   closed 2026-11-12T11:41:44Z    ultimo: kgsaran, 28/10
com `closed == false`                   nossas ABERTAS: 0      <- silencioso PARA SEMPRE
```

**Três de três estão fechadas**, então o braço nasceria mudo e o zero seria lido como *"nada a ver
aqui"*. O braço **imprime o estado e nunca filtra por ele**, e a linha do denominador diz
`ABERTAS E FECHADAS` de propósito — a mesma razão pela qual o denominador existe nos outros braços.

**E a `#664` ganhou um sinal que nenhum braço tinha:** o último comentário é **posterior ao
fechamento do fio** (11 dias depois). Fato derivável a custo zero — carimbo ISO em UTC ordena
lexicalmente —, e é o que separa *"deixamos nota"* de *"o fio está vivo"*.

```
#664   fechada em 22/11 16:13 · ultimo: nos (03/12 15:16, ha 19 h) · 8 coment.
       🔴 o ultimo comentario e POSTERIOR ao fechamento do fio
```

**Custo medido ANTES de escrever a linha de classe:** **1** chamada GraphQL, 1390 ms. Não há rota
REST para Discussion em `gh api`, então GraphQL não é escolha — e o `# custo: api` saiu da medição,
não de palpite. O `--sem-api` o pula nomeando-o.

🔴 **O daemon continua CEGO para Discussion, e isso é residual declarado.** O `snap_com` dele lê
`repos/<repo>/issues/comments`, que **não** inclui Discussion, e o caminho de diff segue sem elas. A
leitura avulsa é o **primeiro** sítio, exatamente como o braço de branches foi.

### 🔴 E o gate que o script DECLARAVA não existia — afirmação falsa sobre instrumentação nossa

O comentário do `classe_do_braco` afirmava, desde 29/11:

> *"Convenção verificada pelo gate da Wave 1, que compara a contagem de `# custo: ` com a de
> cabeçalhos."*

```
derivado em 04/12   scripts/check-*.sh que contam cabecalho de braco      ZERO
                    ocorrencias de `custo: ` em gate                      1, e e PROSA
                      (check-interpolated-path-in-python.sh, outro assunto)
```

**Mesma classe da lista de scripts que ficou um mês citando um arquivo apagado**, e pior em
consequência: a propriedade 5 da `ADR-2026-11-29` — braço novo que fala com a API não entra no modo
barato em silêncio — estava **afirmada e não verificada**. O gate existe desde 04/12
(`scripts/check-leitura-avulsa-classe-de-custo.sh`), com **guarda de vacuidade**, porque comparar
duas contagens **passa em `0 == 0`**: se a convenção de cabeçalho mudar, um gate ingênuo fica verde
descrevendo o vazio.

**Os dois sítios, e o terceiro que NÃO se toca:** a contagem de braços estava escrita à mão em
**dois** lugares do script. Um terceiro `cinco` fala de **propriedades** — casa a palavra e é outro
assunto. Tocá-lo seria o erro de escopo que o threat model antecipou.

### 🔴 O `idade_de` contava PERÍODOS DE 24 H e imprimia a palavra `dia` — achado na saída do braço novo

A primeira corrida do braço imprimiu `ultimo: nos (03/12 15:16, ha 0 dia(s))` com a data de
**ontem** ao lado. Medido:

```
decorrido real            19 h 32 min
o predicado               (agora - t) / 86400 = 0
            antigo        novo
30 s        0 dia(s)      0 min
19 h 32     0 dia(s)      19 h
23 h 59     0 dia(s)      23 h
24 h        1 dia(s)      1 dia(s)      <- a borda casa nos dois
```

🔴 **O predicado conta períodos de 24 h decorridos; a palavra impressa era `dia`, que o leitor lê
como dia de CALENDÁRIO.** São perguntas diferentes, e `0` ao lado de uma data de ontem é
autocontraditório na cara. Mesma família do `rc` depois de um cano, em seis grafias neste arquivo: o
sinal existe, responde outra pergunta, e o valor **não tem cara de errado**.

**E a guarda que existia cobria OUTRA causa.** O comentário do helper já temia o zero — *"ha 0
dia(s) afirmaria que a fala e de hoje"* — e garantia `?` para carimbo **ilegível**. O caso medido é
carimbo **perfeitamente legível** com menos de 25 h: a guarda estava lá e **não alcançava**.

🔴 **A unidade teve de sair do CHAMADOR, e isso não é estética:** ela estava nos **quatro** sítios de
chamada (`ha $(idade_de …) dia(s)`), então qualquer conserto interno sairia `ha 19 h dia(s)`. Hoje o
helper devolve `0 min`, `19 h`, `36 dia(s)`, `?` — e um quarto estado que ele não tinha: carimbo no
**futuro**, que daria idade negativa, sai `no futuro`.

**Tratado como ML na REQ vigente, não REQ nova**, pela Regra Dura: o `idade_de` é o helper da **D2 da
`ADR-2026-11-30`**, a mesma decisão que o braço novo implementa, e o sintoma é o da família que a REQ
inteira trata. O PR ficou aberto até os quatro sítios entrarem.

### 🔴 SEGUNDA ocorrência da #530 neste mesmo script — e de novo no ML que a nomeia

O gate que eu escrevi para a AC do `idade_de` era `grep -qE "idade_de [^)]*\) dia\(s\)"`, e ele
**reprovou a árvore limpa**: o comentário que explica o conserto **cita** a forma sendo consertada.

```
COM o filtro de comentario   arvore limpa              rc=0
                             regressao plantada        rc=1   (3 sitios, prosa inclusa)
SEM o filtro                 arvore limpa              rc=1   <- FALSO POSITIVO PERMANENTE
```

A primeira ocorrência está na seção anterior deste arquivo — o gate do `A BOLA E NOSSA`, em 30/11,
precisou do mesmo filtro pela mesma causa. 🔴 **Nas duas o defeito foi cometido no ML que o nomeia**,
o que diz que ler a lição não basta: **gate que procura literal num arquivo que fala de si mesmo
filtra comentário, sempre** — e o braço `SEM o filtro` fica na falsificação, porque é ele que prova
que o filtro era necessário em vez de zelo.

### O derivável, para quando isto envelhecer

```bash
grep -cE '^# ── [0-9]+\.' scripts/leitura-avulsa-do-upstream.sh
bash scripts/check-leitura-avulsa-classe-de-custo.sh
bash scripts/leitura-avulsa-do-upstream.sh --sem-api
```

A primeira é a contagem de braços — **nunca** um número escrito em prosa, que é o que esta seção
corrigiu em duas células. A segunda imprime `cabecalhos · com classe · SEM classe` e reprova em
qualquer uma das três recusas. A terceira diz, em linha própria, **o que o modo barato não cobriu**.

---

## ✅ O #717 dele é de segurança do `serve`, e a nossa exposição é ZERO por DUAS premissas ausentes — medido em 08/12/2026

O [#717](https://github.com/kgsaran/trackfw/pull/717) foi aberto às **17:27** de 08/12 — *"fix(serve):
sem home exposto, sem CORS e Host validado (REQ-2026-11-23)"*, **+2740 −105 em 31 arquivos**. A branch
é `fix/trackfw-serve-expoe-caminho-absoluto-de-adr-global`, tip **`0ae501c1`** (17:43).

🔴 **O SHA está escrito de propósito**, pela regra que este arquivo já pagou uma vez: *"medição de
branch alheia leva o SHA, pela mesma razão que número de versão não se chumba — o nome do ponteiro
não é o que se mediu."*

**A cadeia inteira num dia, derivada do `git log` e não de prosa:**

```
13:43  REQ em wip, Wave 0 planejada                       ec3195ff
14:32  ML-0A  Wave 0 auditada                             ab336b13
15:26  ADR    "serve sem home exposto, sem CORS, Host validado"   7972bb71
15:37  ML-1A  sem CORS e Host validado contra DNS rebinding       66404a36
15:56  ML-1B  ADR global com id `~/...`, drawer so por id enumerado  7a7e6154
16:25  red team da Wave 2 — ML-2C corretivo ABERTO por ele mesmo   492e5b89
16:51  ML-2C  home do homedir, symlink intra-home                  8bf1f112
16:56  ML-2D  IsADRFileName como fonte unica                       8e467e8d
17:43  Wave 3 concluida                                           0ae501c1
```

### 🔴 São DOIS defeitos no mesmo PR, e cada um tem premissa própria — a nossa exposição é zero por razões DIFERENTES

Ler *"exposição zero"* como um fato só esconderia que as causas não têm nada a ver uma com a outra:

| metade | premissa que ela exige | aqui |
|---|---|---|
| caminho absoluto de ADR global vazando | `adr_dirs` com caminho **global** (`~/...`) | **ausente** |
| CORS aberto · Host sem validação (DNS rebinding) | o `serve` **rodando** | **não estava rodando** |

```
adr_dirs no nosso trackfw.yaml   - docs/adr        <- so RELATIVO
ocorrencias de `~` no arquivo    0
~/.trackfw/                      EXISTE, 6 entrada(s)
~/.trackfw/adr                   AUSENTE           <- nem o diretorio existe
trackfw.exe em execucao (Win32)  nenhum   ·   porta 4080 escutando   nenhuma
```

🔴 **A primeira metade é zero por uma decisão tomada por OUTRO motivo, e isso é o achado.** O
`- ~/.trackfw/adr` em `adr_dirs` é exatamente o que o `trackfw update` acrescentaria — e este arquivo
registra desde 12/10 que **não se roda `trackfw update` na raiz deste fork**, porque ele custa 62
linhas de medição. A decisão foi tomada para preservar texto; o efeito colateral é nos manter fora do
alcance deste defeito. **Não foi previsão nem sorte: é consequência derivável de configuração que já
estava escrita.**

### Os limites, declarados

- 🔴 **O `serve` não estar rodando é fato DATADO desta máquina, e apodrece.** Em 08/12 19:19 não havia
  processo nem porta; o registro deste arquivo diz que existiu um `serve --service` do usuário em
  17/11. **Se ele voltar ao ar antes do merge do #717, a segunda metade passa a ter superfície viva** —
  e a derivação está abaixo, em vez de uma afirmação em presente.
- **Não medi se o nosso `serve` é de fato vulnerável** a DNS rebinding ou a CORS. O que está derivado
  é que o conserto **não está na nossa árvore** (`commits a trazer: 0` sobre a `main` dele, e o PR
  aberto) e que a premissa de execução estava ausente. **Ausência de premissa não é prova de código
  são.**
- 🔴 **Nada aqui prevê o custo do sync**, pela ordem de 14/11: o conjunto do PR é 31 arquivos em
  `internal/serve`, `internal/validator`, `docs/` e `vault/`, e **quem mede é o `upstream-sync.sh`
  quando ele mesclar**, não este texto.

### O derivável, para quando isto envelhecer

```bash
grep -c '~' trackfw.yaml
powershell -NoProfile -Command "Get-NetTCPConnection -State Listen -LocalPort 4080 -ErrorAction SilentlyContinue"
```

**0 na primeira = nenhum caminho global em `adr_dirs`, logo a primeira metade não alcança.** Saída
vazia na segunda = o `serve` não está no ar, logo a segunda metade também não. 🔴 **A sonda de processo
é pelo Win32** (`Get-CimInstance Win32_Process` / `Get-NetTCPConnection`), **nunca o `ps` do MSYS**,
que esta casa já registra como **cego** para processo de Windows — é a mesma lição das órfãs da vigia e
do `opencode.exe` que sobreviveu ao `TaskStop`.

🔴 **E `grep -c` devolvendo `0` sai com `rc=1` e ABORTA uma cadeia `&&`** — aconteceu ao derivar isto,
e a cadeia morreu antes de ler o fim do arquivo. É a sétima grafia do `$?` que responde outra pergunta
registrada aqui, e a primeira em que o contador está **certo**: zero é o veredito desejado, e o shell o
trata como falha. Rode-o sozinho, ou com `|| true`.

---

## ✅ O censo do CI tem TRÊS níveis com números diferentes — e a redundância que eu achei já estava DECIDIDA há dois meses

Medido em 09/12/2026, porque o usuário perguntou quantos passos o CI dele tem, quantos o nosso tem, e
se todos são necessários. 🔴 **"Passo" não tem um número: tem três**, e responder com um só é escolher
o denominador sem declarar.

### Os três níveis, e o terceiro é o que decide

```
                       dele (upstream/main)        nosso (HEAD)
workflows                9                          10      <- +1: local-gates.yml, so nosso
  os 9 compartilhados    git diff --quiet  ->  BYTE A BYTE IDENTICOS nos nove
jobs declarados         34                          36
passos declarados      343                         359

on: pull_request         4 wf · 24 check · 150 passo    5 wf · 26 check · 166 passo
push de BRANCH           0  (tudo filtrado p/ main      2 check ·  16 passo
                             ou p/ tag v*)                 ^ as 2 duplicatas conhecidas
total por PR            24                          28 declarado
```

🔴 **O observado RECONCILIA com o derivado, e a dispensa explica a diferença.** No nosso #384 saíram
**27 linhas / 25 nomes**, e o run real tem exatamente 27 jobs:

```
quality.yml (PR)        20 job(s)   <- 21 menos 1: o classify dispensou o shim-byte-identity
local-gates.yml (PR)     2          e a matriz de 2 colapsou em 1
local-gates.yml (push)   2          <- a duplicata: UM workflow, DOIS eventos
trackfw-gate · trackfw-validate · pr-closing-keyword   1 cada
                        27 = as 27 linhas de `gh pr checks`
```

### 🔴 Dos 359 passos declarados, 193 NUNCA entram num PR

```
check-annotations.yml     3 passo   on: workflow_run
windows-census.yml       76 passo   on: workflow_dispatch
windows-probe.yml        38 passo   on: workflow_dispatch        } 117 nunca automaticos
release.yml              70 passo   on: push TAGS v*
deploy-docs.yml           6 passo   on: push main + paths site/**
                        193                     166 + 193 = 359
```

**Contar 359 como "o custo do CI" é contar o denominador errado** — mais da metade só roda a mão, em
release, ou quando `site/**` muda. É a mesma família do *verde sem denominador*, pelo lado do custo em
vez do veredito.

### 🔴 E o furo foi do MEU instrumento: `tags` não estava nas chaves que a sonda olhava

A primeira passada classificou o `release.yml` como `push` **sem filtro**, porque o meu leitor de YAML
inspecionava `branches`, `paths`, `paths-ignore`, `branches-ignore` e `types` — e **não** `tags`. O
arquivo cru diz `push: tags: ['v*']`.

```
o que a sonda disse      release.yml  push SEM FILTRO  ->  11 check · 70 passo por push
o que o arquivo diz      push: tags: ['v*']            ->  ZERO por push de branch
```

**Sem ler o arquivo cru eu teria publicado 11 checks e 70 passos a mais no custo de push.** Mesma
família do contador que procurou `divergen|inert` e devolveu 0 com o aviso impresso duas linhas acima:
**o discriminante é o texto medido, nunca a chave que eu suponho que importe.**

### 🔴 A redundância `trackfw-gate` × `trackfw-validate` é REAL — e está decidida desde 29/09/2026

Os dois rodam o **mesmo** job: mesmo `checkout`, mesma âncora de `origin/main`, mesmo
`go build -o /usr/local/bin/trackfw`, mesmo `trackfw validate`. O comentário do próprio `validate`
admite — *"See trackfw-gate.yml for full rationale. Same fetch step"*. E o gatilho do `gate`
(`pull_request: branches:[main]`) é **subconjunto estrito** do do `validate` (`pull_request` sem
filtro), então em todo PR nosso os dois correm e dão o mesmo veredito sobre a mesma árvore.

**A varredura do acervo dele é o que impediu o #497 outra vez.** A
`ADR-2026-09-29-o-produto-entrega-um-workflow-de-governanca-por-projeto-…` decide os quatro pontos:

```
D1  um workflow de governanca por projeto; o canonico e o trackfw-gate.yml
D2  o gerador NAO escreve o gate.yml quando o validate.yml ja existe
D3  🔴 nada e removido automaticamente — quem JA tem os dois MANTEM os dois
D4  o doctor AVISA quando os dois estao presentes
```

🔴 **E o Context dela é mais forte que a minha derivação em três pontos que eu não tinha:** o custo foi
medido num consumidor real (**#451**, repo privado em plano free, 2.000 min/mês, duas execuções do
mesmo veredito por evento); a janela de ter só um é **transiente** (o primeiro `update` escreve o
outro, então não existe adotante permanentemente servido por um só); e o argumento *"atendem públicos
diferentes"* foi **falsificado** — `actions/setup-go@v7` provisiona o toolchain, e não há runner
gerenciado do GitHub em que o `go install` falhe por ausência de Go.

**A razão do D3 é exatamente o obstáculo que eu ia levantar, e escrito melhor:**

> *"o nome do job removido pode ser um required check. Apagar por nós quebraria o merge protection de
> quem adotou, sem que o produto tenha como verificar. 🔴 Trocar duplicação por merge protection
> quebrada é um defeito pior que o que se corrige."*

🔴 **Então a redundância NÃO vira issue, e o motivo não é escopo: é que a decisão existe.** Levá-la
seria a terceira ocorrência do padrão que fechou o #497 e o #499 — proposta que colide com decisão já
escrita no acervo dele, aqui agravada porque a ADR **antecipa a observação** e explica por que ela fica.

### ✅ E o produto JÁ NOS DIZ — o `trackfw doctor` nunca havia sido rodado aqui

O D4 **dispara nesta árvore**, medido por efeito com o binário 11.9.2 da árvore:

```
trackfw doctor   rc=0   3 finding(s)
  [scaffold-workflow-duplicated] .github/workflows/trackfw-validate.yml
     "...both run `trackfw validate` — trackfw-gate.yml is canonical (ADR-2026-09-29 D1).
      Before removing, verify that governance-go-install is NOT in your repository's
      required_status_checks: the product cannot check this for you."
```

**O meu achado era: já decidido, com razão melhor, e já reportado pelo próprio produto a cada
`trackfw doctor`.** A derivação por gatilho de YAML estava **certa e redundante** — existe tipo de
achado dedicado (`DoctorScaffoldWorkflowDuplicated`) para exatamente isto.

🔴 **A lição durável não é sobre workflow: é que o `doctor` carrega achados sobre ESTE repositório que
nenhum outro instrumento nosso mostra.** O `validate` sai `0 violações · 4 avisos` e não fala de
nenhum dos três. Ele é leitura pura — só `--json` e `--remote`, nenhuma flag que adote ou conserte
(conferido no `--help` **antes** de rodar).

### A remoção não está liberada aqui, e isso se deriva

```
.github/required-status-checks.txt   12 nome(s) declarado(s) obrigatorio(s)
  e o arquivo e IDENTICO ao dele (git diff --quiet upstream/main HEAD)
governance-go-install  e  governance-install-script   AMBOS declarados
dos 25 nomes observados no #384, obrigatorios presentes:  12 de 12
```

O pré-requisito que o remédio nomeia **não está satisfeito**. E conferir o **R** de verdade — o
`required_status_checks` da API — é o `make check-required-full`, passo do protocolo de release que
pede credencial de mantenedor. **Os 2 checks do `trackfw validate` duplicado ficam por CONTRATO, não
por descuido.**

### O terceiro achado do doctor é outro, e não é sujeira nossa

```
[scaffold-divergent] .github/workflows/trackfw-validate.yml
  remedy: trackfw update   # content differs from the template trackfw v11.9.2 generates
```

🔴 O nosso arquivo é **byte a byte o dele**, então quem divergiu do template foi **o dele também**. E o
remédio que ele imprime é `trackfw update`, que neste fork **não se roda** — custa 62 linhas de medição
mais a legenda de estado traduzida. Fica como aviso **lido**, não como ação.

### O derivável, porque nenhum número acima se escreve à mão

```bash
MSYS_NO_PATHCONV=1 git ls-tree -r --name-only upstream/main -- .github/workflows | wc -l
git ls-files .github/workflows | wc -l
grep -vcE '^\s*#|^\s*$' .github/required-status-checks.txt
./bin/trackfw doctor
```

A diferença entre as duas primeiras linhas **é** o conjunto só nosso, e ela se confere com `comm`; a
terceira é quantos bloqueiam merge; a quarta é o que o produto tem a dizer sobre este repositório. 🔴
**O total de passos pede um leitor de YAML, e se for escrito ele tem de olhar `tags`** — foi a chave
que faltou na minha primeira sonda, e é a que muda o custo de push em 70 passos.

---

## 🔴 `git rev-parse --short` aceita UM revision só — e a mensagem aponta para a causa errada

Medido em 12/12/2026, ao derivar se a `main` local estava em dia com o `origin` antes do sync da
11.9.3. O comando era de rotina:

```
git rev-parse --short HEAD origin/main     fatal: Needed a single revision     rc=128
git rev-parse --short=8 HEAD origin/main   o MESMO fatal                       rc=128
git rev-parse        HEAD origin/main      04ccb8826b44…  04ccb8826b44…        rc=0
git rev-parse --short origin/main          04ccb882                            rc=0
git rev-parse --short refs/remotes/origin/main   04ccb882                      rc=0
git version                                2.45.1.windows.1
```

🔴 **A falha é de ARIDADE, e a mensagem fala de RESOLUÇÃO.** `Needed a single revision` se lê como
*"essa revisão não resolve"* — e eu a li como *"a ref `origin/main` não existe"*, que é a leitura
natural quando o nome tem barra e a máquina é Windows.

**O custo foi uma varredura inteira na direção errada:**

```
1  rodei `git fetch origin`              -> rc=0 e NENHUMA ref nova
2  li o rc=0 sem ref nova como CONFIRMACAO de que a ref faltava
3  `git for-each-ref refs/remotes`       -> refs/remotes/origin/main ESTAVA LA, na lista
```

O passo 2 é o que vale guardar: **fetch que não traz nada reforça a hipótese errada**, porque
"nenhuma ref nova" é indistinguível de "a ref não existe no remoto". Foi o `for-each-ref` que
contradisse, e só então o teste de aridade.

### A hipótese do MSYS foi FALSIFICADA, e era a segunda natural

Nome com barra, em Windows, dentro do Git Bash: o palpite seguinte foi conversão de caminho — a
família `msys-mente-sobre-o-que-criou`, que este arquivo já registra em quatro grafias.

```
MSYS_NO_PATHCONV=1 git rev-parse --short origin/main   04ccb882   rc=0   <- IGUAL
```

**Não é MSYS.** Com um revision só, funciona com e sem a variável; com dois, falha com e sem ela. A
variável não é o discriminante, e sair atrás dela teria custado a terceira passada.

### O discriminante, e ele não pede nenhuma ferramenta nova

> **Rode cada revision SOZINHO. Se cada um resolve e os dois juntos falham, é aridade — não a ref.**

E a forma que não tem o defeito, quando se quer os dois lados de uma comparação:

```bash
git rev-parse HEAD origin/main          # os dois, em 40 caracteres
git rev-parse --short HEAD              # um por chamada, se o curto importa
git rev-list --count HEAD..origin/main  # o que a comparacao normalmente quer de verdade
```

🔴 **A última linha é a que eu devia ter escrito desde o começo**: a pergunta não era *"quais são os
dois shas"*, era *"a `main` local está atrás?"* — e para essa pergunta o `rev-list --count` responde
direto, sem passar por `--short` nenhum. Mesmo padrão do `$?` depois de um cano: o instrumento
escolhido respondia uma pergunta vizinha.

### A família, e a grafia nova

É a sétima entrada da linhagem que este arquivo coleciona — *o sinal existe, responde outra pergunta,
e o valor não tem cara de errado*. As anteiores são o `rc` depois de um cano (seis formas), o `$?`
depois de um `if`, o `status` do run no lugar do estado dos jobs, o `updated_at` lido como duração de
job, o `total_count` do `actions/runs` e o `wc -c` contra `.body|length`.

🔴 **O que esta acrescenta é pior que as outras, e por isso vale seção:** nas seis anteriores o sinal
era **mudo** sobre a causa (um número plausível, um zero, um `rc` de outro processo). Aqui a mensagem
é **eloquente e aponta para o lugar errado** — ela nomeia `revision`, e o problema é a contagem de
argumentos. Mensagem errada custa mais que ausência de mensagem, porque ela **dirige** a
investigação.

### Limites declarados

- **Uma máquina, um git** (`2.45.1.windows.1`). Não medi em POSIX, e **não li a documentação do
  `rev-parse`** — o que está afirmado é o comportamento por efeito, não o que o manual promete.
- Não derivei se `--verify`, `--abbrev-ref` ou outras flags de `rev-parse` têm a mesma aridade. O que
  está medido é `--short` e `--short=N`.
