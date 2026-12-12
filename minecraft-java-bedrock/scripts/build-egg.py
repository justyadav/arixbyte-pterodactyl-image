#!/usr/bin/env python3
"""Generate and validate the ArixByte Minecraft Java & Bedrock Pterodactyl Egg (PTDL_v2)."""

from __future__ import annotations

import json
import re
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
INSTALL_SCRIPT_PATH = ROOT / "scripts" / "install.sh"
OUTPUT_EGG_PATH = ROOT / "egg-arixbyte-minecraft.json"


def make_var(
    name: str,
    env_variable: str,
    default_value: str,
    description: str,
    rules: str,
    user_viewable: bool = True,
    user_editable: bool = True,
) -> dict:
    return {
        "name": name,
        "description": description,
        "env_variable": env_variable,
        "default_value": default_value,
        "user_viewable": user_viewable,
        "user_editable": user_editable,
        "rules": rules,
        "field_type": "text",
    }


def build_egg() -> dict:
    install_script = INSTALL_SCRIPT_PATH.read_text(encoding="utf-8").replace("\r\n", "\n")

    config_files = {
        "server.properties": {
            "parser": "properties",
            "find": {
                "server-port": "{{server.build.default.port}}",
            },
        }
    }

    config_startup = {
        "done": [
            "Done (",
            "Server started.",
            "Listening on ",
            "Started Geyser on ",
        ],
        "userInteraction": [],
    }

    config_logs = {
        "custom": False,
        "location": "logs/latest.log",
    }

    variables = [
        make_var(
            "Server Edition",
            "SERVER_EDITION",
            "auto",
            "Select server edition: auto (inferred from BUILD_TYPE), java, or bedrock.",
            "required|string|in:auto,java,bedrock",
        ),
        make_var(
            "Server Software (Build Type)",
            "BUILD_TYPE",
            "paper",
            "Server software to install: paper, purpur, spigot, vanilla, fabric, forge, neoforge, velocity, geyser, bedrock, bedrock-preview, or custom.",
            "required|string|in:paper,purpur,spigot,vanilla,fabric,forge,neoforge,velocity,geyser,bedrock,bedrock-preview,custom",
        ),
        make_var(
            "Minecraft Version (Java)",
            "MINECRAFT_VERSION",
            "latest",
            "Minecraft Java Edition version (e.g. latest, 26.3, 1.21.11, 1.20.4, 1.16.5).",
            "required|string|max:32",
        ),
        make_var(
            "Bedrock Version",
            "BEDROCK_VERSION",
            "latest",
            "Minecraft Bedrock Dedicated Server version (latest, preview, or specific version like 1.26.66.1).",
            "required|string|max:32",
        ),
        make_var(
            "Server Jar File",
            "SERVER_JARFILE",
            "server.jar",
            "Java server JAR filename in /home/container (auto-detected if left as server.jar; Forge/NeoForge unix_args.txt is also auto-detected).",
            "required|string|max:64",
        ),
        make_var(
            "Java Version",
            "JAVA_VERSION",
            "auto",
            "Java runtime version (auto, 8, 11, 17, 21, or 25). 'auto' selects the compatible runtime automatically.",
            "required|string|in:auto,8,11,17,21,25",
        ),
        make_var(
            "Accept Mojang EULA",
            "EULA",
            "true",
            "Set to true to accept the Minecraft EULA (https://aka.ms/MinecraftEULA). Server will not start until accepted.",
            "required|string|in:true,false,1,0",
        ),
        make_var(
            "Build Number",
            "BUILD_NUMBER",
            "latest",
            "Specific build number for Paper, Purpur, or Velocity (leave as 'latest' for newest stable build).",
            "nullable|string|max:32",
        ),
        make_var(
            "Mod Loader Version",
            "LOADER_VERSION",
            "latest",
            "Specific loader version for Fabric, Forge, or NeoForge (leave as 'latest' for recommended/latest).",
            "nullable|string|max:64",
        ),
        make_var(
            "Custom JVM Flags",
            "JVM_FLAGS",
            "",
            "Additional custom JVM arguments appended to the Java startup command.",
            "nullable|string|max:1024",
        ),
        make_var(
            "Use Aikar's JVM Flags",
            "USE_AIKAR_FLAGS",
            "false",
            "Enable Aikar's G1GC optimization flags for Paper/Purpur/Spigot servers (true/false).",
            "required|string|in:true,false,1,0",
        ),
        make_var(
            "Sync Config On Start",
            "SYNC_CONFIG_ON_START",
            "true",
            "Synchronize egg variables into server.properties on every start (true/false). Allocation ports are always enforced.",
            "required|string|in:true,false,1,0",
        ),
        make_var(
            "Install GeyserMC Addon",
            "INSTALL_GEYSER",
            "true",
            "Automatically install GeyserMC plugin/mod for Bedrock cross-play on Paper/Purpur/Spigot/Fabric/NeoForge/Velocity (true/false).",
            "required|string|in:true,false,1,0",
        ),
        make_var(
            "Install Floodgate Addon",
            "INSTALL_FLOODGATE",
            "true",
            "Automatically install Floodgate alongside GeyserMC for Bedrock player authentication (true/false).",
            "required|string|in:true,false,1,0",
        ),
        make_var(
            "GeyserMC Bedrock Port",
            "CROSSPLAY_PORT",
            "",
            "Second Pterodactyl allocation port (TCP+UDP open, e.g. 19132 or 25586) used by GeyserMC on Java servers. Leave blank to keep config.yml default.",
            "nullable|integer|min:1024|max:65535",
        ),
        make_var(
            "GeyserMC Transport",
            "CROSSPLAY_TRANSPORT",
            "nethernet",
            "Bedrock listener transport for GeyserMC: nethernet (default, single TCP+UDP port) or both (enables RakNet for older clients; add CROSSPLAY_WEBRTC_PORT for simultaneous NetherNet).",
            "required|string|in:nethernet,both",
        ),
        make_var(
            "GeyserMC WebRTC UDP Port",
            "CROSSPLAY_WEBRTC_PORT",
            "",
            "Optional separate UDP allocation port for NetherNet WebRTC when CROSSPLAY_TRANSPORT=both (RakNet uses CROSSPLAY_PORT, NetherNet UDP uses this port).",
            "nullable|integer|min:1024|max:65535",
        ),
        make_var(
            "GeyserMC Advertise Address",
            "CROSSPLAY_ADVERTISE_ADDRESS",
            "",
            "Optional public IP:port or domain:port advertised by GeyserMC NetherNet signaling (auto-detected from SERVER_PUBLIC_IP + CROSSPLAY_PORT if empty).",
            "nullable|string|max:128",
        ),
        make_var(
            "Online Mode",
            "ONLINE_MODE",
            "true",
            "Verify connecting players with Mojang/Xbox authentication servers (true/false).",
            "required|string|in:true,false,1,0",
        ),
        make_var(
            "Max Players",
            "MAX_PLAYERS",
            "20",
            "Maximum number of concurrent players allowed on the server.",
            "required|integer|min:1|max:100000",
        ),
        make_var(
            "View Distance",
            "VIEW_DISTANCE",
            "10",
            "Server view distance in chunks (Java: 2-32, Bedrock: 4-64).",
            "required|integer|min:2|max:64",
        ),
        make_var(
            "Simulation Distance",
            "SIMULATION_DISTANCE",
            "10",
            "Java Edition entity/redstone simulation distance in chunks (2-32).",
            "required|integer|min:2|max:32",
        ),
        make_var(
            "Difficulty",
            "DIFFICULTY",
            "normal",
            "World difficulty: peaceful, easy, normal, or hard.",
            "required|string|in:peaceful,easy,normal,hard",
        ),
        make_var(
            "Gamemode",
            "GAMEMODE",
            "survival",
            "Default player gamemode: survival, creative, adventure, or spectator (Java).",
            "required|string|in:survival,creative,adventure,spectator",
        ),
        make_var(
            "Enable PvP",
            "PVP",
            "true",
            "Allow player-versus-player combat on Java Edition servers (true/false).",
            "required|string|in:true,false,1,0",
        ),
        make_var(
            "Java MOTD",
            "MOTD",
            "A Minecraft Server powered by ArixByte",
            "Message of the Day displayed in the Java Edition multiplayer server list.",
            "required|string|max:255",
        ),
        make_var(
            "Allow Flight",
            "ALLOW_FLIGHT",
            "false",
            "Allow survival players to fly using mods without being kicked on Java Edition (true/false).",
            "required|string|in:true,false,1,0",
        ),
        make_var(
            "Bedrock IPv6 Port",
            "SERVER_PORT_V6",
            "19133",
            "UDP IPv6 listening port for Minecraft Bedrock Dedicated Server.",
            "required|integer|min:1024|max:65535",
        ),
        make_var(
            "Bedrock Server Name",
            "SERVER_NAME",
            "ArixByte Bedrock Server",
            "Server name displayed in the Minecraft Bedrock Edition server list.",
            "required|string|max:120",
        ),
        make_var(
            "Bedrock Allow Cheats",
            "ALLOW_CHEATS",
            "false",
            "Allow cheats and commands on Bedrock Edition (true/false).",
            "required|string|in:true,false,1,0",
        ),
        make_var(
            "Bedrock Tick Distance",
            "TICK_DISTANCE",
            "4",
            "Number of chunks from players where world ticking occurs in Bedrock Edition (4-12).",
            "required|integer|min:4|max:12",
        ),
        make_var(
            "Bedrock Idle Timeout",
            "PLAYER_IDLE_TIMEOUT",
            "30",
            "Minutes before idle players are kicked on Bedrock Edition (0 disables timeout).",
            "required|integer|min:0|max:1440",
        ),
        make_var(
            "Bedrock Level Name",
            "LEVEL_NAME",
            "Bedrock level",
            "World folder name under worlds/ for Bedrock Edition.",
            "required|string|max:120",
        ),
        make_var(
            "Bedrock Level Seed",
            "LEVEL_SEED",
            "",
            "Optional world generation seed for Bedrock Edition.",
            "nullable|string|max:120",
        ),
        make_var(
            "Bedrock Default Permission",
            "DEFAULT_PLAYER_PERMISSION_LEVEL",
            "member",
            "Default permission level for joining Bedrock players: visitor, member, or operator.",
            "required|string|in:visitor,member,operator",
        ),
        make_var(
            "Bedrock Texture Pack Required",
            "TEXTUREPACK_REQUIRED",
            "false",
            "Require clients to accept server resource packs to join Bedrock Edition (true/false).",
            "required|string|in:true,false,1,0",
        ),
        make_var(
            "Bedrock Transport",
            "BEDROCK_TRANSPORT",
            "nethernet",
            "Bedrock transport protocol: nethernet (default for 1.26+, requires TCP+UDP on SERVER_PORT) or raknet (legacy 1.26 only).",
            "required|string|in:nethernet,raknet",
        ),
        make_var(
            "Bedrock Public IP (NAT)",
            "SERVER_PUBLIC_IP",
            "auto",
            "Public IPv4 advertised to Bedrock NetherNet clients behind Docker/Pterodactyl NAT ('auto', explicit IPv4, or 'none').",
            "nullable|string|max:64",
        ),
        make_var(
            "Bedrock UDP Ports",
            "BEDROCK_UDP_PORTS",
            "",
            "Optional UDP transport port or range for NetherNet (defaults to SERVER_PORT; format: '19132' or '19140-19150').",
            "nullable|string|max:128",
        ),
        make_var(
            "Bedrock Allow List",
            "ALLOW_LIST",
            "false",
            "Enforce allowlist.json on Bedrock Edition (true/false). Defaults to false so public players can join.",
            "required|string|in:true,false,1,0",
        ),
    ]

    egg = {
        "_comment": "DO NOT EDIT: FILE GENERATED AUTOMATICALLY BY PTERODACTYL PANEL - PTERODACTYL.IO",
        "meta": {
            "version": "PTDL_v2",
            "update_url": None,
        },
        "exported_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S+00:00"),
        "name": "ArixByte Minecraft Java & Bedrock",
        "author": "support@enderbot.bond",
        "description": "Custom Minecraft hosting environment supporting Java and Bedrock editions.",
        "features": ["pid_limit"],
        "docker_images": {
            "ArixByte Multi-Java and Bedrock Latest": "ghcr.io/justyadav/arixbyte-minecraft:latest",
            "ArixByte Multi-Java and Bedrock 1.0.0": "ghcr.io/justyadav/arixbyte-minecraft:1.0.0",
        },
        "file_denylist": [],
        "startup": (
            'if [ "{{SERVER_EDITION}}" = "bedrock" ] || [ "{{BUILD_TYPE}}" = "bedrock" ] || '
            '[ "{{BUILD_TYPE}}" = "bedrock-preview" ] || '
            '{ [ "{{SERVER_EDITION}}" = "auto" ] && [ -x ./bedrock_server ] && [ ! -f "{{SERVER_JARFILE}}" ]; }; '
            "then exec /opt/arixbyte/start-bedrock.sh; else exec /opt/arixbyte/start-java.sh; fi"
        ),
        "config": {
            "files": json.dumps(config_files, indent=4),
            "startup": json.dumps(config_startup, indent=4),
            "logs": json.dumps(config_logs, indent=4),
            "stop": "stop",
        },
        "scripts": {
            "installation": {
                "script": install_script,
                "container": "ubuntu:24.04",
                "entrypoint": "bash",
            }
        },
        "variables": variables,
    }

    return egg


def validate_egg(egg: dict) -> None:
    assert egg["meta"]["version"] == "PTDL_v2"
    assert "@" in egg["author"], "PTDL_v2 author must be a valid email address"
    assert isinstance(egg["docker_images"], dict) and len(egg["docker_images"]) > 0
    for k, v in egg["docker_images"].items():
        assert isinstance(k, str) and isinstance(v, str)
        assert re.fullmatch(r"[\w#./\- ]+", k), f"Invalid docker_images label for Pterodactyl: {k!r}"
        assert re.fullmatch(r"[a-z0-9._/\-:@]+", v), f"Invalid docker_images reference for Pterodactyl: {v!r}"

    reserved = {"SERVER_MEMORY", "SERVER_PORT", "SERVER_IP"}
    seen_env = set()
    for var in egg["variables"]:
        env = var["env_variable"]
        assert env not in reserved, f"Reserved Pterodactyl variable cannot be declared: {env}"
        assert env not in seen_env, f"Duplicate env_variable: {env}"
        seen_env.add(env)
        assert var["field_type"] == "text"
        assert var["rules"], f"Missing rules for {env}"

    # Verify nested config JSON strings parse cleanly
    for key in ("files", "startup", "logs"):
        json.loads(egg["config"][key])


def main() -> None:
    egg = build_egg()
    validate_egg(egg)
    OUTPUT_EGG_PATH.write_text(json.dumps(egg, indent=4) + "\n", encoding="utf-8")
    print(f"Generated and validated {OUTPUT_EGG_PATH} ({len(egg['variables'])} variables)")


if __name__ == "__main__":
    main()
