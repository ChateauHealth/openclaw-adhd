#!/usr/bin/env bash
# =============================================================================
# seed-adhd-workspace.sh
#
# Seeds a fresh OpenClaw workspace with the ADHD assistant template files.
# Run this ONCE on your server before starting the Docker container for the
# first time — or any time you want to reset the workspace to a clean state.
#
# Usage:
#   ./scripts/seed-adhd-workspace.sh [OPTIONS]
#
# Options:
#   --config-dir DIR     Path to .openclaw config dir (default: ~/.openclaw)
#   --workspace NAME     Workspace folder name      (default: workspace-adhd-assistant)
#   --reset              Overwrite even if workspace already exists (DESTRUCTIVE)
#   --help               Show this message
#
# Example (server, explicit paths):
#   ./scripts/seed-adhd-workspace.sh \
#     --config-dir /srv/openclaw \
#     --workspace workspace-adhd-assistant
#
# What it does:
#   1. Creates the workspace directory if it doesn't exist
#   2. Copies ADHD-specific workspace template files into it
#   3. Creates an empty user_profile.json (onboarding fills it in)
#   4. Prints the next steps
# =============================================================================

set -euo pipefail

# ── Defaults ──────────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TEMPLATES_DIR="$REPO_ROOT/skills/adhd-onboarding/workspace-templates"

CONFIG_DIR="${HOME}/.openclaw"
WORKSPACE_NAME="workspace-adhd-assistant"
RESET=false

# ── Argument parsing ──────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    --config-dir)  CONFIG_DIR="$2"; shift 2 ;;
    --workspace)   WORKSPACE_NAME="$2"; shift 2 ;;
    --reset)       RESET=true; shift ;;
    --help)
      sed -n '4,30p' "$0" | sed 's/^# \?//'
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

WORKSPACE_DIR="$CONFIG_DIR/$WORKSPACE_NAME"
PROFILE_PATH="$CONFIG_DIR/user_profile.json"

# ── Safety checks ─────────────────────────────────────────────────────────────
if [[ ! -d "$TEMPLATES_DIR" ]]; then
  echo "ERROR: Templates not found at $TEMPLATES_DIR"
  echo "       Are you running this from the openclaw repo root?"
  exit 1
fi

if [[ -d "$WORKSPACE_DIR" ]] && [[ "$RESET" == "false" ]]; then
  echo "Workspace already exists: $WORKSPACE_DIR"
  echo "Use --reset to overwrite, or choose a different --workspace name."
  echo ""
  echo "Existing contents:"
  ls -la "$WORKSPACE_DIR"
  exit 0
fi

# ── Create workspace ──────────────────────────────────────────────────────────
echo ""
echo "🌱 Seeding ADHD assistant workspace..."
echo "   Config dir : $CONFIG_DIR"
echo "   Workspace  : $WORKSPACE_DIR"
echo "   Profile    : $PROFILE_PATH"
echo ""

mkdir -p "$WORKSPACE_DIR"
mkdir -p "$WORKSPACE_DIR/memory"

# Copy all template files
for file in "$TEMPLATES_DIR"/*.md; do
  filename="$(basename "$file")"
  dest="$WORKSPACE_DIR/$filename"

  if [[ -f "$dest" ]] && [[ "$RESET" == "false" ]]; then
    echo "  SKIP  $filename (already exists — use --reset to overwrite)"
  else
    cp "$file" "$dest"
    echo "  COPY  $filename"
  fi
done

# Create empty user_profile.json from template (if it doesn't exist or --reset)
PROFILE_TEMPLATE="$REPO_ROOT/skills/adhd-onboarding/user_profile.template.json"
if [[ ! -f "$PROFILE_PATH" ]] || [[ "$RESET" == "true" ]]; then
  cp "$PROFILE_TEMPLATE" "$PROFILE_PATH"
  echo "  COPY  user_profile.json  →  $PROFILE_PATH"
else
  echo "  SKIP  user_profile.json (already exists — use --reset to overwrite)"
fi

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
echo "✅ Workspace seeded."
echo ""
echo "Next steps:"
echo ""
echo "  1. Make sure your .env has (or docker-compose environment includes):"
echo "       OPENCLAW_USER_PROFILE=/home/node/.openclaw/user_profile.json"
echo ""
echo "  2. Make sure your docker-compose volume mounts include:"
echo "       \${OPENCLAW_CONFIG_DIR}:/home/node/.openclaw"
echo ""
echo "  3. Start the container:"
echo "       docker compose up -d"
echo ""
echo "  4. Open the agent in the web UI or via CLI."
echo "     On first wake it will find BOOTSTRAP.md and immediately"
echo "     start the ADHD onboarding conversation."
echo ""
echo "  When onboarding is complete, BOOTSTRAP.md will be deleted automatically."
echo "  user_profile.json will be written to: $PROFILE_PATH"
echo ""
