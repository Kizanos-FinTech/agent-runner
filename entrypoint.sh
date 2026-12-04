#!/bin/sh
set -eu

missing=0
for name in RUNNER_REG_TOKEN RUNNER_ORG_URL RUNNER_NAME RUNNER_LABELS RUNNER_GROUP; do
    eval "value=\${$name:-}"
    if [ -z "$value" ]; then
        echo "entrypoint: $name is required" >&2
        missing=1
    fi
done
if [ "$missing" -ne 0 ]; then
    exit 64
fi

status=0
./config.sh --unattended --ephemeral --disableupdate \
    --url "$RUNNER_ORG_URL" --token "$RUNNER_REG_TOKEN" \
    --name "$RUNNER_NAME" --labels "$RUNNER_LABELS" \
    --runnergroup "$RUNNER_GROUP" --work _work || status=$?
if [ "$status" -ne 0 ]; then
    echo "entrypoint: config.sh failed with exit code $status" >&2
    exit "$status"
fi

# Job steps must not inherit the registration token.
unset RUNNER_REG_TOKEN
exec ./run.sh
