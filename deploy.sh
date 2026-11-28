#!/usr/bin/env bash
# ==============================================================================
# Скрипт сборки и публикации multi-arch Docker-образов в Docker Hub
# Проект: Kitchen (https://github.com/10almazoff10/kitchen)
#
# Использование:
#   ./deploy.sh --version=2.7.0
#   ./deploy.sh -v 2.7.0
#   ./deploy.sh 2.7.0
#
# Опции:
#   --version=X.Y.Z, -v X.Y.Z    Версия релиза (обязательный параметр)
#   --no-bump                    Не обновлять версию в файлах проекта
#   --git, -g                    Выполнить git add, commit, tag и push
#   --backend-only               Собрать и запушить только backend
#   --frontend-only              Собрать и запушить только frontend
#   --no-push                    Только собрать (без отправки в Docker Hub)
#   --platforms=...              Целевые платформы (по умолчанию: linux/amd64,linux/arm64)
#   --registry=...               Docker Hub репозиторий (по умолчанию: golovoshot/kitchen)
#   --help, -h                   Показать эту справку
# ==============================================================================

set -euo pipefail

# Цвета для вывода в консоль
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Параметры по умолчанию
VERSION=""
BUMP_FILES=true
DO_GIT=false
BUILD_BACKEND=true
BUILD_FRONTEND=true
DO_PUSH=true
DRY_RUN=false
PLATFORMS="linux/amd64,linux/arm64"
REGISTRY="golovoshot/kitchen"
BUILDER_NAME="kitchen-builder"

# Переход в корневую директорию проекта (где находится скрипт)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

print_usage() {
  echo -e "${BOLD}Использование:${NC}"
  echo "  $0 --version=X.Y.Z [опции]"
  echo "  $0 -v X.Y.Z [опции]"
  echo "  $0 X.Y.Z [опции]"
  echo ""
  echo -e "${BOLD}Опции:${NC}"
  echo "  -v, --version=VER   Версия для релиза (например, 2.7.0)"
  echo "      --no-bump       Не обновлять версию в файлах проекта (package.json, application.properties и др.)"
  echo "  -g, --git           Создать git коммит, тег и отправить в origin"
  echo "      --backend-only  Собрать и опубликовать только backend"
  echo "      --frontend-only Собрать и опубликовать только frontend"
  echo "      --no-push       Не пушить в Docker Hub (только сборка)"
  echo "      --dry-run       Показать планируемые действия и команды без выполнения"
  echo "      --platforms=... Платформы для buildx (по умолчанию: linux/amd64,linux/arm64)"
  echo "      --registry=...  Имя репозитория Docker Hub (по умолчанию: golovoshot/kitchen)"
  echo "  -h, --help          Показать эту справку"
  echo ""
  echo -e "${BOLD}Примеры:${NC}"
  echo "  $0 --version=2.7.0"
  echo "  $0 --version=2.7.0 --git"
  echo "  $0 2.7.0 --frontend-only"
}

# Кросс-платформенная замена строки в файле (macOS BSD sed vs Linux GNU sed)
sed_replace() {
  local expr="$1"
  local target_file="$2"
  if [[ "$OSTYPE" == "darwin"* ]]; then
    sed -i '' -e "$expr" "$target_file"
  else
    sed -i -e "$expr" "$target_file"
  fi
}

# Парсинг аргументов командной строки
while [[ $# -gt 0 ]]; do
  case "$1" in
    --version=*)
      VERSION="${1#*=}"
      shift
      ;;
    -v|--version)
      VERSION="$2"
      shift 2
      ;;
    --no-bump)
      BUMP_FILES=false
      shift
      ;;
    -g|--git)
      DO_GIT=true
      shift
      ;;
    --backend-only)
      BUILD_FRONTEND=false
      shift
      ;;
    --frontend-only)
      BUILD_BACKEND=false
      shift
      ;;
    --no-push)
      DO_PUSH=false
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --platforms=*)
      PLATFORMS="${1#*=}"
      shift
      ;;
    --registry=*)
      REGISTRY="${1#*=}"
      shift
      ;;
    -h|--help)
      print_usage
      exit 0
      ;;
    *)
      # Если аргумент не с флагом, но похож на версию (например, 2.7.0)
      if [[ -z "$VERSION" && "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+ ]]; then
        VERSION="$1"
        shift
      else
        echo -e "${RED}Неизвестный параметр:${NC} $1" >&2
        print_usage
        exit 1
      fi
      ;;
  esac
done

# Проверка указания версии
if [[ -z "$VERSION" ]]; then
  echo -e "${RED}Ошибка: не указана версия релиза!${NC}" >&2
  echo ""
  print_usage
  exit 1
fi

echo -e "${CYAN}${BOLD}======================================================${NC}"
echo -e "${CYAN}${BOLD}       Kitchen Docker Deployment Script              ${NC}"
echo -e "${CYAN}${BOLD}======================================================${NC}"
echo -e "${BOLD}Версия:${NC}       ${GREEN}${VERSION}${NC}"
echo -e "${BOLD}Репозиторий:${NC}   ${BLUE}${REGISTRY}${NC}"
echo -e "${BOLD}Платформы:${NC}     ${PLATFORMS}"
echo -e "${BOLD}Действия:${NC}      Frontend: $BUILD_FRONTEND | Backend: $BUILD_BACKEND | Push: $DO_PUSH | Bump: $BUMP_FILES | Git: $DO_GIT | Dry-run: $DRY_RUN"
echo ""

if [[ "$DRY_RUN" == true ]]; then
  echo -e "${YELLOW}${BOLD}[DRY-RUN] Режим имитации. Никакие файлы не будут изменены и сборка не запустится.${NC}"
  echo ""
  if [[ "$BUMP_FILES" == true ]]; then
    echo -e "${BLUE}Будет обновлена версия до ${VERSION} в:${NC}"
    echo "  - frontend/package.json"
    echo "  - src/main/resources/application.properties"
    echo "  - src/test/resources/application.properties"
    echo "  - docker-compose.yml"
    echo "  - README.md"
    echo ""
  fi
  local_push_arg=""
  [[ "$DO_PUSH" == true ]] && local_push_arg="--push"
  if [[ "$BUILD_FRONTEND" == true ]]; then
    echo -e "${BLUE}Команда сборки Frontend:${NC}"
    echo "  docker buildx build --platform $PLATFORMS -t ${REGISTRY}:frontend-${VERSION} -t ${REGISTRY}:frontend-latest $local_push_arg ./frontend"
    echo ""
  fi
  if [[ "$BUILD_BACKEND" == true ]]; then
    echo -e "${BLUE}Команда сборки Backend:${NC}"
    echo "  docker buildx build --platform $PLATFORMS -t ${REGISTRY}:backend-${VERSION} -t ${REGISTRY}:backend-latest $local_push_arg ."
    echo ""
  fi
  if [[ "$DO_GIT" == true ]]; then
    echo -e "${BLUE}Git команды:${NC}"
    echo "  git add ."
    echo "  git commit -m \"v${VERSION} - Release version ${VERSION}\""
    echo "  git tag -f \"v${VERSION}\""
    CUR_BR=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "main")
    echo "  git push origin $CUR_BR"
    echo "  git push origin \"v${VERSION}\""
    echo ""
  fi
  echo -e "${GREEN}✓ [DRY-RUN] Проверка параметров успешно завершена.${NC}"
  exit 0
fi

# 1. Проверка и запуск Docker daemon
echo -e "${BLUE}==> Проверка Docker daemon...${NC}"
if ! docker info >/dev/null 2>&1; then
  echo -e "${YELLOW}Docker daemon не отвечает. Попытка запуска Docker Desktop...${NC}"
  if [[ "$OSTYPE" == "darwin"* ]]; then
    open -a Docker >/dev/null 2>&1 || true
  fi

  for i in {1..30}; do
    if docker info >/dev/null 2>&1; then
      echo -e "${GREEN}✓ Docker daemon успешно запущен!${NC}"
      break
    fi
    echo -n "."
    sleep 2
  done
  echo ""
fi

if ! docker info >/dev/null 2>&1; then
  echo -e "${RED}❌ Ошибка: Docker daemon недоступен. Запустите Docker и повторите попытку.${NC}" >&2
  exit 1
fi

# 2. Проверка и настройка Docker Buildx builder
echo -e "${BLUE}==> Настройка Docker Buildx...${NC}"
if ! docker buildx inspect "$BUILDER_NAME" >/dev/null 2>&1; then
  echo -e "${YELLOW}Создание нового buildx builder '$BUILDER_NAME'...${NC}"
  docker buildx create --name "$BUILDER_NAME" --driver docker-container --bootstrap --use
else
  docker buildx use "$BUILDER_NAME"
  docker buildx inspect --bootstrap >/dev/null 2>&1 || true
fi
echo -e "${GREEN}✓ Buildx builder '$BUILDER_NAME' готов.${NC}"

# 3. Обновление версии в конфигурационных файлах проекта
if [[ "$BUMP_FILES" == true ]]; then
  echo -e "${BLUE}==> Обновление версии до ${VERSION} в файлах проекта...${NC}"

  # frontend/package.json
  if [[ -f "frontend/package.json" ]]; then
    sed_replace "s/\"version\": \"[^\"]*\"/\"version\": \"${VERSION}\"/" "frontend/package.json"
    echo -e "  ${GREEN}✓${NC} frontend/package.json"
  fi

  # src/main/resources/application.properties
  if [[ -f "src/main/resources/application.properties" ]]; then
    sed_replace "s/^app\.version:.*$/app.version:${VERSION}/" "src/main/resources/application.properties"
    echo -e "  ${GREEN}✓${NC} src/main/resources/application.properties"
  fi

  # src/test/resources/application.properties
  if [[ -f "src/test/resources/application.properties" ]]; then
    sed_replace "s/^app\.version=.*$/app.version=${VERSION}/" "src/test/resources/application.properties"
    echo -e "  ${GREEN}✓${NC} src/test/resources/application.properties"
  fi

  # docker-compose.yml
  if [[ -f "docker-compose.yml" ]]; then
    sed_replace "s|image: ${REGISTRY}:backend-.*$|image: ${REGISTRY}:backend-${VERSION}|" "docker-compose.yml"
    sed_replace "s|image: ${REGISTRY}:frontend-.*$|image: ${REGISTRY}:frontend-${VERSION}|" "docker-compose.yml"
    echo -e "  ${GREEN}✓${NC} docker-compose.yml"
  fi

  # README.md
  if [[ -f "README.md" ]]; then
    sed_replace "s/version-[0-9]\+\.[0-9]\+\.[0-9]\+-emerald/version-${VERSION}-emerald/g" "README.md"
    sed_replace "s/Version [0-9]\+\.[0-9]\+\.[0-9]\+/Version ${VERSION}/g" "README.md"
    echo -e "  ${GREEN}✓${NC} README.md"
  fi
fi

# Опции отправки в реестр
PUSH_FLAG=""
if [[ "$DO_PUSH" == true ]]; then
  PUSH_FLAG="--push"
fi

START_TIME=$(date +%s)

# 4. Сборка и отправка Frontend
if [[ "$BUILD_FRONTEND" == true ]]; then
  echo ""
  echo -e "${CYAN}${BOLD}------------------------------------------------------${NC}"
  echo -e "${CYAN}${BOLD} 🚀 Сборка Frontend: ${REGISTRY}:frontend-${VERSION}${NC}"
  echo -e "${CYAN}${BOLD}------------------------------------------------------${NC}"

  docker buildx build \
    --platform "$PLATFORMS" \
    -t "${REGISTRY}:frontend-${VERSION}" \
    -t "${REGISTRY}:frontend-latest" \
    ${PUSH_FLAG} \
    ./frontend

  echo -e "${GREEN}✓ Frontend успешно собран и опубликован!${NC}"
fi

# 5. Сборка и отправка Backend
if [[ "$BUILD_BACKEND" == true ]]; then
  echo ""
  echo -e "${CYAN}${BOLD}------------------------------------------------------${NC}"
  echo -e "${CYAN}${BOLD} 🚀 Сборка Backend: ${REGISTRY}:backend-${VERSION}${NC}"
  echo -e "${CYAN}${BOLD}------------------------------------------------------${NC}"

  docker buildx build \
    --platform "$PLATFORMS" \
    -t "${REGISTRY}:backend-${VERSION}" \
    -t "${REGISTRY}:backend-latest" \
    ${PUSH_FLAG} \
    .

  echo -e "${GREEN}✓ Backend успешно собран и опубликован!${NC}"
fi

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

# 6. Опциональный Git commit & tag & push
if [[ "$DO_GIT" == true ]]; then
  echo ""
  echo -e "${BLUE}==> Создание Git коммита и тега v${VERSION}...${NC}"
  git add .
  git commit -m "v${VERSION} - Release version ${VERSION}" || echo "Нет изменений для коммита."
  CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "main")
  echo -e "${BLUE}==> Отправка в GitHub (origin/$CURRENT_BRANCH)...${NC}"
  git push origin "$CURRENT_BRANCH"
  git push origin "v${VERSION}"
  echo -e "${GREEN}✓ Изменения и тег v${VERSION} отправлены в Git!${NC}"
fi

echo ""
echo -e "${GREEN}${BOLD}======================================================${NC}"
echo -e "${GREEN}${BOLD} 🎉 Релиз ${VERSION} успешно завершен за ${DURATION}с!        ${NC}"
echo -e "${GREEN}${BOLD}======================================================${NC}"
if [[ "$DO_PUSH" == true ]]; then
  echo -e "Образы в Docker Hub:"
  [[ "$BUILD_FRONTEND" == true ]] && echo -e "  - ${CYAN}${REGISTRY}:frontend-${VERSION}${NC} (и :frontend-latest)"
  [[ "$BUILD_BACKEND" == true ]]  && echo -e "  - ${CYAN}${REGISTRY}:backend-${VERSION}${NC} (и :backend-latest)"
fi
