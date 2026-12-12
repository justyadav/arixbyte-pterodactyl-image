# Security Policy

## Supported Versions

| Version | Supported          |
| ------- | ------------------ |
| 1.x.x   | ✅ Yes             |
| < 1.0   | ❌ No              |

---

## Reporting a Vulnerability

We take security seriously. If you discover a security vulnerability in this repository, please report it responsibly.

### 📧 How to Report

**Email:** security@yaduvanshi1816.dev (or create a private GitHub Security Advisory)

**Please include:**
- Description of the vulnerability.
- Affected egg(s) or component(s).
- Steps to reproduce.
- Potential impact.
- Suggested fix (if any).

### ⏱️ Response Timeline

| Severity | Acknowledgment | Fix Target |
|----------|----------------|------------|
| Critical | 24 hours       | 72 hours   |
| High     | 48 hours       | 1 week     |
| Medium   | 72 hours       | 2 weeks    |
| Low      | 1 week         | Next release |

---

## Security Considerations for Eggs

### For Egg Authors

1. **Never hardcode secrets** (passwords, API keys, tokens) in:
   - `egg.json`
   - `install.sh` / `entrypoint.sh`
   - `Dockerfile`
   - Any configuration templates

2. **Use environment variables** for all sensitive configuration:
   ```json
   {
     "environment": {
       "DATABASE_PASSWORD": {
         "description": "Database password (set in panel)",
         "user_viewable": true,
         "user_editable": true,
         "value": ""
       }
     }
   }
   ```

3. **Run as non-root user** where possible:
   ```dockerfile
   USER container
   ```

4. **Minimize attack surface**:
   - Use `slim` or `alpine` base images.
   - Remove unnecessary packages.
   - Drop unnecessary capabilities.

5. **Validate all inputs** in shell scripts:
   ```bash
   # Bad
   eval "$USER_INPUT"

   # Good
   printf "%s\n" "$USER_INPUT"
   ```

### For Users Deploying Eggs

1. **Change default passwords** immediately after deployment.
2. **Use strong, unique passwords** for each service.
3. **Enable firewall rules** to restrict port access.
4. **Keep Docker images updated** - rebuild servers periodically.
5. **Monitor logs** for suspicious activity.
6. **Use Pterodactyl's backup system** for disaster recovery.

---

## Known Security Limitations

### Pterodactyl Panel Architecture

- Eggs run as containers with the permissions granted by the Panel.
- The Panel's `docker` daemon access means eggs can potentially escape if misconfigured.
- Always run Pterodactyl on a dedicated host or isolated VM.

### Docker Image Trust

- This repository references **third-party Docker images**.
- We only recommend **official images** from verified publishers.
- Users should verify image signatures and scan for vulnerabilities:
  ```bash
  docker scout cves python:3.11-slim
  ```

### Upstream Software Vulnerabilities

- Eggs deploy upstream software (Minecraft, PostgreSQL, etc.).
- Vulnerabilities in upstream software are **not** our responsibility.
- Keep deployed software updated via Panel reinstall or image rebuild.

---

## Security Best Practices Checklist

### When Creating an Egg

- [ ] No hardcoded credentials anywhere
- [ ] All secrets via environment variables
- [ ] Non-root user in Dockerfile
- [ ] Minimal base image (alpine/slim)
- [ ] Proper SIGTERM handling for graceful shutdown
- [ ] Input validation in all scripts
- [ ] Documented required capabilities
- [ ] Persistent mounts defined correctly

### When Deploying an Egg

- [ ] Set strong passwords for all services
- [ ] Configure firewall to limit exposed ports
- [ ] Enable automatic backups
- [ ] Monitor resource usage
- [ ] Update images regularly
- [ ] Review container logs periodically

---

## Disclosure Policy

- We follow **Coordinated Vulnerability Disclosure**.
- Public disclosure will occur **after a fix is available**.
- Credit will be given to reporters (unless anonymity requested).
- No legal action against good-faith security research.

---

## Contact

**Project Creator:** YADUVANSHI1816_
**Security Email:** security@yaduvanshi1816.dev
**GitHub:** [@YADUVANSHI1816](https://github.com/YADUVANSHI1816)

---

*This security policy applies to the Ultimate Pterodactyl Eggs repository and its egg configurations. It does not cover the Pterodactyl Panel software itself - please report Panel vulnerabilities to the Pterodactyl team directly.*