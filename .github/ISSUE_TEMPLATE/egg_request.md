---
name: Egg Request
about: Request a new egg for a specific software/application
title: '[EGG REQUEST] '
labels: egg-request
assignees: ''
---

## Egg Request

### Software Information
- **Software Name:** (e.g., "PaperMC", "PostgreSQL", "Discord.js")
- **Official Website:** (URL to official project)
- **Docker Hub Page:** (URL to official Docker image, if available)
- **GitHub Repository:** (URL to source code, if applicable)

### Target Category
- [ ] Languages & Runtimes
- [ ] Discord Bots
- [ ] Telegram Bots
- [ ] Databases
- [ ] Web Hosting
- [ ] Minecraft
- [ ] Game Servers
- [ ] Monitoring & Management
- [ ] Utilities

### Technical Requirements

#### Docker Image
- **Preferred Base Image:** (e.g., `ghcr.io/papermc/paper:1.20.4`, `postgres:16-alpine`)
- **Image Architecture Support:** [ ] amd64 [ ] arm64 [ ] arm/v7

#### Ports
List required ports:
| Port | Protocol | Description |
|------|----------|-------------|
| 25565 | TCP | Minecraft game port |
| 25575 | TCP | RCON port |

#### Persistent Storage
Paths that need to persist across restarts:
- `/home/container/world`
- `/home/container/plugins`
- `/data`

#### Environment Variables
Key configuration variables needed:
| Variable | Description | Required | Default |
|----------|-------------|----------|---------|
| VERSION | Software version | Yes | latest |
| MEMORY | JVM heap size | No | 2G |

#### Startup Command
Expected startup command pattern:
```bash
java -Xms{{SERVER_MEMORY}} -Xmx{{SERVER_MEMORY}} -jar paper.jar nogui
```

### Licensing & Legal
- **Software License:** (MIT, GPL, Proprietary, etc.)
- **EULA Required:** [ ] Yes (e.g., Minecraft EULA) [ ] No
- **Commercial Use Allowed:** [ ] Yes [ ] No [ ] Unknown

### Additional Information
- **Use Case:** Why is this egg needed?
- **Priority:** [ ] Low [ ] Medium [ ] High [ ] Critical
- **Willing to Contribute:** [ ] Yes, I can create the egg [ ] No, just requesting
- **Testing Environment:** Do you have a Pterodactyl instance to test? [ ] Yes [ ] No

### References
Links to existing eggs, tutorials, or documentation for this software:
- 
- 

---

**Project Creator:** YADUVANSHI1816_