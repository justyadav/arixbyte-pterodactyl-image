#!/usr/bin/env bash
# ArixByte Minecraft Java & Bedrock Unified Installer Script
# Compatible with Pterodactyl Wings installation containers and standalone testing.

set -Eeuo pipefail

INSTALL_DIR="${INSTALL_DIR:-/mnt/server}"
JAVA_BASE_DIR="${JAVA_BASE_DIR:-/opt/java}"
UA_API="ArixByte-Pterodactyl-Egg/1.0 (https://arixbyte.com)"
UA_BROWSER="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"

TMP_WORK="$(mktemp -d /tmp/arixbyte-install.XXXXXX)"
cleanup() {
    rm -rf "${TMP_WORK}"
}
trap cleanup EXIT

log_info()  { printf '[ArixByte][INFO]  %s\n' "$*" >&2; }
log_warn()  { printf '[ArixByte][WARN]  %s\n' "$*" >&2; }
log_error() { printf '[ArixByte][ERROR] %s\n' "$*" >&2; }
die()       { log_error "$*"; exit 1; }

on_err() {
    local line="$1"
    log_error "Installation failed unexpectedly at line ${line}."
}
trap 'on_err $LINENO' ERR

normalize_bool() {
    local val
    val="$(printf '%s' "${1:-}" | tr '[:upper:]' '[:lower:]' | xargs)"
    case "${val}" in
        1|true|yes|on|enabled)  printf 'true' ;;
        0|false|no|off|disabled|"") printf 'false' ;;
        *) printf 'false' ;;
    esac
}

ensure_dependencies() {
    local missing=()
    local cmd
    for cmd in curl jq unzip git awk sha256sum sha1sum; do
        if ! command -v "${cmd}" >/dev/null 2>&1; then
            missing+=("${cmd}")
        fi
    done

    if [ "${#missing[@]}" -eq 0 ]; then
        return 0
    fi

    if [ "$(id -u)" -ne 0 ]; then
        die "Missing required tools (${missing[*]}) and not running as root to install them."
    fi

    log_info "Installing missing installer dependencies: ${missing[*]}..."
    export DEBIAN_FRONTEND=noninteractive
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update -qq
        apt-get install -y -qq --no-install-recommends \
            ca-certificates curl jq unzip git gawk coreutils >/dev/null
        rm -rf /var/lib/apt/lists/*
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache ca-certificates curl jq unzip git gawk coreutils >/dev/null
    else
        die "Unsupported package manager. Cannot install missing tools: ${missing[*]}"
    fi
}

download_file() {
    local url="$1"
    local dest="$2"
    local ua="${3:-${UA_API}}"
    local tmp_file="${TMP_WORK}/dl-$(date +%s%N)"

    log_info "Downloading: ${url}"
    if ! curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 15 \
        -H "User-Agent: ${ua}" -o "${tmp_file}" "${url}"; then
        die "Failed to download from ${url}"
    fi

    if [ ! -s "${tmp_file}" ]; then
        die "Downloaded file is empty from ${url}"
    fi

    mkdir -p "$(dirname "${dest}")"
    mv -f "${tmp_file}" "${dest}"
}

verify_checksum() {
    local file="$1"
    local algo="$2"
    local expected="${3:-}"

    if [ -z "${expected}" ] || [ "${expected}" = "null" ]; then
        return 0
    fi

    local actual=""
    case "${algo}" in
        sha256) actual="$(sha256sum "${file}" | awk '{print $1}')" ;;
        sha1)   actual="$(sha1sum "${file}" | awk '{print $1}')" ;;
        md5)    actual="$(md5sum "${file}" | awk '{print $1}')" ;;
        *)      die "Unsupported checksum algorithm: ${algo}" ;;
    esac

    if [ "${actual,,}" != "${expected,,}" ]; then
        die "Checksum mismatch (${algo}) for ${file}: expected ${expected}, got ${actual}"
    fi
    log_info "Verified ${algo} checksum: ${actual}"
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

detect_arch() {
    case "$(uname -m)" in
        x86_64|amd64)  printf 'x64' ;;
        aarch64|arm64) printf 'aarch64' ;;
        *) die "Unsupported CPU architecture: $(uname -m)" ;;
    esac
}

# Infer required Java major version from Minecraft version string
infer_java_major() {
    local mc_ver="$1"
    local explicit_java="${2:-auto}"

    if [ -n "${explicit_java}" ] && [ "${explicit_java,,}" != "auto" ]; then
        printf '%s' "${explicit_java}"
        return 0
    fi

    if [ -z "${mc_ver}" ] || [ "${mc_ver}" = "latest" ]; then
        printf '25'
        return 0
    fi

    # Modern year-based Minecraft versions (e.g., 26.1, 26.2, 26.3, 27.x)
    if [[ "${mc_ver}" =~ ^([0-9]{2})\. ]] && [ "${BASH_REMATCH[1]}" -ge 26 ]; then
        printf '25'
        return 0
    fi

    # Legacy 1.x versions
    if [[ "${mc_ver}" =~ ^1\.([0-9]+)(\.([0-9]+))? ]]; then
        local minor="${BASH_REMATCH[1]}"
        local patch="${BASH_REMATCH[3]:-0}"
        if [ "${minor}" -ge 21 ]; then
            printf '21'
        elif [ "${minor}" -eq 20 ] && [ "${patch}" -ge 5 ]; then
            printf '21'
        elif [ "${minor}" -ge 18 ]; then
            printf '17'
        elif [ "${minor}" -eq 17 ]; then
            printf '17'
        else
            printf '8'
        fi
        return 0
    fi

    printf '21'
}

# Ensure a Java binary (and optionally javac for BuildTools) of the required major version is available
ensure_java_tool() {
    local major="$1"
    local need_jdk="${2:-false}"

    if [ -x "${JAVA_BASE_DIR}/${major}/bin/java" ]; then
        if [ "${need_jdk}" = "false" ] || [ -x "${JAVA_BASE_DIR}/${major}/bin/javac" ]; then
            printf '%s/%s/bin/java' "${JAVA_BASE_DIR}" "${major}"
            return 0
        fi
    fi

    local sys_java
    sys_java="$(command -v java || true)"
    if [ -n "${sys_java}" ]; then
        local ver_out sys_major
        ver_out="$("${sys_java}" -version 2>&1 | head -n 1 || true)"
        if [[ "${ver_out}" =~ \"1\.8\. ]]; then
            sys_major="8"
        elif [[ "${ver_out}" =~ \"([0-9]+) ]]; then
            sys_major="${BASH_REMATCH[1]}"
        else
            sys_major="0"
        fi
        if [ "${sys_major}" = "${major}" ]; then
            if [ "${need_jdk}" = "false" ] || command -v javac >/dev/null 2>&1; then
                printf '%s' "${sys_java}"
                return 0
            fi
        fi
    fi

    local jdk_dir="${TMP_WORK}/jdk-${major}"
    if [ ! -x "${jdk_dir}/bin/java" ]; then
        local arch adoptium_url pkg_type="jre"
        arch="$(detect_arch)"
        [ "${need_jdk}" = "true" ] && pkg_type="jdk"
        adoptium_url="https://api.adoptium.net/v3/binary/latest/${major}/ga/linux/${arch}/${pkg_type}/hotspot/normal/eclipse"
        log_info "Fetching Eclipse Temurin Java ${major} (${pkg_type}) for installer step..."
        local archive="${TMP_WORK}/temurin-${major}.tar.gz"
        download_file "${adoptium_url}" "${archive}" "${UA_API}"
        mkdir -p "${jdk_dir}"
        tar -xzf "${archive}" -C "${jdk_dir}" --strip-components=1
        rm -f "${archive}"
    fi

    printf '%s/bin/java' "${jdk_dir}"
}

fetch_mojang_manifest() {
    local out="${TMP_WORK}/mojang_manifest.json"
    if [ ! -s "${out}" ]; then
        download_file "https://piston-meta.mojang.com/mc/game/version_manifest_v2.json" "${out}" "${UA_API}"
    fi
    printf '%s' "${out}"
}

resolve_mojang_version_info() {
    local requested="$1"
    local manifest
    manifest="$(fetch_mojang_manifest)"

    local resolved="${requested}"
    if [ "${requested,,}" = "latest" ] || [ -z "${requested}" ]; then
        resolved="$(jq -r '.latest.release' "${manifest}")"
    elif [ "${requested,,}" = "snapshot" ] || [ "${requested,,}" = "latest-snapshot" ]; then
        resolved="$(jq -r '.latest.snapshot' "${manifest}")"
    fi

    local ver_url
    ver_url="$(jq -r --arg v "${resolved}" '.versions[] | select(.id == $v) | .url' "${manifest}" | head -n 1)"
    if [ -z "${ver_url}" ] || [ "${ver_url}" = "null" ]; then
        return 1
    fi

    local ver_json="${TMP_WORK}/mojang-${resolved}.json"
    download_file "${ver_url}" "${ver_json}" "${UA_API}"
    printf '%s|%s' "${resolved}" "${ver_json}"
}

resolve_java_major_for_mc() {
    local mc_ver="$1"
    local explicit_java="${2:-auto}"
    if [ -n "${explicit_java}" ] && [ "${explicit_java,,}" != "auto" ]; then
        printf '%s' "${explicit_java}"
        return 0
    fi

    local info mj_java=""
    if info="$(resolve_mojang_version_info "${mc_ver}" 2>/dev/null || true)" && [ -n "${info}" ]; then
        mj_java="$(jq -r '.javaVersion.majorVersion // empty' "${info#*|}")"
    fi
    if [ -n "${mj_java}" ]; then
        printf '%s' "${mj_java}"
    else
        infer_java_major "${mc_ver}" "auto"
    fi
}

install_papermc_project() {
    local project="$1"
    local req_ver="$2"
    local dest_jar="$3"
    local api_base="https://fill.papermc.io/v3/projects/${project}"
    local proj_json="${TMP_WORK}/${project}_project.json"

    download_file "${api_base}" "${proj_json}" "${UA_API}"

    local mc_ver="${req_ver}"
    if [ -z "${mc_ver}" ] || [ "${mc_ver,,}" = "latest" ]; then
        mc_ver="$(jq -r '
            [.versions | to_entries[] | .value[]]
            | (map(select(test("^[0-9]+(\\.[0-9]+)+$"))) | first) // first
        ' "${proj_json}")"
        if [ -z "${mc_ver}" ] || [ "${mc_ver}" = "null" ]; then
            die "Unable to determine latest ${project} version."
        fi
        log_info "Resolved latest ${project} version: ${mc_ver}"
    else
        local exists
        exists="$(jq -r --arg v "${mc_ver}" '[.versions | to_entries[] | .value[]] | index($v) != null' "${proj_json}")"
        if [ "${exists}" != "true" ]; then
            local available
            available="$(jq -r '[.versions | to_entries[] | .value[]] | .[0:15] | join(", ")' "${proj_json}")"
            die "Requested ${project} version '${mc_ver}' was not found. Recent available versions: ${available}"
        fi
    fi

    local builds_json="${TMP_WORK}/${project}_${mc_ver}_builds.json"
    download_file "${api_base}/versions/${mc_ver}/builds" "${builds_json}" "${UA_API}"

    local build_id="${BUILD_NUMBER:-latest}"
    local build_obj
    if [ -z "${build_id}" ] || [ "${build_id,,}" = "latest" ]; then
        build_obj="$(jq -c '
            (map(select(.channel == "STABLE")) | first)
            // first
            // empty
        ' "${builds_json}")"
    else
        build_obj="$(jq -c --argjson b "${build_id}" 'map(select(.id == $b)) | first // empty' "${builds_json}")"
    fi

    if [ -z "${build_obj}" ]; then
        die "No builds found for ${project} ${mc_ver} (build=${build_id})."
    fi

    local resolved_build channel dl_url dl_sha256
    resolved_build="$(printf '%s' "${build_obj}" | jq -r '.id')"
    channel="$(printf '%s' "${build_obj}" | jq -r '.channel')"
    dl_url="$(printf '%s' "${build_obj}" | jq -r '.downloads["server:default"].url')"
    dl_sha256="$(printf '%s' "${build_obj}" | jq -r '.downloads["server:default"].checksums.sha256 // empty')"

    if [ -z "${dl_url}" ] || [ "${dl_url}" = "null" ]; then
        die "No server download URL in ${project} build ${resolved_build}."
    fi
    if [ "${channel}" != "STABLE" ]; then
        log_warn "Using ${project} ${mc_ver} build #${resolved_build} (channel=${channel})."
    fi

    download_file "${dl_url}" "${dest_jar}" "${UA_API}"
    verify_checksum "${dest_jar}" "sha256" "${dl_sha256}"

    RESOLVED_MC_VERSION="${mc_ver}"
    if [ "${project}" = "velocity" ]; then
        RESOLVED_JAVA_MAJOR="21"
    else
        RESOLVED_JAVA_MAJOR="$(resolve_java_major_for_mc "${mc_ver}" "auto")"
    fi
}

install_purpur() {
    local req_ver="$1"
    local dest_jar="$2"
    local proj_json="${TMP_WORK}/purpur_project.json"
    download_file "https://api.purpurmc.org/v2/purpur" "${proj_json}" "${UA_API}"

    local mc_ver="${req_ver}"
    if [ -z "${mc_ver}" ] || [ "${mc_ver,,}" = "latest" ]; then
        mc_ver="$(jq -r '.metadata.current // (.versions | last)' "${proj_json}")"
        log_info "Resolved latest Purpur version: ${mc_ver}"
    else
        local exists
        exists="$(jq -r --arg v "${mc_ver}" '.versions | index($v) != null' "${proj_json}")"
        if [ "${exists}" != "true" ]; then
            local available
            available="$(jq -r '.versions | reverse | .[0:15] | join(", ")' "${proj_json}")"
            die "Requested Purpur version '${mc_ver}' was not found. Recent available versions: ${available}"
        fi
    fi

    local build="${BUILD_NUMBER:-latest}"
    if [ -z "${build}" ]; then
        build="latest"
    fi
    local build_meta="${TMP_WORK}/purpur_${mc_ver}_${build}.json"
    download_file "https://api.purpurmc.org/v2/purpur/${mc_ver}/${build}" "${build_meta}" "${UA_API}"

    local md5_expected
    md5_expected="$(jq -r '.md5 // empty' "${build_meta}")"
    download_file "https://api.purpurmc.org/v2/purpur/${mc_ver}/${build}/download" "${dest_jar}" "${UA_API}"
    verify_checksum "${dest_jar}" "md5" "${md5_expected}"

    RESOLVED_MC_VERSION="${mc_ver}"
    RESOLVED_JAVA_MAJOR="$(resolve_java_major_for_mc "${mc_ver}" "auto")"
}

install_vanilla() {
    local req_ver="$1"
    local dest_jar="$2"
    local info
    if ! info="$(resolve_mojang_version_info "${req_ver}")"; then
        die "Requested Vanilla version '${req_ver}' was not found in Mojang's manifest."
    fi

    local mc_ver="${info%%|*}"
    local ver_json="${info#*|}"
    local dl_url dl_sha1
    dl_url="$(jq -r '.downloads.server.url // empty' "${ver_json}")"
    dl_sha1="$(jq -r '.downloads.server.sha1 // empty' "${ver_json}")"
    if [ -z "${dl_url}" ]; then
        die "Vanilla version '${mc_ver}' does not provide a server JAR."
    fi

    download_file "${dl_url}" "${dest_jar}" "${UA_API}"
    verify_checksum "${dest_jar}" "sha1" "${dl_sha1}"

    RESOLVED_MC_VERSION="${mc_ver}"
    RESOLVED_JAVA_MAJOR="$(jq -r '.javaVersion.majorVersion // empty' "${ver_json}")"
    if [ -z "${RESOLVED_JAVA_MAJOR:-}" ]; then
        RESOLVED_JAVA_MAJOR="$(infer_java_major "${mc_ver}" "auto")"
    fi
}

install_fabric() {
    local req_ver="$1"
    local dest_jar="$2"
    local games_json="${TMP_WORK}/fabric_games.json"
    local loaders_json="${TMP_WORK}/fabric_loaders.json"
    local installers_json="${TMP_WORK}/fabric_installers.json"

    download_file "https://meta.fabricmc.net/v2/versions/game" "${games_json}" "${UA_API}"
    download_file "https://meta.fabricmc.net/v2/versions/loader" "${loaders_json}" "${UA_API}"
    download_file "https://meta.fabricmc.net/v2/versions/installer" "${installers_json}" "${UA_API}"

    local mc_ver="${req_ver}"
    if [ -z "${mc_ver}" ] || [ "${mc_ver,,}" = "latest" ]; then
        mc_ver="$(jq -r 'map(select(.stable == true)) | first | .version' "${games_json}")"
        log_info "Resolved latest Fabric-supported Minecraft version: ${mc_ver}"
    else
        local exists
        exists="$(jq -r --arg v "${mc_ver}" 'map(select(.version == $v)) | length > 0' "${games_json}")"
        if [ "${exists}" != "true" ]; then
            die "Requested Minecraft version '${mc_ver}' is not supported by Fabric."
        fi
    fi

    local loader_ver="${LOADER_VERSION:-latest}"
    if [ -z "${loader_ver}" ] || [ "${loader_ver,,}" = "latest" ]; then
        loader_ver="$(jq -r '(map(select(.stable == true)) | first | .version) // (first | .version)' "${loaders_json}")"
    else
        local l_exists
        l_exists="$(jq -r --arg v "${loader_ver}" 'map(select(.version == $v)) | length > 0' "${loaders_json}")"
        if [ "${l_exists}" != "true" ]; then
            die "Requested Fabric Loader version '${loader_ver}' was not found."
        fi
    fi

    local installer_ver
    installer_ver="$(jq -r '(map(select(.stable == true)) | first | .version) // (first | .version)' "${installers_json}")"

    local dl_url="https://meta.fabricmc.net/v2/versions/loader/${mc_ver}/${loader_ver}/${installer_ver}/server/jar"
    download_file "${dl_url}" "${dest_jar}" "${UA_API}"

    RESOLVED_MC_VERSION="${mc_ver}"
    RESOLVED_JAVA_MAJOR="$(resolve_java_major_for_mc "${mc_ver}" "auto")"
}

install_spigot() {
    local req_ver="$1"
    local dest_jar="$2"
    local mc_ver="${req_ver}"

    if [ -z "${mc_ver}" ] || [ "${mc_ver,,}" = "latest" ]; then
        local manifest
        manifest="$(fetch_mojang_manifest)"
        mc_ver="$(jq -r '.latest.release' "${manifest}")"
        log_info "Resolved latest Minecraft release for Spigot BuildTools: ${mc_ver}"
    fi

    local req_java
    req_java="$(resolve_java_major_for_mc "${mc_ver}" "${JAVA_VERSION:-auto}")"

    local java_bin
    java_bin="$(ensure_java_tool "${req_java}" "true")"
    local bt_dir="${TMP_WORK}/buildtools"
    mkdir -p "${bt_dir}"
    download_file "https://hub.spigotmc.org/jenkins/job/BuildTools/lastSuccessfulBuild/artifact/target/BuildTools.jar" \
        "${bt_dir}/BuildTools.jar" "${UA_API}"

    log_info "Compiling Spigot ${mc_ver} with official BuildTools (Java ${req_java})..."
    local bt_out="${TMP_WORK}/spigot-out"
    mkdir -p "${bt_out}"
    (
        cd "${bt_dir}"
        PATH="$(dirname "${java_bin}"):${PATH}" "${java_bin}" -Xmx1536M -jar BuildTools.jar \
            --rev "${mc_ver}" --compile spigot --output-dir "${bt_out}"
    ) || die "Spigot BuildTools failed for version '${mc_ver}'. Verify that Spigot supports this Minecraft version."

    local built_jar
    built_jar="$(find "${bt_out}" -maxdepth 1 -type f -name 'spigot-*.jar' | head -n 1)"
    [ -z "${built_jar}" ] && die "BuildTools finished but no spigot-*.jar was generated."
    mv -f "${built_jar}" "${dest_jar}"

    RESOLVED_MC_VERSION="${mc_ver}"
    RESOLVED_JAVA_MAJOR="${req_java}"
}

install_forge() {
    local req_ver="$1"
    local promos_json="${TMP_WORK}/forge_promos.json"
    download_file "https://files.minecraftforge.net/net/minecraftforge/forge/promotions_slim.json" "${promos_json}" "${UA_API}"

    local mc_ver="${req_ver}"
    if [ -z "${mc_ver}" ] || [ "${mc_ver,,}" = "latest" ]; then
        local manifest
        manifest="$(fetch_mojang_manifest)"
        mc_ver="$(jq -r '.latest.release' "${manifest}")"
        local has_promo
        has_promo="$(jq -r --arg v "${mc_ver}" '.promos[$v + "-recommended"] // .promos[$v + "-latest"] // empty' "${promos_json}")"
        if [ -z "${has_promo}" ]; then
            mc_ver="$(jq -r '
                [.promos | keys[] | capture("^(?<mc>.+)-(recommended|latest)$").mc]
                | unique | last
            ' "${promos_json}")"
        fi
        log_info "Resolved latest Forge-supported Minecraft version: ${mc_ver}"
    fi

    local forge_ver="${LOADER_VERSION:-latest}"
    if [ -z "${forge_ver}" ] || [ "${forge_ver,,}" = "latest" ]; then
        forge_ver="$(jq -r --arg v "${mc_ver}" '.promos[$v + "-recommended"] // .promos[$v + "-latest"] // empty' "${promos_json}")"
        [ -z "${forge_ver}" ] && die "No Forge release found for Minecraft version '${mc_ver}'."
    fi

    local installer_url="https://maven.minecraftforge.net/net/minecraftforge/forge/${mc_ver}-${forge_ver}/forge-${mc_ver}-${forge_ver}-installer.jar"
    local installer_jar="${TMP_WORK}/forge-installer.jar"
    download_file "${installer_url}" "${installer_jar}" "${UA_API}"

    local req_java
    req_java="$(resolve_java_major_for_mc "${mc_ver}" "${JAVA_VERSION:-auto}")"

    local java_bin
    java_bin="$(ensure_java_tool "${req_java}" "false")"

    log_info "Running Forge ${mc_ver}-${forge_ver} server installer (Java ${req_java})..."
    (
        cd "${INSTALL_DIR}"
        "${java_bin}" -jar "${installer_jar}" --installServer
    ) || die "Forge installer failed for ${mc_ver}-${forge_ver}."

    rm -f "${INSTALL_DIR}/forge-${mc_ver}-${forge_ver}-installer.jar.log"

    local unix_args
    unix_args="$(find "${INSTALL_DIR}/libraries/net/minecraftforge/forge" -name 'unix_args.txt' 2>/dev/null | sort -V | tail -n 1 || true)"
    if [ -n "${unix_args}" ]; then
        RESOLVED_UNIX_ARGS="${unix_args#${INSTALL_DIR}/}"
        log_info "Detected modern Forge unix_args: ${RESOLVED_UNIX_ARGS}"
    else
        local legacy_jar
        legacy_jar="$(find "${INSTALL_DIR}" -maxdepth 1 -type f \( -name "forge-${mc_ver}-${forge_ver}*.jar" ! -name "*installer*" \) | head -n 1 || true)"
        if [ -z "${legacy_jar}" ]; then
            die "Forge installation completed but neither unix_args.txt nor server JAR was found."
        fi
        cp -f "${legacy_jar}" "${INSTALL_DIR}/${SERVER_JARFILE}"
    fi

    RESOLVED_MC_VERSION="${mc_ver}"
    RESOLVED_JAVA_MAJOR="${req_java}"
}

install_neoforge() {
    local req_ver="$1"
    local nf_json="${TMP_WORK}/neoforge_versions.json"
    download_file "https://maven.neoforged.net/api/maven/versions/releases/net/neoforged/neoforge" "${nf_json}" "${UA_API}"

    local mc_ver="${req_ver}"
    local prefix=""
    if [ -z "${mc_ver}" ] || [ "${mc_ver,,}" = "latest" ]; then
        local manifest
        manifest="$(fetch_mojang_manifest)"
        mc_ver="$(jq -r '.latest.release' "${manifest}")"
    fi

    if [[ "${mc_ver}" =~ ^1\.(.+)$ ]]; then
        prefix="${BASH_REMATCH[1]}."
    else
        prefix="${mc_ver}."
    fi

    local nf_ver="${LOADER_VERSION:-latest}"
    if [ -z "${nf_ver}" ] || [ "${nf_ver,,}" = "latest" ]; then
        nf_ver="$(jq -r --arg p "${prefix}" '
            [.versions[] | select(startswith($p))]
            | (map(select((contains("beta") or contains("alpha")) | not)) | last)
              // last
              // empty
        ' "${nf_json}")"
        if [ -z "${nf_ver}" ] && [ "${req_ver,,}" = "latest" ]; then
            nf_ver="$(jq -r '[.versions[] | select((contains("beta") or contains("alpha")) | not)] | last // (.versions | last)' "${nf_json}")"
        fi
        if [ -z "${nf_ver}" ]; then
            die "No NeoForge version found matching Minecraft '${mc_ver}' (prefix '${prefix}')."
        fi
    fi

    log_info "Resolved NeoForge version: ${nf_ver} (Minecraft ${mc_ver})"
    local installer_url="https://maven.neoforged.net/releases/net/neoforged/neoforge/${nf_ver}/neoforge-${nf_ver}-installer.jar"
    local installer_jar="${TMP_WORK}/neoforge-installer.jar"
    download_file "${installer_url}" "${installer_jar}" "${UA_API}"

    local req_java
    req_java="$(resolve_java_major_for_mc "${mc_ver}" "${JAVA_VERSION:-auto}")"

    local java_bin
    java_bin="$(ensure_java_tool "${req_java}" "false")"

    log_info "Running NeoForge ${nf_ver} server installer (Java ${req_java})..."
    (
        cd "${INSTALL_DIR}"
        "${java_bin}" -jar "${installer_jar}" --installServer
    ) || die "NeoForge installer failed for ${nf_ver}."

    local unix_args
    unix_args="$(find "${INSTALL_DIR}/libraries/net/neoforged/neoforge/${nf_ver}" -name 'unix_args.txt' 2>/dev/null | head -n 1 || true)"
    if [ -z "${unix_args}" ]; then
        unix_args="$(find "${INSTALL_DIR}/libraries/net/neoforged/neoforge" -name 'unix_args.txt' 2>/dev/null | sort -V | tail -n 1 || true)"
    fi
    if [ -z "${unix_args}" ]; then
        die "NeoForge installer finished but unix_args.txt was not found."
    fi

    RESOLVED_UNIX_ARGS="${unix_args#${INSTALL_DIR}/}"
    RESOLVED_MC_VERSION="${mc_ver}"
    RESOLVED_JAVA_MAJOR="${req_java}"
}

install_geyser_standalone() {
    local dest_jar="$1"
    local build_json="${TMP_WORK}/geyser_build.json"
    download_file "https://download.geysermc.org/v2/projects/geyser/versions/latest/builds/latest" "${build_json}" "${UA_API}"

    local sha256
    sha256="$(jq -r '.downloads.standalone.sha256 // empty' "${build_json}")"
    download_file "https://download.geysermc.org/v2/projects/geyser/versions/latest/builds/latest/downloads/standalone" "${dest_jar}" "${UA_API}"
    verify_checksum "${dest_jar}" "sha256" "${sha256}"

    RESOLVED_MC_VERSION="$(jq -r '.version // "latest"' "${build_json}")"
    RESOLVED_JAVA_MAJOR="21"
}

install_geyser_addon() {
    local build_type="$1"
    local install_geyser install_floodgate
    install_geyser="$(normalize_bool "${INSTALL_GEYSER:-0}")"
    install_floodgate="$(normalize_bool "${INSTALL_FLOODGATE:-0}")"

    if [ "${install_geyser}" != "true" ] && [ "${install_floodgate}" != "true" ]; then
        return 0
    fi

    local platform="" target_dir=""
    case "${build_type}" in
        paper|purpur|spigot) platform="spigot";   target_dir="${INSTALL_DIR}/plugins" ;;
        velocity)            platform="velocity"; target_dir="${INSTALL_DIR}/plugins" ;;
        fabric)              platform="fabric";   target_dir="${INSTALL_DIR}/mods" ;;
        neoforge)            platform="neoforge"; target_dir="${INSTALL_DIR}/mods" ;;
        *)
            log_warn "GeyserMC/Floodgate addon auto-install is not applicable for build type '${build_type}'; skipping."
            return 0
            ;;
    esac

    mkdir -p "${target_dir}"

    if [ "${install_geyser}" = "true" ]; then
        local g_json="${TMP_WORK}/geyser_addon.json"
        download_file "https://download.geysermc.org/v2/projects/geyser/versions/latest/builds/latest" "${g_json}" "${UA_API}"
        local g_name g_sha
        g_name="$(jq -r --arg p "${platform}" '.downloads[$p].name // empty' "${g_json}")"
        g_sha="$(jq -r --arg p "${platform}" '.downloads[$p].sha256 // empty' "${g_json}")"
        if [ -n "${g_name}" ]; then
            download_file "https://download.geysermc.org/v2/projects/geyser/versions/latest/builds/latest/downloads/${platform}" \
                "${target_dir}/${g_name}" "${UA_API}"
            verify_checksum "${target_dir}/${g_name}" "sha256" "${g_sha}"
        fi
    fi

    if [ "${install_floodgate}" = "true" ]; then
        local f_json="${TMP_WORK}/floodgate_addon.json"
        download_file "https://download.geysermc.org/v2/projects/floodgate/versions/latest/builds/latest" "${f_json}" "${UA_API}"
        local f_name f_sha
        f_name="$(jq -r --arg p "${platform}" '.downloads[$p].name // empty' "${f_json}")"
        f_sha="$(jq -r --arg p "${platform}" '.downloads[$p].sha256 // empty' "${f_json}")"
        if [ -n "${f_name}" ]; then
            download_file "https://download.geysermc.org/v2/projects/floodgate/versions/latest/builds/latest/downloads/${platform}" \
                "${target_dir}/${f_name}" "${UA_API}"
            verify_checksum "${target_dir}/${f_name}" "sha256" "${f_sha}"
        fi
    fi
    return 0
}

configure_java_files() {
    local build_type="$1"
    local eula_enabled
    eula_enabled="$(normalize_bool "${EULA:-false}")"

    # Never force-accept EULA unless user explicitly enabled EULA
    if [ "${build_type}" != "velocity" ] && [ "${build_type}" != "geyser" ]; then
        if [ "${eula_enabled}" = "true" ]; then
            printf 'eula=true\n' > "${INSTALL_DIR}/eula.txt"
            log_info "EULA accepted via EULA environment variable."
        elif [ ! -f "${INSTALL_DIR}/eula.txt" ]; then
            printf 'eula=false\n' > "${INSTALL_DIR}/eula.txt"
            log_warn "EULA is not enabled (EULA=${EULA:-false}). Set EULA=true to accept Mojang's EULA."
        fi

        local props="${INSTALL_DIR}/server.properties"
        upsert_property "${props}" "server-port" "${SERVER_PORT:-25565}"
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

install_bedrock() {
    local build_type="$1"
    local arch
    arch="$(uname -m)"
    if [ "${arch}" != "x86_64" ] && [ "${arch}" != "amd64" ]; then
        die "Official Minecraft Bedrock Dedicated Server Linux binaries are x86_64-only (detected ${arch})."
    fi

    local req_ver="${BEDROCK_VERSION:-latest}"
    [ -z "${req_ver}" ] && req_ver="latest"
    if [ "${build_type}" = "bedrock-preview" ] && [ "${req_ver,,}" = "latest" ]; then
        req_ver="preview"
    fi

    local dl_url=""
    local resolved_ver="${req_ver}"
    if [ "${req_ver,,}" = "latest" ] || [ "${req_ver,,}" = "preview" ]; then
        local links_json="${TMP_WORK}/bedrock_links.json"
        download_file "https://net-secondary.web.minecraft-services.net/api/v1.0/download/links" "${links_json}" "${UA_API}"
        local link_type="serverBedrockLinux"
        if [ "${req_ver,,}" = "preview" ]; then
            link_type="serverBedrockPreviewLinux"
        fi
        dl_url="$(jq -r --arg t "${link_type}" '.result.links[] | select(.downloadType == $t) | .downloadUrl' "${links_json}" | head -n 1)"
        if [ -z "${dl_url}" ] || [ "${dl_url}" = "null" ]; then
            die "Failed to locate ${link_type} URL from Minecraft services API."
        fi
        if [[ "${dl_url}" =~ bedrock-server-([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)\.zip ]]; then
            resolved_ver="${BASH_REMATCH[1]}"
        fi
    else
        if [[ ! "${req_ver}" =~ ^[0-9]+\.[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
            die "Invalid BEDROCK_VERSION '${req_ver}'. Use 'latest', 'preview', or a version like '1.26.66.1'."
        fi
        dl_url="https://www.minecraft.net/bedrockdedicatedserver/bin-linux/bedrock-server-${req_ver}.zip"
    fi

    local zip_file="${TMP_WORK}/bedrock-server.zip"
    download_file "${dl_url}" "${zip_file}" "${UA_BROWSER}"

    local extract_dir="${TMP_WORK}/bds-extract"
    mkdir -p "${extract_dir}"
    unzip -q -o "${zip_file}" -d "${extract_dir}"
    rm -f "${zip_file}"

    if [ ! -f "${extract_dir}/bedrock_server" ]; then
        die "Extracted Bedrock archive does not contain bedrock_server binary."
    fi

    log_info "Installing Bedrock Dedicated Server ${resolved_ver} while preserving existing worlds and config..."
    mkdir -p "${INSTALL_DIR}/worlds"

    # Move/update engine files and resource/behavior packs, NEVER overwriting user configs or worlds
    local item base
    shopt -s dotglob nullglob
    for item in "${extract_dir}"/*; do
        base="$(basename "${item}")"
        case "${base}" in
            worlds)
                continue
                ;;
            server.properties|allowlist.json|permissions.json|whitelist.json)
                if [ ! -e "${INSTALL_DIR}/${base}" ]; then
                    mv -f "${item}" "${INSTALL_DIR}/${base}"
                else
                    log_info "Preserving existing ${base}"
                fi
                ;;
            *)
                rm -rf "${INSTALL_DIR:?}/${base}"
                mv -f "${item}" "${INSTALL_DIR}/${base}"
                ;;
        esac
    done
    shopt -u dotglob nullglob

    chmod 755 "${INSTALL_DIR}/bedrock_server"

    local props="${INSTALL_DIR}/server.properties"
    local port="${SERVER_PORT:-19132}"
    upsert_property "${props}" "server-name" "${SERVER_NAME:-ArixByte Bedrock Server}"
    upsert_property "${props}" "gamemode" "${GAMEMODE:-survival}"
    upsert_property "${props}" "difficulty" "${DIFFICULTY:-normal}"
    upsert_property "${props}" "allow-cheats" "$(normalize_bool "${ALLOW_CHEATS:-false}")"
    upsert_property "${props}" "allow-list" "$(normalize_bool "${ALLOW_LIST:-false}")"
    upsert_property "${props}" "transport" "${BEDROCK_TRANSPORT:-nethernet}"
    upsert_property "${props}" "max-players" "${MAX_PLAYERS:-10}"
    upsert_property "${props}" "online-mode" "$(normalize_bool "${ONLINE_MODE:-true}")"
    upsert_property "${props}" "view-distance" "${VIEW_DISTANCE:-32}"
    upsert_property "${props}" "tick-distance" "${TICK_DISTANCE:-4}"
    upsert_property "${props}" "player-idle-timeout" "${PLAYER_IDLE_TIMEOUT:-30}"
    upsert_property "${props}" "level-name" "${LEVEL_NAME:-Bedrock level}"
    upsert_property "${props}" "level-seed" "${LEVEL_SEED:-}"
    upsert_property "${props}" "default-player-permission-level" "${DEFAULT_PLAYER_PERMISSION_LEVEL:-member}"
    upsert_property "${props}" "texturepack-required" "$(normalize_bool "${TEXTUREPACK_REQUIRED:-false}")"
    upsert_property "${props}" "server-port" "${port}"
    upsert_property "${props}" "server-portv6" "${SERVER_PORT_V6:-19133}"
    upsert_property "${props}" "server-udp-ports" "${BEDROCK_UDP_PORTS:-${port}}"

    RESOLVED_MC_VERSION="${resolved_ver}"
}

write_metadata() {
    local edition="$1"
    local build_type="$2"
    jq -n \
        --arg edition "${edition}" \
        --arg build_type "${build_type}" \
        --arg mc_version "${RESOLVED_MC_VERSION:-unknown}" \
        --arg java_major "${RESOLVED_JAVA_MAJOR:-}" \
        --arg jar_file "${SERVER_JARFILE:-server.jar}" \
        --arg unix_args "${RESOLVED_UNIX_ARGS:-}" \
        --arg installed_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
        '{
            edition: $edition,
            build_type: $build_type,
            minecraft_version: $mc_version,
            java_major: $java_major,
            jar_file: $jar_file,
            unix_args: $unix_args,
            installed_at: $installed_at
        }' > "${INSTALL_DIR}/.arixbyte-server.json"
}

main() {
    ensure_dependencies
    mkdir -p "${INSTALL_DIR}"
    cd "${INSTALL_DIR}"

    local edition build_type
    edition="$(printf '%s' "${SERVER_EDITION:-auto}" | tr '[:upper:]' '[:lower:]' | xargs)"
    build_type="$(printf '%s' "${BUILD_TYPE:-paper}" | tr '[:upper:]' '[:lower:]' | xargs)"

    if [ "${edition}" = "auto" ] || [ -z "${edition}" ]; then
        case "${build_type}" in
            bedrock|bedrock-preview|bedrock_preview) edition="bedrock" ;;
            *) edition="java" ;;
        esac
    fi

    if [ "${edition}" = "bedrock" ]; then
        case "${build_type}" in
            bedrock|bedrock-preview|bedrock_preview) ;;
            *) build_type="bedrock" ;;
        esac
    fi

    SERVER_JARFILE="${SERVER_JARFILE:-server.jar}"
    MINECRAFT_VERSION="${MINECRAFT_VERSION:-latest}"
    RESOLVED_MC_VERSION=""
    RESOLVED_JAVA_MAJOR=""
    RESOLVED_UNIX_ARGS=""

    log_info "Starting ArixByte installation (edition=${edition}, build_type=${build_type}, dir=${INSTALL_DIR})"

    if [ "${edition}" = "bedrock" ]; then
        install_bedrock "${build_type}"
        write_metadata "bedrock" "${build_type}"
        log_info "Bedrock installation complete (version=${RESOLVED_MC_VERSION})."
        return 0
    fi

    if [ "${edition}" != "java" ]; then
        die "Invalid SERVER_EDITION '${edition}'. Expected 'auto', 'java', or 'bedrock'."
    fi

    case "${build_type}" in
        paper)
            install_papermc_project "paper" "${MINECRAFT_VERSION}" "${INSTALL_DIR}/${SERVER_JARFILE}"
            ;;
        purpur)
            install_purpur "${MINECRAFT_VERSION}" "${INSTALL_DIR}/${SERVER_JARFILE}"
            ;;
        vanilla)
            install_vanilla "${MINECRAFT_VERSION}" "${INSTALL_DIR}/${SERVER_JARFILE}"
            ;;
        fabric)
            install_fabric "${MINECRAFT_VERSION}" "${INSTALL_DIR}/${SERVER_JARFILE}"
            ;;
        spigot)
            install_spigot "${MINECRAFT_VERSION}" "${INSTALL_DIR}/${SERVER_JARFILE}"
            ;;
        forge)
            install_forge "${MINECRAFT_VERSION}"
            ;;
        neoforge)
            install_neoforge "${MINECRAFT_VERSION}"
            ;;
        velocity)
            install_papermc_project "velocity" "${MINECRAFT_VERSION}" "${INSTALL_DIR}/${SERVER_JARFILE}"
            ;;
        geyser)
            install_geyser_standalone "${INSTALL_DIR}/${SERVER_JARFILE}"
            ;;
        custom)
            log_info "BUILD_TYPE=custom selected; skipping server JAR download."
            RESOLVED_MC_VERSION="${MINECRAFT_VERSION}"
            RESOLVED_JAVA_MAJOR="$(infer_java_major "${MINECRAFT_VERSION}" "${JAVA_VERSION:-auto}")"
            ;;
        *)
            die "Unsupported BUILD_TYPE '${build_type}'. Supported: paper, purpur, spigot, vanilla, fabric, forge, neoforge, velocity, geyser, bedrock, bedrock-preview, custom."
            ;;
    esac

    install_geyser_addon "${build_type}"
    configure_java_files "${build_type}"
    write_metadata "java" "${build_type}"

    log_info "Java installation complete (software=${build_type}, version=${RESOLVED_MC_VERSION}, recommended_java=${RESOLVED_JAVA_MAJOR})."
}

main "$@"
