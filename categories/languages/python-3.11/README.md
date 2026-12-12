# Python 3.11

Python 3.11 runtime for Pterodactyl Panel - hosting Python applications, bots, scripts, and web services.

## Original Project
Created by: **YADUVANSHI1816_**

Repository: https://github.com/YADUVANSHI1816_/ultimate-pterodactyl-eggs

## Egg Contributor
Company: 
Website: 
Maintainer: 
Logo: 
Contact: 

## Features

- ✅ Python 3.11.x (slim Debian-based image)
- ✅ Automatic dependency installation via `requirements.txt`
- ✅ Configurable main entry point
- ✅ Persistent storage support
- ✅ Graceful shutdown handling (SIGTERM)
- ✅ Pre-installed build tools for native packages
- ✅ Optimized for container environments
- ✅ Multiple web framework ports exposed by default

## Requirements

- Pterodactyl Panel 1.11+ or Pelican Panel 1.0+
- Docker on node
- Minimum 512MB RAM (1GB+ recommended for web apps)
- 1GB+ disk space

## Installation

1. Import `egg.json` in Pterodactyl Admin → Nests
2. Assign to your node(s)
3. Create a new server using this egg
4. Configure environment variables (see below)
5. Start the server

## Configuration

### Environment Variables

| Variable | Description | Default | Required |
|----------|-------------|---------|:--------:|
| `MAIN_FILE` | Main Python file to execute | `main.py` | Yes |
| `PYTHONUNBUFFERED` | Force unbuffered output (internal) | `1` | No |
| `PYTHONDONTWRITEBYTECODE` | Prevent .pyc files (internal) | `1` | No |
| `PIP_NO_CACHE_DIR` | Disable pip cache (internal) | `1` | No |
| `REQUIREMENTS_FILE` | Requirements filename (empty to disable) | `requirements.txt` | No |

### Startup Command

```
python3 {{MAIN_FILE}}
```

### Persistent Mounts

- `/home/container` - Application files, virtual environments, data

### Exposed Ports

| Port | Protocol | Description |
|------|----------|-------------|
| 8080 | TCP | Default HTTP (FastAPI, Flask, Django, aiohttp) |
| 8000 | TCP | Alternative HTTP (Django, FastAPI default) |
| 5000 | TCP | Flask development default |
| 3000 | TCP | Common proxy/development port |

## Usage

### Basic Python Script

1. Upload your `.py` files via SFTP or Panel File Manager
2. Set `MAIN_FILE` to your entry point (e.g., `bot.py`, `app.py`)
3. Start server

### With Dependencies (`requirements.txt`)

1. Create `requirements.txt` in container root (`/home/container`)
2. Dependencies install automatically on first startup/reinstall
3. Example `requirements.txt`:
   ```text
   discord.py==2.3.2
   aiohttp==3.9.0
   python-dotenv==1.0.0
   ```

### Web Applications

#### FastAPI Example
```python
# main.py
from fastapi import FastAPI
import uvicorn

app = FastAPI()

@app.get("/")
async def root():
    return {"message": "Hello from Python 3.11 on Pterodactyl!"}

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8080)
```

#### Flask Example
```python
# main.py
from flask import Flask

app = Flask(__name__)

@app.route("/")
def hello():
    return "Hello from Flask on Pterodactyl!"

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
```

#### Django Example
```bash
# In console or startup script
pip install django
django-admin startproject myproject .
python manage.py migrate
python manage.py runserver 0.0.0.0:8000
```

### Discord Bot Example
```python
# bot.py
import discord
from discord.ext import commands
import os

intents = discord.Intents.default()
intents.message_content = True

bot = commands.Bot(command_prefix="!", intents=intents)

@bot.event
async def on_ready():
    print(f"Logged in as {bot.user}")

@bot.command()
async def ping(ctx):
    await ctx.send("Pong!")

bot.run(os.getenv("BOT_TOKEN"))
```
Set `BOT_TOKEN` in environment variables (Panel → Startup tab).

### Background Workers

For long-running background tasks, the default entrypoint keeps the container alive with a heartbeat. For worker-only applications, modify the startup command or create a custom entrypoint.

## Updating

1. Download updated `egg.json` from repository
2. In Panel: Nests → Egg → Delete → Re-import
3. Reassign to nodes
4. Reinstall affected servers (Panel → Server → Reinstall)

## Troubleshooting

| Issue | Solution |
|-------|----------|
| "Module not found" | Check `requirements.txt` exists and is valid |
| "Permission denied" | Ensure files uploaded as container user (Panel handles this) |
| Port not accessible | App must bind to `0.0.0.0:{{SERVER_PORT}}`, not `127.0.0.1` |
| Out of memory | Increase `SERVER_MEMORY` in Panel |
| Startup fails | Check Install Log and Console in Panel |

## License

This egg configuration is licensed under **MIT License**.

Python itself is licensed under the **Python Software Foundation License v2**.

Docker base image: `python:3.11-slim` (Docker Official Image, Apache-2.0)

## Support

- Repository: https://github.com/YADUVANSHI1816_/ultimate-pterodactyl-eggs
- Issues: https://github.com/YADUVANSHI1816_/ultimate-pterodactyl-eggs/issues
- Discussions: https://github.com/YADUVANSHI1816_/ultimate-pterodactyl-eggs/discussions

---

**Project Creator:** YADUVANSHI1816_