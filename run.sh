#!/usr/bin/env bash
# =============================================================================
# run.sh — EnterpriseGrid Docker Management Script
# Usage: ./run.sh [command]
# =============================================================================

set -euo pipefail

# ── Colors ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# ── Config ───────────────────────────────────────────────────────────────────
COMPOSE_FILE="$(cd "$(dirname "$0")" && pwd)/docker-compose.yml"
PROJECT_NAME="EnterpriseGrid"
PORT=8080
DOCKER_USER="boniyeamin"
MODULES=("hr" "parol" "sell" "tax" "vat")

# ── Helpers ──────────────────────────────────────────────────────────────────
info()    { echo -e "${CYAN}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }
header()  { echo -e "\n${BOLD}${CYAN}══════════════════════════════════════${NC}"; echo -e "${BOLD}  $*${NC}"; echo -e "${BOLD}${CYAN}══════════════════════════════════════${NC}\n"; }

check_docker() {
  command -v docker >/dev/null 2>&1 || error "Docker is not installed. Install Docker first: https://docs.docker.com/get-docker/"
  docker info >/dev/null 2>&1      || error "Docker daemon is not running. Start Docker and retry."
  command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1 || error "Docker Compose plugin not found."
}

# ── Commands ─────────────────────────────────────────────────────────────────

cmd_start() {
  header "Starting EnterpriseGrid Services"
  check_docker
  info "Building images (skipped if up to date)..."
  docker compose -f "$COMPOSE_FILE" up -d --build
  echo ""
  success "All containers started!"
  echo ""
  echo -e "  ${BOLD}Access URLs:${NC}"
  for mod in "${MODULES[@]}"; do
    echo -e "    ${GREEN}►${NC} http://localhost:${PORT}/${mod}/"
  done
  echo ""
}

cmd_stop() {
  header "Stopping EnterpriseGrid Services"
  check_docker
  docker compose -f "$COMPOSE_FILE" down
  success "All containers stopped."
}

cmd_restart() {
  header "Restarting EnterpriseGrid Services"
  check_docker
  docker compose -f "$COMPOSE_FILE" restart
  success "All containers restarted."
}

cmd_rebuild() {
  header "Rebuilding All Images"
  check_docker
  info "Stopping containers..."
  docker compose -f "$COMPOSE_FILE" down
  info "Rebuilding without cache..."
  docker compose -f "$COMPOSE_FILE" build --no-cache
  info "Starting containers..."
  docker compose -f "$COMPOSE_FILE" up -d
  success "Rebuild complete."
}

cmd_status() {
  header "Container Status"
  check_docker
  docker compose -f "$COMPOSE_FILE" ps
  echo ""
  info "Checking HTTP endpoints..."
  for mod in "${MODULES[@]}"; do
    local url="http://localhost:${PORT}/${mod}/"
    local code
    code=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 3 "$url" 2>/dev/null || echo "000")
    if [[ "$code" == "200" ]]; then
      success "/${mod}/  →  HTTP ${code}"
    else
      warn  "/${mod}/  →  HTTP ${code}"
    fi
  done
  echo ""
}

cmd_logs() {
  header "Container Logs"
  check_docker
  local service="${2:-}"
  if [[ -n "$service" ]]; then
    docker compose -f "$COMPOSE_FILE" logs -f "$service"
  else
    docker compose -f "$COMPOSE_FILE" logs -f
  fi
}

cmd_clean() {
  header "Clean Up Docker Resources"
  check_docker
  warn "This will remove all stopped containers, dangling images, and unused networks."
  read -rp "  Are you sure? [y/N]: " confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { info "Aborted."; exit 0; }
  docker compose -f "$COMPOSE_FILE" down --rmi local --volumes --remove-orphans
  docker system prune -f
  success "Cleanup done."
}

cmd_update() {
  header "Update & Redeploy"
  check_docker
  info "Pulling latest base images..."
  docker compose -f "$COMPOSE_FILE" pull proxy 2>/dev/null || true
  info "Rebuilding module images..."
  docker compose -f "$COMPOSE_FILE" build
  info "Rolling restart..."
  docker compose -f "$COMPOSE_FILE" up -d
  success "Update complete."
}

cmd_push() {
  header "Pushing Images to Docker Hub"
  check_docker
  info "Building any out-of-date images..."
  docker compose -f "$COMPOSE_FILE" build
  info "Pushing images as ${DOCKER_USER}..."
  docker compose -f "$COMPOSE_FILE" push
  success "All images pushed to Docker Hub."
}

cmd_login() {
  header "Docker Hub Login"
  info "Logging in as ${DOCKER_USER}..."
  docker login -u "${DOCKER_USER}"
}

cmd_health() {
  header "Health Check"
  check_docker
  local all_ok=true
  for mod in "${MODULES[@]}"; do
    local running
    running=$(docker inspect --format='{{.State.Running}}' "enterprisegrid-${mod}" 2>/dev/null || echo "false")
    if [[ "$running" == "true" ]]; then
      success "enterprisegrid-${mod}  →  Running"
    else
      warn "enterprisegrid-${mod}  →  NOT running"
      all_ok=false
    fi
  done
  local proxy_running
  proxy_running=$(docker inspect --format='{{.State.Running}}' "enterprisegrid-proxy" 2>/dev/null || echo "false")
  if [[ "$proxy_running" == "true" ]]; then
    success "enterprisegrid-proxy  →  Running  (port ${PORT})"
  else
    warn "enterprisegrid-proxy  →  NOT running"
    all_ok=false
  fi
  echo ""
  if $all_ok; then
    success "All services healthy."
  else
    warn "Some services are down. Run: ./run.sh start"
  fi
}

usage() {
  echo -e "\n${BOLD}EnterpriseGrid Docker Manager${NC}\n"
  echo -e "  ${CYAN}Usage:${NC} ./run.sh <command> [options]\n"
  echo -e "  ${BOLD}Commands:${NC}"
  echo -e "    ${GREEN}start${NC}           Build images and start all containers"
  echo -e "    ${GREEN}stop${NC}            Stop all containers"
  echo -e "    ${GREEN}restart${NC}         Restart all containers"
  echo -e "    ${GREEN}rebuild${NC}         Force rebuild all images from scratch"
  echo -e "    ${GREEN}status${NC}          Show container status and test HTTP endpoints"
  echo -e "    ${GREEN}logs [service]${NC}  Stream logs (all or a specific service)"
  echo -e "    ${GREEN}health${NC}          Check if all containers are running"
  echo -e "    ${GREEN}update${NC}          Pull latest base images and redeploy"
  echo -e "    ${GREEN}push${NC}            Build and push images to Docker Hub"
  echo -e "    ${GREEN}login${NC}           Log in to Docker Hub as ${DOCKER_USER}"
  echo -e "    ${GREEN}clean${NC}           Remove containers, images, and volumes"
  echo -e "    ${GREEN}help${NC}            Show this help message\n"
  echo -e "  ${BOLD}Examples:${NC}"
  echo -e "    ./run.sh start"
  echo -e "    ./run.sh logs hr"
  echo -e "    ./run.sh rebuild\n"
}

# ── Router ───────────────────────────────────────────────────────────────────
COMMAND="${1:-help}"

case "$COMMAND" in
  start)   cmd_start   ;;
  stop)    cmd_stop    ;;
  restart) cmd_restart ;;
  rebuild) cmd_rebuild ;;
  status)  cmd_status  ;;
  logs)    cmd_logs "$@" ;;
  health)  cmd_health  ;;
  update)  cmd_update  ;;
  push)    cmd_push    ;;
  login)   cmd_login   ;;
  clean)   cmd_clean   ;;
  help|--help|-h) usage ;;
  *) error "Unknown command: '${COMMAND}'. Run './run.sh help' for usage." ;;
esac
