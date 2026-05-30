#!/usr/bin/env bash
# Image resolution. Sourced by bin/harses.

resolve_image() {
  local force_build="${1:-0}"
  local project_dockerfile="$PWD/.harses/Dockerfile"

  if [[ -f "$project_dockerfile" ]]; then
    local hash tag
    hash=$( { shasum -a 1 "$project_dockerfile" 2>/dev/null || sha1sum "$project_dockerfile"; } | cut -c1-12)
    tag="harses/proj-${hash}"

    if [[ "$force_build" == "1" ]] || ! docker image inspect "$tag" >/dev/null 2>&1; then
      echo "harses: building project image $tag" >&2
      docker build -t "$tag" -f "$project_dockerfile" "$PWD/.harses" >&2
    fi

    printf '%s\n' "$tag"
    return 0
  fi

  if ! docker image inspect harses/base:latest >/dev/null 2>&1; then
    echo "harses: base image 'harses/base:latest' not found." >&2
    echo "harses: run './install.sh' or 'docker build -t harses/base:latest base/' from the harses repo." >&2
    return 1
  fi

  printf '%s\n' "harses/base:latest"
}
