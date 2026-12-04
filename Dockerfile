# The massage repo requires Node 24 or later, and trixie ships Python 3.13, which `kizano` needs
# (3.12 or later).
FROM node:24-trixie

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends git jq curl ca-certificates python3 python3-pip \
    && mkdir -p -m 755 /etc/apt/keyrings \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
        -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
        > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/*

# The node base image already owns UID 1000 (`node`), so `runner` takes 1001.
RUN useradd --create-home --home-dir /home/runner --uid 1001 --shell /bin/bash runner

# Always the latest runner: the image rebuilds daily and the runner starts with self-update off.
RUN RUNNER_VERSION="$(curl -fsSL https://api.github.com/repos/actions/runner/releases/latest | jq -r '.tag_name | ltrimstr("v")')" \
    && mkdir -p /home/runner/actions-runner \
    && curl -fsSL "https://github.com/actions/runner/releases/download/v${RUNNER_VERSION}/actions-runner-linux-x64-${RUNNER_VERSION}.tar.gz" \
        | tar -xz -C /home/runner/actions-runner \
    && /home/runner/actions-runner/bin/installdependencies.sh \
    && rm -rf /var/lib/apt/lists/* \
    && chown -R runner:runner /home/runner/actions-runner

# No pinned version: the daily rebuild keeps OpenCode current.
RUN npm install -g @opencode/cli

RUN pip install --break-system-packages kizano

RUN mkdir -p /home/runner/.config/opencode /home/runner/.npm \
    && chown -R runner:runner /home/runner/.config /home/runner/.npm

COPY --chown=runner:runner entrypoint.sh /home/runner/entrypoint.sh
RUN chmod 0755 /home/runner/entrypoint.sh

USER runner
ENV DISABLE_TELEMETRY=1

RUN npx -y skills add markizano/angular-nest-skills --skill '*' -g -a opencode -y
# It documents `jira_tool`, the fallback for Jira calls when MCP fails.
RUN npx -y skills add markizano/kizano.py-skill --skill '*' -g -a opencode -y

WORKDIR /home/runner/actions-runner
ENTRYPOINT ["/home/runner/entrypoint.sh"]
