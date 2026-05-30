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

- Runtimes: **node** (lts), **python** (latest)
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
whole point is to let the agent edit code.

What `harses` does on every invocation:

- `--cap-drop=ALL` — no Linux capabilities (no NET_RAW, no SYS_ADMIN, no CHOWN, nothing).
- `--security-opt=no-new-privileges` — setuid/setgid binaries can't elevate.
- `--pids-limit=4096` — fork-bomb guard. Well above normal dev needs.
- `--rm` — container is destroyed on exit. No persistent state in the container layer.
- Runs as non-root user `dev` (UID 1000).
- **No** docker socket mount, **no** `--privileged`, **no** `--network=host`.

Mount layout:

| Path | Mode | Reason |
|---|---|---|
| `$PWD` → `/workspace` | RW | The agent has to edit code |
| `~/.gitconfig` → `/home/dev/.gitconfig` | RO | Commits use your identity |
| `harses-<agent>-creds` → agent's config dir | RW (volume) | Auth persists across runs, isolated from host |
| `harses-mise-data` → `/mise` | RW (volume) | Project tool installs persist & dedupe |

Network: by default joins the compose project's network if one is detected,
giving the agent access to dev services on it. Use `--no-network` to opt out
(falls back to default Docker bridge).

**What this does not protect against:** anything the agent runs (npm install,
pip install, mise install) inside the container can read every mount and reach
every service on the joined network. Treat the sandbox as "protects the host
from the agent," not "protects you from a malicious dependency in your own
project." If a published package is compromised, it can exfiltrate workspace
files, your git config, any agent credentials, and anything on the dev
network — that's true on bare metal too, and `harses` doesn't change it.

## Status

Phase 3 — security hardening complete (cap-drop=ALL, no-new-privileges,
pids-limit). Deferred: SSH agent forwarding, arg pass-through, `install.sh`,
default resource limits, Linux UID mapping (works on macOS via Docker Desktop
virtiofs translation), read-only root FS (low value given ephemeral + RW
workspace).
