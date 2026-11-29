#!/usr/bin/env bash
# check_mirror.sh - Compara el HEAD de 'main' en GitHub y GitLab.
# Uso: GH_TOKEN=... GL_TOKEN=... ./tools/check_mirror.sh [rama]
set -euo pipefail

BRANCH="${1:-main}"
GH_REPO="${GH_REPO:-BENDER35/sc_pointandclick_win-lin}"
GL_PROJECT="${GL_PROJECT:-BENDER_5000/sc_pointandclick_win-lin}"

[[ -n "${GH_TOKEN:-}" ]] || { echo "Falta GH_TOKEN" >&2; exit 2; }
[[ -n "${GL_TOKEN:-}" ]] || { echo "Falta GL_TOKEN" >&2; exit 2; }

GH_BASIC="$(printf 'x-access-token:%s' "${GH_TOKEN}" | base64 | tr -d '\n')"
gh_sha="$(git -c "http.https://github.com/.extraheader=Authorization: Basic ${GH_BASIC}" \
  ls-remote "https://github.com/${GH_REPO}.git" "refs/heads/${BRANCH}" | awk '{print $1}')"
GL_BASIC="$(printf 'oauth2:%s' "${GL_TOKEN}" | base64 | tr -d '\n')"
gl_sha="$(git -c "http.https://gitlab.com/.extraheader=Authorization: Basic ${GL_BASIC}" \
  ls-remote "https://gitlab.com/${GL_PROJECT}.git" "refs/heads/${BRANCH}" | awk '{print $1}')"

echo "GitHub  $GH_REPO  $BRANCH  ${gh_sha:-(sin rama)}"
echo "GitLab  $GL_PROJECT  $BRANCH  ${gl_sha:-(sin rama)}"

if [[ -z "$gh_sha" || -z "$gl_sha" ]]; then
  echo "FALLO: falta la rama en alguno de los dos remotos" >&2
  exit 1
fi
if [[ "$gh_sha" != "$gl_sha" ]]; then
  echo "FALLO: los SHA no coinciden" >&2
  exit 1
fi
echo "OK: el espejo está sincronizado"
