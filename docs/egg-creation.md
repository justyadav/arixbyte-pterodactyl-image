# Egg Creation Guide

This guide walks you through creating a professional, validated Pterodactyl egg for the **Ultimate Pterodactyl Eggs** repository.

---

## 📋 Prerequisites

- Understanding of **Docker** and containerization
- Familiarity with **Pterodactyl Panel** egg structure
- Basic **JSON** and **shell scripting** knowledge
- GitHub account for contributing

---

## 🏗️ Egg Structure Overview

```
categories/<category>/<egg-name>/
├── egg.json              # REQUIRED - Main configuration
├── README.md             # REQUIRED - Documentation with branding
├── CHANGELOG.md          # RECOMMENDED - Version history
├── Dockerfile            # OPTIONAL - Custom image (if needed)
├── install.sh            # OPTIONAL - Installation script
├── entrypoint.sh         # OPTIONAL - Custom entrypoint
├── config/               # OPTIONAL - Config templates
└── .github/
    └── workflows/
        └── test-egg.yml  # OPTIONAL - CI testing
```

---

## 📝 Step 1: Plan Your Egg

### Choose Category
| Category | Directory |
|----------|-----------|
| Programming Languages | `categories/languages/` |
| Discord Bots | `categories/discord-bots/` |
| Telegram Bots | `categories/telegram-bots/` |
| Databases | `categories/databases/` |
| Web Hosting | `categories/web-hosting/` |
| Minecraft | `categories/minecraft/` |
| Game Servers | `categories/game-servers/` |
| Monitoring | `categories/monitoring/` |
| Utilities | `categories/utilities/` |

### Naming Convention
**Format:** `category-software-version`

Examples:
- `languages-python-3.11`
- `minecraft-paper-1.20.4`
- `databases-postgresql-16`
- `discord-bots-discord.py-latest`

### Research
- Find **official Docker image** on Docker Hub
- Check **upstream documentation** for startup commands, ports, config
- Verify **license compatibility** (MIT, Apache, GPL, etc.)
- Note any **EULA requirements** (Minecraft, etc.)

---

## 📝 Step 2: Create the Directory

```bash
mkdir -p categories/languages/python-3.11
cd categories/languages/python-3.11
```

---

## 📝 Step 3: Write egg.json

### Minimal Template

```json
{
  "name": "Python 3.11",
  "description": "Python 3.11 runtime for hosting Python applications, bots, and scripts.",
  "author": "YADUVANSHI1816_",
  "version": "1.0.0",
  "docker_images": [
    "python:3.11-slim"
  ],
  "startup": "python3 {{MAIN_FILE}}",
  "environment": {
    "MAIN_FILE": {
      "description": "Main Python file to execute (e.g., main.py, bot.py)",
      "user_viewable": true,
      "user_editable": true,
      "value": "main.py"
    },
    "PYTHONUNBUFFERED": {
      "description": "Force Python output to be unbuffered",
      "user_viewable": false,
      "user_editable": false,
      "value": "1"
    }
  },
  "scripts": {
    "installation": {
      "script": "#!/bin/bash\nset -e\n\n# Install dependencies if requirements.txt exists\nif [ -f \"requirements.txt\" ]; then\n    echo \"Installing Python dependencies...\"\n    pip install --no-cache-dir -r requirements.txt\nfi\n\n# Ensure main file exists\nif [ ! -f \"{{MAIN_FILE}}\" ]; then\n    echo \"Creating default {{MAIN_FILE}}...\"\n    cat > \"{{MAIN_FILE}}\" << 'EOF'\nprint(\"Hello from Python {{PYTHON_VERSION}}!\")\nEOF\nfi\n",
      "container": "python:3.11-slim",
      "entrypoint": "bash"
    },
    "entry": {
      "script": "#!/bin/bash\nset -e\n\nexec python3 \"{{MAIN_FILE}}\"",
      "container": "python:3.11-slim",
      "entrypoint": "bash"
    }
  },
  "mounts": [
    {
      "mount_path": "/home/container",
      "description": "Application files and data"
    }
  ],
  "ports": [
    {
      "port": 8080,
      "protocol": "tcp",
      "description": "Default HTTP port for web applications"
    }
  ]
}
```

### Field Reference

| Field | Type | Required | Description |
|-------|------|:--------:|-------------|
| `name` | string | ✅ | Human-readable name |
| `description` | string | ✅ | Clear description |
| `author` | string | ✅ | Must include `YADUVANSHI1816_` |
| `version` | string | ✅ | Semantic version (e.g., `1.0.0`) |
| `docker_images` | array | ✅ | List of Docker image refs |
| `startup` | string | ✅ | Startup command with `{{VAR}}` |
| `environment` | object | ✅ | Environment variable definitions |
| `scripts` | object | ✅ | Installation and entry scripts |
| `mounts` | array | ✅ | Persistent storage paths |
| `ports` | array | ✅ | Exposed ports |

### Environment Variable Schema

```json
"VARIABLE_NAME": {
  "description": "Human-readable description",
  "user_viewable": true,      // Show in Panel
  "user_editable": true,      // Allow user to change
  "value": "default_value"    // Default value
}
```

### Scripts Schema

```json
"scripts": {
  "installation": {
    "script": "#!/bin/bash\n...commands...",
    "container": "python:3.11-slim",  // Image to run in
    "entrypoint": "bash"              // Entrypoint override
  },
  "entry": {
    "script": "#!/bin/bash\n...startup...",
    "container": "python:3.11-slim",
    "entrypoint": "bash"
  }
}
```

### Variable Substitution

Use `{{VARIABLE_NAME}}` in:
- `startup` command
- Script contents
- Docker image tags (in some Panels)

Common variables provided by Panel:
- `{{SERVER_MEMORY}}` - Memory limit
- `{{SERVER_PORT}}` - Assigned port
- `{{SERVER_IP}}` - Server IP

---

## 📝 Step 4: Write README.md

### Required Sections

```markdown
# Python 3.11

Python 3.11 runtime for Pterodactyl Panel.

## Original Project
Created by: **YADUVANSHI1816_**

Repository: https://github.com/YADUVANSHI1816_/ultimate-pterodactyl-eggs

## Egg Contributor
Company: Your Company Name
Website: https://your-company.com
Maintainer: Your Name
Logo: https://your-company.com/logo.png
Contact: email@your-company.com

## Features
- Python 3.11.x
- Automatic dependency installation via requirements.txt
- Configurable main file
- Persistent storage support

## Requirements
- Pterodactyl Panel 1.11+
- Docker on node
- 512MB+ RAM recommended

## Installation
1. Import `egg.json` in Pterodactyl Admin → Nests
2. Assign to node
3. Create server

## Configuration

### Environment Variables
| Variable | Description | Default |
|----------|-------------|---------|
| MAIN_FILE | Main Python file to run | main.py |
| PYTHONUNBUFFERED | Unbuffered output | 1 |

### Startup Command
```
python3 {{MAIN_FILE}}
```

### Persistent Mounts
- `/home/container` - Application files

### Ports
- 8080/TCP - Default web port

## Usage

### Basic Python Script
1. Upload your `.py` files via SFTP or File Manager
2. Set `MAIN_FILE` to your entry point (e.g., `bot.py`)
3. Start server

### With Dependencies
1. Create `requirements.txt` in container root
2. Dependencies install automatically on startup

## License
This egg configuration is licensed under MIT.
Python itself is licensed under the Python Software Foundation License.
```

---

## 📝 Step 5: Create Installation Script (Optional)

### install.sh

```bash
#!/bin/bash
# Installation script for Python 3.11 egg
set -e

echo "🐍 Python 3.11 Egg - Installation"
echo "=================================="

# Update package list
apt-get update -y

# Install common build dependencies
apt-get install -y --no-install-recommends \
    build-essential \
    libssl-dev \
    libffi-dev \
    python3-dev \
    git \
    curl \
    wget

# Clean up
apt-get clean
rm -rf /var/lib/apt/lists/*

# Ensure pip is up to date
pip install --upgrade pip setuptools wheel

echo "✅ Installation complete"
```

### entrypoint.sh

```bash
#!/bin/bash
# Custom entrypoint for Python egg
set -e

# Handle graceful shutdown
trap 'echo "Received SIGTERM, shutting down..."; kill -TERM $child; wait $child' TERM

# Run the startup command
exec python3 "${MAIN_FILE:-main.py}" &

child=$!
wait "$child"
```

---

## 📝 Step 6: Add Dockerfile (Only If Needed)

Most eggs **don't need** a custom Dockerfile. Only create one if:
- You need custom compile-time dependencies
- You're building from source
- You need specific OS packages not in base image

### Dockerfile Example

```dockerfile
FROM python:3.11-slim

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user
RUN useradd -m -u 1000 container
USER container
WORKDIR /home/container

# Default command
CMD ["bash"]
```

---

## 📝 Step 7: Test Your Egg

### Local Validation

```bash
# Run validation script
python scripts/validate.py --egg categories/languages/python-3.11
```

### Test in Pterodactyl

1. Import egg in Panel
2. Create test server
3. Verify:
   - [ ] Installation completes
   - [ ] Server starts
   - [ ] Environment variables work
   - [ ] Mounts persist data
   - [ ] Ports accessible
   - [ ] Graceful shutdown works

---

## 📝 Step 8: Submit Pull Request

1. Fork repository
2. Create branch: `git checkout -b feature/languages-python-3.11`
3. Add your egg directory
4. Run validation: `python scripts/validate.py`
5. Commit: `git commit -m "Add Python 3.11 runtime egg"`
6. Push and open PR

### PR Checklist
- [ ] Validation passes
- [ ] README has mandatory branding
- [ ] Egg follows naming convention
- [ ] Uses official Docker image
- [ ] No hardcoded secrets
- [ ] Tested on Pterodactyl

---

## 🎯 Best Practices

### Do's ✅
- Use official Docker images
- Pin specific tags (`python:3.11.9-slim` not `latest`)
- Run as non-root user
- Document all environment variables
- Handle SIGTERM gracefully
- Use `set -e` in scripts
- Validate user inputs

### Don'ts ❌
- Don't hardcode passwords/tokens
- Don't use `latest` tag
- Don't run as root unnecessarily
- Don't skip input validation
- Don't remove creator attribution
- Don't claim upstream ownership

---

## 📚 Reference

- [Pterodactyl Egg Documentation](https://pterodactyl.io/panel/1.0/creating_eggs.html)
- [Docker Best Practices](./docker-guide.md)
- [Validation Script](../scripts/validate.py)
- [Branding Guidelines](./branding.md)

---

**Project Creator:** YADUVANSHI1816_