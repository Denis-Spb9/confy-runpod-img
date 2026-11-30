#!/usr/bin/env bash
set -u
echo "== GPU"
nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader || { echo "NO GPU"; exit 1; }
nvidia-smi | grep -o 'CUDA Version: [0-9.]*' || true
/opt/venv-comfy/bin/python - <<'PY'
import sys, torch
print("torch", torch.__version__, "| cuda", torch.version.cuda, "| available", torch.cuda.is_available())
sys.exit(0 if torch.cuda.is_available() else 1)
PY
rc=$?
echo "== Volume"
df -h /workspace | tail -1
mountpoint -q /workspace || echo "WARNING: /workspace не смонтирован как том, данные пропадут при остановке"
exit $rc