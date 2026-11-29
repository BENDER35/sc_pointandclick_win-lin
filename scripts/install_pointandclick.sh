#!/usr/bin/env bash
# install_pointandclick.sh - Instalador de juegos point-and-click gratuitos para Linux
# Fuentes: servidor oficial de ScummVM (https://www.scummvm.org/games/)
# Uso: ./install_pointandclick.sh --help
set -euo pipefail

VERSION="1.0.0"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CATALOG="$SCRIPT_DIR/../catalog.tsv"
STORES="$SCRIPT_DIR/../stores.tsv"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/pointandclick"
APPS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
PROFILE="esencial"
LANG_CODE="${LANG%%_*}"
LANG_CODE="${LANG_CODE:-es}"
DRY_RUN=0
WITH_STORES=0
NO_LAUNCHERS=0
FORCE=0
SKIP_ENGINE=0
SKIP_HASH=0
ASSUME_YES=0
declare -a WANTED_IDS=()

usage() {
  cat <<EOF
Instalador de juegos point-and-click gratuitos v$VERSION (Linux)

Uso:
  $(basename "$0") [opciones]

Opciones:
  -n, --dry-run          Mostrar qué se haría sin descargar ni instalar nada
  -d, --dir DIR          Directorio de instalación (por defecto: $INSTALL_DIR)
      --profile NAME     esencial | completo | todos (por defecto: esencial)
      --games IDS        Lista separada por comas: sky,queen,griffon
      --catalog FILE     Usar otro catálogo TSV (útil para pruebas)
      --lang es|en       Idioma de los lanzadores (por defecto: $LANG_CODE)
      --stores           Abrir tiendas con juegos recomendados de pago
      --no-launchers     No crear lanzadores (.desktop y play-*.sh)
  -f, --force            Reinstalar juegos ya instalados
      --skip-engine      No instalar/comprobar ScummVM
      --skip-hash        No verificar SHA-256 (NO recomendado)
  -y, --yes              Aceptar preguntas automáticamente
  -h, --help             Ver esta ayuda

Ejemplos:
  $(basename "$0") --dry-run
  $(basename "$0") --profile completo
  $(basename "$0") --games sky,queen --dir ~/Juegos/pointandclick
EOF
}

log()  { printf '\033[1;36m[*]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

parse_args() {
  if [[ $ASSUME_YES -eq 1 ]]; then
    export DEBIAN_FRONTEND=noninteractive
  fi
  while (($#)); do
    case "$1" in
      -n|--dry-run) DRY_RUN=1 ;;
      -d|--dir) [[ $# -ge 2 ]] || die "Falta valor para $1"; INSTALL_DIR="$2"; shift ;;
      --profile) [[ $# -ge 2 ]] || die "Falta valor para $1"; PROFILE="$2"; shift ;;
      --games) [[ $# -ge 2 ]] || die "Falta valor para $1"; IFS=',' read -ra WANTED_IDS <<< "$2"; shift ;;
      --catalog) [[ $# -ge 2 ]] || die "Falta valor para $1"; CATALOG="$2"; shift ;;
      --lang) [[ $# -ge 2 ]] || die "Falta valor para $1"; LANG_CODE="$2"; shift ;;
      --stores) WITH_STORES=1 ;;
      --no-launchers) NO_LAUNCHERS=1 ;;
      -f|--force) FORCE=1 ;;
      --skip-engine) SKIP_ENGINE=1 ;;
      --skip-hash) SKIP_HASH=1 ;;
      -y|--yes) ASSUME_YES=1 ;;
      -h|--help) usage; exit 0 ;;
      *) die "Opción desconocida: $1 (usa --help)" ;;
    esac
    shift
  done
  case "$PROFILE" in
    esencial|completo|todos) ;;
    *) die "Perfil desconocido: $PROFILE (usa esencial, completo o todos)" ;;
  esac
  [[ "$LANG_CODE" == "es" || "$LANG_CODE" == "en" ]] || die "Idioma no soportado: $LANG_CODE (usa es o en)"
}

check_deps() {
  local missing=()
  have curl || have wget || missing+=("curl o wget")
  have unzip || missing+=("unzip")
  if [[ $SKIP_HASH -eq 0 ]]; then
    have sha256sum || have shasum || missing+=("sha256sum o shasum")
  fi
  if ((${#missing[@]})); then
    die "Faltan herramientas: ${missing[*]}. Instálalas con tu gestor de paquetes."
  fi
}

run_root() {
  if [[ $EUID -eq 0 ]]; then
    "$@"
  elif have sudo; then
    sudo "$@"
  else
    die "Se necesitan permisos de root para: $*. Instala sudo o ejecuta como root."
  fi
}

install_engine() {
  if [[ $SKIP_ENGINE -eq 1 ]]; then
    log "Omitiendo la comprobación de ScummVM (--skip-engine)"
    return 0
  fi
  if have scummvm; then
    ok "ScummVM ya está instalado: $(command -v scummvm)"
    return 0
  fi
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[simulación] Instalar ScummVM con el gestor de paquetes disponible"
    return 0
  fi
  log "ScummVM no encontrado; instalando el motor..."
  if have apt-get; then
    run_root apt-get update -qq && run_root apt-get install -y scummvm
  elif have dnf; then
    run_root dnf install -y scummvm
  elif have pacman; then
    run_root pacman -S --noconfirm scummvm
  elif have zypper; then
    run_root zypper install -y scummvm
  elif have flatpak; then
    flatpak install -y flathub org.scummvm.ScummVM
  elif have snap; then
    run_root snap install scummvm
  else
    die "No se encontró un gestor de paquetes. Instala ScummVM manualmente: https://www.scummvm.org/downloads/"
  fi
  have scummvm || die "La instalación terminó pero 'scummvm' no está en el PATH."
  ok "ScummVM instalado"
}

sha_of() {
  local file="$1" sum=""
  if have sha256sum; then
    sum="$(sha256sum "$file")"
  else
    sum="$(shasum -a 256 "$file")"
  fi
  printf '%s' "${sum%% *}" | tr 'A-Z' 'a-z'
}

verify_file() {
  local file="$1" expected="$2" actual
  [[ -s "$file" ]] || return 1
  if [[ $SKIP_HASH -eq 1 ]]; then
    warn "Verificación SHA-256 omitida para $(basename "$file")"
    return 0
  fi
  actual="$(sha_of "$file")"
  if [[ "$actual" != "$expected" ]]; then
    warn "SHA-256 incorrecto en $(basename "$file"): esperado $expected, obtenido $actual"
    return 1
  fi
  ok "SHA-256 verificado: $(basename "$file")"
}

download_file() {
  local url="$1" out="$2" expected="$3" base
  base="$(basename -- "$out")"
  if [[ -s "$out" ]] && verify_file "$out" "$expected"; then
    log "Usando descarga en caché: $base"
    return 0
  fi
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[simulación] Descargar $url -> $out"
    return 0
  fi
  mkdir -p "$(dirname -- "$out")"
  log "Descargando $base ..."
  if have curl; then
    curl -fL --retry 3 --retry-delay 2 --connect-timeout 20 --silent --show-error -o "$out" "$url" \
      || die "No se pudo descargar $url"
  else
    wget -q -O "$out" "$url" || die "No se pudo descargar $url"
  fi
  verify_file "$out" "$expected" || {
    rm -f "$out"
    die "El archivo $base no pasó la verificación; se ha borrado. Vuelve a intentarlo."
  }
}

extract_game() {
  local zip="$1" dest="$2" stage entry
  local -a top=()
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[simulación] Extraer $(basename "$zip") en $dest"
    return 0
  fi
  stage="$(mktemp -d "${TMPDIR:-/tmp}/pnc-stage.XXXXXX")"
  unzip -q -o "$zip" -d "$stage" || { rm -rf "$stage"; die "No se pudo extraer $zip"; }
  while IFS= read -r entry; do top+=("$entry"); done < <(ls -A "$stage")
  mkdir -p "$dest"
  if ((${#top[@]} == 1)) && [[ -d "$stage/${top[0]}" ]]; then
    cp -a "$stage/${top[0]}/." "$dest/"
  else
    cp -a "$stage/." "$dest/"
  fi
  rm -rf "$stage"
  ok "Extraído en $dest"
}

make_launcher() {
  local id="$1" name="$2" dir="$3"
  local engine_bin app_file play_file
  engine_bin="$(command -v scummvm 2>/dev/null || printf 'scummvm')"
  [[ $NO_LAUNCHERS -eq 1 ]] && return 0
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[simulación] Crear lanzador para $name"
    return 0
  fi
  mkdir -p "$APPS_DIR"
  app_file="$APPS_DIR/pointandclick-$id.desktop"
  cat > "$app_file" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=$name
Comment=Juego point-and-click ejecutado con ScummVM
Exec="$engine_bin" --lang=$LANG_CODE "$dir"
Icon=applications-games
Terminal=false
Categories=Game;AdventureGame;
EOF
  chmod +x "$app_file"
  play_file="$INSTALL_DIR/play-$id.sh"
  cat > "$play_file" <<EOF
#!/usr/bin/env bash
exec "$engine_bin" --lang=$LANG_CODE "$dir" "\$@"
EOF
  chmod +x "$play_file"
  ok "Lanzador creado: $app_file"
}

wants() {
  local id="$1" profiles="$2" wanted
  if ((${#WANTED_IDS[@]})); then
    for wanted in "${WANTED_IDS[@]}"; do
      [[ "$wanted" == "$id" ]] && return 0
    done
    return 1
  fi
  [[ "$PROFILE" == "todos" ]] && return 0
  IFS=',' read -ra wanted <<< "$profiles"
  for w in "${wanted[@]}"; do
    [[ "$w" == "$PROFILE" ]] && return 0
  done
  return 1
}

manifest=""
installed=0
skipped=0

install_from_catalog() {
  local id name _engine url sha dir profiles size _license target zip
  [[ -f "$CATALOG" ]] || die "No se encontró el catálogo: $CATALOG"
  while IFS=$'\t' read -r id name _engine url sha dir profiles size _license || [[ -n "${id:-}" ]]; do
    [[ "$id" == "id" || -z "$id" ]] && continue
    wants "$id" "$profiles" || continue
    target="$INSTALL_DIR/$dir"
    zip="$CACHE_DIR/$(basename -- "$url")"
    log "Juego: $name ($id, ~${size} MiB)"
    if [[ -f "$target/.installed" && $FORCE -eq 0 && $DRY_RUN -eq 0 ]]; then
      ok "Ya instalado (usa --force para reinstalar): $target"
      skipped=$((skipped + 1))
      continue
    fi
    download_file "$url" "$zip" "$sha"
    extract_game "$zip" "$target"
    if [[ $DRY_RUN -eq 0 ]]; then
      printf '%s\t%s\n' "$id" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$target/.installed"
      printf '%s\t%s\t%s\n' "$id" "$name" "$dir" >> "$manifest"
    fi
    make_launcher "$id" "$name" "$target"
    installed=$((installed + 1))
  done < "$CATALOG"
  if [[ $installed -eq 0 && $skipped -eq 0 ]]; then
    warn "Ningún juego coincide con los filtros. Revisa --profile y --games."
  fi
}

open_stores() {
  [[ -f "$STORES" ]] || { warn "No se encontró $STORES"; return 0; }
  log "Tiendas recomendadas (compra opcional):"
  local name url _note
  while IFS=$'\t' read -r name url _note || [[ -n "${name:-}" ]]; do
    [[ "$name" == "name" || -z "$name" ]] && continue
    printf '   - %-52s %s\n' "$name" "$url"
    if [[ $DRY_RUN -eq 0 ]] && have xdg-open; then
      xdg-open "$url" >/dev/null 2>&1 || true
    fi
  done < "$STORES"
}

main() {
  parse_args "$@"
  check_deps
  echo "================================================================"
  echo " Instalador point-and-click v$VERSION (Linux)"
  echo " Perfil: $PROFILE | Destino: $INSTALL_DIR | Simulación: $DRY_RUN"
  echo "================================================================"
  install_engine
  CACHE_DIR="$INSTALL_DIR/.cache"
  manifest="$INSTALL_DIR/installed.tsv"
  if [[ $DRY_RUN -eq 0 ]]; then
    mkdir -p "$CACHE_DIR" "$INSTALL_DIR"
    : > "$manifest"
  fi
  install_from_catalog
  [[ $WITH_STORES -eq 1 ]] && open_stores
  echo "----------------------------------------------------------------"
  ok "Proceso terminado: $installed instalados, $skipped ya estaban instalados"
  if [[ $DRY_RUN -eq 0 && $NO_LAUNCHERS -eq 0 ]]; then
    log "Abre el menú de aplicaciones y busca 'pointandclick', o ejecuta $INSTALL_DIR/play-*.sh"
  fi
  log "Para jugar: scummvm <directorio del juego>  (o los lanzadores creados)"
}

main "$@"
