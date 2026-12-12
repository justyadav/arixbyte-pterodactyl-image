# Python 3.11 Egg - Changelog

All notable changes to this egg will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this egg adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [1.0.0] - 2025-XX-XX

### Added
- Initial release of Python 3.11 egg
- Python 3.11 slim base image (`python:3.11-slim`)
- Automatic dependency installation via `requirements.txt`
- Configurable main file via `MAIN_FILE` environment variable
- Graceful shutdown handling (SIGTERM/SIGINT)
- Persistent storage at `/home/container`
- Exposed ports: 8080, 8000, 5000, 3000 (TCP)
- Default application template with heartbeat
- Build tools for native package compilation (build-essential, libssl-dev, libffi-dev)
- Security hardening: non-root user, unbuffered output, no bytecode cache

### Configuration
- `MAIN_FILE`: Entry point (default: `main.py`)
- `REQUIREMENTS_FILE`: Dependencies file (default: `requirements.txt`, empty to disable)
- Internal: `PYTHONUNBUFFERED=1`, `PYTHONDONTWRITEBYTECODE=1`, `PIP_NO_CACHE_DIR=1`

### Scripts
- `installation`: System deps, pip upgrade, requirements install, default app creation
- `entry`: Graceful startup with signal handling

### Tested On
- Pterodactyl Panel 1.11+
- Pelican Panel 1.0+
- Docker 24.0+

---

## Versioning

This egg follows semantic versioning:
- **MAJOR**: Breaking changes to configuration, startup, or mounts
- **MINOR**: New features, additional ports, new environment variables
- **PATCH**: Bug fixes, documentation updates, base image version bumps

---

## Upgrade Guide

### From Future Versions
When upgrading, always:
1. Backup server data (Panel → Server → Backup)
2. Re-import updated `egg.json`
3. Reinstall server (Panel → Server → Reinstall)
4. Verify application works

---

**Egg Author:** YADUVANSHI1816_
**Project:** Ultimate Pterodactyl Eggs