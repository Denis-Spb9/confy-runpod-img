# ComfyUI RunPod Infrastructure

Репозиторий с Docker-образом для генерации изображений на платформе RunPod.
Включает в себя ComfyUI, модели (Juggernaut XL, Z-Image) и необходимые кастомные ноды.

## Структура репозитория

```text
confy-runpod-img/
├── .github/workflows/build-gen.yml
├── images/gen/Dockerfile
├── manifests/
│   ├── constraints.txt
│   ├── models.json
│   └── nodes-gen.txt
├── scripts/
│   ├── download_models.sh
│   ├── healthcheck.sh
│   ├── install_aitoolkit.sh
│   ├── install_nodes.sh
│   ├── resolve_pins.sh
│   └── start.sh
├── .dockerignore
└── .gitignore