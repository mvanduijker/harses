# syntax=docker/dockerfile:1.7
FROM debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    PATH=/mise/shims:/usr/local/share/mise/shims:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# Minimal OS toolkit. Everything else comes from mise.
RUN apt-get update && apt-get install -y --no-install-recommends \
      bash \
      ca-certificates \
      curl \
      git \
      gnupg \
      openssh-client \
      less \
      vim-tiny \
      build-essential \
      locales \
      tini \
    && rm -rf /var/lib/apt/lists/*

# Install mise itself.
ENV MISE_INSTALL_PATH=/usr/local/bin/mise
RUN curl -fsSL https://mise.run | sh

# System-wide config: declares which tools are always available.
# Lives outside /mise so the runtime volume mount doesn't shadow it.
RUN mkdir -p /etc/mise && cat > /etc/mise/config.toml <<'EOF'
[tools]
node = "lts"
python = "latest"
"aqua:jqlang/jq" = "latest"
"aqua:mikefarah/yq" = "latest"
"aqua:BurntSushi/ripgrep" = "latest"
"aqua:sharkdp/fd" = "latest"
"aqua:junegunn/fzf" = "latest"
"aqua:cli/cli" = "latest"
"aqua:anthropics/claude-code" = "latest"
"aqua:openai/codex" = "latest"
"aqua:anomalyco/opencode" = "latest"
EOF

# Install the configured tools into /usr/local/share/mise/installs and
# generate shims at /usr/local/share/mise/shims. Both paths survive the
# runtime /mise volume mount because they're outside it.
RUN MISE_DATA_DIR=/usr/local/share/mise MISE_CONFIG_DIR=/etc/mise mise install
RUN MISE_DATA_DIR=/usr/local/share/mise MISE_CONFIG_DIR=/etc/mise mise reshim
# Aqua-installed binaries are written as root with restrictive permissions.
# Make them readable and executable by all users so the dev user can run them.
RUN chmod -R a+rX /usr/local/share/mise

ARG USER_UID=1000
ARG USER_GID=1000
RUN groupadd --gid ${USER_GID} dev \
    && useradd --uid ${USER_UID} --gid ${USER_GID} -m -s /bin/bash dev \
    && mkdir -p /workspace \
                /home/dev/.claude \
                /home/dev/.codex \
                /home/dev/.local/share/opencode \
                /mise \
    # Claude Code keeps a top-level ~/.claude.json (session, auth) alongside
    # ~/.claude/. Symlink it into the persistent claude volume so it survives
    # the ephemeral container layer.
    && ln -s /home/dev/.claude/.claude.json /home/dev/.claude.json \
    && chown -R dev:dev /workspace /home/dev /mise \
    && chown -h dev:dev /home/dev/.claude.json

COPY entrypoint.sh /usr/local/bin/harses-entrypoint
RUN chmod +x /usr/local/bin/harses-entrypoint

USER dev
WORKDIR /workspace
ENV HOME=/home/dev \
    SHELL=/bin/bash \
    MISE_DATA_DIR=/mise \
    MISE_CONFIG_DIR=/mise \
    MISE_CACHE_DIR=/mise/cache \
    MISE_TRUSTED_CONFIG_PATHS=/workspace \
    MISE_YES=1

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/harses-entrypoint"]
CMD ["claude"]
