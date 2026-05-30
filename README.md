# harses

A sandboxed Docker runner for coding agents (Claude Code, more to come).
Runs the agent against the current directory inside a container, auto-joining
the docker-compose network in your project so the agent can hit your dev DBs,
queues, and caches.

## Install

```sh
docker build -t harses/base:latest base/
ln -s "$PWD/bin/harses" /usr/local/bin/harses
```

## Use

```sh
harses                  # run claude in the current directory
harses codex            # openai codex
harses opencode         # opencode
harses shell            # bash inside the sandbox (no agent)
harses doctor           # check setup
harses --no-network     # skip auto-joining the compose network
harses --no-creds       # skip mounting git config / credentials
harses build            # rebuild the project image (.harses/Dockerfile)
```

## What's in the box

Baked into the base image via [mise](https://mise.jdx.dev):

- Runtimes: **node** (lts), **python** 3.12
- Agents: **claude-code**, **codex**, **opencode**
- CLI: **jq**, **yq**, **ripgrep**, **fd**, **fzf**, **gh**, plus **git**, **curl**, **openssh-client** from apt

## Adding tools per project

The easy path — drop a `mise.toml` (or `.mise.toml`) in your repo:

```toml
[tools]
node = "20"
python = "3.11"
terraform = "1.9"
"npm:prettier" = "latest"
```

`harses` runs `mise install` inside the container on every invocation. Tools
land in a shared named volume (`harses-mise-data`) and dedupe by tool+version
across projects, so the second project to ask for Node 20 reuses the install.

For things mise doesn't cover (apt packages, system libraries), drop a
`.harses/Dockerfile` that `FROM`s the base:

```dockerfile
FROM harses/base:latest
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
      imagemagick poppler-utils \
 && rm -rf /var/lib/apt/lists/*
USER dev
```

`harses` builds this on demand (cached by file hash) and uses it instead of
the base. Both mechanisms compose — system libs from Dockerfile, language
versions and CLI tools from mise.

## Security model

Docker isolates the agent from your **host's other files**. It does not isolate
the agent from your **project** — the workspace is bind-mounted RW because the
whole point is to let the agent edit code. Specifically:

- No docker socket mount, no `--privileged`, no host network.
- Workspace mounted RW (necessary).
- `~/.gitconfig` mounted RO if present (so commits use your identity).
- Agent credentials live in a named docker volume (e.g. `harses-claude-creds`),
  not on the host. First run does the OAuth dance inside the container.
- Compose network is joined if detected, giving the agent access to dev services
  on that network. Use `--no-network` to opt out.

Anything the agent runs (npm install, pip install) inside the container can
read whatever is mounted into the container. Treat the sandbox boundary as
"protects host", not "protects you from a malicious dependency".

## Status

Phase 2 — all three agents (claude, codex, opencode) dispatched with persistent
per-agent credential volumes. First run does the login dance, subsequent runs
start authenticated. Up next: security hardening (cap-drop, no-new-privileges,
resource limits), SSH agent forwarding, proper installer.
