# Troubleshooting Guide

Common issues and solutions when using eggs from the **Ultimate Pterodactyl Eggs** repository.

---

## 🚨 Quick Diagnostics

### Check These First

1. **Panel Version** - Ensure Pterodactyl ≥ 1.11 or Pelican ≥ 1.0
2. **Docker Status** - `docker ps` should show running containers
3. **Node Resources** - Check CPU, RAM, disk on the node
4. **Logs** - Always check **Install Log** and **Console Log** in Panel

---

## 🔧 Installation Issues

### "Docker Image Not Found" / "Pull Access Denied"

**Symptoms:**
```
Error: pull access denied for python:3.11-slim, repository does not exist or may require 'docker login'
```

**Solutions:**
1. Verify image exists: `docker pull python:3.11-slim`
2. Check image name/tag in `egg.json` → `docker_images`
3. If private registry: configure Docker credentials on node
4. Use alternative public image if available

### "Installation Script Failed" / "Exit Code 1"

**Symptoms:**
```
Installation script exited with code 1
```

**Solutions:**
1. Check **Install Log** in Panel for specific error
2. Common causes:
   - Network timeout downloading packages
   - Missing dependencies in base image
   - Permission denied (trying to write to read-only path)
   - Script syntax error

3. Test locally:
   ```bash
   docker run -it --rm python:3.11-slim bash
   # Run installation commands manually
   ```

### "No Space Left on Device"

**Symptoms:**
```
write /var/lib/docker/...: no space left on device
```

**Solutions:**
1. Clean Docker: `docker system prune -a`
2. Remove unused images: `docker image prune -a`
3. Increase node disk space
4. Check for runaway logs: `docker logs --tail 100 <container>`

---

## 🚀 Startup Issues

### "Server Starts Then Immediately Stops"

**Symptoms:**
- Status: "Starting" → "Stopped" within seconds
- No error in console

**Causes & Solutions:**

| Cause | Solution |
|-------|----------|
| Startup command fails silently | Add `set -e` to script, check exit codes |
| Process forks and parent exits | Use `exec` to replace shell: `exec java -jar ...` |
| Missing required environment variable | Validate vars in entrypoint, provide defaults |
| Port already in use | Ensure `{{SERVER_PORT}}` used, not hardcoded |
| EULA not accepted (Minecraft) | Set `EULA=TRUE` in environment |

### "Startup Command Not Found" / "Exec Format Error"

**Symptoms:**
```
/bin/bash: java: command not found
exec format error
```

**Solutions:**
1. Wrong base image (e.g., JRE image but need JDK)
2. Architecture mismatch (arm64 image on amd64 node)
3. Binary not in PATH - use full path or install package

### "Permission Denied" on Startup

**Symptoms:**
```
Permission denied: '/home/container/server.jar'
```

**Solutions:**
1. File ownership: `chown -R container:container /home/container`
2. Mount permissions - check node Docker config
3. Script not executable: `chmod +x entrypoint.sh`

---

## 🌐 Network & Port Issues

### "Port Not Accessible" / "Connection Refused"

**Symptoms:**
- Server shows "Running" but can't connect
- `telnet ip port` fails

**Checklist:**
1. **Port defined in egg.json** → `ports` array
2. **Application binds to `0.0.0.0`** not `127.0.0.1`
3. **Correct protocol** (TCP vs UDP) in egg.json
4. **Firewall** on host/node allows port
5. **Pterodactyl port mapping** - check Server → Network tab

### "Web Interface Not Loading" (Nginx/Apache/Node.js)

**Solutions:**
1. App must listen on `0.0.0.0:{{SERVER_PORT}}`
2. Check `SERVER_PORT` variable is used
3. Reverse proxy config (if any) points to correct port
4. SSL termination - Panel handles SSL, app should be HTTP

---

## 💾 Storage & Data Issues

### "Data Lost After Restart/Reinstall"

**Causes:**
1. Mount not defined in `egg.json` → `mounts`
2. Wrong mount path
3. Reinstall wipes container (expected behavior)

**Solutions:**
1. Define all persistent paths in `mounts`:
   ```json
   "mounts": [
     {"mount_path": "/home/container", "description": "App data"},
     {"mount_path": "/data", "description": "Database files"}
   ]
   ```
2. **Backup before reinstall** - Panel → Server → Backup
3. Use Panel's scheduled backups

### "Permission Denied Writing to Mount"

**Solutions:**
1. Fix ownership in entrypoint:
   ```bash
   chown -R container:container /home/container /data
   ```
2. Check mount propagation on node
3. SELinux/AppArmor on host may block - check `dmesg`

---

## 🐳 Docker-Specific Issues

### "Container Exits Immediately (Code 137/143)"

| Code | Meaning | Solution |
|------|---------|----------|
| 137 | OOM Killed (Out of Memory) | Increase `SERVER_MEMORY`, optimize app |
| 143 | SIGTERM received | Normal shutdown, check why Panel sent it |
| 1 | General error | Check application logs |
| 125 | Docker daemon error | Check Docker service status |
| 126 | Command not executable | `chmod +x` script, check shebang |
| 127 | Command not found | Install package, check PATH |

### "Docker Daemon Not Running"

**Solutions:**
1. `systemctl status docker` on node
2. `systemctl restart docker`
3. Check disk space: `df -h`
4. Check Docker logs: `journalctl -u docker`

---

## 🔧 Panel-Specific Issues

### Pterodactyl Panel

- **Egg not showing** → Clear browser cache, check Nest assignment
- **Variables not substituting** → Use `{{VAR}}` format exactly
- **SFTP not working** → Check `sftp` port (default 2022) in node config

### Pelican Panel

- Similar to Pterodactyl
- Some variable formats may differ
- Check Pelican docs for version-specific differences

---

## 📋 Debugging Checklist

### For Egg Authors

- [ ] Test `docker pull <image>` manually
- [ ] Run container interactively: `docker run -it <image> bash`
- [ ] Test startup command inside container
- [ ] Verify all `{{VARIABLES}}` resolve correctly
- [ ] Check mounts persist data: `docker run -v test:/home/container ...`
- [ ] Test graceful shutdown: `docker stop <container>`
- [ ] Validate with `python scripts/validate.py --egg <path>`

### For Server Admins

- [ ] Check Install Log (Panel → Server → Logs → Install)
- [ ] Check Console Log (Panel → Server → Console)
- [ ] Check Docker logs: `docker logs <container_id>`
- [ ] Verify node resources: `htop`, `df -h`, `free -h`
- [ ] Test network: `docker exec <container> netstat -tulpn`
- [ ] Check Panel version compatibility

---

## 🆘 Getting Help

### Before Asking

1. **Search existing issues** on GitHub
2. **Run validation**: `python scripts/validate.py --egg <path>`
3. **Collect logs**: Install log, Console log, Docker logs
4. **Note versions**: Panel, Docker, Egg, Base image

### Create an Issue

Use the **Bug Report** template with:
- Egg name and version
- Panel version
- Docker version
- Steps to reproduce
- Full error logs
- What you've tried

### Community Resources

- [Pterodactyl Discord](https://discord.gg/pterodactyl)
- [Pelican Discord](https://discord.gg/pelican)
- [GitHub Discussions](https://github.com/YADUVANSHI1816_/ultimate-pterodactyl-eggs/discussions)

---

## 📝 Common Egg-Specific Issues

### Minecraft Eggs
- **EULA**: Must set `EULA=TRUE` in environment
- **Memory**: Use `-Xms{{SERVER_MEMORY}} -Xmx{{SERVER_MEMORY}}`
- **Version**: Set `VERSION` or `BUILD_NUMBER` for specific builds
- **Plugins/Mods**: Place in `/home/container/plugins` or `/mods`

### Database Eggs
- **Initialization**: First startup creates data directory
- **Passwords**: Set via environment variables, not config files
- **Persistence**: Ensure `/data` or `/var/lib/...` is mounted
- **Backups**: Use `pg_dump`, `mysqldump`, `mongodump` in cron

### Web Hosting Eggs
- **Port**: App must use `{{SERVER_PORT}}`
- **Document Root**: Usually `/home/container/public` or `/home/container`
- **SSL**: Handled by Panel, app runs HTTP
- **Static Files**: Configure nginx/apache to serve from correct path

### Bot Eggs (Discord/Telegram)
- **Token**: Set via `BOT_TOKEN` environment variable (never hardcode!)
- **Intents**: Enable required intents in developer portal
- **Persistence**: Mount `/home/container/data` for databases/files
- **Restart Policy**: Panel handles restarts, ensure graceful shutdown

---

**Project Creator:** YADUVANSHI1816_