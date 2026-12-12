# 🚀 Ultimate Pterodactyl Eggs

<div align="center">

[![Project Creator](https://img.shields.io/badge/Creator-YADUVANSHI1816___-blue?style=for-the-badge&logo=github)](https://github.com/YADUVANSHI1816)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](https://opensource.org/licenses/MIT)
[![Validated Eggs](https://img.shields.io/badge/Eggs-Validated-success?style=for-the-badge)](./scripts/validate.py)
[![Pterodactyl](https://img.shields.io/badge/Pterodactyl-Panel-orange?style=for-the-badge&logo=pterodactyl)](https://pterodactyl.io)
[![Pelican](https://img.shields.io/badge/Pelican-Compatible-purple?style=for-the-badge)](https://pelican.dev)

### **Created & Maintained by YADUVANSHI1816_**

*A professional, comprehensive, production-ready, and fully validated repository of custom Pterodactyl Panel & Pelican Panel Eggs covering languages, bots, databases, web hosting, game servers, monitoring tools, and utilities.*

</div>

---

## 🌟 Overview

**Ultimate Pterodactyl Eggs** is designed to provide high-quality, secure, efficient, and thoroughly tested eggs for hosting providers, developers, and community server owners. Every egg in this repository is built following strict DevOps standards, using official maintained base images, robust startup configurations, and proper persistent storage handling.

---

## 📂 Categories

| Category | Description | Path |
| :--- | :--- | :--- |
| **Programming Languages** | Python, Node.js, Java, PHP, Go, Rust, Ruby, Bun, Deno, .NET, C/C++, Lua | [`categories/languages/`](./categories/languages/) |
| **Discord Bots** | Discord.js, discord.py, nextcord, disnake, eris, generic bots | [`categories/discord-bots/`](./categories/discord-bots/) |
| **Telegram Bots** | Python & Node.js Telegram bot runners | [`categories/telegram-bots/`](./categories/telegram-bots/) |
| **Databases** | MongoDB, PostgreSQL, MySQL, MariaDB, Redis, SQLite, CouchDB, InfluxDB, Elasticsearch, ClickHouse | [`categories/databases/`](./categories/databases/) |
| **Web Hosting** | Nginx, Apache, PHP, Static, Node.js, Python, React, Next.js, Laravel, WordPress | [`categories/web-hosting/`](./categories/web-hosting/) |
| **Minecraft** | Vanilla, Paper, Purpur, Pufferfish, Folia, Fabric, Forge, NeoForge, Velocity, Waterfall, BungeeCord, Sponge | [`categories/minecraft/`](./categories/minecraft/) |
| **Game Servers** | Terraria, Rust, ARK, CS2, FiveM, MTA:SA, Unturned, Palworld, Valheim, Project Zomboid, Satisfactory | [`categories/game-servers/`](./categories/game-servers/) |
| **Monitoring Tools** | Uptime Kuma, Grafana, Prometheus, Vaultwarden, Gitea, GitLab Runner, n8n, MinIO, File Browser | [`categories/monitoring/`](./categories/monitoring/) |
| **Utilities** | Git Deploy, Cron, Shell, Generic Docker, Custom API, WebSocket, Background Workers | [`categories/utilities/`](./categories/utilities/) |

---

## 🏛️ Creator & Contributor Branding

### 👑 Project Creator (Mandatory)
* **Created By:** `YADUVANSHI1816_`
* **Repository:** Ultimate Pterodactyl Eggs
* *Note: Original creator attribution must never be removed or overwritten in any egg or documentation.*

### 🏢 Optional Contributor Branding
Contributors are encouraged to add their company or personal branding to any eggs they contribute:
```yaml
Company: Your Company Name
Website: https://example.com
Maintainer: Developer Name
Logo: https://example.com/logo.png
```

---

## 📥 Quick Installation

1. Navigate to your **Pterodactyl Panel Admin Area**.
2. Go to **Nests** -> Select or create a Nest.
3. Click **Import Egg** and upload the `egg.json` file from any category directory.
4. Assign the imported egg to a node and create your server!

Read the complete [Installation Guide](./docs/installation.md) for detailed instructions.

---

## 🔍 Validation System

This repository includes an automated validation suite (`scripts/validate.py`) that checks:
- JSON syntax and Pterodactyl schema compliance.
- Required fields (`name`, `description`, `author`, `docker_images`, `startup`).
- Docker image references.
- Duplicate egg identifiers across the repository.

Run validation locally:
```bash
python scripts/validate.py
```

---

## 🤝 Contributing

We welcome contributions from the community! Please read our [Contributing Guide](./CONTRIBUTING.md) and [Egg Creation Guide](./docs/egg-creation.md) before submitting a Pull Request.

---

## 📄 License

This project is licensed under the **MIT License** - see the [LICENSE](./LICENSE) file for details.

---

<div align="center">
  <b>Built with ❤️ by YADUVANSHI1816_</b>
</div>
