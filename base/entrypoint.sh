#!/usr/bin/env bash
set -euo pipefail

# If the project has a mise config, install the tools it declares.
# mise prints nothing when there's nothing to do, so this is quiet on
# subsequent runs once tools are cached in the /mise volume.
#
# Non-fatal on purpose: a project mise.toml shared from a host machine may
# declare tools that can't resolve in this Linux container (e.g. the
# macOS/Homebrew-only asdf-homebrew-php plugin). mise still installs every
# tool it CAN resolve and only errors on the ones it can't, so we warn and
# carry on rather than letting one incompatible entry brick the sandbox —
# otherwise even `harses shell` (which you'd need to debug) won't start.
# The `mise exec` wrapper below likewise degrades to a warning for any
# unresolved tool.
if [[ -f /workspace/mise.toml || -f /workspace/.mise.toml ]]; then
  mise install || echo "harses: 'mise install' reported errors; continuing (some tools may be unavailable in-container)" >&2
fi

# Default agent.
if [[ $# -eq 0 ]]; then
  set -- claude
fi

# Claude Code recovery: if the symlinked ~/.claude.json target is missing
# but Claude's own backups directory has one, restore the most recent. This
# covers people upgrading from a build that lacked the symlink.
if [[ "${1:-}" == "claude" && ! -f /home/dev/.claude/.claude.json ]]; then
  latest=$(ls -1t /home/dev/.claude/backups/.claude.json.backup.* 2>/dev/null | head -1)
  if [[ -n "$latest" ]]; then
    cp "$latest" /home/dev/.claude/.claude.json
    echo "harses: restored ~/.claude.json from $(basename "$latest")" >&2
  fi
fi

# `shell` is a friendly alias for bash.
if [[ "${1:-}" == "shell" ]]; then
  shift
  set -- bash "$@"
fi

# Run the command through `mise exec` so [env] vars from mise.toml apply
# and tool versions resolve through the right shims.
# For claude we override MISE_DATA_DIR to the system install location so
# `mise exec` can actually find it. At runtime MISE_DATA_DIR points to the
# /mise volume (initially empty), so mise silently exits instead of running
# claude. Codex and opencode are standalone Go binaries and are unaffected.
if [[ "${1:-}" == "claude" ]]; then
  eval "$(mise env --shell=bash 2>/dev/null || true)"
  exec env MISE_DATA_DIR=/usr/local/share/mise MISE_CONFIG_DIR=/etc/mise mise exec -- "$@"
else
  exec mise exec -- "$@"
fi
