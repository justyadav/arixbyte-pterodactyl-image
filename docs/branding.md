# Branding Guidelines

This document defines the branding requirements for the **Ultimate Pterodactyl Eggs** repository and all contributed eggs.

---

## 👑 Original Project Creator (Mandatory)

### Attribution Requirements

**Every egg, documentation file, and repository root MUST prominently display:**

> **Created by: YADUVANSHI1816_**

### Where It Must Appear

| Location | Requirement |
|----------|-------------|
| Root `README.md` | Prominent header/badge |
| Every egg `README.md` | "Original Project" section (mandatory) |
| `LICENSE` file | Copyright notice |
| `CHANGELOG.md` | Project creator credit |
| GitHub repository description | "Created by YADUVANSHI1816_" |

### Format Standards

```markdown
## Original Project
Created by: **YADUVANSHI1816_**

Repository: https://github.com/YADUVANSHI1816_/ultimate-pterodactyl-eggs
```

**Variations NOT allowed:**
- ❌ "Created by YADUVANSHI1816" (missing underscore)
- ❌ "Author: YADUVANSHI1816_" (wrong label)
- ❌ Buried in fine print or comments only
- ❌ Removed or replaced

---

## 🏢 Contributor Branding (Optional)

### What Contributors May Add

Contributors may add their own branding **below** the Original Project section:

```markdown
## Egg Contributor
Company: Your Company Name
Website: https://your-company.com
Maintainer: Your Name
Logo: https://your-company.com/logo.png
Contact: email@your-company.com
```

### Allowed Fields

| Field | Required | Description |
|-------|:--------:|-------------|
| `Company` | No | Company/organization name |
| `Website` | No | Company website URL |
| `Maintainer` | No | Individual maintainer name |
| `Logo` | No | URL to logo image (max 200px width) |
| `Contact` | No | Email or contact link |

### Rules for Contributor Branding

1. **Must be below** the "Original Project" section
2. **Must not imply** endorsement by upstream projects
3. **Must not claim** ownership of upstream software
4. **Must be truthful** and verifiable
5. **Logo** must be hosted externally (not in repo)

### Prohibited

- ❌ Removing or modifying "Original Project" section
- ❌ Placing contributor branding above original attribution
- ❌ Using upstream project logos as your own
- ❌ Adding branding to eggs you didn't contribute
- ❌ Misleading claims (e.g., "Official Docker Image" when not)

---

## 🎨 Visual Branding

### Repository Banner

The root `README.md` includes a custom banner:

```markdown
# 🚀 Ultimate Pterodactyl Eggs

### **Created & Maintained by YADUVANSHI1816_**
```

### Badges

Standard badges used:

```markdown
[![Project Creator](https://img.shields.io/badge/Creator-YADUVANSHI1816___-blue?style=for-the-badge&logo=github)](https://github.com/YADUVANSHI1816)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](https://opensource.org/licenses/MIT)
```

### Egg README Header

```markdown
# Egg Name

Brief description.

## Original Project
Created by: **YADUVANSHI1816_**

Repository: https://github.com/YADUVANSHI1816_/ultimate-pterodactyl-eggs
```

---

## 📝 Egg JSON Branding Fields

### Author Field

```json
{
  "author": "YADUVANSHI1816_"
}
```

**Required:** Every `egg.json` must have `author` containing `YADUVANSHI1816_`.

### Description Field

Should mention the project:

```json
{
  "description": "Python 3.11 runtime for Pterodactyl. Part of Ultimate Pterodactyl Eggs by YADUVANSHI1816_."
}
```

---

## 🔄 Enforcement

### Automated Checks

The validation script (`scripts/validate.py`) checks:

```bash
python scripts/validate.py --branding
```

**Checks performed:**
1. Root README contains `YADUVANSHI1816_`
2. Every egg README contains `YADUVANSHI1816_`
3. Every egg README has "Original Project" section
4. Every `egg.json` has `author` containing `YADUVANSHI1816_`

### CI Pipeline

GitHub Actions (`.github/workflows/validate-eggs.yml`) runs branding validation on every PR.

**PR will fail if:**
- Missing creator attribution
- Incorrect format
- Contributor branding above original

---

## 📋 Compliance Checklist

### For Every Egg

- [ ] `egg.json` → `author` includes `YADUVANSHI1816_`
- [ ] `README.md` → "Original Project" section present
- [ ] `README.md` → "Created by: **YADUVANSHI1816_**" exactly
- [ ] `README.md` → Repository link included
- [ ] Contributor branding (if any) **below** original section

### For Repository

- [ ] Root `README.md` → Creator badge and text
- [ ] `LICENSE` → Copyright (c) 2025 YADUVANSHI1816_
- [ ] `CHANGELOG.md` → Project creator credited
- [ ] GitHub repo description → "Created by YADUVANSHI1816_"

---

## ❓ FAQ

### Q: Can I fork and remove the branding?
**A:** No. The MIT license requires preserving the copyright notice. The branding is part of the project identity.

### Q: My company wants to sponsor an egg. Can we add our logo?
**A:** Yes! Add it in the "Egg Contributor" section. You cannot replace the original creator attribution.

### Q: I'm contributing an egg for a client. Can I add their branding?
**A:** Yes, in the "Egg Contributor" section. The original creator attribution remains mandatory.

### Q: What if I modify an existing egg?
**A:** Keep the original creator attribution. Add your name to "Egg Contributor" if you made significant changes.

### Q: Can I use the project logo for my own marketing?
**A:** The project name "Ultimate Pterodactyl Eggs" and creator name "YADUVANSHI1816_" are identifiers. You may reference the project but not imply endorsement.

---

## 📞 Contact

For branding questions or exceptions:

**Project Creator:** YADUVANSHI1816_
**GitHub:** [@YADUVANSHI1816](https://github.com/YADUVANSHI1816)

---

**Remember:** This project exists because of **YADUVANSHI1816_**. The branding ensures proper credit while allowing contributors to showcase their work. Thank you for respecting this!