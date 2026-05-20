# clawd-tunnel.ps1 — Persistent SSH reverse tunnel for Clawd on Desk remote monitoring
# Forwards <SSHHost>:23333 → localhost:23333 (local Clawd instance)
# Auto-reconnects on disconnect. Runs silently as a startup process.
#
# Usage: pwsh -File clawd-tunnel.ps1 [-SSHHost server]

param(
    [string]$SSHHost = "server"
)

$sshArgs = @(
    "-o", "ServerAliveInterval=30",
    "-o", "ServerAliveCountMax=3",
    "-o", "ExitOnForwardFailure=yes",
    "-o", "StrictHostKeyChecking=no",
    "-R", "23333:127.0.0.1:23333",
    $SSHHost,
    "-N"
)

while ($true) {
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$ts] Starting Clawd reverse tunnel to $SSHHost..."
    & ssh @sshArgs
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$ts] Tunnel exited (code $LASTEXITCODE), reconnecting in 5s..."
    Start-Sleep -Seconds 5
}
