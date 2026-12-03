# syntax=docker/dockerfile:1.7
FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive
ARG COMFY_VERSION=v0.46.0
ARG TORCH_INDEX=https://download.pytorch.org/whl/cu130
ARG REPO_URL=https://github.com/OWNER/REPO
LABEL org.opencontainers.image.source="${REPO_URL}"

ENV PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

RUN apt-get update && apt-get install -y --no-install-recommends \
      python3.12 python3.12-venv git ca-certificates curl jq rsync aria2 \
      ffmpeg libgl1 libglib2.0-0 build-essential openssh-server tini \
      nano htop unzip tmux \
    && mkdir -p /run/sshd \
    && rm -rf /var/lib/apt/lists/*

COPY manifests/constraints.txt /opt/constraints.txt

# Тяжёлый слой с PyTorch: лимит GHCR 10 ГБ на слой, следи за размером в логе сборки
RUN python3.12 -m venv /opt/venv-comfy \
 && /opt/venv-comfy/bin/pip install --upgrade pip \
 && /opt/venv-comfy/bin/pip install \
      torch==2.13.0 torchvision==0.28.0 torchaudio==2.11.0 \
      --index-url ${TORCH_INDEX}

RUN git clone --depth 1 --branch ${COMFY_VERSION} \
      https://github.com/Comfy-Org/ComfyUI.git /opt/ComfyUI \
 && /opt/venv-comfy/bin/pip install -r /opt/ComfyUI/requirements.txt -c /opt/constraints.txt \
 && echo "${COMFY_VERSION}" > /opt/COMFY_VERSION

# Ноды: версии строго из манифеста
COPY manifests/nodes-gen.txt /opt/manifests/nodes-gen.txt
COPY scripts/install_nodes.sh /opt/scripts/install_nodes.sh
RUN chmod +x /opt/scripts/install_nodes.sh \
 && /opt/scripts/install_nodes.sh /opt/manifests/nodes-gen.txt

# Инструменты в отдельном окружении, чтобы не мешать ComfyUI
RUN python3.12 -m venv /opt/venv-tools \
 && /opt/venv-tools/bin/pip install --upgrade pip \
 && /opt/venv-tools/bin/pip install jupyterlab "huggingface_hub[cli]"

# Версии внутри образа (для журнала)
RUN /opt/venv-comfy/bin/pip freeze > /opt/freeze-comfy.txt \
 && /opt/venv-tools/bin/pip freeze > /opt/freeze-tools.txt

# Проверка, что ComfyUI стартует и ноды грузятся (без GPU).
# Флаг --quick-test-for-ci не проверялся на v0.46.0: если сборка падает именно здесь, смотри лог.
RUN cd /opt/ComfyUI && /opt/venv-comfy/bin/python main.py --cpu --quick-test-for-ci

COPY manifests/models.json /opt/manifests/models.json
COPY scripts/ /opt/scripts/

RUN set -eux; \
    find /opt/scripts -type f -name '*.sh' -exec sed -i 's/\r$//' {} +; \
    find /opt/scripts -type f -name '*.sh' -exec sed -i '1s/^\xEF\xBB\xBF//' {} +; \
    chmod 755 /opt/scripts/*.sh; \
    ls -la /opt/scripts; \
    head -1 /opt/scripts/start.sh | cat -A; \
    test -f /opt/scripts/start.sh || { echo "FATAL: нет /opt/scripts/start.sh"; exit 1; }

RUN date -u +%FT%TZ > /opt/BUILD_STAMP

EXPOSE 8188 8888 22
CMD ["/bin/bash", "/opt/scripts/start.sh"]
