#!/usr/bin/env bash
# Leitura avulsa do upstream: UMA passada, sem laco, para sessao FRIA.
#
# NAO e gate: nada aqui reprova nada. O `run-local-gates.sh` o declara em FORA
# por isso, e tambem porque ele fala com a rede.
#
# USO
#   bash scripts/leitura-avulsa-do-upstream.sh              os cinco bracos
#   bash scripts/leitura-avulsa-do-upstream.sh --sem-api    so os de custo ZERO
#
# ─────────────────────────────────────────────────────────────────────────────
# Por que existe, medido em 2026-11-09
# ─────────────────────────────────────────────────────────────────────────────
#
# O usuario pede "veja se kleber evoluiu" e a varredura era digitada na hora.
# Em 09/11 ela devolveu "nada novo" QUATRO vezes seguidas enquanto havia uma
# resposta do mantenedor esperando desde 08/11 15:43 local — ele comentou a nossa
# #676 quatro minutos depois de eu abri-la.
#
# 🔴 O daemon NAO era o cego: o `snap_com` do `vigia-do-upstream.sh` le
# `repos/<repo>/issues/comments` e o `diff_com` emite `COMENTARIO na issue #N`.
# Cego era o conjunto que eu media a mao — main + lista de PR + tag —, e
# comentario em issue aberta nao estava nele. Zero com sonda errada e cegueira,
# nao ausencia.
#
# ─────────────────────────────────────────────────────────────────────────────
# As cinco propriedades, cada uma por um modo de falha ja medido nesta casa
# ─────────────────────────────────────────────────────────────────────────────
#
#   1. FONTE UNICA. Os reads vem das funcoes do proprio daemon, carregadas por
#      `VIGIA_TEST=1 . vigia-do-upstream.sh` — o mesmo mecanismo que o
#      `check-vigia-forma.sh` usa. Reimplementar um read aqui criaria dois
#      instrumentos que podem discordar sobre o mesmo fato, que e exatamente o
#      defeito que o `check-copia-do-path-esta-atras` pagou quando contava uma
#      verdade diferente do passo irmao.
#
#   2. O BRACO QUE O DAEMON NAO DA A UMA SESSAO FRIA. O daemon relata o que
#      MUDOU desde a base dele; sessao fria nao tem base. O que ela precisa e o
#      ESTADO: quais das NOSSAS issues abertas tem o ultimo comentario de outra
#      pessoa, e ha quanto tempo. Isso nao se deriva de diff.
#      🔴 E ele para AI: nao conclui de quem e a vez. Ate 30/11 esta propriedade
#      dizia "— ou seja, a bola esta com a gente", e o braco carimbava
#      `A BOLA E NOSSA, leia`. O predicado mede QUEM FALOU POR ULTIMO; a
#      conclusao e outra pergunta. Medido na #707 em 30/11 as 12:10: o ultimo
#      comentario era dele e terminava numa CONDICIONAL — "quando essa REQ
#      entrar em execucao" —, a condicao nao se cumpriu (o roadmap da REQ dele
#      esta em `backlog/`), e nao havia acao nossa. Ver a ADR-2026-11-30.
#
#   3. LEITURA QUE FALHOU NUNCA VIRA "NADA NOVO". Cada braco que nao puder ser
#      lido imprime `N/A` NOMEANDO o motivo, e o script sai 2. Silencio com cara
#      de verde foi o que custou o dia que originou este arquivo.
#
#   4. DENOMINADOR IMPRESSO, E O QUE ELE CONTA VAI ESCRITO. "Zero issues com
#      fala dele por ultimo" so quer dizer algo ao lado de quantas issues
#      nossas foram varridas — e so e lido certo se a linha disser o que o
#      numerador conta, em vez de deixar o leitor supor.
#
#   5. BRACO PULADO POR ESCOLHA E UM TERCEIRO ESTADO, E NAO E `N/A`.
#      (ADR-2026-11-29, D1 a D4.) O `--sem-api` roda so os bracos cuja CLASSE DE
#      CUSTO declarada e zero, selecionados PELA CLASSE lida deste proprio
#      arquivo — nunca por lista de numeros chumbada, que apodrece por
#      construcao. Braco pulado e NOMEADO, nao conta para `problemas`, nao muda
#      o codigo de saida, e a linha final NUNCA e `leitura completa`.
#      🔴 Classe AUSENTE e lida como custo NAO-ZERO: o braco fica fora do modo
#      barato e aparece na lista de pulados. Falha fechada do lado do custo,
#      visivel do lado da cobertura. Sem isso, um braco novo que fale com a API
#      e esqueca a linha de classe faria o modo barato gastar chamada em
#      silencio — esvaziamento completo do D1, achado no ML-0A.
#      🔴 E o modo barato NAO e o padrao, por razao medida: o defeito de 09/11
#      foi exatamente a ausencia do braco de comentarios, e um modo que o
#      descarta reintroduz aquela cegueira. Ele existe para a pergunta estreita
#      — "o acervo dele mexeu?" — e diz, em linha propria, o que nao cobriu.
set -u

SELF="${BASH_SOURCE[0]}"
ROOT="$(cd "$(dirname "$SELF")/.." && pwd)"
VIGIA="$ROOT/scripts/vigia-do-upstream.sh"

MODO=completo
for a in "$@"; do
  case "$a" in
    --sem-api) MODO=sem-api ;;
    -h|--help)
      sed -n '2,9p' "$SELF" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) echo "FALHA: opcao desconhecida '$a' (use --sem-api ou --help)" >&2; exit 2 ;;
  esac
done

[ -f "$VIGIA" ] || { echo "FALHA: $VIGIA nao existe — a fonte unica dos reads" >&2; exit 2; }
# shellcheck source=/dev/null
VIGIA_TEST=1 . "$VIGIA"   # traz REPO, ME, snap_main, snap_prs, snap_com, snap_issues

cd "$ROOT" || exit 2
problemas=0
mexeu=0
PULADOS=""

na() { echo "  N/A: $1 — nada afirmado aqui. NAO leia isto como 'nada novo'."; problemas=$((problemas+1)); }

# A classe de custo declarada do braco N, lida DESTE arquivo: por convencao ela e
# a linha IMEDIATAMENTE seguinte ao cabecalho do braco. Convencao verificada pelo
# gate da Wave 1, que compara a contagem de `# custo: ` com a de cabecalhos.
classe_do_braco() { sed -n "/^# ── $1\./{n;s/^# custo: //p;}" "$SELF" | head -1; }

# 🔴 Falha fechada do lado do custo: classe vazia ou diferente de `zero` NAO entra
# no modo barato. Ver a propriedade 5.
roda_braco() {
  [ "$MODO" = completo ] && return 0
  [ "$(classe_do_braco "$1")" = zero ] && return 0
  return 1
}

pular() { PULADOS="$PULADOS $1"; echo "braco $1 ($2): PULADO por --sem-api, custo nao-zero."; }

# hora local a partir de um instante ISO em UTC. Relato em local e regra desta
# casa; repassar o sufixo Z poe tudo 3 h no futuro.
local_de() { [ -n "${1:-}" ] && date -d "$1" '+%d/%m %H:%M' 2>/dev/null || echo "?"; }

# Idade em dias de um carimbo ISO, como texto pronto para a saida.
#
# 🔴 Ela e DERIVAVEL e e o que tria: "ha 5 dia(s)" responde "isto esfriou?" sem
# afirmar de quem e a vez, que e o predicado que este braco nao tem. (D2 da
# ADR-2026-11-30.) Custo: zero — o carimbo ja vem na mesma resposta da API.
#
# 🔴 Carimbo ilegivel sai "?", NUNCA 0: "ha 0 dia(s)" afirmaria que a fala e de
# hoje, que e justamente o engano que este ML existe para tirar. Mesma familia do
# `local_de`, que ja devolve "?" em vez de inventar data.
idade_de() {
  [ -n "${1:-}" ] || { echo "?"; return; }
  _t="$(date -d "$1" '+%s' 2>/dev/null)"
  [ -n "$_t" ] || { echo "?"; return; }
  _n="$(date '+%s' 2>/dev/null)"
  [ -n "$_n" ] || { echo "?"; return; }
  echo "$(( (_n - _t) / 86400 ))"
}

# O estado do trabalho de uma issue NOSSA, no acervo dele: issue -> REQ -> roadmap.
#
# 🔴 O caminho `issue -> roadmap` esta VETADO por medicao, nao por preferencia
# (D3 da ADR-2026-11-30). Medido na #707 em 30/11:
#
#   grep '#707' em docs/roadmaps/      done/ROADMAP-...teste-de-orcamento   <- REQ OUTRA
#   o roadmap que IMPORTA cita?        0 ocorrencia(s), e nenhuma issue
#   docs/req/REQ-...multiedit... cita  SIM          <- o vinculo real, estado `backlog`
#
# O caminho obvio devolve "done" para trabalho em "backlog/": veredito
# tranquilizador e errado, que e a pior forma de errado porque nao convida a
# conferir.
#
# Custo: ZERO chamada de API — `git grep`, `git show` e `git cat-file` sao locais.
# (D4, emendado: ela vive DENTRO do braco 3 porque depende dos numeros que ele paga.)
#
# 🔴 Os TRES `rc` do `git grep` sao separados, e isso e o T2 do modelo de ameaca:
# 0 casou, 1 NAO casou, >=2 ERRO. Tratar nao-zero como ausencia faria falha de
# leitura virar "nenhuma REQ cita" — silencio com cara de informacao.
estado_da_issue() {
  _n="$1"

  # D5: ref ausente e N/A NOMEADO, nunca ausencia de vinculo. Derivar "nenhuma REQ
  # cita" de uma ref que nao chegou seria a mesma cegueira que o
  # check-inherited-req.sh recusa ao nao fazer fetch sozinho.
  if ! git rev-parse --verify --quiet upstream/main >/dev/null 2>&1; then
    echo "N/A: upstream/main nao esta no checkout — rode: git fetch upstream"
    return 2
  fi

  _reqs="$(MSYS_NO_PATHCONV=1 git grep -l -F "#$_n" upstream/main -- docs/req 2>/dev/null)"
  _rc=$?
  if [ "$_rc" -ge 2 ]; then
    echo "N/A: git grep saiu $_rc ao procurar a issue em docs/req"
    return 2
  fi
  if [ "$_rc" -eq 1 ] || [ -z "$_reqs" ]; then
    # D6: ausencia de vinculo e INFORMACAO, e nao a mesma coisa que `done`.
    echo "nenhuma REQ dele cita"
    return 0
  fi

  # D6: varias REQs saem com os seus estados — mas com TETO, e o teto foi medido.
  #
  # 🔴 Sem teto a saida vira parede de texto: medido em 30/11, a #216 do acervo
  # dele e citada por QUINZE REQs, e a linha passava de 1500 caracteres. O teto
  # mostra as 3 primeiras e DIZ quantas sao — o numero fica, que e a propriedade 4
  # (denominador impresso) aplicada aqui. Nas nossas issues abertas o conjunto e
  # de 1 a 2, entao o teto nunca morde o caso comum.
  _n_reqs="$(printf '%s\n' "$_reqs" | grep -c .)"
  _vistos=0
  _saida=""
  for _r in $_reqs; do
    _vistos=$((_vistos+1))
    if [ "$_vistos" -gt 3 ]; then
      _saida="$_saida · (+$((_n_reqs - 3)) REQ(s) a mais, de $_n_reqs)"
      break
    fi
    _rpath="${_r#upstream/main:}"
    _rbase="${_rpath##*/}"
    _corpo="$(MSYS_NO_PATHCONV=1 git show "upstream/main:$_rpath" 2>/dev/null)"
    # a chave `roadmap:` do frontmatter e a fonte primaria do vinculo
    _rm="$(printf '%s\n' "$_corpo" | sed -n 's/^roadmap:[[:space:]]*"\{0,1\}\([^"]*\)"\{0,1\}[[:space:]]*$/\1/p' | head -1)"
    _est="?"
    if [ -n "$_rm" ] && MSYS_NO_PATHCONV=1 git cat-file -e "upstream/main:$_rm" 2>/dev/null; then
      _est="$(printf '%s\n' "$_rm" | awk -F/ '{print $(NF-1)}')"
    else
      # 🔴 Queda para casamento de SLUG, e ela nao e zelo: a chave `roadmap:` e um
      # retrato de onde o roadmap estava, e o CLAUDE.md desta casa registra
      # `stale state path` como defeito real em REQ de template antigo. Chave que
      # aponta para arquivo inexistente e chave velha, nao ausencia de roadmap.
      _slug="${_rbase#REQ-}"; _slug="${_slug%.md}"
      _cand="$(MSYS_NO_PATHCONV=1 git ls-tree -r --name-only upstream/main -- docs/roadmaps \
        | grep -F "ROADMAP-$_slug.md" | head -1)"
      if [ -n "$_cand" ]; then
        _est="$(printf '%s\n' "$_cand" | awk -F/ '{print $(NF-1)}')  (por slug; a chave roadmap: esta velha)"
      else
        _est="sem roadmap que eu consiga resolver"
      fi
    fi
    _saida="$_saida${_saida:+ · }$_est em ${_rbase%.md}"
  done
  echo "$_saida"
  return 0
}

# 🔴 O sufixo de modo so sai quando o modo NAO e o padrao. Com `${MODO:+...}` ele
# sairia SEMPRE — `MODO` esta sempre definido —, e isso quebraria o AC de a saida
# sem bandeira ser identica a de hoje fora do carimbo de hora. Achado antes de medir.
suf=""
[ "$MODO" = completo ] || suf="   modo: $MODO"
echo "leitura-avulsa-do-upstream  ($REPO)  agora: $(date '+%d/%m %H:%M')$suf"
echo

# ── 1. main ──────────────────────────────────────────────────────────────────
# custo: zero
if roda_braco 1; then
  echo "main do upstream:"
  M="$(snap_main)"
  if [ -z "$M" ]; then
    na "nao consegui ler refs/heads/main (rede, ou forma invalida)"
  else
    atras="$(git rev-list --count "HEAD..$M" 2>/dev/null)"
    if [ -z "$atras" ]; then
      atras="? (o commit nao esta neste checkout — rode git fetch upstream)"
      mexeu=$((mexeu+1))
    elif [ "$atras" -ne 0 ]; then
      mexeu=$((mexeu+1))
    fi
    echo "  ${M:0:8}   commits a trazer: $atras"
  fi
else
  pular 1 "main do upstream"
fi
echo

# ── 2. PRs ───────────────────────────────────────────────────────────────────
# custo: api
# 🔴 O CONJUNTO de PRs continua saindo do `snap_prs` — fonte unica, propriedade 1.
# O que mora aqui e o DETALHE por numero, que o daemon nao tem: ele tem o read da
# LISTA, nao o do PR. Mesmo precedente do braco 5 — nao e duplicacao, e o primeiro
# sitio; se o daemon ganhar esse read um dia, este passa a reusa-lo. (ADR-2026-11-29 D5)
#
# POR QUE O DETALHE, medido em 29/11 no timeline do #711:
#   created           27/11 07:50 local      ready_for_review  27/11 11:10 local
#   merged            27/11 11:10 local      <- 33 s depois
#   tempo como draft  3 h 20 min
# Durante aquelas 3 h 20 min a varredura dizia so `#711 -> OPEN`, indistinguivel de
# PR pronto. Em 27/11 eu soube que era draft OLHANDO A MAO — o defeito que este
# arquivo existe para fechar.
#
# 🔴 `.draft` e estado de AGORA, nao historia. Hoje o #711 responde `draft=false`,
# porque foi marcado como pronto antes de mesclar: quem conferir um PR JA MESCLADO
# por aquele campo conclui que ele nunca foi draft. Historia de draft se le no
# evento `ready_for_review` do timeline, a mao. Medido em 29/11.
#
# 🔴 O laco e `for`, e NAO `printf | while`. Medido em 29/11, no mesmo shell:
#   p=0; printf 'a\nb\n' | while read -r x; do p=$((p+1)); done   ->  p=0  PERDIDO
#   p=0; for x in a b;   do p=$((p+1)); done                      ->  p=2
# Cano cria subshell, entao um `problemas=$((problemas+1))` ali dentro sumiria e o
# script sairia 0 sobre leitura que FALHOU — a falha ABERTA que a propriedade 3
# proibe. O braco 3 ja usava `for` pela mesma razao.
if roda_braco 2; then
  echo "PRs do upstream (janela do daemon):"
  P="$(snap_prs)"
  if [ -z "$P" ]; then
    na "nao consegui ler repos/$REPO/pulls"
  else
    nums="$(printf '%s\n' "$P" | sed -n 's/:OPEN$//p')"
    abertos="$(printf '%s\n' "$nums" | grep -c .)"
    echo "  abertos: $abertos   na janela: $(printf '%s\n' "$P" | grep -c .)"
    for n in $nums; do
      det="$(gh api "repos/$REPO/pulls/$n" \
        --jq '"\(.draft)\t\(.updated_at)\t\(.comments)\t\(.review_comments)"' 2>/dev/null)"
      if [ -z "$det" ]; then
        echo "    #$n -> OPEN   N/A: nao consegui ler o detalhe deste PR"
        problemas=$((problemas+1))
        continue
      fi
      IFS=$'\t' read -r dr up nc nr <<<"$det"
      if [ "$dr" = "true" ]; then rotulo="🔴 DRAFT"; else rotulo="pronto  "; fi
      echo "    #$n -> OPEN   $rotulo   atualizado $(local_de "$up")   coment. ${nc:-?} · review ${nr:-?}"
    done
  fi
else
  pular 2 "PRs dele"
fi
echo

# ── 3. o braco que o daemon nao da a uma sessao fria ─────────────────────────
# custo: api
# As NOSSAS issues abertas, e quem falou por ULTIMO em cada uma.
#
# 🔴 O `gh` roda SEM cano, e o `sort` vem depois, em dois passos. Com
# `gh ... | sort` o `$?` seria o do SORT — que sai 0 mesmo quando o `gh` falha —,
# e aí uma leitura falha viraria "denominador: 0", indistinguivel de "nenhuma
# issue nossa aberta". Mesma familia do cano-mascara-exit-code, e eu a cometi
# aqui antes de falsificar.
if roda_braco 3; then
  echo "NOSSAS issues abertas no upstream, e quem falou por ultimo:"
  nossas_cru="$(gh api "repos/$REPO/issues?state=open&creator=$ME&per_page=50" \
    --jq '.[] | select(.pull_request == null) | .number' 2>/dev/null)"
  rc_nossas=$?
  nossas="$(printf '%s\n' "$nossas_cru" | sort -n)"
  if [ "$rc_nossas" -ne 0 ]; then
    na "nao consegui listar as nossas issues abertas (gh saiu $rc_nossas)"
  else
    total="$(printf '%s\n' "$nossas" | grep -c .)"
    echo "  denominador: $total issue(s) nossa(s) aberta(s)"
    com_fala_dele=0
    for n in $nossas; do
      ult="$(gh api "repos/$REPO/issues/$n/comments?per_page=100" \
        --jq 'if length == 0 then "—\t—" else (.[-1] | "\(.user.login)\t\(.created_at)") end' 2>/dev/null)"
      if [ -z "$ult" ]; then
        echo "    #$n   N/A: nao consegui ler os comentarios desta issue"
        problemas=$((problemas+1))
        continue
      fi
      au="${ult%%	*}"; quando="${ult##*	}"
      # 🔴 Os TRES ramos imprimem FATO. Nenhum conclui de quem e a vez — nem o
      # ramo em que NOS falamos por ultimo, que ate 30/11 dizia "aguardando ele":
      # a nossa propria fala pode ser pergunta, resposta ou nada a cobrar, e o
      # predicado nao distingue. A conclusao e de quem le. (D1 da ADR-2026-11-30.)
      if [ "$au" = "—" ]; then
        echo "    #$n   sem comentario ainda"
      elif [ "$au" = "$ME" ]; then
        echo "    #$n   ultimo: nos ($(local_de "$quando"), ha $(idade_de "$quando") dia(s))"
      else
        echo "    #$n   ultimo: $au ($(local_de "$quando"), ha $(idade_de "$quando") dia(s))"
        com_fala_dele=$((com_fala_dele+1))
      fi
      # 🔴 O estado do trabalho, DERIVADO do acervo dele — e o unico sinal desta
      # saida que fala de "de quem e a vez", e ele vem de `issue -> REQ -> roadmap`.
      # Custo zero de API (D4). O laco e `for` e roda no shell principal, entao o
      # `problemas` abaixo nao se perde — a nota do braco 2 mede isso.
      est="$(estado_da_issue "$n")"
      rc_est=$?
      echo "           trabalho no acervo dele: $est"
      [ "$rc_est" -eq 0 ] || problemas=$((problemas+1))
    done
    # 🔴 O denominador FICA — e a propriedade 4 —, e a linha diz o que o
    # numerador conta: fala de outro autor por ultimo, nunca posse da vez.
    echo "  com fala de outro autor por ultimo: $com_fala_dele de $total"
  fi
else
  pular 3 "nossas issues abertas (quem falou por ultimo)"
fi
echo

# ── 4. comentarios recentes de outro autor, em qualquer issue ou PR do repo ──
# custo: api
# Este braco NAO substitui o 3: ele e a janela de 30 mais recentes do repo
# inteiro, entao issue nossa antiga pode estar FORA dela — e foi por isso que o
# braco 3 existe. Serve para ver movimento em coisa que nao e nossa.
if roda_braco 4; then
  echo "comentarios recentes de outro autor (janela de 30 do repo inteiro):"
  C="$(snap_com)"
  if [ -z "$C" ]; then
    na "nao consegui ler repos/$REPO/issues/comments"
  else
    vistos="$(printf '%s\n' "$C" | awk -F'\t' -v me="$ME" '$3 != me {print $4" #"$2" por "$3}' | sort -u)"
    if [ -z "$vistos" ]; then
      echo "  nenhum de outro autor na janela   (janela: $(printf '%s\n' "$C" | grep -c .) comentario(s))"
    else
      printf '%s\n' "$vistos" | sed 's/^/    /'
    fi
  fi
else
  pular 4 "comentarios recentes de outro autor"
fi
echo

# ── 5. as branches do upstream ───────────────────────────────────────────────
# custo: zero
# 🔴 LIDAS DO REMOTO, por `git ls-remote`, NUNCA de refs/remotes locais.
# `git fetch` nao poda sem configuracao, e a leitura local ja mediu CEMITERIO
# aqui: 135 refs locais contra 4 branches reais, com as 4 MAIS NOVAS dando 404.
# Ver a secao "git fetch nao poda" do CLAUDE.md.
#
# Custo: ZERO chamadas de API — e protocolo git, como o `snap_main` do daemon.
#
# 🔴 Este braco NAO vem do daemon, e a razao fica escrita: o daemon nao tem read
# de branches: ele vigia main, PRs, comentarios e issues. Nao e duplicacao — e o
# primeiro sitio. Se o daemon ganhar esse braco um dia, este passa a reusa-lo,
# como os outros tres.
#
# Por que ele existe: em 09/11, com a `main` parada e zero PR, a UNICA coisa que
# respondia "ele andou?" era a branch de trabalho dele — e eu tive de conferi-la
# a mao, que e exatamente o defeito que este script existe para fechar.
if roda_braco 5; then
  echo "branches do upstream (lidas do REMOTO, nao de refs locais):"
  # 🔴 O nome da branch padrao e DERIVADO do symref do remoto, nunca `main`
  # chumbado: o `snap_main` do daemon pede refs/heads/main de proposito, mas aqui
  # o conjunto e todas as branches, e chumbar o nome quebraria num repo cuja
  # padrao seja outra. Sem symref legivel, cai em `main` e DIZ que caiu.
  DEFAULT_BR="$(git ls-remote --symref "https://github.com/$REPO.git" HEAD 2>/dev/null \
    | sed -n 's|^ref: refs/heads/\([^ \t]*\).*|\1|p' | head -1)"
  if [ -z "$DEFAULT_BR" ]; then
    DEFAULT_BR=main
    echo "  (symref ilegivel — assumindo '$DEFAULT_BR' como padrao; a contagem de commits pode mentir)"
  fi
  # a base das contagens e o tip da branch padrao lido no braco 1, nao um ref local
  sha_main="${M:-}"
  B="$(git ls-remote --heads "https://github.com/$REPO.git" 2>/dev/null)"
  if [ -z "$B" ]; then
    na "nao consegui ler as branches de $REPO (git ls-remote)"
  else
    nb="$(printf '%s\n' "$B" | grep -c .)"
    echo "  denominador: $nb branch(es) no remoto"
    printf '%s\n' "$B" | while read -r sha ref; do
      nome="${ref#refs/heads/}"
      if git cat-file -e "$sha" 2>/dev/null; then
        quando="$(git log -1 --format=%ad --date=format-local:'%d/%m %H:%M' "$sha")"
        if [ "$nome" = "$DEFAULT_BR" ]; then extra=""
        else
          n="$(git rev-list --count "$sha" "^$sha_main" 2>/dev/null)"
          extra="  ${n:-?} commit(s) sobre $DEFAULT_BR"
        fi
        echo "    ${sha:0:8}  $nome   tip de $quando$extra"
      else
        echo "    ${sha:0:8}  $nome   🔴 tip NAO esta neste checkout — ha commit novo. rode: git fetch upstream --prune"
      fi
    done
    # 🔴 O laco de cima e CANO, logo subshell: contador posto ali dentro se perde
    # (medido em 29/11 — ver a nota do braco 2). O veredito do `--sem-api` precisa
    # de um contador, entao ele e derivado numa segunda passada, no shell
    # principal. Custo: zero rede — `git cat-file` e local.
    for sha in $(printf '%s\n' "$B" | awk '{print $1}'); do
      git cat-file -e "$sha" 2>/dev/null || mexeu=$((mexeu+1))
    done
    # cemiterio: ref local de rastreamento que o remoto nao tem mais
    mortas="$(comm -23 \
      <(git for-each-ref --format='%(refname:short)' "refs/remotes/upstream" | sed 's|^upstream/||' | sort) \
      <(printf '%s\n' "$B" | awk '{sub(/^refs\/heads\//,"",$2); print $2}' | sort))"
    nm="$(printf '%s\n' "$mortas" | grep -c .)"
    if [ "$nm" -eq 0 ]; then
      echo "  refs locais que o remoto nao tem (cemiterio): 0"
    else
      echo "  🔴 refs locais que o remoto NAO tem (cemiterio): $nm — rode: git fetch upstream --prune"
      printf '%s\n' "$mortas" | sed 's/^/      /'
    fi
  fi
else
  pular 5 "branches do upstream"
fi
echo

if [ "$MODO" = sem-api ]; then
  if [ -n "$PULADOS" ]; then
    echo "🔴 --sem-api: NAO foram lidos os bracos$PULADOS."
    echo "   esta leitura NAO cobre issue nossa, PR dele nem comentario."
  fi
  if [ "$problemas" -gt 0 ]; then
    echo "🔴 $problemas braco(s) N/A: nem a parte de custo zero pode ser afirmada."
    exit 2
  fi
  # 🔴 O veredito vai no TEXTO, e o `rc` NAO e sobrecarregado. O contrato do `rc`
  # aqui e so sobre integridade da leitura — 0 leu, 2 nao pode afirmar —, e
  # misturar "o acervo mexeu" nele faria `rc=0` significar duas coisas
  # diferentes, que e a familia do verde pelo motivo errado. Entao MEXEU sai com
  # `rc=0`: a leitura funcionou, e o que ela diz esta escrito.
  if [ "$mexeu" -gt 0 ]; then
    echo "🔴 o acervo dele MEXEU. Rode a leitura completa: bash scripts/leitura-avulsa-do-upstream.sh"
  else
    echo "o acervo dele nao mexeu. NADA se afirma sobre os bracos pulados."
  fi
  exit 0
fi

if [ "$problemas" -gt 0 ]; then
  echo "🔴 $problemas braco(s) N/A: esta leitura esta INCOMPLETA."
  exit 2
fi
echo "leitura completa: os cinco bracos responderam."
