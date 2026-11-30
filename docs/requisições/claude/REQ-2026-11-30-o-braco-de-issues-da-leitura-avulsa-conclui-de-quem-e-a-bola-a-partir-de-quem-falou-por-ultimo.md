---
status: Done
date: 2026-11-30
author: "claude"
adr: "docs/adr/ADR-2026-11-30-o-braco-de-issues-reporta-fato-e-nao-conclusao-e-o-estado-derivavel-vem-de-issue-para-req-para-roadmap-nunca-de-issue-para-roadmap.md"
roadmap: "docs/roadmaps/claude/done/ROADMAP-2026-11-30-o-braco-de-issues-da-leitura-avulsa-conclui-de-quem-e-a-bola-a-partir-de-quem-falou-por-ultimo.md"
---

# REQ: o braco de issues da leitura avulsa conclui de quem e a bola a partir de quem falou por ultimo

> Date: 2026-11-30 | Status: Done
| Linear Issue: 
| Jira Issue: 

## Motivation

O braço 3 do `scripts/leitura-avulsa-do-upstream.sh` carimba `-> A BOLA E NOSSA, leia` quando o
último comentário de uma issue nossa é de outro autor. **O predicado mede quem falou por último; o
carimbo afirma de quem é a vez.**

**Medido em 30/11/2026 às 12:10, com caso real.** A varredura carimbou `A BOLA E NOSSA` na
[#707](https://github.com/kgsaran/trackfw/issues/707), e o comentário dele de 25/11 08:04 termina
numa condicional — *"quando essa REQ entrar em execução, vamos aceitar a sua oferta do OpenCode"*.
A condição **não** se cumpriu, e isso se deriva:

```
REQ-2026-11-24-...multiedit... (dele)   o roadmap dela esta em  docs/roadmaps/backlog/
logo: nenhuma acao nossa, e o instrumento mandou ler
```

🔴 **É o mesmo custo que criou o arquivo, pela ponta oposta.** Em 09/11 a varredura à mão dizia
*"nada novo"* havendo resposta esperando desde 08/11; aqui ela diz *"a bola é nossa"* não havendo
bola nenhuma. Nos dois casos o instrumento afirma mais do que mediu.

**E o sinal derivável existe, mas não pelo caminho óbvio** — medido nas seis issues nossas que ele
comentou recentemente:

```
numero da issue citado em docs/ dele          6 de 6
grep '#707' em docs/roadmaps/                 done/ROADMAP-...teste-de-orcamento (REQ OUTRA)  FALSO
backlog/ROADMAP-...multiedit... cita '#707'   0 ocorrencia(s)
docs/req/REQ-2026-11-24-...multiedit... cita  SIM            <- o vinculo real
```

Grepar a issue nos roadmaps devolve `done` para trabalho em `backlog/`: **veredito tranquilizador e
errado**, que é a pior forma de errado. O vínculo é `issue → REQ`, e o estado vem do roadmap
**daquela** REQ.

### Por que REQ nova, e não ML na REQ de 29/11

Pela Regra Dura de Causa Raiz, o teste é *"se eu corrigir esta causa, exatamente estas falhas fecham
— e nenhuma outra"*. A `REQ-2026-11-29` cobriu o **braço 2** (PRs sem `isDraft`/`updatedAt`) e o
modo `--sem-api`; corrigir aquele braço **não fecha** este, e corrigir este não fecha aquele. São
predicados e código distintos, no mesmo arquivo.

🔴 **O sintoma, sim, é da mesma família** — *braço que afirma mais do que o predicado sustenta* —, e
é por isso que a medição do parágrafo acima está escrita: a Regra Dura só autoriza separar **com a
medição escrita**, nunca por presunção.

## Acceptance Criteria

- [x] **AC1** — O carimbo `A BOLA E NOSSA` não aparece mais na saída do braço 3, em nenhum ramo
      (D1). Conferido por contagem de ocorrências na saída real, não por leitura do fonte.
- [x] **AC2** — O braço 3 imprime, no ramo "outro autor falou por último", o autor, o carimbo em
      hora **local** e a **idade em dias** (D2).
- [x] **AC3** — Para cada issue nossa aberta, o braço deriva o estado pelo caminho
      `issue → REQ → roadmap` em `upstream/main`, e **nunca** grepando a issue em `docs/roadmaps`
      (D3). Falsificado com a `#707`: o caminho vetado devolve `done`, o caminho adotado devolve
      `backlog`.
- [x] **AC4** — A derivação do estado **não acrescenta chamada de API**: ela é `git grep`/`git show`
      sobre `upstream/main`, e o número de invocações de `gh` é **o mesmo** antes e depois,
      conferido por `gh` falso que delega e marca (D4).
      > 🔴 **Emenda de 30/11, no ML-1B.** Esta AC exigia um braço próprio de `# custo: zero`
      > executado pelo `--sem-api`. **Medido:** no modo barato o braço 3 é pulado e **não existe
      > lista de issues**, logo um braço de estado ali seria vacuoso — sem entrada no único modo em
      > que rodaria. A derivação passa a viver **dentro** do braço 3. A seleção por classe
      > declarada (D1 da `ADR-2026-11-29`) continua intacta e não é revogada.
- [x] **AC5** — `upstream/main` ausente no checkout produz `N/A` nomeando `git fetch upstream`,
      conta para `problemas`, e o script sai **2** (D5). Falsificado nas duas direções.
- [x] **AC6** — Issue citada por **duas** REQs imprime as duas com os seus estados; issue citada
      por **nenhuma** imprime `nenhuma REQ dele cita` (D6). Os dois ramos exercitados.
- [x] **AC7** — A falsificação é por `gh` e `git` falsos no PATH que **delegam ao real e deixam
      marca**, como a declaração do `FORA` no agregador já exige para este script. Cada ramo novo
      tem braço próprio, e o denominador dos ramos exercitados é impresso.
- [x] **AC8** — A linha final continua obedecendo ao D2 da `ADR-2026-11-29`: braço pulado por
      escolha nunca produz `leitura completa`, e braço ilegível continua saindo 2.

## Linked ADR

ADR: docs/adr/ADR-2026-11-30-o-braco-de-issues-reporta-fato-e-nao-conclusao-e-o-estado-derivavel-vem-de-issue-para-req-para-roadmap-nunca-de-issue-para-roadmap.md

## Blocked by ADRs
<!-- none -->

## Linked Roadmap

Roadmap: docs/roadmaps/claude/done/ROADMAP-2026-11-30-o-braco-de-issues-da-leitura-avulsa-conclui-de-quem-e-a-bola-a-partir-de-quem-falou-por-ultimo.md
