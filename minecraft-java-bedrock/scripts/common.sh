#!/usr/bin/env bash
# Shared helper library for ArixByte Minecraft Java & Bedrock runtime scripts.

log_info()  { printf '[ArixByte][INFO]  %s\n' "$*" >&2; }
log_warn()  { printf '[ArixByte][WARN]  %s\n' "$*" >&2; }
log_error() { printf '[ArixByte][ERROR] %s\n' "$*" >&2; }

normalize_bool() {
    local val
    val="$(printf '%s' "${1:-}" | tr '[:upper:]' '[:lower:]' | xargs)"
    case "${val}" in
        1|true|yes|on|enabled)       printf 'true' ;;
        0|false|no|off|disabled|"")  printf 'false' ;;
        *) printf 'false' ;;
    esac
}

upsert_property() {
    local file="$1"
    local key="$2"
    local value="$3"

    [ -z "${key}" ] && return 0
    touch "${file}"

    PROP_KEY="${key}" PROP_VAL="${value}" awk '
        BEGIN {
            k = ENVIRON["PROP_KEY"]
            v = ENVIRON["PROP_VAL"]
            found = 0
        }
        index($0, k "=") == 1 {
            print k "=" v
            found = 1
            next
        }
        { print }
        END {
            if (!found) {
                print k "=" v
            }
        }
    ' "${file}" > "${file}.tmp" && mv -f "${file}.tmp" "${file}"
}

read_meta_field() {
    local meta_file="$1"
    local field="$2"
    if [ -f "${meta_file}" ] && command -v jq >/dev/null 2>&1; then
        jq -r --arg f "${field}" '.[$f] // empty' "${meta_file}" 2>/dev/null || true
    fi
}

# Run a server command with bidirectional stdin forwarding and graceful SIGTERM/SIGINT shutdown.
# Usage: run_with_graceful_stop <stop_command> <cmd> [args...]
run_with_graceful_stop() {
    local stop_cmd="$1"
    shift

    local fifo
    fifo="$(mktemp -u /tmp/arixbyte-stdin.XXXXXX)"
    mkfifo "${fifo}"

    # Open read-write FD 3 on the FIFO so EOF is never sent prematurely, then unlink path
    exec 3<>"${fifo}"
    rm -f "${fifo}"

    "$@" <&3 3>&- &
    local child_pid=$!

    # Duplicate FD 0 to FD 4 because non-interactive bash redirects backgrounded jobs' stdin to /dev/null
    exec 4<&0

    # Forward container stdin (FD 4) to child stdin (FD 3), translating 'stop' if needed
    local fwd_pid=""
    (
        while IFS= read -r line <&4 || [ -n "${line}" ]; do
            if [ "${stop_cmd}" != "stop" ] && [ "${line}" = "stop" ]; then
                printf '%s\n' "${stop_cmd}" >&3 || break
            else
                printf '%s\n' "${line}" >&3 || break
            fi
        done
    ) &
    fwd_pid=$!

    local stopping=0
    handle_signal() {
        local sig="$1"
        if [ "${stopping}" -eq 0 ]; then
            stopping=1
            log_info "Received ${sig}; initiating graceful shutdown with '${stop_cmd}'..."
            printf '%s\n' "${stop_cmd}" >&3 2>/dev/null || kill -TERM "${child_pid}" 2>/dev/null || true
        fi
    }

    trap 'handle_signal SIGTERM' TERM
    trap 'handle_signal SIGINT' INT

    local exit_code=0
    while kill -0 "${child_pid}" 2>/dev/null; do
        wait "${child_pid}" && exit_code=$? || exit_code=$?
        # If wait returned due to trapped signal (>128) while child still lives, keep waiting
        if kill -0 "${child_pid}" 2>/dev/null; then
            continue
        fi
        break
    done

    trap - TERM INT
    kill "${fwd_pid}" 2>/dev/null || true
    exec 3>&- 2>/dev/null || true
    exec 4<&- 2>/dev/null || true
    wait "${fwd_pid}" 2>/dev/null || true

    return "${exit_code}"
}
