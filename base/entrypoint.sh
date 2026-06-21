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
# For claude we route through a shell intermediary instead of invoking
# `mise exec -- claude` directly. Mise's direct tool resolver looks for aqua
# packages under MISE_DATA_DIR/installs, but aqua stores binaries under
# MISE_DATA_DIR/installations. `mise exec -- claude` therefore fails silently.
# `mise exec -- sh` succeeds (sh is not a configured tool) and activates all
# installation directories in PATH — including claude's — so `exec claude`
# inside the shell finds the binary correctly.
if [[ "${1:-}" == "claude" ]]; then
  # `mise exec -- claude` fails silently because mise's tool resolver looks for
  # aqua packages under MISE_DATA_DIR/installs but aqua stores them under
  # MISE_DATA_DIR/installations. We also need bash (not sh/dash) as the
  # intermediary: bash does terminal initialisation (process group, TIOCGWINSZ)
  # before forking claude that claude's Ink UI requires; dash skips it and
  # claude exits immediately with no output on some runtimes (e.g. Colima).
  exec mise exec -- bash -c 'claude "$@"' -- "${@:2}"
else
  exec mise exec -- "$@"
fi
