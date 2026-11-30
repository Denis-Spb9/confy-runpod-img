#!/usr/bin/env bash
set -uo pipefail
VOL=/workspace
export HF_HOME="$VOL/.cache/huggingface"

echo "== Oneira gen image | ComfyUI $(cat /opt/COMFY_VERSION 2>/dev/null)"
echo "== Ноды:"; cat /opt/PINS.txt 2>/dev/null

/opt/scripts/healthcheck.sh || echo "!!! healthcheck не пройден, смотри вывод выше"

mkdir -p "$VOL"/{config/user,output/gen,input,datasets,logs,models}
for d in checkpoints loras vae upscale_models diffusion_models text_encoders clip \
         controlnet embeddings sams vae_approx ultralytics/bbox ultralytics/segm; do
  mkdir -p "$VOL/models/$d"
done

# Папка models живёт на сетевом томе
if [ ! -L /opt/ComfyUI/models ]; then
  cp -an /opt/ComfyUI/models/. "$VOL/models/" 2>/dev/null || true
  rm -rf /opt/ComfyUI/models
  ln -s "$VOL/models" /opt/ComfyUI/models
fi

if [ "${DOWNLOAD_MODELS:-0}" = "1" ]; then
  /opt/scripts/download_models.sh || echo "!!! загрузка моделей завершилась с ошибкой"
fi

# SSH по ключу из PUBLIC_KEY (стандарт RunPod)
if [ -n "${PUBLIC_KEY:-}" ]; then
  mkdir -p ~/.ssh && chmod 700 ~/.ssh
  echo "$PUBLIC_KEY" >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys
  service ssh start
fi

# Jupyter: пустой токен отключил бы защиту
if [ -z "${JUPYTER_TOKEN:-}" ]; then
  JUPYTER_TOKEN=$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')
  echo "Сгенерирован JUPYTER_TOKEN: $JUPYTER_TOKEN"
fi
nohup /opt/venv-tools/bin/jupyter lab --allow-root --ip=0.0.0.0 --port=8888 \
  --no-browser --ServerApp.token="$JUPYTER_TOKEN" --notebook-dir="$VOL" \
  > "$VOL/logs/jupyter.log" 2>&1 &

cd /opt/ComfyUI
# shellcheck disable=SC2086
exec /opt/venv-comfy/bin/python main.py --listen 0.0.0.0 --port 8188 \
  --user-directory "$VOL/config/user" \
  --output-directory "$VOL/output/gen" \
  --input-directory "$VOL/input" \
  ${COMFY_ARGS:-}