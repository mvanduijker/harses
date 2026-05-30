#!/usr/bin/env bash
set -euo pipefail

# If the project has a mise config, install the tools it declares.
# mise prints nothing when there's nothing to do, so this is quiet on
# subsequent runs once tools are cached in the /mise volume.
if [[ -f /workspace/mise.toml || -f /workspace/.mise.toml ]]; then
  mise install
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
exec mise exec -- "$@"
