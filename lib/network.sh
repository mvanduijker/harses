#!/usr/bin/env bash
# Compose network detection. Sourced by bin/harses.

detect_compose_network() {
  local dir="$PWD"
  local compose_dir=""
  while [[ "$dir" != "/" ]]; do
    for candidate in docker-compose.yml compose.yml docker-compose.yaml compose.yaml; do
      if [[ -f "$dir/$candidate" ]]; then
        compose_dir="$dir"
        break 2
      fi
    done
    dir="$(dirname "$dir")"
  done

  [[ -z "$compose_dir" ]] && return 0

  local project="${COMPOSE_PROJECT_NAME:-}"
  if [[ -z "$project" && -f "$compose_dir/.env" ]]; then
    project=$(grep -E '^COMPOSE_PROJECT_NAME=' "$compose_dir/.env" 2>/dev/null | tail -1 | cut -d= -f2- | tr -d "\"'")
  fi
  if [[ -z "$project" ]]; then
    project=$(basename "$compose_dir")
  fi
  project=$(printf '%s' "$project" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_-')
  [[ -z "$project" ]] && return 0

  local network="${project}_default"
  if docker network ls --format '{{.Name}}' 2>/dev/null | grep -qFx "$network"; then
    printf '%s\n' "$network"
  fi
}
