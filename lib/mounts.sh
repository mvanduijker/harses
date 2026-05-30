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

  # Per-agent credential volumes — each agent persists its auth/state in its
  # own named volume, isolated from the others and from the host.
  case "$agent" in
    claude)
      args+=("-v" "harses-claude-creds:/home/dev/.claude")
      ;;
    codex)
      args+=("-v" "harses-codex-creds:/home/dev/.codex")
      ;;
    opencode)
      args+=("-v" "harses-opencode-creds:/home/dev/.local/share/opencode")
      ;;
  esac

  printf '%s\n' "${args[@]}"
}
