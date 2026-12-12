# ArixByte Minecraft Java & Bedrock Pterodactyl Egg

Production-ready, unified Pterodactyl Egg (`PTDL_v2`) and multi-runtime Docker image supporting both **Minecraft Java Edition** and **Minecraft Bedrock Dedicated Server** for ArixByte hosting.

---

## Supported Server Software

| `BUILD_TYPE` | Edition | Official Source |
| :--- | :--- | :--- |
| `paper` | Java | PaperMC Fill v3 API (`fill.papermc.io`) |
| `purpur` | Java | PurpurMC v2 API (`api.purpurmc.org`) |
| `spigot` | Java | SpigotMC BuildTools (`hub.spigotmc.org`) |
| `vanilla` | Java | Mojang Piston Meta v2 (`piston-meta.mojang.com`) |
| `fabric` | Java | FabricMC Meta v2 (`meta.fabricmc.net`) |
| `forge` | Java | MinecraftForge Promotions & Maven (`files.minecraftforge.net`) |
| `neoforge` | Java | NeoForged Maven API (`maven.neoforged.net`) |
| `velocity` | Java Proxy | PaperMC Fill v3 API (`fill.papermc.io`) |
| `geyser` | Standalone Proxy | GeyserMC Downloads v2 (`download.geysermc.org`) |
| `bedrock` | Bedrock | Mojang / Microsoft Bedrock Dedicated Server (`minecraft.net`) |
| `bedrock-preview` | Bedrock Preview | Mojang / Microsoft Bedrock Preview Dedicated Server |
| `custom` | Java | User-uploaded JAR / files (skips download) |

Optional cross-play addons (`INSTALL_GEYSER=true` / `INSTALL_FLOODGATE=true`) automatically install matching GeyserMC and Floodgate plugins/mods for `paper`, `purpur`, `spigot`, `fabric`, `neoforge`, and `velocity`.

---

## Architecture & Files

- [Dockerfile](Dockerfile) — Ubuntu 24.04 runtime image with Eclipse Temurin JRE **8, 11, 17, 21, and 25**, Bedrock Dedicated Server shared libraries, non-root `container` user, and `/home/container` working directory.
- [entrypoint.sh](entrypoint.sh) — Pterodactyl `{{VAR}}` startup command evaluator and edition dispatcher.
- [scripts/install.sh](scripts/install.sh) — Unified installer (embedded inside the Egg JSON). Validates versions, verifies checksums, preserves existing worlds/configs on reinstall, and records `.arixbyte-server.json`.
- [scripts/common.sh](scripts/common.sh) — Shared helpers and bidirectional stdin/signal wrapper (`SIGTERM`/`SIGINT` -> graceful `stop` / `end` / `geyser stop`).
- [scripts/start-java.sh](scripts/start-java.sh) — Java launcher with automatic Java runtime selection, JAR / Forge / NeoForge `unix_args.txt` detection, OOM-safe heap calculation, custom JVM flags, and `server.properties` / `eula.txt` management.
- [scripts/start-bedrock.sh](scripts/start-bedrock.sh) — Bedrock launcher with `LD_LIBRARY_PATH`, UDP IPv4/IPv6 port binding, `server.properties` sync, and graceful `stop` on shutdown.
- [scripts/build-egg.py](scripts/build-egg.py) — Builds and validates [egg-arixbyte-minecraft.json](egg-arixbyte-minecraft.json) directly from [scripts/install.sh](scripts/install.sh).
- [egg-arixbyte-minecraft.json](egg-arixbyte-minecraft.json) — Complete importable `PTDL_v2` Pterodactyl Egg.

---

## Environment Variable Documentation

### Pterodactyl Built-In (Reserved) Variables

Pterodactyl Wings injects these automatically from the server's Build Allocation and Limits (they must **not** be duplicated inside `variables[]`):

| Variable | Description |
| :--- | :--- |
| `SERVER_MEMORY` | Allocated container RAM in MB. Java reserves 15% headroom (clamped 128–1024 MB) for JVM metaspace/native memory to prevent container OOM kills (set `USE_RAW_SERVER_MEMORY=true` to disable headroom). |
| `SERVER_PORT` | Primary allocation port. Applied to `server-port` in `server.properties` (TCP for Java, UDP for Bedrock). |
| `SERVER_IP` | Primary allocation IP address. |
| `TZ` | Server timezone configured by Panel/Wings. |

### Core & Edition Selection Variables

| Variable | Default | Allowed Values / Rules | Description |
| :--- | :--- | :--- | :--- |
| `SERVER_EDITION` | `auto` | `auto`, `java`, `bedrock` | Selects Java or Bedrock runtime. `auto` infers Bedrock when `BUILD_TYPE` is `bedrock`/`bedrock-preview`. |
| `BUILD_TYPE` | `paper` | `paper`, `purpur`, `spigot`, `vanilla`, `fabric`, `forge`, `neoforge`, `velocity`, `geyser`, `bedrock`, `bedrock-preview`, `custom` | Server software to install and run. |
| `MINECRAFT_VERSION` | `latest` | `latest`, `snapshot`, or version string | Target Minecraft Java version (e.g., `26.3`, `1.21.11`, `1.20.4`, `1.16.5`). |
| `BEDROCK_VERSION` | `latest` | `latest`, `preview`, or `X.Y.Z.W` | Target Bedrock Dedicated Server version (e.g., `1.26.66.1`). |
| `SYNC_CONFIG_ON_START` | `true` | `true`, `false`, `1`, `0` | Syncs egg variables into `server.properties` on each start. Set `false` to manage `server.properties` purely via SFTP/File Manager (allocation ports remain enforced). |

### Java Edition Variables

| Variable | Default | Allowed Values / Rules | Description |
| :--- | :--- | :--- | :--- |
| `SERVER_JARFILE` | `server.jar` | String (max 64) | Server JAR filename in `/home/container`. |
| `JAVA_VERSION` | `auto` | `auto`, `8`, `11`, `17`, `21`, `25` | Java runtime version. `auto` reads Mojang/installer metadata or JAR `version.json`. |
| `EULA` | `false` | `true`, `false`, `1`, `0` | Must be `true`/`1` to accept the Minecraft EULA and allow Java servers to start. |
| `BUILD_NUMBER` | `latest` | `latest` or integer | Specific build ID for `paper`, `purpur`, or `velocity`. |
| `LOADER_VERSION` | `latest` | `latest` or version string | Specific loader version for `fabric`, `forge`, or `neoforge`. |
| `JVM_FLAGS` | *(empty)* | String (max 1024) | Extra user-defined JVM arguments. |
| `USE_AIKAR_FLAGS` | `false` | `true`, `false`, `1`, `0` | Appends Aikar's G1GC optimization flags. |
| `INSTALL_GEYSER` | `false` | `true`, `false`, `1`, `0` | Auto-installs GeyserMC plugin/mod on compatible Java software. |
| `INSTALL_FLOODGATE` | `false` | `true`, `false`, `1`, `0` | Auto-installs Floodgate plugin/mod alongside GeyserMC. |
| `CROSSPLAY_PORT` | *(empty)* | Integer (`1024`–`65535`) | Allocation port (TCP+UDP) for GeyserMC Bedrock listener (can share `SERVER_PORT` UDP when using RakNet via `CROSSPLAY_TRANSPORT=both`). |
| `CROSSPLAY_TRANSPORT` | `nethernet` | `nethernet`, `both` | GeyserMC Bedrock listener transport (`nethernet` for 1.26.60+ NetherNet; `both` to enable RakNet for older clients like 1.26.45). |
| `CROSSPLAY_WEBRTC_PORT` | *(empty)* | Integer (`1024`–`65535`) | Optional separate UDP port for NetherNet WebRTC when running `CROSSPLAY_TRANSPORT=both` alongside RakNet. |
| `CROSSPLAY_ADVERTISE_ADDRESS` | *(empty)* | `host:port` or `ip:port` | Explicit NetherNet signaling advertise address (defaults to `<SERVER_PUBLIC_IP>:<CROSSPLAY_PORT>`). |
| `ONLINE_MODE` | `true` | `true`, `false`, `1`, `0` | Enables Mojang/Xbox player authentication (`online-mode`). |
| `MAX_PLAYERS` | `20` | Integer (`1`–`100000`) | Maximum concurrent players (`max-players`). |
| `VIEW_DISTANCE` | `10` | Integer (`2`–`64`) | Chunk view distance (`view-distance`). |
| `SIMULATION_DISTANCE` | `10` | Integer (`2`–`32`) | Entity simulation distance (`simulation-distance`). |
| `DIFFICULTY` | `normal` | `peaceful`, `easy`, `normal`, `hard` | World difficulty (`difficulty`). |
| `GAMEMODE` | `survival` | `survival`, `creative`, `adventure`, `spectator` | Default player gamemode (`gamemode`). |
| `PVP` | `true` | `true`, `false`, `1`, `0` | Enables PvP combat (`pvp`). |
| `MOTD` | `A Minecraft Server powered by ArixByte` | String (max 255) | Server list MOTD (`motd`). |
| `ALLOW_FLIGHT` | `false` | `true`, `false`, `1`, `0` | Allows survival flight for mods (`allow-flight`). |

### Bedrock Edition Variables

Bedrock also shares `ONLINE_MODE`, `MAX_PLAYERS`, `VIEW_DISTANCE`, `DIFFICULTY`, and `GAMEMODE`, plus:

| Variable | Default | Allowed Values / Rules | Description |
| :--- | :--- | :--- | :--- |
| `SERVER_PORT_V6` | `19133` | Integer (`1024`–`65535`) | UDP IPv6 port (`server-portv6`). |
| `SERVER_NAME` | `ArixByte Bedrock Server` | String (max 120) | Server list display name (`server-name`). |
| `ALLOW_CHEATS` | `false` | `true`, `false`, `1`, `0` | Enables cheats/commands (`allow-cheats`). |
| `TICK_DISTANCE` | `4` | Integer (`4`–`12`) | Chunk tick radius (`tick-distance`). |
| `PLAYER_IDLE_TIMEOUT` | `30` | Integer (`0`–`1440`) | Idle kick timeout in minutes (`player-idle-timeout`). |
| `LEVEL_NAME` | `Bedrock level` | String (max 120) | World directory name under `worlds/` (`level-name`). |
| `LEVEL_SEED` | *(empty)* | String (max 120) | World seed (`level-seed`). |
| `DEFAULT_PLAYER_PERMISSION_LEVEL` | `member` | `visitor`, `member`, `operator` | Default permission level (`default-player-permission-level`). |
| `TEXTUREPACK_REQUIRED` | `false` | `true`, `false`, `1`, `0` | Require client resource packs (`texturepack-required`). |
| `BEDROCK_TRANSPORT` | `nethernet` | `nethernet`, `raknet` | Transport protocol (`transport`). `nethernet` requires both TCP and UDP open on `SERVER_PORT`. |
| `SERVER_PUBLIC_IP` | `auto` | `auto`, IPv4, or `none` | Public IPv4 advertised for NetherNet ICE/UDP behind Docker NAT (`server-public-ip` and `server-udp-ports`). |
| `BEDROCK_UDP_PORTS` | *(empty)* | Port or range | Override `server-udp-ports` (defaults to `SERVER_PORT`). |
| `ALLOW_LIST` | `false` | `true`, `false`, `1`, `0` | Enforces `allowlist.json` (`allow-list`). |

---

## Docker Image Build & Publishing Instructions

### Option 1: Automated Build via GitHub Actions (Recommended)

This repository includes [../.github/workflows/build-minecraft-image.yml](../.github/workflows/build-minecraft-image.yml), which automatically builds multi-arch (`linux/amd64`, `linux/arm64`) images and pushes to GitHub Container Registry (`ghcr.io/<owner>/arixbyte-minecraft:latest`) on pushes to `main`.

> **Note:** Official Minecraft Bedrock Dedicated Server Linux binaries are `linux/amd64` only. Java Edition works on both `amd64` and `arm64`.

### Option 2: Manual Docker Build & Push

```bash
cd minecraft-java-bedrock

# Single-architecture build (x86_64 host)
docker build -t ghcr.io/justyadav/arixbyte-minecraft:latest -t ghcr.io/justyadav/arixbyte-minecraft:1.0.0 .

# Log in to GHCR
echo "$GITHUB_TOKEN" | docker login ghcr.io -u justyadav --password-stdin

# Push image tags
docker push ghcr.io/justyadav/arixbyte-minecraft:latest
docker push ghcr.io/justyadav/arixbyte-minecraft:1.0.0
```

For multi-architecture builds using Buildx:

```bash
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t ghcr.io/justyadav/arixbyte-minecraft:latest \
  -t ghcr.io/justyadav/arixbyte-minecraft:1.0.0 \
  --push .
```

If you modify `scripts/install.sh`, regenerate the Egg JSON before committing:

```bash
python3 scripts/build-egg.py
```

---

## Pterodactyl Panel Import Instructions

1. Open **Pterodactyl Admin Panel** -> **Nests** (select `Minecraft` or create an `ArixByte` nest).
2. Click **Import Egg**.
3. Upload [egg-arixbyte-minecraft.json](egg-arixbyte-minecraft.json) and assign it to your target Nest.
4. *(If using a custom GHCR org/user)* Edit the Egg's **Docker Images** list to point to your published image URL.
5. **Networking / Allocations**:
   - **Java Edition**: Allocate TCP port (default `25565`). If enabling `INSTALL_GEYSER=true`, also allocate a separate **TCP + UDP** port (e.g. `19132` or `25586`) and set `CROSSPLAY_PORT` to that secondary port for Bedrock cross-play clients (NetherNet uses TCP signaling + UDP WebRTC, which would otherwise conflict with Java's TCP port).
   - **Bedrock Edition**: Allocate **both TCP and UDP** on the primary port (default `19132`; Pterodactyl allocations expose both protocols automatically) and ensure your host firewall / cloud security group permits **both TCP and UDP** inbound on `SERVER_PORT` (NetherNet uses TCP for handshake/signaling and UDP for gameplay). Keep `SERVER_PUBLIC_IP=auto` (or set your node's public IPv4) when running inside Docker bridge NAT.
6. Create a new server using the **ArixByte Minecraft Java & Bedrock** egg:
   - Set `BUILD_TYPE` (e.g., `paper`, `vanilla`, `fabric`, `bedrock`).
   - For Java Edition, set `EULA` to `true` after reviewing [Mojang's EULA](https://aka.ms/MinecraftEULA).
   - Start the server!
