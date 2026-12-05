#!/usr/bin/env bash
# ArixByte Minecraft Java Edition Startup Script

set -Euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

SERVER_DIR="${SERVER_DIR:-/home/container}"
JAVA_BASE_DIR="${JAVA_BASE_DIR:-/opt/java}"
cd "${SERVER_DIR}" || { log_error "Cannot access ${SERVER_DIR}"; exit 1; }

META_FILE="${SERVER_DIR}/.arixbyte-server.json"
BUILD_TYPE_RESOLVED="$(printf '%s' "${BUILD_TYPE:-}" | tr '[:upper:]' '[:lower:]' | xargs)"
[ -z "${BUILD_TYPE_RESOLVED}" ] && BUILD_TYPE_RESOLVED="$(read_meta_field "${META_FILE}" "build_type")"
[ -z "${BUILD_TYPE_RESOLVED}" ] && BUILD_TYPE_RESOLVED="paper"

detect_java_major_from_jar() {
    local jar="$1"
    [ ! -f "${jar}" ] && return 1
    if command -v unzip >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
        local comp
        comp="$(unzip -p "${jar}" version.json 2>/dev/null | jq -r '.java_component // empty' 2>/dev/null || true)"
        case "${comp}" in
            java-runtime-epsilon) printf '25'; return 0 ;;
            java-runtime-delta)   printf '21'; return 0 ;;
            java-runtime-gamma)   printf '17'; return 0 ;;
            java-runtime-beta|java-runtime-alpha) printf '17'; return 0 ;;
            jre-legacy)           printf '8';  return 0 ;;
        esac
    fi
    return 1
}

infer_java_major() {
    local ver="${1:-}"
    if [[ "${ver}" =~ ^([0-9]{2})\. ]] && [ "${BASH_REMATCH[1]}" -ge 26 ]; then
        printf '25'
        return 0
    fi
    if [[ "${ver}" =~ ^1\.([0-9]+)(\.([0-9]+))? ]]; then
        local minor="${BASH_REMATCH[1]}"
        local patch="${BASH_REMATCH[3]:-0}"
        if [ "${minor}" -ge 21 ] || { [ "${minor}" -eq 20 ] && [ "${patch}" -ge 5 ]; }; then
            printf '21'
        elif [ "${minor}" -ge 17 ]; then
            printf '17'
        else
            printf '8'
        fi
        return 0
    fi
    printf '21'
}

select_java_binary() {
    local requested="${JAVA_VERSION:-auto}"
    local major=""

    if [ -n "${requested}" ] && [ "${requested,,}" != "auto" ]; then
        major="${requested}"
    else
        major="$(read_meta_field "${META_FILE}" "java_major")"
        if [ -z "${major}" ] && [ -n "${DETECTED_JAR:-}" ]; then
            major="$(detect_java_major_from_jar "${DETECTED_JAR}" || true)"
        fi
        if [ -z "${major}" ]; then
            local mc_ver="${MINECRAFT_VERSION:-}"
            [ -z "${mc_ver}" ] || [ "${mc_ver,,}" = "latest" ] && mc_ver="$(read_meta_field "${META_FILE}" "minecraft_version")"
            if [ -n "${mc_ver}" ] && [ "${mc_ver,,}" != "latest" ] && [ "${mc_ver}" != "unknown" ]; then
                major="$(infer_java_major "${mc_ver}")"
            else
                major="21"
            fi
        fi
    fi

    if [ -x "${JAVA_BASE_DIR}/${major}/bin/java" ]; then
        export JAVA_HOME="${JAVA_BASE_DIR}/${major}"
        export PATH="${JAVA_HOME}/bin:${PATH}"
        printf '%s/bin/java' "${JAVA_HOME}"
        return 0
    fi

    # Nearest fallback inside multi-Java container
    local fallback
    for fallback in 25 21 17 11 8; do
        if [ "${fallback}" -ge "${major:-21}" ] && [ -x "${JAVA_BASE_DIR}/${fallback}/bin/java" ]; then
            log_warn "Java ${major} not found at ${JAVA_BASE_DIR}/${major}; falling back to Java ${fallback}."
            export JAVA_HOME="${JAVA_BASE_DIR}/${fallback}"
            export PATH="${JAVA_HOME}/bin:${PATH}"
            printf '%s/bin/java' "${JAVA_HOME}"
            return 0
        fi
    done

    if command -v java >/dev/null 2>&1; then
        command -v java
        return 0
    fi

    log_error "No Java runtime found (requested Java ${major})."
    exit 1
}

detect_launch_target() {
    local requested_jar="${SERVER_JARFILE:-server.jar}"
    LAUNCH_MODE=""
    DETECTED_JAR=""
    DETECTED_UNIX_ARGS=""

    # 1. Explicit Forge/NeoForge unix_args recorded in metadata when JAR isn't present
    local meta_unix
    meta_unix="$(read_meta_field "${META_FILE}" "unix_args")"
    if { [ "${BUILD_TYPE_RESOLVED}" = "forge" ] || [ "${BUILD_TYPE_RESOLVED}" = "neoforge" ]; } && [ -n "${meta_unix}" ] && [ -f "${meta_unix}" ]; then
        LAUNCH_MODE="unix_args"
        DETECTED_UNIX_ARGS="${meta_unix}"
        return 0
    fi

    # 2. User-configured SERVER_JARFILE
    if [ -f "${requested_jar}" ] && [ -s "${requested_jar}" ]; then
        LAUNCH_MODE="jar"
        DETECTED_JAR="${requested_jar}"
        return 0
    fi

    # 3. Auto-detect modern Forge / NeoForge unix_args.txt
    local found_args=""
    found_args="$(find libraries/net/neoforged/neoforge libraries/net/minecraftforge/forge -name 'unix_args.txt' 2>/dev/null | sort -V | tail -n 1 || true)"
    if [ -n "${found_args}" ] && [ -f "${found_args}" ]; then
        LAUNCH_MODE="unix_args"
        DETECTED_UNIX_ARGS="${found_args}"
        return 0
    fi

    # 4. Auto-detect common JAR names
    local candidate
    for candidate in server.jar paper.jar purpur.jar spigot.jar fabric-server-launch.jar velocity.jar geyser.jar; do
        if [ -f "${candidate}" ] && [ -s "${candidate}" ]; then
            LAUNCH_MODE="jar"
            DETECTED_JAR="${candidate}"
            return 0
        fi
    done

    candidate="$(find . -maxdepth 1 -type f -name '*.jar' ! -name '*installer*' ! -name 'BuildTools*' | sort | head -n 1 || true)"
    if [ -n "${candidate}" ]; then
        LAUNCH_MODE="jar"
        DETECTED_JAR="${candidate#./}"
        return 0
    fi

    log_error "No server JAR or Forge/NeoForge unix_args.txt found in ${SERVER_DIR}. Reinstall the server or verify SERVER_JARFILE."
    exit 1
}

sync_java_config() {
    local is_proxy="false"
    if [ "${BUILD_TYPE_RESOLVED}" = "velocity" ] || [ "${BUILD_TYPE_RESOLVED}" = "geyser" ]; then
        is_proxy="true"
    fi

    [ "${is_proxy}" = "true" ] && return 0

    local eula_enabled
    eula_enabled="$(normalize_bool "${EULA:-false}")"
    if [ "${eula_enabled}" = "true" ]; then
        if [ ! -f "eula.txt" ] || ! grep -qE '^eula=true\s*$' "eula.txt"; then
            printf 'eula=true\n' > "eula.txt"
            log_info "Accepted Mojang EULA in eula.txt (EULA=${EULA})."
        fi
    else
        if [ ! -f "eula.txt" ]; then
            printf 'eula=false\n' > "eula.txt"
        fi
        if ! grep -qE '^eula=true\s*$' "eula.txt"; then
            log_error "Mojang EULA has not been accepted. Set EULA=true in Startup variables (or accept eula.txt) to start the server."
            exit 1
        fi
    fi

    local props="server.properties"
    # Always enforce Pterodactyl allocation port
    upsert_property "${props}" "server-port" "${SERVER_PORT:-25565}"

    local sync_cfg
    sync_cfg="$(normalize_bool "${SYNC_CONFIG_ON_START:-true}")"
    if [ "${sync_cfg}" = "true" ] || [ ! -f "${props}" ]; then
        upsert_property "${props}" "online-mode" "$(normalize_bool "${ONLINE_MODE:-true}")"
        upsert_property "${props}" "max-players" "${MAX_PLAYERS:-20}"
        upsert_property "${props}" "view-distance" "${VIEW_DISTANCE:-10}"
        upsert_property "${props}" "simulation-distance" "${SIMULATION_DISTANCE:-10}"
        upsert_property "${props}" "difficulty" "${DIFFICULTY:-normal}"
        upsert_property "${props}" "gamemode" "${GAMEMODE:-survival}"
        upsert_property "${props}" "pvp" "$(normalize_bool "${PVP:-true}")"
        upsert_property "${props}" "motd" "${MOTD:-A Minecraft Server powered by ArixByte}"
        upsert_property "${props}" "allow-flight" "$(normalize_bool "${ALLOW_FLIGHT:-false}")"
    fi
}

compute_heap_mb() {
    local total_mb="${SERVER_MEMORY:-1024}"
    if ! [[ "${total_mb}" =~ ^[0-9]+$ ]] || [ "${total_mb}" -le 0 ]; then
        total_mb=1024
    fi

    local raw_mode
    raw_mode="$(normalize_bool "${USE_RAW_SERVER_MEMORY:-false}")"
    if [ "${raw_mode}" = "true" ] || [ "${total_mb}" -le 512 ]; then
        printf '%s' "${total_mb}"
        return 0
    fi

    # Reserve 15% (clamped between 128 MB and 1024 MB) for JVM metaspace, native buffers, and OS overhead
    local overhead=$(( total_mb * 15 / 100 ))
    [ "${overhead}" -lt 128 ] && overhead=128
    [ "${overhead}" -gt 1024 ] && overhead=1024

    local heap=$(( total_mb - overhead ))
    [ "${heap}" -lt 256 ] && heap=256
    printf '%s' "${heap}"
}

has_geyser_installed() {
    if [ "${BUILD_TYPE_RESOLVED}" = "geyser" ] || [ "$(normalize_bool "${INSTALL_GEYSER:-false}")" = "true" ]; then
        return 0
    fi
    compgen -G "${SERVER_DIR}/plugins/[Gg]eyser*.jar" >/dev/null 2>&1 && return 0
    compgen -G "${SERVER_DIR}/mods/[Gg]eyser*.jar" >/dev/null 2>&1 && return 0
    return 1
}

configure_geyser_env() {
    has_geyser_installed || return 0

    local g_port="${CROSSPLAY_PORT:-${GEYSER_PORT:-}}"
    local g_transport="${CROSSPLAY_TRANSPORT:-${GEYSER_TRANSPORT:-nethernet}}"
    local g_adv="${CROSSPLAY_ADVERTISE_ADDRESS:-${GEYSER_ADVERTISE_ADDRESS:-}}"

    # Prevent Geyser's EnvironmentOverrides from warning on non-Geyser GEYSER_* variables
    unset GEYSER_PORT GEYSER_TRANSPORT GEYSER_ADVERTISE_ADDRESS

    if [ "${BUILD_TYPE_RESOLVED}" = "geyser" ] && [ -z "${g_port}" ]; then
        g_port="${SERVER_PORT:-19132}"
    fi

    if [ -n "${g_port}" ]; then
        if [ "${g_port}" = "${SERVER_PORT:-25565}" ] && [ "${BUILD_TYPE_RESOLVED}" != "geyser" ] && [ "${BUILD_TYPE_RESOLVED}" != "velocity" ]; then
            log_warn "CROSSPLAY_PORT (${g_port}) matches Java SERVER_PORT (${SERVER_PORT:-25565}). NetherNet TCP signaling conflicts with Java TCP on the same port; assign a second Pterodactyl allocation (TCP+UDP) for Geyser."
        fi
        export GEYSER_BEDROCK_PORT="${g_port}"
        export GEYSER_BEDROCK_CLONE_REMOTE_PORT="false"
        export GEYSER_BEDROCK_TRANSPORT="${g_transport}"
        if [ -n "${CROSSPLAY_WEBRTC_PORT:-}" ]; then
            export GEYSER_BEDROCK_WEBRTC_PORT="${CROSSPLAY_WEBRTC_PORT}"
        fi

        if [ -z "${g_adv}" ]; then
            local public_ip=""
            public_ip="$(resolve_public_ipv4 || true)"
            if [ -n "${public_ip}" ]; then
                g_adv="${public_ip}:${g_port}"
            fi
        fi
        if [ -n "${g_adv}" ]; then
            export GEYSER_BEDROCK_SIGNALING_ADVERTISE_ADDRESSES="${g_adv}"
            log_info "Configured GeyserMC: port=${g_port}, transport=${GEYSER_BEDROCK_TRANSPORT}, advertise=${g_adv}"
        else
            log_info "Configured GeyserMC: port=${g_port}, transport=${GEYSER_BEDROCK_TRANSPORT}"
        fi
    else
        log_warn "GeyserMC is installed, but CROSSPLAY_PORT is not set (Geyser defaults to 19132). Add a second Pterodactyl port allocation (TCP+UDP) and set CROSSPLAY_PORT so Bedrock NetherNet clients can connect."
    fi
}

main() {
    detect_launch_target
    sync_java_config
    configure_geyser_env

    local java_bin
    java_bin="$(select_java_binary)"

    local heap_mb xms_mb
    heap_mb="$(compute_heap_mb)"
    xms_mb="${JVM_INITIAL_MEMORY:-128}"
    if ! [[ "${xms_mb}" =~ ^[0-9]+$ ]] || [ "${xms_mb}" -gt "${heap_mb}" ]; then
        xms_mb="${heap_mb}"
    fi

    local jvm_args=()
    jvm_args+=("-Xms${xms_mb}M" "-Xmx${heap_mb}M")
    jvm_args+=("-Dterminal.jline=false" "-Dterminal.ansi=true")

    if [ "$(normalize_bool "${USE_AIKAR_FLAGS:-false}")" = "true" ]; then
        jvm_args+=(
            "-XX:+UseG1GC"
            "-XX:+ParallelRefProcEnabled"
            "-XX:MaxGCPauseMillis=200"
            "-XX:+UnlockExperimentalVMOptions"
            "-XX:+DisableExplicitGC"
            "-XX:+AlwaysPreTouch"
            "-XX:G1NewSizePercent=30"
            "-XX:G1MaxNewSizePercent=40"
            "-XX:G1HeapRegionSize=8M"
            "-XX:G1ReservePercent=20"
            "-XX:G1HeapWastePercent=5"
            "-XX:G1MixedGCCountTarget=4"
            "-XX:InitiatingHeapOccupancyPercent=15"
            "-XX:G1MixedGCLiveThresholdPercent=90"
            "-XX:G1RSetUpdatingPauseTimePercent=5"
            "-XX:SurvivorRatio=32"
            "-XX:+PerfDisableSharedMem"
            "-XX:MaxTenuringThreshold=1"
            "-Dusing.aikars.flags=https://mcflags.emc.gs"
            "-Daikars.new.flags=true"
        )
    fi

    if [ -n "${JVM_FLAGS:-}" ]; then
        # Split user-supplied JVM flags safely on whitespace
        local extra_flags=()
        read -r -a extra_flags <<< "${JVM_FLAGS}"
        jvm_args+=("${extra_flags[@]}")
    fi

    local stop_cmd="stop"
    local server_args=()
    case "${BUILD_TYPE_RESOLVED}" in
        velocity)
            stop_cmd="end"
            ;;
        geyser)
            stop_cmd="geyser stop"
            ;;
        *)
            server_args+=("nogui")
            ;;
    esac

    log_info "Using Java runtime: $("${java_bin}" -version 2>&1 | head -n 1)"
    log_info "Memory: SERVER_MEMORY=${SERVER_MEMORY:-unset}MB -> -Xms${xms_mb}M -Xmx${heap_mb}M"

    if [ "${LAUNCH_MODE}" = "unix_args" ]; then
        touch user_jvm_args.txt
        log_info "Starting ${BUILD_TYPE_RESOLVED} via @${DETECTED_UNIX_ARGS}"
        run_with_graceful_stop "${stop_cmd}" "${java_bin}" "${jvm_args[@]}" @user_jvm_args.txt "@${DETECTED_UNIX_ARGS}" "${server_args[@]}"
    else
        log_info "Starting ${BUILD_TYPE_RESOLVED} using ${DETECTED_JAR}"
        run_with_graceful_stop "${stop_cmd}" "${java_bin}" "${jvm_args[@]}" -jar "${DETECTED_JAR}" "${server_args[@]}"
    fi
}

main "$@"
