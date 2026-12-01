#!/usr/bin/env bash
# Ставит кастомные ноды строго на закреплённых коммитах из манифеста.
set -euo pipefail
export GIT_TERMINAL_PROMPT=0
MANIFEST=$1
NODES=${NODES_DIR:-/opt/ComfyUI/custom_nodes}
CONSTRAINTS=${CONSTRAINTS_FILE:-/opt/constraints.txt}
PINS_OUT=${PINS_OUT:-/opt/PINS.txt}
export PY=${PY:-/opt/venv-comfy/bin/python}

# Impact Pack не должен качать модели при сборке
touch "$NODES/skip_download_model"
: > "$PINS_OUT"

while IFS= read -r line || [ -n "$line" ]; do
  [[ -z "${line// }" || "$line" == \#* ]] && continue
  IFS='|' read -r name url commit post <<<"$line"
  if ! [[ "$commit" =~ ^[0-9a-f]{40}$ ]]; then
    echo "ОШИБКА: нода $name не закреплена ($commit). Запусти scripts/resolve_pins.sh" >&2
    exit 1
  fi
  echo "=== $name @ $commit"
  d="$NODES/$name"
  mkdir -p "$d"
  (
    cd "$d"
    git init -q
    git remote add origin "$url"
    git fetch -q --depth 1 origin "$commit"
    git checkout -q FETCH_HEAD
    if [ -f .gitmodules ]; then
      echo "У ноды $name есть подмодули, пробую скачать (необязательно)"
      git submodule update --init --recursive --depth 1 \
        || echo "WARNING: подмодули $name не скачались, продолжаю без них"
    fi
    if [ -f requirements.txt ]; then
      "$PY" -m pip install -r requirements.txt -c "$CONSTRAINTS"
    fi
    if [ -n "${post:-}" ]; then eval "$post"; fi
  )
  echo "$name $commit" >> "$PINS_OUT"
done < "$MANIFEST"

# Не роняет сборку, но покажет конфликты зависимостей в логе
"$PY" -m pip check || echo "WARNING: pip check нашёл конфликты, проверь лог выше"

