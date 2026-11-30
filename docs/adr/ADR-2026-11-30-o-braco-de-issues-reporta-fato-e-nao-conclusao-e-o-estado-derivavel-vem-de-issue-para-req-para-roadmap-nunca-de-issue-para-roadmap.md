---
status: Accepted
date: 2026-11-30
author: "claude"
---

# ADR: o braco de issues reporta FATO e nao CONCLUSAO, e o estado derivavel vem de issue para REQ para roadmap, nunca de issue para roadmap

> Date: 2026-11-30 | Status: Accepted

## Context

O braço 3 do `scripts/leitura-avulsa-do-upstream.sh` responde *"quais das NOSSAS issues abertas têm
o último comentário de outra pessoa"*, e desde 09/11/2026 ele imprime, nesse caso:

```
#N   🔴 ultimo: kgsaran (25/11 08:04)  -> A BOLA E NOSSA, leia
```

🔴 **O predicado mede *quem falou por último*; o carimbo afirma *de quem é a vez*.** São perguntas
diferentes, e em 30/11/2026 a diferença apareceu com caso real.

### O caso medido

A varredura de 30/11 às 12:10 carimbou `A BOLA E NOSSA` na
[#707](https://github.com/kgsaran/trackfw/issues/707), e o último comentário dele — de 25/11 08:04
— termina numa **condicional**:

> *"Quando essa REQ entrar em execução, vamos aceitar a sua oferta do OpenCode instalado para o
> braço real do R-6."*

A condição não se cumpriu, e isso é **derivável**:

```
REQ-2026-11-24-guard-de-write-scope-nao-cobre-multiedit-no-claude-code-nem-o-opencode.md
  o roadmap dela:  docs/roadmaps/backlog/ROADMAP-2026-11-24-...multiedit...   <- BACKLOG
```

**Não há ação nossa naquela issue**, e o instrumento mandou ler para decidir algo que já estava
decidido do lado dele. O custo é o mesmo que criou o arquivo, pela ponta oposta: em 09/11 a
varredura à mão dizia *"nada novo"* havendo resposta esperando; aqui ela diz *"a bola é nossa"* não
havendo bola nenhuma. **Aviso que engana é da mesma família do aviso que sempre acende** — a
[#530](https://github.com/kgsaran/trackfw/issues/530), que este repositório levou ao upstream.

### E o sinal derivável existe — mas NÃO pelo caminho óbvio

A hipótese natural é grepar o número da issue nos **roadmaps** dele. Medido em 30/11, nas seis
issues nossas que ele comentou recentemente, a hipótese **cai**:

```
numero da issue citado em docs/ dele            6 de 6   -> o sinal EXISTE
mas, para a #707:
  grep '#707' em docs/roadmaps/                 -> done/ROADMAP-2026-11-24-teste-de-orcamento-...
                                                   REQ OUTRA, estado `done`      <- FALSO
  backlog/ROADMAP-...multiedit... cita '#707'   -> 0 ocorrencia(s)
  e cita QUALQUER issue nossa                   -> 0
  docs/req/REQ-2026-11-24-...multiedit... cita  -> SIM                           <- o vinculo real
```

🔴 **O roadmap da REQ que importa não cita a issue, e um roadmap de outra REQ cita.** Então o grep
direto devolve `done` — veredito **tranquilizador e errado**, que é a pior forma de errado porque
não convida a conferir. O vínculo que o acervo dele mantém é **issue → REQ**; o estado mora no
**roadmap daquela REQ**.

## Decision

**D1 — O braço 3 imprime FATO, e o fato é "quem falou por último, quando, e há quanto tempo".** A
conclusão sobre de quem é a vez **sai do carimbo**. Um instrumento só afirma o que o predicado dele
sustenta; o resto é leitura de quem lê. Isto não é timidez: é a propriedade 1 do próprio arquivo
(*"leitura que falhou nunca vira nada novo"*) aplicada à direção contrária — **leitura que não
decide nunca vira veredito**.

**D2 — A idade em dias entra, porque ela é derivável e é o que tria.** `ultimo: kgsaran (25/11
08:04, ha 5 dia(s))` responde *"isto esfriou?"* sem afirmar de quem é a bola. O cálculo é sobre o
carimbo que a API já devolve; custo zero de chamada nova.

**D3 — O estado derivável vem de `issue → REQ → roadmap`, nunca de `issue → roadmap`.** O braço
procura o número da issue em `docs/req` de `upstream/main`, e para cada REQ encontrada deriva o
estado pelo roadmap **vinculado àquela REQ** — a chave `roadmap:` do frontmatter, com queda para o
casamento de slug. 🔴 **O caminho `issue → roadmap` está VETADO por medição**, não por preferência:
ele devolveu `done` para uma issue cujo trabalho está em `backlog/`.

**D4 — A derivação do estado não acrescenta chamada de API, e vive DENTRO do braço 3.** Ela lê
`upstream/main` por `git grep` e `git show`, protocolo local, sem rede.

> 🔴 **EMENDA de 30/11, escrita no ML-1B, porque a primeira redação deste D4 era FALSA.** Ela dizia
> que a derivação seria um **braço próprio** de `# custo: zero` e que *"entra na classe que o
> `--sem-api` do D1 da `ADR-2026-11-29` executa"*. **Medido por efeito, com `gh` falso no PATH:**
>
> ```
> --sem-api   rc=0   chamadas de gh: 0
>   braco 3 (nossas issues abertas): PULADO por --sem-api, custo nao-zero.
>   linhas com "denominador: N issue(s)":  0      <- NAO HA lista de issues
> ```
>
> A derivação precisa dos **números das issues**, e esses só existem depois da chamada que o braço 3
> paga. Um braço de custo zero para ela seria **vacuoso no único modo em que rodaria** — zero com
> sonda errada, agora construído de propósito por mim. A classe de custo continua sendo **por
> braço**, derivada da linha `# custo:` (D1 da `ADR-2026-11-29`, que esta não revoga); o que muda é
> que a derivação **não é um braço**: ela é parte do braço 3, e o ganho real é não custar chamada
> **a mais** sobre a lista já paga.

**D5 — Ref de upstream ausente é `N/A` nomeado, não ausência de vínculo.** Se `upstream/main` não
estiver no checkout, o braço do estado imprime `N/A` dizendo que falta `git fetch upstream`, conta
para `problemas` e o script sai 2. Derivar "nenhuma REQ cita esta issue" de uma ref que não chegou
seria a mesma cegueira que o `check-inherited-req.sh` recusa ao não fazer `fetch` sozinho.

**D6 — Vários vínculos e nenhum vínculo são estados distintos, e os dois se nomeiam.** Issue citada
por **duas** REQs imprime as duas com os seus estados; issue citada por **nenhuma** imprime
`nenhuma REQ dele cita` — que é informação, e não a mesma coisa que `done`.

## Consequences

**Positivas**

- A varredura de sessão fria deixa de mandar ler issue onde não há ação nossa. Com a `#707`, a
  linha passa a dizer que o trabalho dela está em `backlog/` **do lado dele**.
- O braço novo custa **zero** chamada de API, então o `--sem-api` passa a responder mais do que
  responde hoje — e o modo barato é justamente o que roda quando se quer só saber se ele andou.
- O veredito `A BOLA E NOSSA`, que não se sustentava, para de aparecer em `diff` de varreduras
  consecutivas como se fosse sinal.

**Negativas, declaradas**

- 🔴 **A leitura passa a exigir um julgamento que antes vinha pronto.** Quem varre tem de ler a
  issue para decidir. Isso é o preço de o instrumento não mentir, e é o lado certo de errar — a
  alternativa medida é o carimbo falso.
- O braço do estado depende de **convenção do acervo dele** (a REQ citar o número da issue). Ela
  valeu em 6 de 6 em 30/11, e pode não valer sempre; o D6 cobre o caso com `nenhuma REQ dele cita`
  em vez de silêncio.
- Duas leituras de `git grep` por issue aberta nossa. Hoje são **1**; o custo é local e não entra
  na cota da API.

## Alternatives Considered

**Detectar a condicional no texto do comentário.** Rejeitada. Casar prosa (`quando`, `se`, `assim
que`) tem falso negativo por paráfrase e falso positivo em texto que cita a palavra — e este
repositório já registra o diagnóstico em duas grafias: o gate textual que daria falso positivo *"na
prosa que cita `\n` de propósito"*, e o contador que procurou `divergen|inert` e devolveu **0** com
o aviso impresso duas linhas acima. 🔴 **O discriminante é o predicado medido, não a palavra que eu
suponho que o texto usa.**

**Manter o carimbo e pôr uma ressalva ao lado.** Rejeitada. Ressalva ao lado de veredito não é
lida — é a própria lição da #530 sobre ruído, e a razão pela qual este repositório prefere derivar
a escrever aviso. O carimbo sai; o fato fica.

**Grepar o número da issue nos roadmaps dele (o caminho óbvio).** Rejeitada **por medição**, com o
contra-exemplo na seção de contexto: devolve `done` para trabalho em `backlog/`.

**Não mexer, porque o denominador é 1.** Rejeitada. O defeito é de **predicado**, não de volume: ele
erra igual com uma issue e com vinte, e o braço existe exatamente para a sessão que não tem contexto
para desconfiar do carimbo.
