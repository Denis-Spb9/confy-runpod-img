#!/usr/bin/env bash
# Докачивает модели из манифеста на сетевую папку. Токены берёт из переменных окружения.
set -uo pipefail

MANIFEST=${1:-/opt/manifests/models.json}
ROOT=${MODELS_ROOT:-/workspace/models}
HF=${HF_BIN:-/opt/venv-tools/bin/hf}
TMPBASE=${DL_TMP:-/workspace}
fail=0

[ -n "${HF_TOKEN:-}" ] || echo "info: HF_TOKEN не задан (нужен только для закрытых моделей)"

sha_ok() { # файл, ожидаемый sha256
  [ "$2" = "null" ] && return 0
  echo "$2  $1" | sha256sum -c --quiet - 2>/dev/null
}

download_hf() { # repo, file, out
  local tmp; tmp=$(mktemp -d "$TMPBASE/dl.XXXXXX")
  if "$HF" download "$1" "$2" --local-dir "$tmp" && [ -f "$tmp/$2" ]; then
    mv "$tmp/$2" "$3"; rm -rf "$tmp"; return 0
  fi
  rm -rf "$tmp"; return 1
}

download_civitai() { # version_id, out
  [ -n "${CIVITAI_TOKEN:-}" ] || { echo "нужен CIVITAI_TOKEN" >&2; return 1; }
  curl -fL --retry 3 -H "Authorization: Bearer $CIVITAI_TOKEN" \
    "https://civitai.com/api/download/models/$1" -o "$2.part" && mv "$2.part" "$2"
}

while read -r m; do
  src=$(jq -r '.source // "hf"' <<<"$m")
  dest=$(jq -r .dest <<<"$m")
  sha=$(jq -r '.sha256 // "null"' <<<"$m")
  mkdir -p "$ROOT/$dest"

  if [ "$src" = "civitai" ]; then
    vid=$(jq -r .version_id <<<"$m"); name=$(jq -r .filename <<<"$m")
    out="$ROOT/$dest/$name"
  else
    repo=$(jq -r .repo <<<"$m"); file=$(jq -r .file <<<"$m")
    out="$ROOT/$dest/$(basename "$file")"
  fi

  if [ -f "$out" ] && sha_ok "$out" "$sha"; then
    echo "ok, уже есть: $out"; continue
  fi
  [ -f "$out" ] && { echo "хэш не совпал, качаю заново: $out"; rm -f "$out"; }

  echo "качаю: $out"
  if [ "$src" = "civitai" ]; then download_civitai "$vid" "$out"; else download_hf "$repo" "$file" "$out"; fi
  rc=$?
  if [ $rc -ne 0 ] || [ ! -f "$out" ]; then
    echo "ОШИБКА загрузки: $out" >&2; fail=1; continue
  fi
  if ! sha_ok "$out" "$sha"; then
    echo "ОШИБКА: sha256 не совпал, файл удалён: $out" >&2; rm -f "$out"; fail=1; continue
  fi
  if [ "$sha" = "null" ]; then
    echo "sha256 не задан. Впиши в models.json: $(sha256sum "$out" | cut -d' ' -f1)  ($out)"
  fi
done < <(jq -c '.models[] | select(.enabled == true)' "$MANIFEST")

[ $fail -eq 0 ] && echo "Все модели на месте." || echo "Есть ошибки, см. выше."
exit $fail