# ArixByte Minecraft Java & Bedrock — Testing & Validation Report

## Environment & Scope

- **Host OS:** Windows with **WSL2 Ubuntu 26.04.1 LTS (`x86_64`)**
- **Java Runtimes Tested:** Eclipse Temurin JRE `21.0.13.1` and Eclipse Temurin JRE `25.0.5.1`
- **Scope Note:** Docker Engine / Docker Desktop and a live Pterodactyl Panel + Wings instance were **not** installed in this environment, so `Dockerfile` image builds and live Panel/Wings container orchestration were not executed locally. All bash scripts, official API integrations, real server binaries/JARs, world persistence, port/memory flags, EULA enforcement, and graceful shutdowns were executed end-to-end inside WSL2 Ubuntu Linux (`x86_64`).

---

## Summary of Test Results

| Test Case | Result | Details Observed |
| :--- | :--- | :--- |
| **Bash Syntax Validation** | PASS | `bash -n` passed on `entrypoint.sh`, `common.sh`, `install.sh`, `start-java.sh`, and `start-bedrock.sh`. |
| **Egg JSON Schema Validation** | PASS | `scripts/build-egg.py` generated and validated `egg-arixbyte-minecraft.json` (`PTDL_v2`, valid email `author`, 32 non-reserved variables, valid nested JSON strings in `config`). |
| **Java Vanilla (`1.21.11`) — EULA Enforcement** | PASS | With `EULA=false`, `install.sh` wrote `eula=false` and `start-java.sh` refused to boot with an explicit EULA error. |
| **Java Vanilla (`1.21.11`) — Install, Startup & Stop** | PASS | Downloaded from `piston-meta.mojang.com`, verified SHA-1 (`64bb6d763bed0a9f1d632ec347938594144943ed`), auto-selected Java 21, applied `-Xms128M -Xmx871M` (`SERVER_MEMORY=1024`), bound `server-port=25575`, booted to `Done (16.366s)!`, and saved all dimensions cleanly on stdin `stop`. |
| **Java Vanilla — Restart & Reinstall Persistence** | PASS | Marker file in `world/` persisted across both server restart and full `install.sh` reinstallation. |
| **Paper (`26.3`, `MINECRAFT_VERSION=latest`) + Geyser Addon** | PASS | Resolved `26.3` from `fill.papermc.io/v3`, verified SHA-256, installed `plugins/Geyser-Spigot.jar` (`2.12.1-b1317`), auto-selected Java 25 (`25.0.5.1`), applied `-Xmx1741M` (`SERVER_MEMORY=2048`) + `JVM_FLAGS="-XX:+UseG1GC"`, booted to `Done (`, and saved all worlds cleanly on `SIGTERM`. |
| **Fabric (`1.21.11`) — Install, Startup & Stop** | PASS | Downloaded Fabric server launcher from `meta.fabricmc.net/v2`, auto-selected Java 21, booted to `Done (11.251s)!`, and saved all dimensions cleanly on stdin `stop`. |
| **Bedrock Dedicated Server (`1.26.66.1`, `latest`)** | PASS | Resolved Linux download from `net-secondary.web.minecraft-services.net`, extracted `bedrock_server` (`chmod 755`), configured `server-port=19142`, `server-portv6=19143`, `allow-cheats=true`, `tick-distance=6`, `level-name=TestBedrockWorld`, booted to `[INFO] Server started.`, and exited with `Server stop requested.` -> `Quit correctly` on `SIGTERM`. |
| **Bedrock — Reinstall World & Config Preservation** | PASS | Re-running `install.sh` preserved `worlds/TestBedrockWorld/persist_check.txt` and custom comments inside `server.properties`. |
| **Purpur (`26.3`), Velocity (`4.3.1`), Geyser (`2.12.1`)** | PASS | Installed via official APIs (`api.purpurmc.org`, `fill.papermc.io/v3`, `download.geysermc.org/v2`) with MD5 / SHA-256 checksum verification. |
| **Invalid Version Rejection** | PASS | `BUILD_TYPE=paper MINECRAFT_VERSION=9.99.99` and `BUILD_TYPE=bedrock BEDROCK_VERSION=0.0.0.0` both exited non-zero with clear error messages. |
| **Official API Reachability (Forge / NeoForge)** | PASS (API only) | Verified live HTTP 200 responses and schema parsing for `files.minecraftforge.net/net/minecraftforge/forge/promotions_slim.json` and `maven.neoforged.net/api/maven/versions/releases/net/neoforged/neoforge`. Full Forge/NeoForge/Spigot BuildTools server compilation was not executed in the WSL2 run. |

---

## Defects Found & Fixed During Testing

1. **Stdout Log Pollution in `install.sh`:**
   - *Symptom:* `fetch_mojang_manifest()` returned `[ArixByte][INFO] Downloading: ...` mixed into the file path because `log_info` wrote to `stdout`.
   - *Fix:* Routed `log_info` to `stderr` (`>&2`) in both `scripts/install.sh` and `scripts/common.sh` and added `-sS` to `curl`.
2. **`set -e` Trailing Conditional Return Codes in `install.sh`:**
   - *Symptom:* `[ -z "${RESOLVED_JAVA_MAJOR:-}" ] && ...` as the final expression of `install_vanilla()` returned exit code `1` when `RESOLVED_JAVA_MAJOR` was already populated, triggering `ERR` trap under `set -Eeuo pipefail`.
   - *Fix:* Extracted `resolve_java_major_for_mc()` and replaced trailing `[ ... ] && ...` one-liners with explicit `if ...; then ...; fi` blocks.
3. **Background Stdin Forwarding Under Non-Interactive Bash (`scripts/common.sh`):**
   - *Fix:* Duplicated stdin via `exec 4<&0` before backgrounding the stdin forwarder subshell so non-interactive shells (such as Docker / Wings containers) forward `stop` commands instead of reading `/dev/null`.
4. **Pterodactyl Reserved Variables & `PTDL_v2` Author Validation:**
   - *Fix:* Omitted Pterodactyl-reserved `SERVER_MEMORY`, `SERVER_PORT`, and `SERVER_IP` from `variables[]` (consuming them directly from Wings' runtime environment instead) and used a valid email address (`support@arixbyte.com`) for `author` in `egg-arixbyte-minecraft.json`.
