# Docker Guide for Egg Authors

Best practices for creating efficient, secure, and reliable Docker-based eggs for Pterodactyl Panel.

---

## 🎯 Base Image Selection

### Preferred Images (Official, Maintained)

| Language/Tool | Recommended Image | Size | Notes |
|---------------|-------------------|------|-------|
| Python | `python:3.11-slim` | ~115MB | Debian-based, glibc |
| Python | `python:3.11-alpine` | ~45MB | musl libc, smaller |
| Node.js | `node:20-slim` | ~180MB | Debian-based |
| Node.js | `node:20-alpine` | ~80MB | musl libc |
| Java | `eclipse-temurin:21-jre` | ~200MB | JRE only, smaller |
| Java | `eclipse-temurin:21-jdk` | ~400MB | Full JDK |
| PHP | `php:8.3-fpm-alpine` | ~80MB | PHP-FPM |
| Go | `golang:1.22-alpine` | ~130MB | Build image |
| Go | `alpine:3.19` | ~5MB | Runtime (scratch/distroless) |
| Rust | `rust:1.78-slim` | ~1.2GB | Build image |
| .NET | `mcr.microsoft.com/dotnet/aspnet:8.0` | ~100MB | Runtime |

### Image Selection Rules

1. **Prefer `slim` over full images** - smaller attack surface
2. **Use `alpine` for minimal size** - but watch for musl libc issues
3. **Pin exact versions** - `python:3.11.9-slim` not `python:3.11-slim`
4. **Avoid `latest` tag** - breaks reproducibility
5. **Use official images** - from verified publishers only

---

## 🔒 Security Best Practices

### Run as Non-Root

```dockerfile
# Create user
RUN addgroup -g 1000 -S container && \
    adduser -u 1000 -S container -G container

# Switch to non-root
USER container
WORKDIR /home/container
```

### In egg.json Scripts

```json
"scripts": {
  "installation": {
    "script": "#!/bin/bash\n...",
    "container": "python:3.11-slim",
    "entrypoint": "bash"
  },
  "entry": {
    "script": "#!/bin/bash\n...",
    "container": "python:3.11-slim",
    "entrypoint": "bash"
  }
}
```

Pterodactyl runs scripts as the container user by default.

### Minimize Capabilities

Only request what you need. Avoid:
- `--privileged`
- `--cap-add=ALL`
- `--cap-add=CAP_SYS_ADMIN`

If you need specific capabilities, document them clearly.

### Scan for Vulnerabilities

```bash
# Docker Scout (built-in)
docker scout cves python:3.11-slim

# Trivy
trivy image python:3.11-slim

# Grype
grype python:3.11-slim
```

---

## 📦 Layer Optimization

### Multi-Stage Builds (For Custom Images)

```dockerfile
# Build stage
FROM golang:1.22-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -o /app/server .

# Runtime stage
FROM alpine:3.19
RUN addgroup -g 1000 -S container && \
    adduser -u 1000 -S container -G container
USER container
WORKDIR /home/container
COPY --from=builder /app/server .
CMD ["./server"]
```

### Cache Dependencies

```dockerfile
# Python - copy requirements first
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
```

### Clean Up

```dockerfile
# Remove package caches
RUN apt-get clean && rm -rf /var/lib/apt/lists/*

# Remove pip cache
RUN pip install --no-cache-dir ...

# Remove build tools after use
RUN apk del build-base
```

---

## 🚀 Startup & Signal Handling

### Graceful Shutdown

Your entrypoint **must** handle SIGTERM:

```bash
#!/bin/bash
# entrypoint.sh

# Trap SIGTERM
trap 'echo "Shutting down..."; kill -TERM $child; wait $child' TERM

# Start your application
exec your-application &

child=$!
wait "$child"
```

### Java JVM Signals

```bash
#!/bin/bash
# For Java applications
trap 'kill -TERM $PID' TERM
java -Xms${MEMORY} -Xmx${MEMORY} -jar server.jar &
PID=$!
wait $PID
```

### Process Management

- Use `exec` to replace shell with your process (PID 1)
- Avoid `nohup` or backgrounding without proper wait
- Use `tini` or `dumb-init` for proper signal forwarding:

```dockerfile
# In custom Dockerfile
ENV TINI_VERSION=v0.19.0
ADD https://github.com/krallin/tini/releases/download/${TINI_VERSION}/tini /tini
RUN chmod +x /tini
ENTRYPOINT ["/tini", "--"]
```

---

## 💾 Persistent Storage

### Mount Points

Standard Pterodactyl mount paths:

| Path | Purpose |
|------|---------|
| `/home/container` | Main application data (default) |
| `/data` | Additional data volume |
| `/config` | Configuration files |
| `/logs` | Log files |

### In egg.json

```json
"mounts": [
  {
    "mount_path": "/home/container",
    "description": "Application files, world data, plugins"
  },
  {
    "mount_path": "/data",
    "description": "Database files, additional storage"
  }
]
```

### Permissions

Ensure your application can write to mount points:

```bash
# In install.sh or entrypoint
chown -R container:container /home/container /data
```

---

## 🌐 Networking & Ports

### Expose Ports in egg.json

```json
"ports": [
  {
    "port": 25565,
    "protocol": "tcp",
    "description": "Minecraft game port"
  },
  {
    "port": 25575,
    "protocol": "tcp",
    "description": "RCON administration port"
  },
  {
    "port": 8080,
    "protocol": "tcp",
    "description": "HTTP web interface"
  }
]
```

### Binding to Interfaces

- **Always bind to `0.0.0.0`** (all interfaces) inside container
- Pterodactyl maps host ports dynamically
- Use `{{SERVER_PORT}}` variable for assigned port

```bash
# Good
java -jar server.jar --port {{SERVER_PORT}} --bind 0.0.0.0

# Bad - binds only to localhost
java -jar server.jar --port {{SERVER_PORT}} --bind 127.0.0.1
```

---

## 🔧 Environment Variables

### Panel-Provided Variables

| Variable | Description |
|----------|-------------|
| `SERVER_MEMORY` | Memory limit (e.g., `2G`) |
| `SERVER_PORT` | Assigned port number |
| `SERVER_IP` | Server IP address |
| `SERVER_ID` | Internal server ID |

### Define in egg.json

```json
"environment": {
  "JAVA_OPTS": {
    "description": "JVM options",
    "user_viewable": true,
    "user_editable": true,
    "value": "-Xms{{SERVER_MEMORY}} -Xmx{{SERVER_MEMORY}}"
  },
  "EULA": {
    "description": "Accept Minecraft EULA",
    "user_viewable": true,
    "user_editable": true,
    "value": "false"
  }
}
```

### Validation in Scripts

```bash
#!/bin/bash
# Validate required variables
if [ -z "${REQUIRED_VAR}" ]; then
    echo "ERROR: REQUIRED_VAR is not set"
    exit 1
fi

# Provide defaults
PORT=${SERVER_PORT:-25565}
MEMORY=${SERVER_MEMORY:-2G}
```

---

## 📏 Resource Limits

### Memory

```json
// In egg.json - document recommended minimums
"description": "Requires minimum 2GB RAM. Set SERVER_MEMORY accordingly."
```

### CPU

Pterodactyl handles CPU limits via Docker `--cpus`. No special config needed.

### Disk

Monitor disk usage in long-running servers. Recommend cleanup scripts:

```bash
# In entrypoint or cron
find /home/container/logs -name "*.log" -mtime +7 -delete
```

---

## 🧪 Testing Docker Images Locally

### Build & Test

```bash
# If using custom Dockerfile
cd categories/languages/python-3.11
docker build -t test-python-3.11 .

# Run interactively
docker run -it --rm \
    -v $(pwd):/home/container \
    -e MAIN_FILE=test.py \
    -e SERVER_MEMORY=512M \
    test-python-3.11 bash

# Test startup
docker run --rm \
    -v $(pwd):/home/container \
    -e MAIN_FILE=test.py \
    test-python-3.11 python3 test.py
```

### Debug Container

```bash
# Run with shell access
docker run -it --rm --entrypoint bash test-python-3.11

# Inspect running container
docker exec -it <container_id> bash
```

---

## 📋 Checklist for Egg Authors

### Docker Image
- [ ] Uses official base image
- [ ] Pinned version tag (not `latest`)
- [ ] Slim/alpine variant preferred
- [ ] Non-root user configured
- [ ] Vulnerability scanned

### Startup
- [ ] Handles SIGTERM gracefully
- [ ] Binds to `0.0.0.0`
- [ ] Uses `{{SERVER_PORT}}` variable
- [ ] Uses `exec` for PID 1

### Storage
- [ ] Mounts defined in egg.json
- [ ] Permissions set correctly
- [ ] Documented persistent paths

### Security
- [ ] No hardcoded secrets
- [ ] Minimal capabilities
- [ ] Input validation in scripts
- [ ] No unnecessary root commands

### Documentation
- [ ] All env vars documented
- [ ] Ports documented
- [ ] Mounts documented
- [ ] Startup command explained

---

## 🔗 Resources

- [Dockerfile Best Practices](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)
- [Pterodactyl Egg Documentation](https://pterodactyl.io/panel/1.0/creating_eggs.html)
- [Distroless Images](https://github.com/GoogleContainerTools/distroless)
- [Docker Scout](https://docs.docker.com/scout/)

---

**Project Creator:** YADUVANSHI1816_