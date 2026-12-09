#!/usr/bin/env bash
#
# Lint do AC2 da REQ-2026-09-05-onda-2: predicado de SO em sítio de
# CLASSIFICAÇÃO.
#
# O discriminante é a `ADR-2026-09-09-predicado-de-so-em-sitio-de-classificacao`,
# escrita a partir da nossa medição depois que se descobriu que o AC delegava a
# decisão ao D2 de uma ADR do upstream — que não existe neste repositório.
#
#   D1  argumento e ERRO de chamada de sistema  -> travessia, FORA de escopo
#   D2  argumento e STRING AUTORADA             -> classificacao, EM escopo
#   D3  plataforma lida UMA vez para constante  -> a costura, nao a violacao
#   D4  o onus e de quem quer excluir           -> exclusao escrita
#   D5  com teste e sem teste, SEPARADOS        -> misturar falseou 3x
#
# ML-1H (2026-09-11): a lista passou a ter NOVE predicados. Entraram
# `runtime.GOOS`, `sys.platform` e `platform.system()`, que ficavam invisiveis
# -- 44 sitios, 18 deles em produto fora de teste. E o D3 passou a reconhecer a
# costura tambem quando a plataforma e PASSADA COMO ARGUMENTO
# (`openBrowser(process.platform, url)`), nao so quando e atribuida a constante:
# a #321 do upstream reescreveu a MESMA costura de uma forma para a outra, e o
# lint mudou de veredito sem o codigo mudar de natureza.
#
# 🔴 LIMITE DECLARADO: o reconhecedor de docstring do Python conta aspas triplas
# DUPLAS ("""); docstring com aspas simples nao e reconhecida. Medido em
# 2026-09-11: zero ocorrencias de ''' no escopo varrido, entao a regra estreita
# nao esconde nada hoje -- e o dia em que esconder, o sitio aparece como
# classificacao nao declarada, que e o lado seguro de errar.
#
# ESTE GATE E UM RATCHET, NAO UMA VARREDURA DE LIMPEZA.
#
# Medido em 2026-09-10: dos 110 sitios sem arquivo de teste, 59 saem por D1 (o
# `os.IsNotExist` recebe `err` em TODOS os sitios de codigo), 12 sao plataforma
# (4 costura + 8 comentario), e ~26 sao classificacao — TODOS em produto do
# upstream.
#
# 🔴 Corrigi-los aqui criaria divergencia de produto, que hoje e ZERO. O escopo
# negativo da REQ decide: achado vira ISSUE, nao correcao local. Entao o gate
# congela os conhecidos, COM MOTIVO, e reprova o proximo.
#
# Ver ADR-2026-09-09 e REQ-2026-09-05-onda-2.
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT_DIR"

# 🔴 ESCOPO sem `npm/src` e `pypi/trackfw` desde 2026-09-16: a v8.0.0 do upstream
# (#365) removeu as duas reimplementacoes. Com elas no escopo, o `git grep` varre
# diretorio que nao existe, e o denominador parece so ter encolhido. Os tres
# predicados de Node e Python continuam na lista: custam nada, e um sitio desses
# reaparecendo em `internal/` ou `cmd/` seria achado, nao ruido.
# Ver REQ-2026-09-16-gates-so-nossos-depois-da-v8.
# 🔴 E só arquivos .go desde 2026-09-18: o #395 do upstream trouxe 196 roadmaps .md como
# testdata em internal/roadmapdoc/testdata, e o git grep sobre `internal` passou a contar
# prosa desses .md como sítio (13 arquivos, 6 "classificações" no primeiro run). Na main
# anterior, zero sítios fora de .go — a restrição não tira nenhum sítio real.
ESCOPO=(':(glob)internal/**/*.go' ':(glob)cmd/**/*.go')
PREDICADOS='filepath\.IsAbs|os\.path\.isabs|path\.isAbsolute|process\.platform|os\.name|os\.IsNotExist|runtime\.GOOS|sys\.platform|platform\.system\(\)'

# Os predicados que leem a PLATAFORMA (nao um caminho, nao um erro). So estes
# podem ser costura: o D3 decide sobre a origem da plataforma, e `IsAbs` ou
# `IsNotExist` nao carregam plataforma nenhuma.
PLATAFORMA='process\.platform|os\.name|runtime\.GOOS|sys\.platform|platform\.system\(\)'

# Funcoes que COMPARAM a plataforma. Receber a plataforma como argumento aqui nao
# e costura: e a mesma classificacao do `==`, escrita de outro jeito.
COMPARADORES='strings\.(Contains|HasPrefix|HasSuffix|EqualFold|Index)|startswith|endswith|startsWith|endsWith|includes|indexOf|re\.(match|search)'

# ---------------------------------------------------------------------------
# BASELINE — sitios de classificacao conhecidos em 2026-09-10, COM MOTIVO.
#
# Formato: <arquivo>:<predicado>|<motivo>
#
# 🔴 SO linhas '<arquivo>|<motivo>' aqui dentro: o laco de declaracao obsoleta le a
# variavel linha a linha, e uma linha de comentario vira uma declaracao fantasma.
# Medido em 2026-09-11, ao escrever a nota abaixo dentro da variavel: cinco avisos
# de obsolescencia para cinco linhas de prosa.
#
# O pypi/trackfw/validator.py SAIU deste baseline no ML-1H, e o motivo importa: os
# cinco sitios que o punham aqui (2136, 2144, 2145, 2146, 2149) sao PROSA dentro de
# uma docstring que explica a ADR citando os.path.isabs e os.name. O classificador
# anterior so olhava o inicio da linha, entao contava prosa como classificacao -- e o
# arquivo foi declarado por um sitio que nunca existiu.
# Sete declaracoes SAIRAM em 2026-09-16 -- os espelhos Node e Python e as duas leituras
# inline de plataforma (homedir.py, tty.py) --, todas de arquivo que a v8.0.0 do upstream
# removeu. O gate as acusou como obsoletas no primeiro run depois do sync.
# Granularidade de ARQUIVO, nao de linha: numero de linha muda a cada merge do
# upstream e o baseline viraria ruido. O que importa e "este arquivo ja tinha
# sitio de classificacao"; um arquivo NOVO com sitio novo e o que o gate pega.
# ---------------------------------------------------------------------------
# 🔴 PONTO CEGO REVELADO EM 2026-10-02, e ele e do nosso PROCESSO, nao do gate.
#
# Este gate e SO NOSSO (nao existe em upstream/main, conferido com git ls-tree). Branch
# de PR para o upstream NASCE de upstream/main — logo o gate nao esta la, e nao pode
# rodar. Resultado: codigo que NOS escrevemos e contribuimos escapa dos nossos proprios
# ratchets ate VOLTAR pelo sync.
#
# Medido: o nosso PR #498 (mesclado como fa882a34) acrescentou resolveDeclared em
# internal/discover/discover.go, com filepath.IsAbs sobre caminho vindo do trackfw.yaml.
# O gate so acusou no primeiro run-local-gates DEPOIS do sync — 11 executados, 1 reprovou.
# Nenhum erro de execucao da nossa parte: `go build`, `go vet`, `gofmt` e as suites do
# pacote passaram na branch, e o agregador local nao existia la para rodar.
#
# O que isso NAO e: nao e desculpa para nao rodar o agregador antes de abrir PR do FORK,
# onde ele existe e roda. E a classe nova e estreita: vale para PR upstream, e o sinal
# chega um sync depois, nunca nunca.
BASELINE="
internal/integrations/manager.go|resolucao de caminho de instalacao de integracao; produto do upstream, e o maior sitio unico (10 ocorrencias)
internal/validator/validator.go|validacao de caminho relativo em artefato; produto do upstream
internal/generators/adr.go|adrGuardPaths torna absoluto o adr_dir relativo contra a raiz do projeto antes da guarda; produto do upstream, entrou com o #441 em 2026-09-26
internal/metrics/metrics.go|torna absoluto o caminho do export contra a raiz antes da guarda de escrita; produto do upstream, entrou com o #397 em 2026-09-22
internal/pathguard/pathguard.go|Beneath recusa o resultado de filepath.Rel que saia da raiz; produto do upstream, entrou com o #397 em 2026-09-22
internal/sync/sync.go|torna absoluto o caminho da REQ contra a raiz antes da guarda de escrita; produto do upstream, entrou com o #397 em 2026-09-22
internal/validator/branchlink.go|torna absoluto o roadmap_dir relativo do trackfw.yaml contra a raiz resolvida antes da GuardedWrite; mesma forma do adr.go, produto do upstream, entrou com o #446 em 2026-09-27
internal/discover/discover.go|resolveDeclared ancora no rootDir o diretorio declarado no trackfw.yaml, respeitando caminho absoluto e til, antes de contar os ADRs pelo ponto unico; codigo NOSSO, entrou com o nosso PR #498 em 2026-10-02 e so foi visto no sync porque este gate nao existe em upstream/main
internal/agentconfig/agentconfig.go|ClaudeConfigDirWithSource recusa CLAUDE_CONFIG_DIR relativo por filepath.IsAbs sobre o valor da variavel de ambiente; produto do upstream, entrou com o #562 em 2026-10-15 (ML-2D, do red-team R-3). MESMA FORMA dos nove acima -- IsAbs sobre caminho que vem de fora (env, payload, trackfw.yaml) --, e por isso ENTRA em vez de virar classe nova: eu li este sitio como entrada externa e portanto nao-classificacao, e a medicao do baseline desmentiu, porque o IsAbs(clean) do credential.go e o IsAbs(f) do sync.go sao a mesma coisa. 🔴 E a primeira redacao deste motivo levava BACKTICK, que o bash executou dentro do BASELINE de aspas duplas (rc=2, syntax error) -- nenhuma das nove entradas acima usa backtick, e agora esta escrito por que. 🔴 E o credential.go carrega explorabilidade MEDIDA exatamente nesta forma: /c/... sai rc=0 e C:\... sai rc=2, porque IsAbs exige letra de unidade no Windows. O sitio :89 do mesmo arquivo NAO esta aqui: aquele e seam (getter), e o classificador passou a reconhece-lo
internal/commands/attention.go|resolveAttentionPaths recusa roadmap_dir que escape do projeto, por strings.ContainsAny(dir, barra-invertida e dois-pontos) e filepath.IsAbs sobre o valor lido do trackfw.yaml; produto do upstream, entrou com o #591 em 2026-10-20 (hooks de atencao nativos em Go). MESMA FORMA das dez acima -- IsAbs sobre caminho que vem de FORA (env, payload, trackfw.yaml) --, e por isso ENTRA em vez de virar classe nova. O comentario do proprio sitio declara a intencao: tratar separador e volume de Windows como inseguros em TODO hospedeiro, porque a mesma config versionada nao pode escapar quando usada no Windows depois. Corrigir aqui criaria divergencia de produto, que hoje e ZERO: pelo escopo negativo da REQ-2026-09-05-onda-2, achado em produto do upstream vira issue, nunca correcao local
internal/guard/credential.go|credResolveArg junta o caminho vindo do PAYLOAD da ferramenta com o baseCwd quando IsAbs diz relativo; produto do upstream, entrou com o #543 em 2026-10-08. 🔴 EXPLORABILIDADE MEDIDA E CONFIRMADA no mesmo dia, as 17h: mesmo arquivo e mesma chave, so a forma do caminho mudando — C:\...\ e C:/.../ saem rc=2 (DETECTA), /c/.../ e /C/.../ saem rc=0 (NAO detecta, e sem nem avisar no stderr). O discriminante e a LETRA DE UNIDADE, nao a barra: IsAbs exige nome de volume no Windows. Em Git Bash o caminho e /c/... por padrao, que e a forma que um agente escreve. Reportado em kgsaran/trackfw#544 com os controles (vacuidade: o caminho Windows DETECTA; positivo: camada 1 bloqueia). ARMADILHA DE MEDICAO, para nao repetir: rc=0 NAO significa 'nao detectou' — em modo warn o guard detecta e retorna 0, e a deteccao vive no STDERR; o default difere por caminho de codigo (warn num sitio, block noutro). Quatro tentativas minhas erraram antes: tres por conversao de caminho do MSYS e uma por ler so o rc
internal/translog/translog.go|WriteEntry usa filepath.IsAbs(dir) para decidir se monta dPath a partir da raiz resolvida ou do proprio dir, porque o filepath.Join do Go NAO descarta componentes antes de um absoluto, ao contrario do Python -- o comentario do proprio sitio declara isso, e a vault note dele de 2026-10-22 mede o mecanismo. Produto do upstream, entrou com o #602 em 2026-10-23. 🔴 A DIFERENCA das onze acima fica declarada: nelas o caminho vem de FORA (env, payload, trackfw.yaml); aqui vem do proprio chamador, e o ramo absoluto existe para o caso de TESTE, onde dir e um temp absoluto. Entra pelo mesmo motivo de ESCOPO: corrigir produto do upstream aqui criaria divergencia, que hoje e ZERO, e pelo escopo negativo da REQ-2026-09-05-onda-2 achado em produto dele vira issue, nunca correcao local
internal/commands/req.go|adrPortablePath torna absoluto o caminho de ADR contra a raiz do projeto quando o IsAbs diz que ele ainda nao e; o valor vem de ResolveADRFiles sobre os adr_dirs do trackfw.yaml, logo caminho que vem de FORA -- MESMA FORMA das doze entradas abaixo. Produto do upstream, entrou com o #655 em 2026-11-02 (11.3.0, primeira experiencia). 🔴 Mecanismo MEDIDO nesta maquina, nao inferido: a grafia MSYS /c/Users/louri/.trackfw/adr/x.md da IsAbs=false e o Join seguinte produz raiz + c/Users/..., caminho ERRADO em silencio; a grafia nativa C:\Users\louri\.trackfw\adr\x.md da IsAbs=true e o ramo e pulado corretamente. E a mesma assimetria que a entrada do credential.go registra: o IsAbs exige letra de unidade no Windows. 🔴 LIMITE declarado: o nosso adr_dirs e docs/adr, relativo, entao a entrada exploravel NAO esta na nossa configuracao hoje -- o mecanismo esta medido, a alcancabilidade aqui NAO. Corrigir produto do upstream aqui criaria divergencia, que hoje e ZERO, e pelo escopo negativo da REQ-2026-09-05-onda-2 achado em produto dele vira issue, nunca correcao local
internal/guard/writescope.go|SEIS sitios num arquivo so, em DUAS familias, e a granularidade do baseline e por ARQUIVO: (a) quatro filepath.IsAbs -- :148 rawFilePath do payload do hook, :217 cwd, :284 entrada da lista de frozen, :440 caminho de config --, MESMA FORMA das doze entradas acima, IsAbs sobre caminho que vem de FORA; (b) dois runtime.GOOS comparado a darwin e a windows nos ajudantes pathEqual e pathHasPrefix, :688 e :696, que ligam comparacao case-insensitive de caminho. A familia (b) e classificacao de plataforma legitima -- semantica de sistema de arquivos, nao string autorada -- e o lint ainda nao tem classe para predicado que seleciona semantica de FS, entao ela entra sob D2 por falta de classe mais fina, como as duas leituras inline de homedir.py e tty.py que o historico deste baseline registra. Produto do upstream, entrou com o #606 em 2026-10-24 (guard write-scope, REQ-2026-10-23). Corrigir aqui criaria divergencia, que hoje e ZERO, e pelo escopo negativo da REQ-2026-09-05-onda-2 achado em produto dele vira issue, nunca correcao local. 🔴 E a primeira redacao desta entrada levava ASPAS DUPLAS em volta de darwin e windows, que FECHAM a string BASELINE de aspas duplas: o gate saiu rc=127 com que: command not found. O aviso no topo deste baseline falava so de backtick -- aspas duplas sao a segunda grafia do mesmo defeito, e agora esta escrito
internal/serve/api_file.go|serveGlobalADR usa filepath.IsAbs(adrDir) para ROTEAR: adr_dir absoluto vai para o tratador de ADR global e o relativo cai no continue, tratado pelo fileHandler normal. O valor vem de cfg.ADRDirs, logo do trackfw.yaml -- MESMA FORMA das quatorze entradas acima, IsAbs sobre caminho que vem de FORA. Produto do upstream, entrou com o #717 em 2026-12-09 (REQ-2026-11-23, serve sem home exposto; D2 da ADR-2026-12-08). 🔴 LIMITE declarado, e e o mesmo da entrada do req.go: o nosso adr_dirs e docs/adr, relativo, entao o ramo que esta classificacao escolhe -- o tratador global -- NAO e alcancavel aqui, o continue sempre ganha, e isso se deriva contando til no trackfw.yaml, que da 0. O mecanismo esta medido naquela entrada (a grafia MSYS /c/... da IsAbs=false e a nativa C:\... da true); a alcancabilidade aqui NAO esta, porque nao ha entrada absoluta. Corrigir aqui criaria divergencia, que hoje e ZERO, e pelo escopo negativo da REQ-2026-09-05-onda-2 achado em produto dele vira issue, nunca correcao local
internal/serve/fileid.go|clientFileID compara runtime.GOOS a windows para ligar comparacao case-insensitive do prefixo de home contra o caminho lexico, nos tres ramos: igualdade exata, prefixo, e o fatiamento que produz o til. MESMA FAMILIA (b) da entrada do writescope.go -- classificacao de plataforma legitima, semantica de sistema de arquivos e nao string autorada --, e o lint ainda nao tem classe para predicado que seleciona semantica de FS, entao ela entra sob D2 por falta de classe mais fina, como os sitios :688 e :696 daquele arquivo e as duas leituras inline de homedir.py e tty.py que o historico deste baseline registra. Produto do upstream, entrou com o #717 em 2026-12-09. 🔴 O proprio sitio declara no comentario que NUNCA chama EvalSymlinks, mantendo o caminho lexico -- o que importa porque o id compactado vai para o cliente nos campos de id de /api/chain e /api/file, e resolver o link ali vazaria estrutura do sistema de arquivos, que e justamente o defeito que o #717 fecha
"

# 🔴 A forma dos canos deste arquivo e `produtor | grep PADRAO >/dev/null`, nunca a
# opcao `-q` do grep. Sob `set -o pipefail` o grep silencioso sai no PRIMEIRO
# casamento e o produtor recebe SIGPIPE, entao o cano devolve 141 de forma
# intermitente -- vermelho sem relacao com o conteudo. Medido pelo upstream em
# 2026-11-06 (D5 da ADR-2026-11-06; o ML-1D do roadmap dele traz os numeros: a sonda
# de origem, `grep -v '^\s*#' quality.yml | grep -q check-shim-diff-applies`, deu
# `141 141 0 0 0 0 141 141` -- 4 de 8 --, e a auditoria mediu forma antiga 18/20 com
# 141 contra forma nova 0/20), e o
# `check-no-grep-q-under-pipefail.sh` dele impede a volta. Aqui os produtores sao
# `printf` de variavel, logo o 141 era improvavel na pratica; o que se consertou foi
# a forma, antes de o gate chegar pelo sync.
esta_no_baseline() {
  printf '%s' "$BASELINE" | grep "^${1}|" >/dev/null
}

# ---------------------------------------------------------------------------
# Classificadores. Cada um implementa uma decisao da ADR.
# ---------------------------------------------------------------------------
eh_comentario() {  # a linha e comentario?
  case "$(printf '%s' "$1" | sed 's/^[[:space:]]*//')" in
    '//'*|'#'*|'*'*|'/*'*) return 0 ;;
    *) return 1 ;;
  esac
}

eh_d1_travessia() {  # D1: o predicado recebe um valor de ERRO
  printf '%s' "$1" | grep -E 'IsNotExist\((err|readErr|[a-zA-Z_][a-zA-Z0-9_]*[Ee]rr)\)' >/dev/null
}

eh_d3_costura() {  # D3: a plataforma entra por UM ponto -- constante, argumento ou GETTER
  # (c) DEVOLVIDA POR UM GETTER, sozinha na linha do `return`:
  #       func effectiveGOOS() string { ...; return runtime.GOOS }
  #     Esta e a forma CANONICA da costura em Go: o getter e o ponto unico por onde
  #     a plataforma entra, e e ele que o `SetPlatformForTest` sobrescreve. Nao ha
  #     string autorada nem comparacao -- pela ADR-2026-09-09 (origem do argumento),
  #     nao e classificacao.
  #
  #     🔴 Entrou em 2026-10-15 porque o classificador ACUSAVA este sitio: o sync do
  #     #562 trouxe `internal/agentconfig/agentconfig.go:89` e o ratchet reprovou um
  #     seam. Mesma familia do conserto do ML-1H, quando prosa dentro de docstring
  #     deixou de contar como sitio -- e la um arquivo SAIU do baseline por isso.
  #
  #     🔴 A ancora no FIM da linha e o que mantem a regra estreita: ela recusa
  #     `return runtime.GOOS == "windows"`, que compara no proprio sitio e e
  #     classificacao. Medido no acervo em 2026-10-15: 1 sitio na forma do getter,
  #     ZERO na forma com comparacao -- a segunda nao existe hoje, e a regra ja a
  #     recusa para quando existir.
  printf '%s' "$1" | grep -E "^[[:space:]]*return[[:space:]]+(${PLATAFORMA})[[:space:]]*$" >/dev/null && return 0
  # (a) atribuida a uma constante/variavel nomeada, com ou sem anotacao de tipo:
  #       var CurrentGOOS = runtime.GOOS
  #       _current_platform: str = sys.platform
  #       const platform = process.platform
  printf '%s' "$1" | grep -E "(let|const|var)?[[:space:]]*[_a-zA-Z][_a-zA-Z0-9]*([[:space:]]*:[[:space:]]*[_a-zA-Z][_a-zA-Z0-9]*)?[[:space:]]*=[[:space:]]*(${PLATAFORMA})" >/dev/null && return 0
  # (b) PASSADA COMO ARGUMENTO para a funcao que costura:
  #       openBrowser(process.platform, url)   ·   _browser_argv(system, url)
  #     Exige o predicado como argumento INTEIRO -- entre '(' ou ',' e ',' ou ')'.
  #     `foo(runtime.GOOS == "windows")` NAO casa: ali a plataforma e comparada
  #     no proprio sitio, e comparar e classificar. Medido em 2026-09-11.
  #
  #     🔴 EXCECAO, achada por sonda ANTES de mesclar: se quem recebe a plataforma
  #     e um COMPARADOR (`strings.Contains(runtime.GOOS, "win")`), a forma e de
  #     argumento mas o ato e comparacao -- e a primeira versao desta regra aceitava,
  #     abrindo um caminho para fechar o ratchet so trocando `==` por um ajudante de
  #     string. A lista de comparadores e literal e curta de proposito: um comparador
  #     novo e nao listado volta a ser aceito como costura, e o remedio e acrescenta-lo
  #     aqui -- nunca alargar a regra (b).
  printf '%s' "$1" | grep -E "(${COMPARADORES})[^)]*(${PLATAFORMA})" >/dev/null && return 1
  printf '%s' "$1" | grep -E "[,(][[:space:]]*(${PLATAFORMA})[[:space:]]*[,)]" >/dev/null && return 0
  return 1
}

eh_docstring_py() {  # <arquivo> <linha>: a linha esta DENTRO de uma docstring?
  # Existe porque tres sitios do pypi/ vivem em docstring de modulo, que nao
  # comeca com '#' e por isso escapava do eh_comentario -- seriam acusados como
  # classificacao. Conta aspas triplas ate a linha anterior: impar = dentro.
  case "$1" in *.py) ;; *) return 1 ;; esac
  [ "$2" -gt 1 ] || return 1
  local n
  # O cano inteiro vai guardado: com `set -o pipefail`, um arquivo SEM aspas
  # triplas faz o grep sair 1, o rc propaga pela captura e o gate morre num
  # arquivo que simplesmente nao tem docstring. Forma que o
  # check-unguarded-capture-rc do upstream reconhece.
  n=$({ head -n "$(($2 - 1))" "$1" | grep -o '"""' | wc -l | tr -d ' '; } || true)
  [ -n "$n" ] || n=0
  [ $((n % 2)) -eq 1 ]
}

eh_teste() {
  case "$1" in *_test.go|*.test.js|*test_*.py|*/tests/*|*/test/*) return 0 ;; *) return 1 ;; esac
}

# ---------------------------------------------------------------------------
# Varredura
# ---------------------------------------------------------------------------
varridos=0; com_teste=0; d1=0; d3=0; coment=0
classificacao=0; nao_declarados=0
declare -a arq_vistos=()

while IFS=: read -r f l pred; do
  [ -n "${f:-}" ] || continue
  varridos=$((varridos + 1))
  if eh_teste "$f"; then com_teste=$((com_teste + 1)); continue; fi

  linha=$(sed -n "${l}p" "$f" 2>/dev/null || true)
  [ -n "$linha" ] || continue

  if eh_comentario "$linha" || eh_docstring_py "$f" "$l"; then coment=$((coment + 1)); continue; fi
  if eh_d1_travessia "$linha"; then d1=$((d1 + 1)); continue; fi
  if eh_d3_costura "$linha";   then d3=$((d3 + 1)); continue; fi

  classificacao=$((classificacao + 1))
  if ! esta_no_baseline "$f"; then
    echo "  ✗ CLASSIFICACAO NAO DECLARADA: ${f}:${l} — ${pred}" >&2
    echo "      $(printf '%s' "$linha" | sed 's/^[[:space:]]*//' | cut -c1-92)" >&2
    nao_declarados=$((nao_declarados + 1))
  else
    ja=0; for v in "${arq_vistos[@]:-}"; do [ "$v" = "$f" ] && ja=1; done
    [ "$ja" -eq 0 ] && arq_vistos+=("$f")
  fi
done < <({ git grep -a -n -o -E "$PREDICADOS" -- "${ESCOPO[@]}" 2>/dev/null || true; } | sort -u)

# ---------------------------------------------------------------------------
# Guardas de vacuidade
# ---------------------------------------------------------------------------
if [ "$varridos" -eq 0 ]; then
  echo "check-os-predicate-classification: GUARDA — zero sitios varridos em ${ESCOPO[*]}" >&2
  echo "  Seis predicados sumirem de uma vez e a busca ter quebrado, nao limpeza." >&2
  exit 1
fi

if [ "$d1" -eq 0 ]; then
  echo "check-os-predicate-classification: GUARDA — zero sitios classificados como D1." >&2
  echo "  O os.IsNotExist recebe 'err' em TODOS os sitios de codigo medidos; zero aqui" >&2
  echo "  significa que o classificador D1 parou de casar, e tudo viraria classificacao." >&2
  exit 1
fi

if [ "$nao_declarados" -gt 0 ]; then
  echo "" >&2
  echo "${nao_declarados} sitio(s) de CLASSIFICACAO em arquivo nao declarado." >&2
  echo "" >&2
  echo "Pela ADR-2026-09-09, predicado de SO aplicado a string AUTORADA decide" >&2
  echo "significado que tem de ser o mesmo em todo SO. Duas saidas:" >&2
  echo "  1. o sitio passa a usar o resolvedor canonico (internal/pathanchor e espelhos)" >&2
  echo "  2. o arquivo entra no BASELINE deste script COM O MOTIVO ESCRITO" >&2
  echo "" >&2
  echo "🔴 Baseline sem motivo escrito e o mesmo que nao ter regra (D4)." >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# Denominador. D5: com teste e sem teste, SEPARADOS.
# ---------------------------------------------------------------------------
echo "check-os-predicate-classification: ${varridos} sitio(s) varrido(s) em ${ESCOPO[*]}"
echo "  com arquivo de teste (D5, reportado a parte) : ${com_teste}"
echo "  D1 travessia   (argumento e erro)            : ${d1}"
echo "  D3 costura     (constante nomeada ou argumento): ${d3}"
echo "  comentario                                    : ${coment}"
echo "  D2 CLASSIFICACAO                              : ${classificacao}  em ${#arq_vistos[@]} arquivo(s) declarado(s)"

# Declaracao que nao corresponde mais a nada e lixo: avisa, mas nao reprova --
# some sozinha quando o sitio for corrigido. Mesmo tratamento que o
# check-subcommand-parity dava, antes de ser retirado na v8.
obsoletas=0
printf '%s
' "$BASELINE" | while IFS='|' read -r arq motivo; do
  [ -n "$arq" ] || continue
  achou=0
  for v in "${arq_vistos[@]:-}"; do [ "$v" = "$arq" ] && achou=1; done
  [ "$achou" -eq 0 ] && echo "  ⚠ declaracao obsoleta: '${arq}' nao tem mais sitio de classificacao — remova do BASELINE"
done
echo "Nenhum sitio de classificacao fora do baseline."
