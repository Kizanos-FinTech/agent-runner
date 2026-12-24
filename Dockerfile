# The massage repo requires Node 24 or later, and trixie ships Python 3.13, which `kizano` needs
# (3.12 or later).
FROM node:24-trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

ADD --chmod=0644 https://cli.github.com/packages/githubcli-archive-keyring.gpg /etc/apt/trusted.gpg.d/githubcli-archive-keyring.gpg
RUN apt-get update \
    && apt-get -qy upgrade \
    && apt-get install -y --no-install-recommends ca-certificates \
    && echo "deb [arch=$(dpkg --print-architecture)] https://cli.github.com/packages stable main" \
        > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends gh git jq curl ca-certificates python3 python3-pip \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# The node base image already owns UID 1000 (`node`), so `runner` takes 1001.
RUN groupadd --gid 1006 kizano && \
  useradd --create-home --home-dir /home/runner --uid 1001 --gid 1006 --shell /bin/bash runner

# Always the latest runner: the image rebuilds daily and the runner starts with self-update off.
RUN RUNNER_VERSION="$(curl -fvsSL https://api.github.com/repos/actions/runner/releases/latest | jq -r '.tag_name | ltrimstr("v")')" \
    && mkdir -p /home/runner/actions-runner \
    && curl -fvsSL "https://github.com/actions/runner/releases/download/v${RUNNER_VERSION}/actions-runner-linux-x64-${RUNNER_VERSION}.tar.gz" \
        | tar -xz -C /home/runner/actions-runner \
    && /home/runner/actions-runner/bin/installdependencies.sh \
    && rm -rf /var/lib/apt/lists/* \
    && chown -R runner:kizano /home/runner/actions-runner

# No pinned version: the daily rebuild keeps OpenCode current.
# Ensure the latest version of npm is installed and clear cache after.
RUN npm install -g npm @opencode/cli && npm cache clean --force

# `jira_tool` reads /etc/$KIZANO_PROJECT/config.yml. At run time, the host mounts the file and sets
# KIZANO_PROJECT.
RUN pip install --no-cache-dir --break-system-packages kizano

RUN mkdir -p /home/runner/.config/opencode /home/runner/.npm \
    && chown -R runner:kizano /home/runner/.config /home/runner/.npm

COPY --chown=runner:kizano entrypoint.sh /home/runner/entrypoint.sh
RUN chmod 0755 /home/runner/entrypoint.sh

USER runner
ENV DISABLE_TELEMETRY=1

RUN npx -y skills add markizano/angular-nest-skills --skill '*' -g -a opencode -y
# It documents `jira_tool`, the fallback for Jira calls when MCP fails.
RUN npx -y skills add markizano/kizano.py-skill --skill '*' -g -a opencode -y

WORKDIR /home/runner/actions-runner
ENTRYPOINT ["/home/runner/entrypoint.sh"]
