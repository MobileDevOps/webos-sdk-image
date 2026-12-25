# Official Node.js image on Debian 13 (trixie), for linux/amd64 and linux/arm64
FROM node:26.15.1-trixie-slim

LABEL maintainer="messeb"
LABEL org.opencontainers.image.source="https://github.com/MobileDevOps/webos-sdk-image"

# https://www.npmjs.com/package/@webos-tools/cli
ENV WEBOS_CLI_VERSION="3.2.6"
# https://www.npmjs.com/package/@enact/cli
ENV ENACT_CLI_VERSION="7.4.0"

# Corepack provides Yarn and pnpm in the version of the "packageManager" field of the app.
# It must not ask before a download and not add the field to the package.json of the app.
ENV COREPACK_VERSION="0.37.0"
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT="0"
ENV COREPACK_ENABLE_AUTO_PIN="0"

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG="C.UTF-8"
# No update notices of npm in CI logs
ENV NPM_CONFIG_UPDATE_NOTIFIER="false"

# Git for dependencies from Git repositories
RUN apt-get -qq update \
    && apt-get -qqy --no-install-recommends install \
    ca-certificates \
    git \
    && rm -rf /var/lib/apt/lists/*

# Install the webOS CLI (ares-*), the Enact CLI and Corepack. The install script of the
# webOS CLI makes its settings writable for other users. The Enact CLI installs the native
# TypeScript compiler for 20 platforms. Only the one of this image stays.
RUN npm install --global --allow-scripts=@webos-tools/cli \
    "@webos-tools/cli@$WEBOS_CLI_VERSION" \
    "@enact/cli@$ENACT_CLI_VERSION" \
    "corepack@$COREPACK_VERSION" \
    && find /usr/local/lib/node_modules -type d -path "*/@typescript/typescript-*" -prune \
       ! -name "typescript-linux-$(node -p process.arch)" -exec rm -rf {} + \
    && corepack enable \
    && npm cache clean --force \
    && rm -rf /tmp/* /root/.npm \
    && ares --version \
    && enact --version

# Packages the webOS TV app in the current folder, see webos-build --help
COPY --chmod=755 bin/webos-build /usr/local/bin/webos-build

ENV HOME="/home/mobiledevops"
WORKDIR $HOME/app
