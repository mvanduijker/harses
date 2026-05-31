# Example .harses/Dockerfile for a typical Laravel project.
#
# PHP 8.5 + SQLite, pcov (coverage), and the extensions Laravel needs.
# Copy this file to <your-laravel-repo>/.harses/Dockerfile — harses builds
# it on demand (cached by the file's hash) and runs the agent on top.
#
# Language tooling mise already covers (node for Vite, etc.) still belongs in
# a mise.toml in your repo, not here. This layer is only for what apt owns:
# system PHP and its extensions.

FROM harses/base:latest

USER root

# Debian trixie ships PHP 8.4, not 8.5, so pull from Ondřej Surý's repo — the
# de-facto source for current PHP on Debian/Ubuntu.
RUN curl -fsSL https://packages.sury.org/php/apt.gpg \
        -o /usr/share/keyrings/sury-php.gpg \
 && echo "deb [signed-by=/usr/share/keyrings/sury-php.gpg] https://packages.sury.org/php/ trixie main" \
        > /etc/apt/sources.list.d/sury-php.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      php8.5-cli \
      php8.5-mbstring \
      php8.5-xml \
      php8.5-curl \
      php8.5-bcmath \
      php8.5-intl \
      php8.5-gd \
      php8.5-zip \
      php8.5-sqlite3 \
      php8.5-redis \
      php8.5-pcov \
 && rm -rf /var/lib/apt/lists/*

# Composer, into PATH as `composer`.
RUN curl -fsSL https://getcomposer.org/installer \
      | php8.5 -- --install-dir=/usr/local/bin --filename=composer

USER dev
