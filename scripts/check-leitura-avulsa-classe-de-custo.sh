#!/usr/bin/env bash
# Reprova quando um braco do leitura-avulsa NAO declara a classe de custo.
#
# Uso:  check-leitura-avulsa-classe-de-custo.sh
#       check-leitura-avulsa-classe-de-custo.sh --self-test
#
# ─── POR QUE ESTE GATE EXISTE ────────────────────────────────────────────────
#
# O `scripts/leitura-avulsa-do-upstream.sh` decide, na propriedade 5 (ADR-2026-11-29),
# que o modo `--sem-api` roda SO os bracos de custo zero, e que a classe de cada
# braco e lida DO PROPRIO ARQUIVO: por convencao, ela e a linha IMEDIATAMENTE
# seguinte ao cabecalho `# -- N. <titulo>`. Classe ausente e lida como nao-zero,
# logo o braco fica FORA do modo barato — falha fechada do lado do custo.
#
# 🔴 E o comentario do `classe_do_braco` afirmava, desde 29/11:
#
#     "Convencao verificada pelo gate da Wave 1, que compara a contagem de
#      `# custo: ` com a de cabecalhos."
#
# Medido em 04/12/2026: esse gate NAO EXISTIA. Nenhum `scripts/check-*.sh`
# contava cabecalho de braco, e a unica ocorrencia de `custo: ` em gate era
# PROSA dentro do `check-interpolated-path-in-python.sh`, sobre outro assunto.
# Afirmacao falsa sobre instrumentacao nossa — mesma classe da lista de scripts
# que ficou um mes citando um arquivo apagado.
#
# O gate nasce junto com o PRIMEIRO braco novo desde que a convencao foi
# escrita (o de Discussions), que e exatamente o caso que ele existe para
# guardar.
#
# ─── O QUE ELE AFIRMA, E O QUE NAO ───────────────────────────────────────────
#
# AFIRMA a FORMA da convencao: todo cabecalho de braco tem, na linha seguinte,
# `# custo: ` com valor do vocabulario (`zero` ou `api`).
#
# 🔴 NAO afirma a VERDADE da classe. Nenhum gate mede quantas chamadas de rede um
# braco faz sem rodar o braco, e rodar custaria rede no CI — que e justamente o
# motivo pelo qual o leitura-avulsa esta declarado FORA do agregador. Um braco
# que escreva `# custo: zero` mentindo passa por aqui: isso e o residual R3 do
# ML-0A da REQ-2026-12-04, e quem o fecha e a medicao do ML que entrega o braco.
#
# ─── GUARDA DE VACUIDADE, E ELA E O PONTO ────────────────────────────────────
#
# 🔴 Comparar duas contagens passa VACUAMENTE em `0 == 0`. Se a convencao de
# cabecalho mudar, um gate ingenuo fica verde descrevendo o vazio — o defeito que
# o `run-local-gates.sh` e o `check-req-done-com-criterio-aberto.sh` ja pagaram
# nesta casa. Por isso: varrer ZERO cabecalho REPROVA.
set -uo pipefail

SELF="${BASH_SOURCE[0]}"
ROOT_DIR="$(cd "$(dirname "$SELF")/.." && pwd)"
ALVO_PADRAO="$ROOT_DIR/scripts/leitura-avulsa-do-upstream.sh"

# O censo: uma passada de awk, porque criar processo no MSYS custa 40 a 95 ms e
# gate que nao termina nao e gate (licao do irmao `check-gates-uma-linha`).
#
# Reconciliacao obrigatoria: cabecalhos == com_classe + sem_classe. Se nao somar,
# o classificador parou de casar e o veredito nao vale.
censo() {
  awk '
    /^# ── [0-9]+\./ {
      if (esperando == 1) { sem++; printf "  🔴 linha %d SEM classe: %s\n", hl, ht }
      hdr++; esperando = 1; hl = NR; ht = $0
      next
    }
    esperando == 1 {
      if ($0 ~ /^# custo: (zero|api)$/) com++
      else { sem++; printf "  🔴 linha %d SEM classe valida na linha seguinte: %s\n", hl, ht }
      esperando = 0
      next
    }
    END {
      if (esperando == 1) { sem++; printf "  🔴 linha %d SEM classe (ultimo cabecalho do arquivo): %s\n", hl, ht }
      printf "CENSO\t%d\t%d\t%d\n", hdr+0, com+0, sem+0
    }
  ' "$1"
}

veredito() { # $1 = arquivo alvo; imprime e devolve rc
  local alvo="$1" saida linha hdr com sem
  if [ ! -f "$alvo" ]; then
    echo "  🔴 alvo inexistente: $alvo"
    return 2
  fi
  saida="$(censo "$alvo")" || { echo "  🔴 o censo falhou ao ler $alvo"; return 2; }
  linha="$(printf '%s\n' "$saida" | grep '^CENSO')"
  printf '%s\n' "$saida" | grep -v '^CENSO' || true
  hdr="$(printf '%s' "$linha" | cut -f2)"
  com="$(printf '%s' "$linha" | cut -f3)"
  sem="$(printf '%s' "$linha" | cut -f4)"
  echo "  cabecalhos: $hdr · com classe: $com · SEM classe: $sem"

  # guarda de vacuidade — ver o cabecalho deste arquivo
  if [ "$hdr" -eq 0 ]; then
    echo "  🔴 ZERO cabecalho de braco casou: a convencao mudou, e 0 == 0 passaria vacuamente."
    return 1
  fi
  # reconciliacao: sem ela, um classificador quebrado some com braco em silencio
  if [ "$((com + sem))" -ne "$hdr" ]; then
    echo "  🔴 os baldes NAO somam: $com + $sem != $hdr — o censo esta quebrado."
    return 1
  fi
  if [ "$sem" -ne 0 ]; then
    echo "  🔴 $sem braco(s) sem classe de custo declarada na linha seguinte ao cabecalho."
    echo "     A classe e lida DO ARQUIVO pelo \`classe_do_braco\`; sem ela o braco"
    echo "     fica fora do \`--sem-api\` por falha fechada, e o censo nao o ve."
    return 1
  fi
  echo "  OK: todo cabecalho de braco declara a classe, e o vocabulario e \`zero\`/\`api\`."
  return 0
}

# ─── SELF-TEST ───────────────────────────────────────────────────────────────
#
# 🔴 Ele existe porque o acervo real exercita SO o ramo que passa. Nenhuma forma
# de recusa aparece na arvore viva — e gate cuja recusa nunca roda e gate que
# ninguem sabe se recusa. Mesma razao do self-test do
# `check-roadmap-done-com-ml-pendente.sh`, que tem passo proprio no CI.
#
# A fixture e COPIA descartavel, mutada POR PROGRAMA. O arquivo real nunca e
# tocado.
if [ "${1:-}" = "--self-test" ]; then
  echo "check-leitura-avulsa-classe-de-custo --self-test"
  # mktemp CONTAINED: UM diretorio, UM trap, e todo arquivo derivado dentro dele.
  # Ver a LAST-TRAP RULE do check-mktemp-cleanup.sh do upstream.
  W="$(mktemp -d)" || { echo "🔴 mktemp falhou"; exit 2; }
  trap 'rm -rf "$W"' EXIT

  casos=0
  falhas=0
  caso() { # $1 = nome, $2 = rc esperado, $3 = arquivo
    casos=$((casos + 1))
    veredito "$3" > "$W/out" 2>&1
    local rc=$?
    if [ "$rc" -eq "$2" ]; then
      echo "  OK   [$1] rc=$rc"
    else
      echo "  FAIL [$1] rc=$rc, esperado $2"
      sed 's/^/       /' "$W/out"
      falhas=$((falhas + 1))
    fi
  }

  cp "$ALVO_PADRAO" "$W/intacto.sh"
  caso "copia intacta passa" 0 "$W/intacto.sh"

  # braco plantado SEM classe: o caso que o gate existe para pegar
  { cat "$ALVO_PADRAO"; printf '%s\n' '# ── 99. braco plantado sem classe ─────'; printf '%s\n' 'echo plantado'; } > "$W/sem-classe.sh"
  caso "braco sem classe REPROVA" 1 "$W/sem-classe.sh"

  # classe fora do vocabulario: `barato` nao e `zero` nem `api`
  sed '0,/^# custo: api$/s//# custo: barato/' "$ALVO_PADRAO" > "$W/vocabulario.sh"
  caso "classe fora do vocabulario REPROVA" 1 "$W/vocabulario.sh"

  # convencao de cabecalho quebrada: o censo casa ZERO e nao pode passar
  sed 's/^# ── /# -- /' "$ALVO_PADRAO" > "$W/sem-cabecalho.sh"
  caso "zero cabecalho REPROVA por vacuidade" 1 "$W/sem-cabecalho.sh"

  # alvo inexistente: rc=2, para nao confundir "nao li" com "esta errado"
  caso "alvo inexistente devolve 2" 2 "$W/nao-existe.sh"

  echo
  # piso no denominador: self-test que roda menos casos que o escrito nao afirma nada
  if [ "$casos" -lt 5 ]; then
    echo "🔴 self-test rodou $casos caso(s), menos que os 5 escritos — leitura incompleta."
    exit 2
  fi
  echo "self-test: $casos caso(s) · $falhas falha(s)"
  [ "$falhas" -eq 0 ] || exit 1
  exit 0
fi

echo "check-leitura-avulsa-classe-de-custo  (alvo: scripts/leitura-avulsa-do-upstream.sh)"
veredito "$ALVO_PADRAO"
exit $?
