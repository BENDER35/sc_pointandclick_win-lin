#!/usr/bin/env bash
# mirror.sh - Sincroniza una rama entre GitHub y GitLab sin bucles ni sobrescrituras.
#
# Uso:  GH_TOKEN=... GL_TOKEN=... mirror.sh <url-origen> <url-destino> [rama]
#
# Los tokens se pasan por cabeceras HTTP de git (nunca incrustados en la URL).
# Reglas:
#   - Si los SHA son iguales: no hace nada (evita el bucle de CI en ambos sentidos).
#   - Si el destino es antecesor del origen: avance rápido.
#   - Si han divergido: falla y pide resolución manual (nunca fuerza un push).
set -euo pipefail

usage() {
  echo "Uso: GH_TOKEN=... GL_TOKEN=... $0 <url-origen> <url-destino> [rama]" >&2
  exit 2
}

[[ $# -ge 2 ]] || usage
SOURCE_URL="$1"
TARGET_URL="$2"
BRANCH="${3:-main}"

command -v git >/dev/null 2>&1 || { echo "git no encontrado" >&2; exit 1; }

# Opciones de autenticación por host (vacías si no hay token para ese host).
AUTH=()
if [[ -n "${GH_TOKEN:-}" ]]; then
  # GitHub acepta PAT/OAuth como Basic con usuario 'x-access-token'.
  GH_BASIC="$(printf 'x-access-token:%s' "${GH_TOKEN}" | base64 | tr -d '\n')"
  AUTH+=(-c "http.https://github.com/.extraheader=Authorization: Basic ${GH_BASIC}")
fi
if [[ -n "${GL_TOKEN:-}" ]]; then
  # GitLab acepta tokens de proyecto/OAuth como Basic con usuario 'oauth2'.
  GL_BASIC="$(printf 'oauth2:%s' "${GL_TOKEN}" | base64 | tr -d '\n')"
  AUTH+=(-c "http.https://gitlab.com/.extraheader=Authorization: Basic ${GL_BASIC}")
fi

# Redacta cualquier credencial que pueda aparecer en un mensaje de git.
redact() {
  sed -E 's#(https?://)[^/@[:space:]]+:[^/@[:space:]]+@#\1***@#g; s#(gh[pousr]_[A-Za-z0-9]{8})[A-Za-z0-9]*#\1***#g'
}

TMP="$(mktemp -d "${TMPDIR:-/tmp}/pnc-mirror.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
REPO="$TMP/repo"
git init -q "$REPO"
git -C "$REPO" remote add source "$SOURCE_URL"
git -C "$REPO" remote add target "$TARGET_URL"

if ! git "${AUTH[@]}" -C "$REPO" fetch -q --no-tags source "+refs/heads/${BRANCH}:refs/remotes/source/${BRANCH}" 2>"$TMP/err"; then
  # GitLab CI puede hacer checkout en HEAD desacoplado (sin refs/heads/main local).
  if ! git "${AUTH[@]}" -C "$REPO" fetch -q --no-tags source "+HEAD:refs/remotes/source/${BRANCH}" 2>"$TMP/err2"; then
    redact < "$TMP/err" >&2
    redact < "$TMP/err2" >&2
    echo "No se pudo leer la rama '$BRANCH' del origen" >&2
    exit 1
  fi
fi

HAS_TARGET=0
if git "${AUTH[@]}" -C "$REPO" fetch -q --no-tags target "+refs/heads/${BRANCH}:refs/remotes/target/${BRANCH}" 2>"$TMP/err"; then
  if git -C "$REPO" rev-parse -q --verify "refs/remotes/target/${BRANCH}" >/dev/null; then
    HAS_TARGET=1
  fi
else
  # Repositorio destino vacío o rama aún no creada: es válido.
  if git "${AUTH[@]}" -C "$REPO" ls-remote --exit-code --heads target "$BRANCH" >/dev/null 2>&1; then
    redact < "$TMP/err" >&2
    echo "No se pudo leer la rama '$BRANCH' del destino" >&2
    exit 1
  fi
fi

SRC_SHA="$(git -C "$REPO" rev-parse "refs/remotes/source/${BRANCH}")"

if [[ $HAS_TARGET -eq 1 ]]; then
  TGT_SHA="$(git -C "$REPO" rev-parse "refs/remotes/target/${BRANCH}")"
  if [[ "$SRC_SHA" == "$TGT_SHA" ]]; then
    echo "Ya sincronizados en $BRANCH ($SRC_SHA): nada que hacer"
    exit 0
  fi
  if ! git -C "$REPO" merge-base --is-ancestor "$TGT_SHA" "$SRC_SHA"; then
    echo "DIVERGENCIA: las ramas '$BRANCH' han cambiado en ambos lados." >&2
    echo "  origen : $SRC_SHA" >&2
    echo "  destino: $TGT_SHA" >&2
    echo "Resuelve el conflicto manualmente; este script nunca fuerza un push." >&2
    exit 3
  fi
fi

if ! git "${AUTH[@]}" -C "$REPO" push -q target "${SRC_SHA}:refs/heads/${BRANCH}" 2>"$TMP/err"; then
  redact < "$TMP/err" >&2
  echo "No se pudo empujar a destino" >&2
  exit 1
fi
echo "Espejo actualizado: $BRANCH -> $SRC_SHA"
