#!/usr/bin/env bash
# Verificação local da entrega, replicando o fluxo do avaliador descrito no enunciado.
# Uso: bash docs/adrs/_verificar.sh   (a partir da raiz do repositório)
# Requer: git, python3 e, para os diagramas, java + plantuml.jar
#   (PLANTUML_JAR aponta para o jar; padrão: ~/.local/share/plantuml/plantuml.jar).

set -u
cd "$(git rev-parse --show-toplevel)"

BASE=683762f   # último commit do repositório base (enunciado do desafio)
falhas=0

echo "== Restrições"
if git merge-base --is-ancestor "$BASE" main; then
  echo "ok  commit base $BASE é ancestral da main"
else
  echo "ERRO commit base não é ancestral da main"; falhas=$((falhas+1))
fi
fora=$(git diff --stat "$BASE" main -- . ':!docs/adrs' ':!docs/HLD.md' ':!docs/c4' ':!README.md')
fora_wt=$(git status --porcelain -- . ':!docs/adrs' ':!docs/HLD.md' ':!docs/c4' ':!README.md')
if [ -z "$fora" ] && [ -z "$fora_wt" ]; then
  echo "ok  nada mudou fora das pastas permitidas (main e árvore de trabalho)"
else
  echo "ERRO mudanças fora das pastas permitidas:"; echo "$fora"; echo "$fora_wt"; falhas=$((falhas+1))
fi

echo
echo "== ADRs e índice"
python3 - <<'PY' || falhas=$((falhas+1))
import re, subprocess, sys, pathlib

pasta = pathlib.Path("docs/adrs")
erros = []
padrao = re.compile(r"^ADR-(\d{3})-[a-z0-9]+(?:-[a-z0-9]+)*\.md$")
adrs = sorted(p for p in pasta.iterdir() if p.is_file() and p.name.startswith("ADR-"))
for p in adrs:
    if not padrao.match(p.name):
        erros.append(f"{p.name}: nome fora do padrão ADR-NNN-titulo-em-kebab-case.md")
nums = [int(padrao.match(p.name).group(1)) for p in adrs if padrao.match(p.name)]
print(f"{len(nums)} ADRs encontradas")
if not 8 <= len(nums) <= 16:
    erros.append(f"quantidade fora da faixa 8-16: {len(nums)}")
if nums != list(range(1, len(nums) + 1)):
    erros.append(f"numeração com buraco ou fora de ordem: {nums}")

STATUS = {"Proposed", "Accepted", "Rejected", "Deprecated", "Superseded"}
RELS = ["superseded by", "supersedes", "amended by", "amends", "depends on", "relates to"]
INVERSO = {"supersedes": "superseded by", "superseded by": "supersedes",
           "amends": "amended by", "amended by": "amends"}
SECOES = [r"contexto", r"op[çc][õo]es consideradas|considered options",
          r"decis[ãa]o|decision outcome", r"consequ[êe]ncias|consequences"]

def git_ok(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True)

datas, relacoes, info = [], {}, {}
for p in adrs:
    m = padrao.match(p.name)
    if not m:
        continue
    n = int(m.group(1))
    txt = p.read_text(encoding="utf-8")
    meta = txt.split("\n## ", 1)[0]
    st = re.search(r"\*\*Status:\*\*\s*(\w+)", meta)
    dt = re.search(r"\*\*Data:\*\*\s*(\d{4}-\d{2}-\d{2})\b", meta)
    if not st or st.group(1) not in STATUS:
        erros.append(f"{p.name}: status ausente ou fora da lista do curso")
    if not dt:
        erros.append(f"{p.name}: data AAAA-MM-DD ausente nos metadados")
        continue
    data = dt.group(1)
    datas.append((n, data))
    info[n] = {"status": st.group(1) if st else None, "nome": p.name}

    titulos = [l.lower() for l in txt.splitlines() if l.startswith("#")]
    for s in SECOES:
        if not any(re.search(s, t) for t in titulos):
            erros.append(f"{p.name}: seção ausente ({s})")
    if not any("positiv" in t or "good" in t for t in titulos) or not any("negativ" in t or "bad" in t for t in titulos):
        erros.append(f"{p.name}: consequências positivas e negativas precisam de subtítulos próprios")

    # relações declaradas nos metadados
    rels = []
    for linha in meta.splitlines():
        l = linha.strip().lstrip("-* ").strip()
        for r in RELS:
            if l.lower().startswith(r + " "):
                alvos = re.findall(r"\[ADR-(\d{3})\]\((ADR-\d{3}-[^)]+\.md)\)", l)
                if not alvos:
                    erros.append(f"{p.name}: relação '{r}' sem link para ADR")
                for num, arq in alvos:
                    if not (pasta / arq).exists():
                        erros.append(f"{p.name}: link quebrado {arq}")
                    rels.append((r, int(num)))
                break
    relacoes[n] = rels

    # hashes citados (7 a 40 hex entre crases)
    hashes = set(re.findall(r"`([0-9a-f]{7,40})`", txt))
    if not hashes:
        erros.append(f"{p.name}: nenhum hash de commit citado")
    datas_commits = set()
    for h in hashes:
        if git_ok("cat-file", "-e", h + "^{commit}").returncode != 0:
            erros.append(f"{p.name}: hash inexistente {h}")
        else:
            datas_commits.add(git_ok("show", "-s", "--format=%ad", "--date=short", h).stdout.strip())

    # caminhos citados entre crases
    caminhos = set()
    for tok in re.findall(r"`([^`\s]+)`", txt):
        if tok.startswith(("http", "/", "-", "$")) or "::" in tok or "(" in tok or "*" in tok:
            continue
        if "/" in tok or re.search(r"\.(php|md|ya?ml|json|sh|conf|ini|sql|example|lock|xml)$", tok):
            if re.fullmatch(r"[A-Za-z0-9_.\-/]+", tok) and not re.fullmatch(r"[0-9a-f]{7,40}", tok):
                caminhos.add(tok.rstrip("/"))
    if not caminhos:
        erros.append(f"{p.name}: nenhum caminho de arquivo citado")
    for c in sorted(caminhos):
        if not git_ok("log", "main", "--oneline", "-1", "--", c).stdout.strip():
            erros.append(f"{p.name}: caminho sem histórico na main: {c}")

    corpo = txt[len(meta):]
    if data not in datas_commits and data not in corpo:
        erros.append(f"{p.name}: data {data} não coincide com commit citado nem aparece em rastro citado")

# ordem por data
ordem = [d for _, d in sorted(datas)]
if ordem != sorted(ordem):
    erros.append(f"datas fora de ordem cronológica: {sorted(datas)}")

# reciprocidade e status Superseded
for n, rels in relacoes.items():
    for r, alvo in rels:
        if r in INVERSO and (INVERSO[r], n) not in relacoes.get(alvo, []):
            erros.append(f"ADR-{n:03d} '{r}' ADR-{alvo:03d}, mas a recíproca '{INVERSO[r]}' não está na ADR-{alvo:03d}")
        if r == "superseded by" and info[n]["status"] != "Superseded":
            erros.append(f"ADR-{n:03d} é superseded by ADR-{alvo:03d} mas o status não é Superseded")
    if info[n]["status"] == "Superseded" and not any(r == "superseded by" for r, _ in rels):
        erros.append(f"ADR-{n:03d} está Superseded sem 'superseded by'")

pares_meta = {frozenset((n, a)) for n, rels in relacoes.items() for _, a in rels}

# índice
indice = pasta / "README.md"
if not indice.exists():
    erros.append("docs/adrs/README.md ausente")
else:
    itxt = indice.read_text(encoding="utf-8")
    for n, i in info.items():
        if f"({i['nome']})" not in itxt:
            erros.append(f"índice não linka {i['nome']}")
    blocos = re.findall(r"```mermaid\n(.*?)```", itxt, re.S)
    pares_diag = set()
    for b in blocos:
        for a, c in re.findall(r"ADR(\d{3})\b[^\n]*?(?:-->|-\.->|==>|---)[^\n]*?ADR(\d{3})\b", b):
            pares_diag.add(frozenset((int(a), int(c))))
    if not blocos:
        erros.append("índice sem diagrama mermaid")
    for par in sorted(pares_meta - pares_diag, key=sorted):
        erros.append(f"relação nos metadados sem seta no diagrama: {sorted(par)}")
    for par in sorted(pares_diag - pares_meta, key=sorted):
        erros.append(f"seta no diagrama sem relação nos metadados: {sorted(par)}")
    print(f"{len(pares_meta)} pares de relação nos metadados, {len(pares_diag)} no diagrama")

for e in erros:
    print("ERRO", e)
if erros:
    sys.exit(1)
print("ok  ADRs, evidências, relações e índice")
PY

echo
echo "== C4"
JAR="${PLANTUML_JAR:-$HOME/.local/share/plantuml/plantuml.jar}"
if ls docs/c4/*.puml >/dev/null 2>&1; then
  for n in 1 2 3; do
    ls docs/c4/*c$n*.puml >/dev/null 2>&1 || { echo "ERRO falta o nível C$n"; falhas=$((falhas+1)); }
  done
  grep -L '!include <C4/' docs/c4/*.puml | sed 's/^/ERRO sem include da biblioteca C4: /'
  if [ -f "$JAR" ] && command -v java >/dev/null; then
    if java -jar "$JAR" -checkonly "docs/c4/*.puml"; then echo "ok  plantuml -checkonly"; else echo "ERRO plantuml -checkonly"; falhas=$((falhas+1)); fi
  else
    echo "AVISO java ou plantuml.jar indisponível"
  fi
else
  echo "AVISO docs/c4 ainda sem diagramas"
fi

echo
[ "$falhas" -eq 0 ] && echo "TUDO OK" || { echo "$falhas grupo(s) com falha"; exit 1; }
