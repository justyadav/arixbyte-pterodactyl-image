# Installation Guide

This guide explains how to import and use eggs from the **Ultimate Pterodactyl Eggs** repository in your Pterodactyl Panel or Pelican Panel.

---

## 📋 Prerequisites

- **Pterodactyl Panel** v1.11+ or **Pelican Panel** v1.0+
- **Docker** installed and running on your nodes
- **Administrator access** to the Panel

---

## 🎯 Method 1: Import via Panel UI (Recommended)

### Step 1: Download the Egg

1. Navigate to the egg you want in this repository:
   ```
   https://github.com/YADUVANSHI1816_/ultimate-pterodactyl-eggs/tree/main/categories/<category>/<egg-name>
   ```
2. Click on `egg.json` → Click **Raw** → Save the file locally (e.g., `python-3.11.json`)

### Step 2: Import in Pterodactyl Panel

1. Log in to your **Pterodactyl Panel Admin Area**
2. Navigate to **Nests** in the left sidebar
3. Select an existing Nest or click **Create New** to make a new one
4. Click **Import Egg** (top right)
5. Upload the `egg.json` file you downloaded
6. Click **Import**

### Step 3: Assign to a Node

1. After import, click on the egg to edit it
2. Go to the **Nodes** tab
3. Select which nodes this egg should be available on
4. Save changes

### Step 4: Create a Server

1. Go to **Servers** → **Create New**
2. Select the Nest and Egg you just imported
3. Fill in server details (name, user, etc.)
4. Configure **Startup** variables (memory, version, etc.)
5. Click **Create Server**
6. Start the server!

---

## 🎯 Method 2: Import via CLI (pterodactyl-cli)

If you prefer command-line tools:

```bash
# Install pterodactyl-cli
pip install pterodactyl-cli

# Configure
pterodactyl-cli configure --url https://your-panel.com --api-key ptla_xxxxx

# Import egg
pterodactyl-cli eggs import --nest-id 1 --file categories/languages/python-3.11/egg.json
```

---

## 🎯 Method 3: Direct Database Insert (Advanced)

> **Warning:** Only for advanced users. Backup your database first.

```sql
-- Insert into eggs table (adjust values as needed)
INSERT INTO eggs (nest_id, name, description, author, docker_images, startup, environment, scripts, mounts, ports, created_at, updated_at)
VALUES (1, 'Python 3.11', 'Python 3.11 runtime', 'YADUVANSHI1816_', '["python:3.11-slim"]', 'python3 {{FILE}}', '{}', '{}', '[]', '[]', NOW(), NOW());
```

---

## ⚙️ Configuring Egg Variables

After creating a server, configure these common variables in the **Startup** tab:

| Variable | Description | Example |
|----------|-------------|---------|
| `SERVER_MEMORY` | Memory limit for the container | `2G`, `4G` |
| `EGG_VERSION` | Software version to install | `3.11`, `1.20.4`, `latest` |
| `STARTUP_COMMAND` | Custom startup override | `python3 main.py` |

Each egg documents its specific variables in its `README.md`.

---

## 🔄 Updating an Egg

### Option A: Re-import (Recommended)

1. Download the updated `egg.json`
2. In Panel Admin → Nests → Select Egg → **Delete Egg**
3. Re-import the new `egg.json`
4. Reassign to nodes
5. **Reinstall** affected servers (Panel → Server → Reinstall)

### Option B: Edit in Place

1. Panel Admin → Nests → Select Egg
2. Modify fields directly
3. Save
4. Restart servers for changes to take effect

---

## 🐳 Changing Docker Images

To use a different Docker image:

1. Edit `egg.json` locally
2. Change the `docker_images` array:
   ```json
   "docker_images": ["ghcr.io/my-org/python:3.11-slim"]
   ```
3. Re-import or edit in Panel
4. Reinstall servers

**Best Practice:** Always pin specific tags (e.g., `python:3.11.9-slim`) rather than `latest`.

---

## 📦 Pelican Panel Compatibility

Most eggs work on **Pelican Panel** with no changes. Differences to note:

| Feature | Pterodactyl | Pelican |
|---------|-------------|---------|
| Egg Import | ✅ Native | ✅ Native |
| Variable Substitution | `{{VAR}}` | `{{VAR}}` |
| Mounts | ✅ | ✅ |
| Startup Scripts | ✅ | ✅ |

If an egg uses Pterodactyl-specific features, it will be noted in the egg's README.

---

## 🛠️ Troubleshooting Import Issues

### "Invalid JSON" Error
- Ensure you downloaded the **Raw** file from GitHub
- Validate locally: `python scripts/validate.py --egg categories/...`

### "Docker Image Not Found"
- The image may not exist or be private
- Check the egg's README for alternative images
- Build a custom image if needed

### "Startup Command Failed"
- Check the container logs in Panel
- Verify the startup command matches the software
- Ensure required environment variables are set

### "Mount Permission Denied"
- Ensure the node's Docker daemon has proper permissions
- Check that mount paths exist in the container

---

## 📚 Next Steps

- [Egg Creation Guide](./egg-creation.md) - Learn to create your own eggs
- [Docker Guide](./docker-guide.md) - Docker best practices
- [Troubleshooting](./troubleshooting.md) - Common issues and fixes
- [Branding Guidelines](./branding.md) - Contributor branding rules

---

**Project Creator:** YADUVANSHI1816_