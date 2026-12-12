# Contributing to Ultimate Pterodactyl Eggs

Thank you for your interest in contributing to **Ultimate Pterodactyl Eggs**! This project is created and maintained by **YADUVANSHI1816_** and we welcome contributions from the community.

---

## 📋 Table of Contents

- [Code of Conduct](#-code-of-conduct)
- [Getting Started](#-getting-started)
- [Egg Contribution Standards](#-egg-contribution-standards)
- [Branding Guidelines](#-branding-guidelines)
- [Pull Request Process](#-pull-request-process)
- [Testing Your Egg](#-testing-your-egg)
- [Reporting Issues](#-reporting-issues)

---

## 🤝 Code of Conduct

By participating in this project, you agree to abide by our Code of Conduct:
- Be respectful and inclusive.
- Provide constructive feedback.
- Do not remove or alter the **original project creator attribution (YADUVANSHI1816_)**.
- Follow the egg standards documented here.

---

## 🚀 Getting Started

1. **Fork** the repository.
2. **Clone** your fork: `git clone https://github.com/YOUR-USERNAME/ultimate-pterodactyl-eggs.git`
3. **Create a branch**: `git checkout -b feature/your-egg-name`
4. **Add your egg** following the standards below.
5. **Run validation**: `python scripts/validate.py`
6. **Commit and push** your changes.
7. **Open a Pull Request** against the `main` branch.

---

## 🥚 Egg Contribution Standards

### Required Structure

Every egg **must** have its own directory under the appropriate category:

```
categories/<category>/<egg-name>/
├── egg.json              # REQUIRED - Pterodactyl egg configuration
├── README.md             # REQUIRED - Documentation with branding
├── CHANGELOG.md          # RECOMMENDED - Version history for this egg
├── Dockerfile            # OPTIONAL - Custom Dockerfile if needed
├── install.sh            # OPTIONAL - Installation script
├── entrypoint.sh         # OPTIONAL - Custom entrypoint
├── config/               # OPTIONAL - Configuration templates
└── .github/
    └── workflows/
        └── test-egg.yml  # OPTIONAL - Per-egg CI testing
```

### Naming Convention

**Format:** `category-software-version`

Examples:
- `languages-python-3.11`
- `minecraft-paper-1.20.4`
- `databases-postgresql-16`
- `discord-bots-discord.py-latest`

### Egg JSON Requirements

Every `egg.json` **must** include:

| Field | Required | Description |
|-------|:--------:|-------------|
| `name` | ✅ | Human-readable egg name |
| `description` | ✅ | Clear description of what this egg deploys |
| `author` | ✅ | Must include `YADUVANSHI1816_` (original creator) |
| `version` | ✅ | Semantic versioning (e.g., `1.0.0`) |
| `docker_images` | ✅ | Array of valid Docker image references |
| `startup` | ✅ | Startup command with `{{VARIABLE}}` substitution |
| `environment` | ✅ | Environment variables with descriptions |
| `scripts` | ✅ | At minimum: `installation`, `entry` |
| `mounts` | ✅ | Persistent storage paths |
| `ports` | ✅ | Exposed ports with protocol & description |

### Docker Image Guidelines

- **Use official images** from Docker Hub (e.g., `python:3.11-slim`, `node:20-alpine`).
- **Pin specific tags** (avoid `latest` unless absolutely necessary).
- **Document the image source** in the egg's README.
- **Prefer slim/alpine variants** for smaller attack surface.

### Security Requirements

- **No hardcoded credentials** in `egg.json`, scripts, or Dockerfiles.
- **Run as non-root** where possible (document if root is required).
- **Minimize capabilities** — only request what's needed.
- **Validate all user inputs** in startup/install scripts.

### Persistence

- Define `mounts` for all data that must survive container restarts.
- Use standard Pterodactyl mount points (e.g., `/home/container`, `/data`).
- Document which paths are persistent.

---

## 🏷️ Branding Guidelines

### Mandatory: Original Project Attribution

**Every egg's `README.md` MUST include this section exactly:**

```markdown
## Original Project
Created by: **YADUVANSHI1816_**

Repository: https://github.com/YADUVANSHI1816_/ultimate-pterodactyl-eggs
```

**This attribution must NEVER be removed, modified, or obscured.**

### Optional: Contributor Branding

You may add your own branding **below** the Original Project section:

```markdown
## Egg Contributor
Company: Your Company Name
Website: https://your-company.com
Maintainer: Your Name
Logo: https://your-company.com/logo.png
Contact: email@your-company.com
```

### Rules

| Rule | Details |
|------|---------|
| ✅ Allowed | Add company name, website, maintainer name, logo URL, contact info |
| ✅ Allowed | Add branding to eggs you personally contribute |
| ❌ Forbidden | Remove or modify `YADUVANSHI1816_` attribution |
| ❌ Forbidden | Claim ownership of upstream software (Minecraft, PostgreSQL, etc.) |
| ❌ Forbidden | Add branding to eggs you did not contribute |
| ❌ Forbidden | Use branding to imply endorsement by upstream projects |

---

## 🔄 Pull Request Process

1. **Title Format**: `[Category] Egg Name - Brief Description`
   - Example: `[Languages] Python 3.12 - Add Python 3.12 runtime egg`

2. **Description Must Include**:
   - What the egg does.
   - Docker image(s) used.
   - Tested Pterodactyl version(s).
   - Any special configuration notes.
   - Link to upstream project documentation.

3. **Required Checks** (CI will verify):
   - ✅ `python scripts/validate.py` passes
   - ✅ All required files present
   - ✅ No duplicate egg identifiers
   - ✅ Docker images exist and are pullable
   - ✅ Branding section present in README

4. **Review Process**:
   - Maintainers will review within 7 days.
   - Changes may be requested.
   - Once approved, PR will be merged.

---

## 🧪 Testing Your Egg

### Local Testing

```bash
# Run the validation script
python scripts/validate.py --egg categories/languages/python-3.11

# Test with Docker (if you have Docker installed)
cd categories/languages/python-3.11
docker build -t test-egg .  # if custom Dockerfile
# Or test startup command manually in a container
```

### Test Checklist

- [ ] Egg imports successfully in Pterodactyl Panel.
- [ ] Server installs without errors.
- [ ] Startup command executes correctly.
- [ ] Environment variables work as documented.
- [ ] Persistent mounts retain data after restart.
- [ ] Exposed ports are accessible.
- [ ] Graceful shutdown works (SIGTERM handling).

---

## 🐛 Reporting Issues

### Bug Reports

Use the **Bug Report** issue template. Include:
- Egg name and version.
- Pterodactyl/Pelican version.
- Docker image used.
- Steps to reproduce.
- Expected vs actual behavior.
- Logs/error messages.

### Feature Requests

Use the **Feature Request** template. Describe:
- The use case.
- Proposed solution.
- Alternatives considered.

### New Egg Requests

Use the **Egg Request** template. Include:
- Software name and official website.
- Docker image availability.
- Target category.
- Any special requirements (ports, persistence, licenses).

---

## 📚 Resources

- [Egg Creation Guide](./docs/egg-creation.md)
- [Docker Best Practices](./docs/docker-guide.md)
- [Installation Guide](./docs/installation.md)
- [Troubleshooting](./docs/troubleshooting.md)
- [Pterodactyl Egg Documentation](https://pterodactyl.io/panel/1.0/creating_eggs.html)
- [Pelican Panel Documentation](https://pelican.dev/docs/)

---

## 🙏 Acknowledgments

**Original Project Creator:** YADUVANSHI1816_

Thank you to all contributors who help make this repository a valuable resource for the Pterodactyl community!

---

> **Reminder:** By contributing, you agree that your contributions will be licensed under the MIT License and that the original creator attribution (YADUVANSHI1816_) will be preserved in perpetuity.