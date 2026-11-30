#!/usr/bin/env bash
# Запускается у тебя локально: заменяет PIN на текущий коммит ноды.
set -euo pipefail
f=${1:-manifests/nodes-gen.txt}
tmp=$(mktemp)
while IFS= read -r line || [ -n "$line" ]; do
  if [[ -z "${line// }" || "$line" == \#* ]]; then echo "$line" >> "$tmp"; continue; fi
  IFS='|' read -r name url commit post <<<"$line"
  if [ "$commit" = "PIN" ]; then
    commit=$(git ls-remote "$url" HEAD | cut -f1)
    [ -n "$commit" ] || { echo "Не удалось получить коммит: $url" >&2; exit 1; }
  fi
  echo "$name|$url|$commit|${post:-}" >> "$tmp"
done < "$f"
mv "$tmp" "$f"
cat "$f"