#!/usr/bin/env bash
# ОПЦИЯ, не проверено. Ставит AI Toolkit на сетевую папку (отдельное окружение).
# Менеджер AI Toolkit обновляет себя при каждом запуске, так что версия не закреплена.
# Записывай коммит после установки в журнал: git -C /workspace/ai-toolkit rev-parse HEAD
set -euo pipefail
DIR=/workspace/ai-toolkit
[ -d "$DIR/.git" ] || git clone https://github.com/ostris/ai-toolkit.git "$DIR"
cd "$DIR"
[ -z "${AITK_COMMIT:-}" ] || git checkout "$AITK_COMMIT"
python3.12 -m manager install
echo "Запуск: cd $DIR && nohup python3.12 -m manager launch > /workspace/logs/aitoolkit.log 2>&1 &"
echo "Интерфейс по умолчанию на порту 8675. Слушает ли он внешний адрес (нужно для прокси RunPod), проверь."