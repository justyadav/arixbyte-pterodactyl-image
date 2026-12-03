#!/usr/bin/env bash
# ArixByte Minecraft Bedrock Dedicated Server Startup Script

set -Euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

SERVER_DIR="${SERVER_DIR:-/home/container}"
cd "${SERVER_DIR}" || { log_error "Cannot access ${SERVER_DIR}"; exit 1; }

sync_bedrock_config() {
    local props="server.properties"

    # Always enforce Pterodactyl allocated ports
    upsert_property "${props}" "server-port" "${SERVER_PORT:-19132}"
    upsert_property "${props}" "server-portv6" "${SERVER_PORT_V6:-19133}"

    local sync_cfg
    sync_cfg="$(normalize_bool "${SYNC_CONFIG_ON_START:-true}")"
    if [ "${sync_cfg}" = "true" ] || [ ! -f "${props}" ]; then
        upsert_property "${props}" "server-name" "${SERVER_NAME:-ArixByte Bedrock Server}"
        upsert_property "${props}" "gamemode" "${GAMEMODE:-survival}"
        upsert_property "${props}" "difficulty" "${DIFFICULTY:-normal}"
        upsert_property "${props}" "allow-cheats" "$(normalize_bool "${ALLOW_CHEATS:-false}")"
        upsert_property "${props}" "max-players" "${MAX_PLAYERS:-10}"
        upsert_property "${props}" "online-mode" "$(normalize_bool "${ONLINE_MODE:-true}")"
        upsert_property "${props}" "view-distance" "${VIEW_DISTANCE:-32}"
        upsert_property "${props}" "tick-distance" "${TICK_DISTANCE:-4}"
        upsert_property "${props}" "player-idle-timeout" "${PLAYER_IDLE_TIMEOUT:-30}"
        upsert_property "${props}" "level-name" "${LEVEL_NAME:-Bedrock level}"
        upsert_property "${props}" "level-seed" "${LEVEL_SEED:-}"
        upsert_property "${props}" "default-player-permission-level" "${DEFAULT_PLAYER_PERMISSION_LEVEL:-member}"
        upsert_property "${props}" "texturepack-required" "$(normalize_bool "${TEXTUREPACK_REQUIRED:-false}")"
    fi
}

main() {
    local arch
    arch="$(uname -m)"
    if [ "${arch}" != "x86_64" ] && [ "${arch}" != "amd64" ]; then
        log_error "Official Minecraft Bedrock Dedicated Server Linux binary requires x86_64 (detected ${arch})."
        exit 1
    fi

    if [ ! -f "./bedrock_server" ]; then
        log_error "bedrock_server binary not found in ${SERVER_DIR}. Reinstall the server with BUILD_TYPE=bedrock."
        exit 1
    fi

    [ -x "./bedrock_server" ] || chmod 755 "./bedrock_server"

    sync_bedrock_config

    export LD_LIBRARY_PATH="${SERVER_DIR}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
    log_info "Starting Minecraft Bedrock Dedicated Server on UDP ${SERVER_PORT:-19132} (IPv6 UDP ${SERVER_PORT_V6:-19133})..."

    run_with_graceful_stop "stop" ./bedrock_server
}

main "$@"
