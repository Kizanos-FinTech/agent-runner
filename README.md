# agent-runner

This repo holds two things:

* **The runner image**, `ghcr.io/kizanos-fintech/agent-runner`: Node 24 on Debian trixie with
  OpenCode, `gh`, `jq`, `git`, Python 3, `jira_tool` and `jira_format` (from the `kizano` package),
  the agent skills, and the GitHub Actions runner. It registers as an ephemeral runner in the
  `asthralios.net` runner group with the label `agent`. The `build.yml` workflow rebuilds it on every
  push to `master` and daily, so it always carries the latest OpenCode.
* **The `kizano-agent-runner` Debian package**, which installs the host side: the `agent-net`
  firewall script, the loop that runs one container per job, the OpenCode CI config
  (`/etc/opencode` in the container), the agent's global instructions (`config/AGENTS.md`), and an
  init script. Pushing a `vX.Y.Z` tag builds the package and attaches it to a GitHub release.

## Install on a host

1. Add the apt source `deb https://apt.markizano.net nodist main`, then run `apt-get update` and
   `apt-get install kizano-agent-runner`.
2. Put the `kizano-runner` GitHub App key at `/etc/kizano-agent-runner/kizano-runner.pem`, mode 0400, owner
   root. The package doesn't ship it.
3. Create the `kizano` library's system config, which `jira_tool` reads. The path is the same on the
   host and in the container. UID 1001 and GID 1006 are the `runner` user and the `kizano` group in
   the container, so the job can read the file:

   ```sh
   install -d -m 0755 /etc/kizano
   install -m 0600 -o 1001 -g 1006 /dev/null /etc/kizano/config.yml
   ```

   If the file exists, `chown` and `chmod` it instead: `install` overwrites it with an empty one.
   Then add the Jira settings to it. The package doesn't ship it:

   ```yaml
   atlassian:
     email: <service account email>
     base_url: https://<site>.atlassian.net/
     api_url: https://api.atlassian.com/ex/jira/<cloud ID>
     api_key: <API token>
   ```

   To mount a different host file, set `KIZANO_CONFIG_FILE` in `/etc/default/kizano-agent-runner`.
4. Fill in `RUNNER_APP_ID` and `RUNNER_APP_INSTALLATION_ID` in `/etc/default/kizano-agent-runner`,
   then run `service kizano-agent-runner start`.
5. Run `docker login ghcr.io` with a `read:packages` token so the host can pull the image.

The service keeps one container named `agent-runner` waiting for a job. Each container takes one
job and is removed, and the loop starts the next. Logs go to syslog with the tag `agent-runner`.

## Operate

* **Kill switch:** `docker stop agent-runner` aborts the current job. `service kizano-agent-runner
  stop` stops everything.
* **Network fence:** containers run on the `agent-net` Docker network. They reach the internet and
  the AI gateway (`AGENT_GATEWAY_ADDR`, port `AGENT_GATEWAY_PORT`), and nothing else private;
  blocked traffic is logged with the prefix `AGENTDROP`. `/usr/lib/kizano-agent-runner/agent-net
  plan` prints the rules.
* **Other nginx sites on the host** need `deny <AGENT_NET_SUBNET>;` to keep the agent off them.
* **Jira credentials:** the service won't start without `KIZANO_CONFIG_FILE`. Each new container
  mounts the current file. To apply an edit to the container that's already waiting, run `docker
  stop agent-runner` when the runner is idle; the loop starts the next one. To check the
  credentials, run `docker exec agent-runner jira_tool get <issue key>`.
* **Upgrades** don't restart the service, because that would kill a job in progress. Run `service
  kizano-agent-runner restart` when the runner is idle.
* **The agent's instructions:** edit `config/AGENTS.md` and release a new version. The same goes for
  the files in `config/opencode/`.

## Build the package

`make deb` builds `dist/kizano-agent-runner_<version>_all.deb` (it needs `build-essential`,
`fakeroot`, `debhelper`, `devscripts` and `shellcheck`). `make check` runs shellcheck on the
scripts. The version comes from `debian/changelog`, and the release workflow rejects a tag that
doesn't match it.
