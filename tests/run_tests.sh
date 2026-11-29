#!/usr/bin/env bash
# run_tests.sh - Pruebas locales de ambos instaladores contra un servidor HTTP local.
# No descarga nada de internet: usa un ZIP de prueba con SHA-256 conocido.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/pnc-tests.XXXXXX")"
FIX="$TMP/fixture"
LINUX_DIR="$TMP/linux-install"
WIN_DIR="$TMP/win-install"
FAILURES=0
SERVER_PID=""

cleanup() {
  [[ -n "$SERVER_PID" ]] && kill "$SERVER_PID" 2>/dev/null || true
  if [[ "${KEEP_TMP:-0}" == "1" ]]; then echo "TMP conservado: $TMP"; return 0; fi
  rm -rf "$TMP"
}
trap cleanup EXIT

pass() { printf '\033[1;32m  OK\033[0m  %s\n' "$*"; }
fail() { printf '\033[1;31m FAIL\033[0m  %s\n' "$*" >&2; FAILURES=$((FAILURES + 1)); }
check() {
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}
contains() {
  local file="$1" needle="$2"
  grep -qF -- "$needle" "$file"
}

echo "== 1. Análisis sintáctico =="
if bash -n "$ROOT/scripts/install_pointandclick.sh"; then pass "bash -n"; else fail "bash -n"; fi
if command -v shellcheck >/dev/null 2>&1; then
  if shellcheck -S warning "$ROOT/scripts/install_pointandclick.sh" "$ROOT/tools/mirror.sh" "$ROOT/tools/check_mirror.sh"; then
    pass "shellcheck"
  else
    fail "shellcheck"
  fi
else
  pass "shellcheck (no instalado, omitido)"
fi
if command -v pwsh >/dev/null 2>&1; then
  if pwsh -NoProfile -Command '$e=$null; [System.Management.Automation.Language.Parser]::ParseFile("'"$ROOT"'/scripts/install_pointandclick.ps1",[ref]$null,[ref]$e) > $null; if($e){$e | ForEach-Object { Write-Host $_.Message }; exit 1}' ; then
    pass "ParseFile PowerShell"
  else
    fail "ParseFile PowerShell"
  fi
else
  fail "pwsh no disponible (no se puede probar la versión Windows)"
fi

echo "== 2. Preparar fixture local =="
PORT="$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1]);s.close()')"
python3 - "$FIX" "$PORT" <<'PY'
import hashlib, pathlib, sys, zipfile
base = pathlib.Path(sys.argv[1]); port = sys.argv[2]
base.mkdir(parents=True, exist_ok=True)
good = base / 'game.zip'
with zipfile.ZipFile(good, 'w') as z:
    z.writestr('README.txt', 'juego de prueba\n')
    z.writestr('sub/data.dat', 'datos\0binarios')
sha = hashlib.sha256(good.read_bytes()).hexdigest()
(base / 'bad.zip').write_bytes(b'archivo corrupto a proposito')
h = '\t'.join
lines = [
    h(['id','name','engine','url','sha256','dir','profiles','size_mb','license']),
    h(['test-a','Prueba A','test',f'http://127.0.0.1:{port}/game.zip',sha,'Test-A','esencial,completo,todos','1','Test']),
    h(['test-b','Prueba B','test',f'http://127.0.0.1:{port}/game.zip',sha,'Test-B','completo,todos','1','Test']),
    h(['bad','Corrupto','test',f'http://127.0.0.1:{port}/bad.zip','0'*64,'Bad','todos','1','Test']),
]
(base / 'catalog.tsv').write_text('\n'.join(lines) + '\n', encoding='utf-8')
print(sha)
PY
python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$FIX" > "$FIX/server.log" 2>&1 &
SERVER_PID=$!
for _ in $(seq 1 30); do
  curl -fsS "http://127.0.0.1:$PORT/game.zip" -o /dev/null && break
  sleep 0.2
done
check "servidor HTTP local responde" curl -fsS "http://127.0.0.1:$PORT/game.zip" -o /dev/null

echo "== 3. Instalador Linux =="
LIN="$ROOT/scripts/install_pointandclick.sh"
XDG_DATA_HOME="$TMP/xdg" "$LIN" --dry-run --skip-engine --catalog "$FIX/catalog.tsv" \
  --games test-a,test-b --dir "$LINUX_DIR" > "$TMP/linux-dry.log" 2>&1
check "dry-run termina con éxito" test $? -eq 0
contains "$TMP/linux-dry.log" "[simulación]" && pass "dry-run imprime simulación" || fail "dry-run imprime simulación"
if [[ -e "$LINUX_DIR" ]]; then fail "dry-run no crea archivos"; else pass "dry-run no crea archivos"; fi

XDG_DATA_HOME="$TMP/xdg" "$LIN" --skip-engine --catalog "$FIX/catalog.tsv" \
  --games test-a,test-b --dir "$LINUX_DIR" > "$TMP/linux-install.log" 2>&1
check "instalación real termina con éxito" test $? -eq 0
check "SHA-256 verificado" contains "$TMP/linux-install.log" "SHA-256 verificado"
check "juego A extraído" test -f "$LINUX_DIR/Test-A/README.txt"
check "subdirectorio conservado" test -f "$LINUX_DIR/Test-A/sub/data.dat"
check "juego B extraído" test -f "$LINUX_DIR/Test-B/README.txt"
check "marcador .installed" test -f "$LINUX_DIR/Test-A/.installed"
check "manifiesto" test -f "$LINUX_DIR/installed.tsv"
check "lanzador .desktop" test -f "$TMP/xdg/applications/pointandclick-test-a.desktop"
check "lanzador sh" test -f "$LINUX_DIR/play-test-a.sh"
check "ZIP en caché" test -f "$LINUX_DIR/.cache/game.zip"

XDG_DATA_HOME="$TMP/xdg" "$LIN" --skip-engine --catalog "$FIX/catalog.tsv" \
  --games test-a,test-b --dir "$LINUX_DIR" > "$TMP/linux-again.log" 2>&1
check "repetición sin --force es exitosa" test $? -eq 0
contains "$TMP/linux-again.log" "Ya instalado" && pass "idempotencia detecta instalados" || fail "idempotencia detecta instalados"

if XDG_DATA_HOME="$TMP/xdg" "$LIN" --skip-engine --catalog "$FIX/catalog.tsv" \
    --games bad --dir "$LINUX_DIR" > "$TMP/linux-bad.log" 2>&1; then
  fail "hash incorrecto debe fallar"
else
  pass "hash incorrecto provoca error"
fi
contains "$TMP/linux-bad.log" "SHA-256 incorrecto" && pass "avisa del hash incorrecto" || fail "avisa del hash incorrecto"
if [[ -e "$LINUX_DIR/.cache/bad.zip" ]]; then fail "borra el ZIP corrupto"; else pass "borra el ZIP corrupto"; fi

echo "== 4. Instalador Windows (PowerShell en Linux) =="
PS="$ROOT/scripts/install_pointandclick.ps1"
if command -v pwsh >/dev/null 2>&1; then
  pwsh -NoProfile -File "$PS" -CatalogPath "$FIX/catalog.tsv" -InstallDir "$WIN_DIR" \
    -SkipEngine -Games test-a,test-b -DryRun > "$TMP/win-dry.log" 2>&1
  check "PowerShell -DryRun termina con éxito" test $? -eq 0
  contains "$TMP/win-dry.log" "[simulación]" && pass "PowerShell dry-run imprime simulación" || fail "PowerShell dry-run imprime simulación"
  if [[ -e "$WIN_DIR" ]]; then fail "PowerShell dry-run no crea archivos"; else pass "PowerShell dry-run no crea archivos"; fi

  pwsh -NoProfile -File "$PS" -CatalogPath "$FIX/catalog.tsv" -InstallDir "$WIN_DIR" \
    -SkipEngine -Games test-a,test-b > "$TMP/win-install.log" 2>&1
  check "instalación Windows termina con éxito" test $? -eq 0
  check "Windows: SHA-256 verificado" contains "$TMP/win-install.log" "SHA-256 verificado"
  check "Windows: juego A extraído" test -f "$WIN_DIR/Test-A/README.txt"
  check "Windows: subdirectorio conservado" test -f "$WIN_DIR/Test-A/sub/data.dat"
  check "Windows: juego B extraído" test -f "$WIN_DIR/Test-B/README.txt"
  check "Windows: marcador .installed" test -f "$WIN_DIR/Test-A/.installed"
  check "Windows: manifiesto" test -f "$WIN_DIR/installed.tsv"
  check "Windows: lanzador .cmd" test -f "$WIN_DIR/play-test-a.cmd"
  check "Windows: contenido del lanzador" contains "$WIN_DIR/play-test-a.cmd" "Test-A"

  pwsh -NoProfile -File "$PS" -CatalogPath "$FIX/catalog.tsv" -InstallDir "$WIN_DIR" \
    -SkipEngine -Games test-a,test-b > "$TMP/win-again.log" 2>&1
  contains "$TMP/win-again.log" "Ya instalado" && pass "Windows: idempotencia" || fail "Windows: idempotencia"

  if pwsh -NoProfile -File "$PS" -CatalogPath "$FIX/catalog.tsv" -InstallDir "$WIN_DIR" \
      -SkipEngine -Games bad > "$TMP/win-bad.log" 2>&1; then
    fail "Windows: hash incorrecto debe fallar"
  else
    pass "Windows: hash incorrecto provoca error"
  fi
  contains "$TMP/win-bad.log" "SHA-256 incorrecto" && pass "Windows: avisa del hash incorrecto" || fail "Windows: avisa del hash incorrecto"

  if pwsh -NoProfile -File "$PS" -CatalogPath "$FIX/catalog.tsv" -InstallDir "$WIN_DIR" \
      -SkipEngine -Lang fr -DryRun > "$TMP/win-lang.log" 2>&1; then
    fail "Windows: idioma inválido debe fallar"
  else
    pass "Windows: idioma inválido rechazado"
  fi

  pwsh -NoProfile -File "$PS" -CatalogPath "$FIX/catalog.tsv" -InstallDir "$WIN_DIR" \
    -SkipEngine -Games test-b -Force > "$TMP/win-force.log" 2>&1
  check "Windows: -Force reinstala" test $? -eq 0
  contains "$TMP/win-force.log" "test-b" && pass "Windows: filtro -Games funciona" || fail "Windows: filtro -Games funciona"
else
  fail "pwsh no disponible"
fi

echo "== 5. Catálogo =="
if awk -F '\t' 'NR==1 {next} NF!=9 {exit 1}' "$ROOT/catalog.tsv"; then pass "catalog.tsv tiene 9 columnas"; else fail "catalog.tsv tiene 9 columnas"; fi
if awk -F '\t' 'NR>1 && length($5)!=64 {exit 1}' "$ROOT/catalog.tsv"; then pass "todos los SHA-256 tienen 64 caracteres"; else fail "todos los SHA-256 tienen 64 caracteres"; fi
if awk -F '\t' 'NR>1 && $4 !~ /^https:\/\// {exit 1}' "$ROOT/catalog.tsv"; then pass "todas las URLs son HTTPS"; else fail "todas las URLs son HTTPS"; fi

echo "----------------------------------------------------------------"
if [[ $FAILURES -eq 0 ]]; then
  echo "TODAS LAS PRUEBAS PASARON"
  exit 0
fi
echo "$FAILURES PRUEBA(S) FALLIDA(S)"
exit 1
