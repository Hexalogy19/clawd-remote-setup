#!/usr/bin/env bash
# deploy.sh — Set up Clawd on Desk remote monitoring on a Linux server
# Usage: ./deploy.sh [ssh-alias-or-user@host] [host-label]
# Default SSH target: server
#
# What this does:
#   1. Copies hook scripts to ~/.clawd/hooks/ on the remote server
#   2. Merges Clawd hooks into the server's ~/.claude/settings.json
#   3. Sets the host label shown in the Clawd pet window

set -euo pipefail

SSH_HOST="${1:-server}"
HOOKS_DIR="$(cd "$(dirname "$0")/server/hooks" && pwd)"
REMOTE_HOOKS="~/.clawd/hooks"
HOST_LABEL="${2:-$(echo "$SSH_HOST" | sed 's/.*@//')}"

echo "==> Deploying Clawd remote hooks to [$SSH_HOST] (label: $HOST_LABEL)"

# 1. Create remote directories
ssh "$SSH_HOST" "mkdir -p ~/.clawd/hooks ~/.claude/hooks"

# 2. Copy hook scripts
scp "$HOOKS_DIR/clawd-hook.js"     "$SSH_HOST:$REMOTE_HOOKS/"
scp "$HOOKS_DIR/server-config.js"  "$SSH_HOST:$REMOTE_HOOKS/"
scp "$HOOKS_DIR/shared-process.js" "$SSH_HOST:$REMOTE_HOOKS/"

# 3. Set host label
ssh "$SSH_HOST" "echo -n '$HOST_LABEL' > ~/.claude/hooks/clawd-host-prefix"

# 4. Merge hooks into settings.json (preserves all existing settings)
ssh "$SSH_HOST" "python3 - <<'PYEOF'
import json, os

settings_path = os.path.expanduser('~/.claude/settings.json')
try:
    with open(settings_path) as f:
        cfg = json.load(f)
except (FileNotFoundError, json.JSONDecodeError):
    cfg = {}

def hook_cmd(event):
    return {'matcher': '', 'hooks': [{'type': 'command', 'command': f'CLAWD_REMOTE=1 node ~/.clawd/hooks/clawd-hook.js {event}'}]}

cfg.setdefault('hooks', {})
for event in ['SessionStart','SessionEnd','UserPromptSubmit','PreToolUse','PostToolUse','Stop','StopFailure','PreCompact','PostCompact']:
    cfg['hooks'][event] = [hook_cmd(event)]

cfg['hooks']['PermissionRequest'] = [{'matcher': '', 'hooks': [{'type': 'http', 'url': 'http://127.0.0.1:23333/permission', 'timeout': 600}]}]

with open(settings_path, 'w') as f:
    json.dump(cfg, f, indent=2)
print('settings.json updated')
PYEOF"

echo ""
echo "==> Server setup complete."
echo ""
echo "==> Next: start the reverse tunnel from YOUR LOCAL machine:"
echo "    Windows:      pwsh -File windows\\setup-windows.ps1 -SSHHost $SSH_HOST"
echo "    macOS/Linux:  bash windows/setup-tunnel.sh $SSH_HOST"
