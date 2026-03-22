# Server Deployment Guide — ADHD Assistant

Deploy OpenClaw + the ADHD assistant to a separate machine running Docker.
This is for a **single-user, persistent, LAN-accessible** instance.

---

## What you need

- A server PC running Linux (or Windows with WSL2 + Docker Desktop)
- Docker + Docker Compose installed on the server
- SSH access to the server from your dev machine
- Git installed on the server (or you can rsync files instead)
- A private GitHub repo with this code (or direct file transfer — see below)

---

## One-time setup on the server

### 1. Get the code onto the server

**Option A — Git (recommended):**
```bash
# On your dev machine: push to your private GitHub repo first, then on the server:
ssh user@your-server

git clone https://github.com/YOUR_USERNAME/YOUR_REPO.git openclaw
cd openclaw
```

**Option B — Direct file copy (no GitHub needed):**
```bash
# From your dev machine (PowerShell or bash):
rsync -avz --exclude='.git' --exclude='node_modules' \
  "G:/Personal Coding Shit/openclaw-main/" \
  user@your-server:~/openclaw/
```

---

### 2. Build the Docker image on the server

The skills directory is baked into the image during build — your custom
`adhd-onboarding` skill will be inside the container automatically.

```bash
# On the server, in the openclaw directory:
docker build -t openclaw:adhd .

# This takes a few minutes the first time.
# If the build already ran locally and you want to transfer the image instead:
#   Dev machine:  docker save openclaw:adhd | gzip > openclaw-adhd.tar.gz
#                 scp openclaw-adhd.tar.gz user@your-server:~/
#   Server:       docker load < ~/openclaw-adhd.tar.gz
```

---

### 3. Create the persistent data directory

```bash
# On the server:
sudo mkdir -p /srv/openclaw/config
sudo chown $USER:$USER /srv/openclaw/config
```

---

### 4. Create your .env file

```bash
# On the server, in ~/openclaw/:
cp .env.example .env
nano .env   # or vim, whatever you use
```

Minimum values you MUST fill in:

```bash
# .env on the server
OPENCLAW_GATEWAY_TOKEN=        # generate: openssl rand -hex 32
ANTHROPIC_API_KEY=             # or CLAUDE_AI_SESSION_KEY= (browser session)

OPENCLAW_CONFIG_DIR=/srv/openclaw/config
OPENCLAW_IMAGE=openclaw:adhd
OPENCLAW_TZ=America/New_York   # your timezone

# Uncomment this line (it's already in .env.example):
OPENCLAW_USER_PROFILE=/home/node/.openclaw/user_profile.json
```

---

### 5. Seed the workspace (runs the setup templates)

```bash
# On the server, in ~/openclaw/:
chmod +x scripts/seed-adhd-workspace.sh

./scripts/seed-adhd-workspace.sh \
  --config-dir /srv/openclaw/config \
  --workspace workspace-adhd-assistant
```

This copies BOOTSTRAP.md, SOUL.md, AGENTS.md, IDENTITY.md, USER.md, and a
blank user_profile.json into `/srv/openclaw/config/workspace-adhd-assistant/`.

---

### 6. Start it up

```bash
# On the server, in ~/openclaw/:
docker compose \
  -f docker-compose.yml \
  -f docker-compose.server.yml \
  up -d

# Optional: follow the logs to watch startup
docker compose logs -f openclaw-gateway
```

If you want to skip typing both compose files every time, add this to your `.env`:
```bash
COMPOSE_FILE=docker-compose.yml:docker-compose.server.yml
# Then you can just use: docker compose up -d
```

---

## Accessing the agent

Once running, the gateway listens on port 18789.

**From the same network:**
```
http://your-server-ip:18789
```

**Find your server's IP:**
```bash
ip addr show | grep 'inet ' | grep -v 127.0.0.1
```

**From anywhere (optional — Tailscale):**
- Install Tailscale on both machines
- Change `OPENCLAW_GATEWAY_BIND=tailnet` in your `.env`
- Access via `http://your-tailscale-hostname:18789`

---

## First run

On first access, the agent will:
1. Find `BOOTSTRAP.md` in its workspace
2. **Immediately start the ADHD onboarding conversation** — no generic greeting
3. Guide through all 6 phases (~20 min, or can be split across sessions)
4. Write `user_profile.json` to `/srv/openclaw/config/user_profile.json`
5. Delete `BOOTSTRAP.md`

From that point on, every session reads `user_profile.json` automatically.

---

## Ongoing operations

**Stop/start:**
```bash
docker compose stop
docker compose start
```

**Update after code changes on dev machine:**
```bash
# Dev machine: push to git
git push

# Server:
git pull
docker build -t openclaw:adhd .
docker compose down && docker compose up -d
# (your data in /srv/openclaw/config is untouched — it's in the volume)
```

**Reset onboarding (wipe and start fresh):**
```bash
./scripts/seed-adhd-workspace.sh \
  --config-dir /srv/openclaw/config \
  --workspace workspace-adhd-assistant \
  --reset
# Note: --reset overwrites workspace files AND user_profile.json
# The container does NOT need to restart — changes are in the mounted volume
```

**View live logs:**
```bash
docker compose logs -f openclaw-gateway
```

**Shell into the running container (debugging):**
```bash
docker compose exec openclaw-gateway bash
```

---

## File layout on the server

```
/srv/openclaw/config/
├── openclaw.json                     # OpenClaw config (created on first run)
├── user_profile.json                 # ADHD user profile (written by onboarding)
├── workspace-adhd-assistant/
│   ├── BOOTSTRAP.md                  # Deleted after first onboarding run
│   ├── SOUL.md                       # Agent values (permanent)
│   ├── AGENTS.md                     # Startup instructions (permanent)
│   ├── IDENTITY.md                   # Agent name/vibe (filled by onboarding)
│   ├── USER.md                       # Quick ref (filled by onboarding)
│   └── memory/
│       ├── YYYY-MM-DD.md             # Daily logs
│       └── heartbeat-state.json      # Heartbeat tracking
└── agents/
    └── <agentId>/
        └── sessions/*.jsonl          # Session logs
```

---

## Firewall note

If the server has a firewall (it should), open only what you need:

```bash
# UFW (Ubuntu/Debian):
sudo ufw allow from 192.168.1.0/24 to any port 18789  # LAN only, not internet
sudo ufw reload

# Or for Tailscale-only access (no LAN exposure):
# Don't open 18789 in UFW at all — Tailscale handles it
```

**Do not expose port 18789 to the public internet** unless you've read the
OpenClaw security docs and set a strong `OPENCLAW_GATEWAY_TOKEN`.
