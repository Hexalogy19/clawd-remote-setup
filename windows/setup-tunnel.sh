#!/usr/bin/env bash
# setup-tunnel.sh — macOS/Linux: install persistent reverse tunnel via launchd or systemd
# Usage: bash windows/setup-tunnel.sh [ssh-alias]

SSH_HOST="${1:-server}"

if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS: launchd plist
    PLIST="$HOME/Library/LaunchAgents/com.clawd.tunnel.plist"
    cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>         <string>com.clawd.tunnel</string>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/ssh</string>
    <string>-o</string> <string>ServerAliveInterval=30</string>
    <string>-o</string> <string>ServerAliveCountMax=3</string>
    <string>-o</string> <string>ExitOnForwardFailure=yes</string>
    <string>-R</string> <string>23333:127.0.0.1:23333</string>
    <string>$SSH_HOST</string>
    <string>-N</string>
  </array>
  <key>KeepAlive</key>     <true/>
  <key>RunAtLoad</key>     <true/>
  <key>StandardOutPath</key> <string>/tmp/clawd-tunnel.log</string>
  <key>StandardErrorPath</key> <string>/tmp/clawd-tunnel.log</string>
</dict>
</plist>
EOF
    launchctl load -w "$PLIST"
    echo "launchd agent installed: $PLIST"

elif command -v systemctl &>/dev/null; then
    # Linux: systemd user service
    UNIT="$HOME/.config/systemd/user/clawd-tunnel.service"
    mkdir -p "$(dirname "$UNIT")"
    cat > "$UNIT" <<EOF
[Unit]
Description=Clawd on Desk reverse SSH tunnel
After=network-online.target

[Service]
ExecStart=/usr/bin/ssh -o ServerAliveInterval=30 -o ServerAliveCountMax=3 \
  -o ExitOnForwardFailure=yes -R 23333:127.0.0.1:23333 $SSH_HOST -N
Restart=always
RestartSec=5

[Install]
WantedBy=default.target
EOF
    systemctl --user daemon-reload
    systemctl --user enable --now clawd-tunnel.service
    echo "systemd user service installed and started."
else
    echo "Unsupported platform. Run manually: ssh -R 23333:127.0.0.1:23333 $SSH_HOST -N"
fi
