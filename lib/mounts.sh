#!/usr/bin/env bash
# Mount assembly. Sourced by bin/harses.
# emit_mounts <agent>  → prints docker `-v` arg pairs, one token per line.

emit_mounts() {
  local agent="$1"
  local args=()

  args+=("-v" "$PWD:/workspace")

  if [[ -f "$HOME/.gitconfig" ]]; then
    args+=("-v" "$HOME/.gitconfig:/home/dev/.gitconfig:ro")
  fi

  # Shared mise data: project tool installs persist here and dedupe across
  # projects by tool+version (e.g. all your Node 22 projects share one install).
  args+=("-v" "harses-mise-data:/mise")

  # Per-agent credential volumes. Codex/opencode persistence comes in phase 2
  # once their exact config paths are nailed down — for now they'll re-auth
  # each invocation.
  case "$agent" in
    claude)
      args+=("-v" "harses-claude-creds:/home/dev/.claude")
      ;;
  esac

  printf '%s\n' "${args[@]}"
}
