# Clawd on Desk — Remote Server Setup

Connect [Clawd on Desk](https://github.com/rullerzhou-afk/clawd-on-desk) (running on your local machine) to Claude Code sessions on a **remote Linux server**.

```
Remote server: Claude Code → hook → POST http://127.0.0.1:23333
                                              ↓ SSH reverse tunnel
Local machine: Clawd on Desk (port 23333) → 🦀 pet reacts live
```

## Prerequisites

- Clawd on Desk installed locally (Windows / macOS / Linux)
- SSH key-based access to the remote server (no password prompt)
- Node.js on the remote server (`node --version`)
- Claude Code installed on the remote server

## Quick deploy

```bash
# 1. Clone this repo on your local machine
git clone https://github.com/Hexalogy19/clawd-remote-setup
cd clawd-remote-setup

# 2. Deploy hook scripts + configure the server
#    Replace "server" with your SSH alias or user@host
bash deploy.sh server

# 3a. Windows — register startup tunnel (run in PowerShell)
pwsh -File windows\setup-windows.ps1 -SSHHost server

# 3b. macOS / Linux — install persistent tunnel
bash windows/setup-tunnel.sh server
```

Open a new Claude Code session on the server — Clawd should animate immediately.

---

## What gets deployed

| Location | What |
|---|---|
| `~/.clawd/hooks/` on server | `clawd-hook.js`, `server-config.js`, `shared-process.js` |
| `~/.claude/settings.json` on server | Clawd hooks merged in (all existing settings preserved) |
| `~/.claude/hooks/clawd-host-prefix` on server | Label shown in Clawd session dashboard |
| `~/.clawd/clawd-tunnel.ps1` locally (Windows) | Reconnecting reverse tunnel loop |
| Windows Startup folder | VBS launcher for silent background tunnel at login |

## How it works

Clawd on Desk listens on `http://127.0.0.1:23333`. Claude Code hooks POST session state to that port. For remote sessions:

1. **SSH reverse tunnel** (`-R 23333:127.0.0.1:23333`) makes the server's port 23333 forward through the tunnel back to your local Clawd.
2. Hook scripts run with `CLAWD_REMOTE=1` — increases HTTP timeout (100ms → 5s) for network latency and skips local PID collection.
3. The server sends a `host` field (from `clawd-host-prefix`) so Clawd labels each session by machine.

## Keeping hook scripts up to date

After a Clawd on Desk update, re-run `deploy.sh` — it overwrites safely. Or copy manually:

```bash
# Windows (adjust if Clawd is installed elsewhere)
scp "C:/Program Files/Clawd on Desk/resources/app.asar.unpacked/hooks/clawd-hook.js"     server:~/.clawd/hooks/
scp "C:/Program Files/Clawd on Desk/resources/app.asar.unpacked/hooks/server-config.js"  server:~/.clawd/hooks/
scp "C:/Program Files/Clawd on Desk/resources/app.asar.unpacked/hooks/shared-process.js" server:~/.clawd/hooks/
```

## Multiple servers

Run `deploy.sh` once per server with different labels:

```bash
bash deploy.sh user@srv1.example.com srv1
bash deploy.sh user@srv2.example.com srv2
```

Each server needs its own reverse tunnel. The Clawd session dashboard will show the label from `clawd-host-prefix`.

## Troubleshooting

**Clawd not reacting?** — check if the tunnel port is reachable from the server:

```bash
# On the server
node -e "require('http').get({hostname:'127.0.0.1',port:23333,path:'/state',timeout:2000},
  r=>{let b='';r.on('data',d=>b+=d);r.on('end',()=>console.log(b))}).on('error',e=>console.log('FAIL:',e.message))"
# Expected: {"ok":true,"app":"clawd-on-desk","port":23333}
```

**Hook scripts not found?**
```bash
ls ~/.clawd/hooks/   # should list: clawd-hook.js  server-config.js  shared-process.js
```
