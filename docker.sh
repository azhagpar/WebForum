#!/bin/bash

# Скрипт «одной кнопки»: пересобрать образ форума и тут же запустить контейнер.
# Использование: просто выполните ./docker.sh (без аргументов).

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
IMAGE_NAME="${FORUM_IMAGE:-forum}"
IMAGE_TAG="${FORUM_TAG:-latest}"
CONTAINER_NAME="${FORUM_CONTAINER:-forum-container}"
PORT="${FORUM_PORT:-8080}"
DATA_DIR="${ROOT_DIR}/data"
HOST_DB="${ROOT_DIR}/forum.db"
VOLUME_DB="${DATA_DIR}/forum.db"

log() {
  printf "\n[%s] %s\n" "$(date '+%H:%M:%S')" "$1"
}

if ! command -v docker >/dev/null 2>&1; then
  echo "❌ Docker не найден. Установите Docker и повторите попытку." >&2
  exit 1
fi

log "Собираю образ ${IMAGE_NAME}:${IMAGE_TAG}..."
docker build -t "${IMAGE_NAME}:${IMAGE_TAG}" "${ROOT_DIR}"
log "Образ собран."

mkdir -p "${DATA_DIR}"
if [[ -f "${HOST_DB}" && ! -f "${VOLUME_DB}" ]]; then
  log "Копирую forum.db в data/ для сохранения данных..."
  cp "${HOST_DB}" "${VOLUME_DB}"
fi

if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
  if docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    log "Останавливаю старый контейнер..."
    docker stop "${CONTAINER_NAME}" >/dev/null
  fi
  log "Удаляю старый контейнер..."
  docker rm "${CONTAINER_NAME}" >/dev/null
fi

log "Запускаю новый контейнер ${CONTAINER_NAME}..."
docker run -d \
  --name "${CONTAINER_NAME}" \
  -p "${PORT}:8080" \
  -v "${DATA_DIR}:/app/data" \
  "${IMAGE_NAME}:${IMAGE_TAG}" >/dev/null

log "Готово! Форум запущен: http://localhost:${PORT}"
echo "Следующие команды могут пригодиться:"
echo "  docker logs -f ${CONTAINER_NAME}"
echo "  docker stop ${CONTAINER_NAME}"
