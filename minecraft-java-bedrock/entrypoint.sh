#!/usr/bin/env bash
# ArixByte Pterodactyl Container Entrypoint

set -Euo pipefail

cd /home/container || exit 1

# Print runtime summary (avoid GNU `id -un` printing numeric UID before failing on unmapped UIDs)
USER_NAME="$(id -un 2>/dev/null || true)"
if [[ ! "${USER_NAME}" =~ ^[a-zA-Z_][a-zA-Z0-9_-]*$ ]]; then
    USER_NAME="container"
fi
printf '[ArixByte] Container User: %s (UID=%s)\n' "${USER_NAME}" "$(id -u)"
if [ -n "${TZ:-}" ]; then
    printf '[ArixByte] Timezone: %s\n' "${TZ}"
fi

# Replace Pterodactyl {{VAR}} placeholders with ${VAR}
if [ -n "${STARTUP:-}" ]; then
    MODIFIED_STARTUP="$(printf '%s' "${STARTUP}" | sed -e 's/{{/${/g' -e 's/}}/}/g')"
    printf ':/home/container$ %s\n' "${MODIFIED_STARTUP}"
    exec /bin/bash -c "${MODIFIED_STARTUP}"
fi

# Fallback if invoked outside Pterodactyl without STARTUP set
EDITION="$(printf '%s' "${SERVER_EDITION:-auto}" | tr '[:upper:]' '[:lower:]' | xargs)"
BUILD="$(printf '%s' "${BUILD_TYPE:-}" | tr '[:upper:]' '[:lower:]' | xargs)"

if [ "${EDITION}" = "bedrock" ] || [ "${BUILD}" = "bedrock" ] || [ "${BUILD}" = "bedrock-preview" ] || \
   { { [ "${EDITION}" = "auto" ] || [ -z "${EDITION}" ]; } && [ -x "./bedrock_server" ] && [ ! -f "${SERVER_JARFILE:-server.jar}" ]; }; then
    exec /opt/arixbyte/start-bedrock.sh
else
    exec /opt/arixbyte/start-java.sh
fi
