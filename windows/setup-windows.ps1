# setup-windows.ps1 — Register Clawd tunnel as a Windows login startup item
# Run once from the repo root on the local Windows machine.
# Usage: pwsh -File windows\setup-windows.ps1 [-SSHHost server]

param(
    [string]$SSHHost = "server"
)

$ClawdDir   = "$env:USERPROFILE\.clawd"
$ScriptDest = "$ClawdDir\clawd-tunnel.ps1"
$VbsDest    = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup\clawd-tunnel.vbs"
$ScriptSrc  = Join-Path $PSScriptRoot "clawd-tunnel.ps1"

# 1. Copy tunnel script
New-Item -ItemType Directory -Force -Path $ClawdDir | Out-Null
Copy-Item -Force $ScriptSrc $ScriptDest

# 2. Patch SSH host if not default
if ($SSHHost -ne "server") {
    (Get-Content $ScriptDest) -replace '"server"', "`"$SSHHost`"" |
        Set-Content $ScriptDest
}

# 3. Write VBS launcher (runs hidden, no console window at login)
Set-Content -Path $VbsDest -Value @"
Set WshShell = CreateObject("WScript.Shell")
WshShell.Run "pwsh.exe -NonInteractive -WindowStyle Hidden -File $ScriptDest", 0, False
"@

Write-Host "Done. Tunnel will start automatically at next login."
Write-Host "Starting tunnel now..."
Start-Process "pwsh.exe" -ArgumentList "-NonInteractive -WindowStyle Hidden -File `"$ScriptDest`"" -WindowStyle Hidden
Write-Host "Tunnel started in background."
