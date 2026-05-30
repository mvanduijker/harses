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

# `shell` is a friendly alias for bash.
if [[ "${1:-}" == "shell" ]]; then
  shift
  set -- bash "$@"
fi

# Run the command through `mise exec` so [env] vars from mise.toml apply
# and tool versions resolve through the right shims.
exec mise exec -- "$@"
