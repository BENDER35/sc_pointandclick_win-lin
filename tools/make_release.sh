#!/usr/bin/env bash
# make_release.sh [VERSION] - Genera los dos ZIP de release en dist/.
#   sc_pointandclick_win-lin-<VERSION>-source.zip   (repositorio completo)
#   sc_pointandclick_win-lin-<VERSION>-windows.zip  (paquete Windows listo para descomprimir)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
VERSION="${1:-$(git describe --tags --abbrev=0 2>/dev/null || echo dev)}"
OUT="$ROOT/dist"
mkdir -p "$OUT"

python3 - "$VERSION" "$OUT" <<'PY'
import pathlib, sys, zipfile
version, out = sys.argv[1], pathlib.Path(sys.argv[2])
root = pathlib.Path.cwd()

def add(zf, path, arcname):
    zf.write(path, arcname)

source_files = [line.strip() for line in __import__('subprocess').check_output(
    ['git', 'ls-files'], text=True).splitlines() if line.strip()]
source_zip = out / f'sc_pointandclick_win-lin-{version}-source.zip'
with zipfile.ZipFile(source_zip, 'w', zipfile.ZIP_DEFLATED) as zf:
    for rel in source_files:
        p = root / rel
        if p.is_file():
            add(zf, p, f'sc_pointandclick_win-lin-{version}/{rel}')
print(source_zip.name)

windows = [
    'README.md', 'LICENSE', 'catalog.tsv', 'stores.tsv',
    'docs/GUIA.es.md', 'docs/GUIDE.en.md', 'docs/GUIA.ast.md',
    'scripts/install_pointandclick.ps1', 'scripts/install_pointandclick.cmd',
]
windows_zip = out / f'sc_pointandclick_win-lin-{version}-windows.zip'
with zipfile.ZipFile(windows_zip, 'w', zipfile.ZIP_DEFLATED) as zf:
    for rel in windows:
        p = root / rel
        if not p.is_file():
            raise SystemExit(f'Falta el archivo del paquete Windows: {rel}')
        add(zf, p, rel)
    zf.writestr('EMPEZAR_AQUI.txt',
        '1) Descomprime este ZIP en una carpeta.\n'
        '2) Doble clic en scripts\\install_pointandclick.cmd para instalar.\n'
        '3) Para probar sin instalar: install_pointandclick.cmd -DryRun\n'
        'Guías: docs\\GUIA.es.md (español), docs\\GUIDE.en.md (inglés), docs\\GUIA.ast.md (asturiano).\n')
print(windows_zip.name)
PY

echo "ZIPs generados en $OUT"
