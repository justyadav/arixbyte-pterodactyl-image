# Egg JSON API Reference

Complete reference for the Pterodactyl egg.json schema used in this repository.

---

## 📋 Root Object

```json
{
  "name": "string",
  "description": "string",
  "author": "string",
  "version": "string",
  "docker_images": ["string"],
  "startup": "string",
  "environment": {},
  "scripts": {},
  "mounts": [],
  "ports": []
}
```

---

## 🔑 Field Definitions

### `name` (required)
- **Type:** `string`
- **Description:** Human-readable egg name
- **Example:** `"Python 3.11"`, `"PaperMC 1.20.4"`

### `description` (required)
- **Type:** `string`
- **Description:** Clear description of what the egg deploys
- **Example:** `"Python 3.11 runtime for hosting Python applications, bots, and scripts."`

### `author` (required)
- **Type:** `string`
- **Description:** Egg author - **MUST include `YADUVANSHI1816_`**
- **Example:** `"YADUVANSHI1816_"`, `"YADUVANSHI1816_ (contributed by Acme Corp)"`

### `version` (required)
- **Type:** `string`
- **Description:** Semantic version of the egg configuration
- **Format:** `MAJOR.MINOR.PATCH` (e.g., `"1.0.0"`, `"2.3.1"`)

### `docker_images` (required)
- **Type:** `array[string]`
- **Description:** Docker image references to use
- **Requirements:**
  - At least one image
  - Use official images where possible
  - Pin specific tags (avoid `latest`)
- **Examples:**
  ```json
  ["python:3.11-slim"]
  ["eclipse-temurin:21-jre", "ghcr.io/papermc/paper:1.20.4"]
  ```

### `startup` (required)
- **Type:** `string`
- **Description:** Startup command with variable substitution
- **Variables:** `{{VARIABLE_NAME}}` format
- **Examples:**
  ```json
  "python3 {{MAIN_FILE}}"
  "java -Xms{{SERVER_MEMORY}} -Xmx{{SERVER_MEMORY}} -jar {{JAR_FILE}}"
  "nginx -g 'daemon off;'"
  ```

### `environment` (required)
- **Type:** `object`
- **Description:** Environment variable definitions
- **Schema per variable:**
  ```json
  "VARIABLE_NAME": {
    "description": "string (required)",
    "user_viewable": "boolean (default: true)",
    "user_editable": "boolean (default: true)",
    "value": "string (default: \"\")",
    "rules": "string (optional, regex validation)"
  }
  ```

**Example:**
```json
{
  "MAIN_FILE": {
    "description": "Main Python file to execute",
    "user_viewable": true,
    "user_editable": true,
    "value": "main.py"
  },
  "PYTHONUNBUFFERED": {
    "description": "Force unbuffered output",
    "user_viewable": false,
    "user_editable": false,
    "value": "1"
  },
  "BOT_TOKEN": {
    "description": "Discord bot token (keep secret!)",
    "user_viewable": true,
    "user_editable": true,
    "value": "",
    "rules": "^[A-Za-z0-9._-]{50,}$"
  }
}
```

### `scripts` (required)
- **Type:** `object`
- **Description:** Lifecycle scripts
- **Required keys:** `installation`, `entry`
- **Optional keys:** `start`, `stop`, `pre_install`, `post_install`

**Schema per script:**
```json
"script_name": {
  "script": "string (required, shell script content)",
  "container": "string (optional, docker image override)",
  "entrypoint": "string (optional, entrypoint override)",
  "timeout": "integer (optional, seconds, default: 300)"
}
```

**Example:**
```json
{
  "installation": {
    "script": "#!/bin/bash\nset -e\nif [ -f requirements.txt ]; then pip install -r requirements.txt; fi",
    "container": "python:3.11-slim",
    "entrypoint": "bash",
    "timeout": 300
  },
  "entry": {
    "script": "#!/bin/bash\nset -e\nexec python3 \"{{MAIN_FILE}}\"",
    "container": "python:3.11-slim",
    "entrypoint": "bash"
  }
}
```

### `mounts` (required)
- **Type:** `array[object]`
- **Description:** Persistent storage mount points
- **Schema per mount:**
  ```json
  {
    "mount_path": "string (required)",
    "description": "string (optional)"
  }
  ```

**Example:**
```json
[
  {
    "mount_path": "/home/container",
    "description": "Application files and data"
  },
  {
    "mount_path": "/data",
    "description": "Database files"
  }
]
```

### `ports` (required)
- **Type:** `array[object]`
- **Description:** Exposed network ports
- **Schema per port:**
  ```json
  {
    "port": "integer (required)",
    "protocol": "string (required, \"tcp\" or \"udp\")",
    "description": "string (optional)"
  }
  ```

**Example:**
```json
[
  {
    "port": 25565,
    "protocol": "tcp",
    "description": "Minecraft game port"
  },
  {
    "port": 8080,
    "protocol": "tcp",
    "description": "HTTP web interface"
  },
  {
    "port": 19132,
    "protocol": "udp",
    "description": "Bedrock game port"
  }
]
```

---

## 🔄 Variable Substitution

### Panel-Provided Variables

| Variable | Description |
|----------|-------------|
| `{{SERVER_MEMORY}}` | Memory limit (e.g., `2G`) |
| `{{SERVER_PORT}}` | Assigned port number |
| `{{SERVER_IP}}` | Server IP address |
| `{{SERVER_ID}}` | Internal server UUID |

### Custom Variables

Defined in `environment` section, referenced as `{{VAR_NAME}}`:

```json
{
  "environment": {
    "JAR_FILE": { "value": "server.jar" }
  },
  "startup": "java -jar {{JAR_FILE}}"
}
```

### In Scripts

Variables work in script content too:

```json
{
  "scripts": {
    "entry": {
      "script": "#!/bin/bash\nexec java -Xms{{SERVER_MEMORY}} -Xmx{{SERVER_MEMORY}} -jar {{JAR_FILE}}"
    }
  }
}
```

---

## ✅ Validation Rules

The validation script (`scripts/validate.py`) enforces:

1. **All required fields present**
2. **`author` contains `YADUVANSHI1816_`**
3. **`docker_images` is non-empty array**
4. **`startup` is non-empty string**
5. **`environment` variables have `description`**
6. **`scripts` has `installation` and `entry`**
7. **`mounts` have `mount_path`**
8. **`ports` have `port` and `protocol`**
9. **No duplicate egg names/IDs across repo**
10. **Docker images exist (when `--docker` flag used)**
11. **README has creator attribution**

---

## 📝 Complete Example

```json
{
  "name": "PaperMC 1.20.4",
  "description": "PaperMC high-performance Minecraft server 1.20.4. Part of Ultimate Pterodactyl Eggs by YADUVANSHI1816_.",
  "author": "YADUVANSHI1816_",
  "version": "1.2.0",
  "docker_images": [
    "ghcr.io/papermc/paper:1.20.4"
  ],
  "startup": "java -Xms{{SERVER_MEMORY}} -Xmx{{SERVER_MEMORY}} -jar {{JAR_FILE}} --nogui",
  "environment": {
    "JAR_FILE": {
      "description": "Server JAR filename",
      "user_viewable": true,
      "user_editable": true,
      "value": "paper.jar"
    },
    "SERVER_MEMORY": {
      "description": "JVM heap size (e.g., 2G, 4G)",
      "user_viewable": true,
      "user_editable": true,
      "value": "2G"
    },
    "EULA": {
      "description": "Accept Minecraft EULA (must be TRUE)",
      "user_viewable": true,
      "user_editable": true,
      "value": "FALSE"
    },
    "JAVA_OPTS": {
      "description": "Additional JVM options",
      "user_viewable": true,
      "user_editable": true,
      "value": "-XX:+UseG1GC -XX:+ParallelRefProcEnabled"
    }
  },
  "scripts": {
    "installation": {
      "script": "#!/bin/bash\nset -e\n\n# Accept EULA if set\nif [ \"{{EULA}}\" = \"TRUE\" ]; then\n    echo \"eula=true\" > eula.txt\nfi\n\n# Download Paper if JAR doesn't exist\nif [ ! -f \"{{JAR_FILE}}\" ]; then\n    echo \"Downloading Paper 1.20.4...\"\n    curl -o \"{{JAR_FILE}}\" \"https://api.papermc.io/v2/projects/paper/versions/1.20.4/builds/latest/downloads/paper-1.20.4-latest.jar\"\nfi",
      "container": "ghcr.io/papermc/paper:1.20.4",
      "entrypoint": "bash"
    },
    "entry": {
      "script": "#!/bin/bash\nset -e\n\n# Accept EULA\necho \"eula=true\" > eula.txt\n\nexec java -Xms{{SERVER_MEMORY}} -Xmx{{SERVER_MEMORY}} {{JAVA_OPTS}} -jar {{JAR_FILE}} --nogui",
      "container": "ghcr.io/papermc/paper:1.20.4",
      "entrypoint": "bash"
    }
  },
  "mounts": [
    {
      "mount_path": "/home/container",
      "description": "Server files, world data, plugins"
    }
  ],
  "ports": [
    {
      "port": 25565,
      "protocol": "tcp",
      "description": "Minecraft game port"
    },
    {
      "port": 25575,
      "protocol": "tcp",
      "description": "RCON port"
    }
  ]
}
```

---

## 🔗 Related Resources

- [Pterodactyl Egg Documentation](https://pterodactyl.io/panel/1.0/creating_eggs.html)
- [Egg Creation Guide](./egg-creation.md)
- [Validation Script](../scripts/validate.py)
- [Docker Guide](./docker-guide.md)

---

**Project Creator:** YADUVANSHI1816_