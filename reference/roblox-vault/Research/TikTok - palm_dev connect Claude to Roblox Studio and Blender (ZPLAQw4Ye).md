# TikTok: @palm_dev, connect Claude/Cursor to Roblox Studio and Blender (ZPLAQw4Ye)
Filed by Ai Prompt Ideas, 2026-10-23 ~7:30 PM local. Owner: "do this". Video: /workspace/tiktok/ZPLAQw4Ye.mp4 (91 s).

## What it shows
1. **Roblox Studio MCP:** in Studio, open Assistant (top right), then ... > Settings / Manage MCP Servers. Turn on "Enable Studio as MCP server", then under Quick connect turn on your AI (Claude Desktop, Claude Code, Cursor, Codex CLI, VS Code...). Fully quit the AI app (Task Manager or the system tray) and reopen it. Test with: "Use Roblox_Studio to list my open Studio instances."
2. Make a project folder on your PC, open it in Cursor or Claude Code, and work from there.
3. **Blender MCP:** install Blender, then in PowerShell run `powershell -ExecutionPolicy ByPass -c "irm https://www.mcp-for-blender.com/install.ps1 | iex"`, say yes to Claude Desktop, and restart Claude. Then the AI can model assets in Blender.
4. The rest is a Discord plug.

## Verification (checked 2026-10-23)
- Studio MCP: **official**, built into Studio ([Roblox docs](https://create.roblox.com/docs/studio/mcp)). It's already in [[Prompts/Roblox/Roblox AI Coding Playbook v2]] step 3 and the tools table.
- mcp-for-blender.com: the **community** project ahujasid/mcp-for-blender (formerly blender-mcp), not made by the Blender Foundation ([GitHub](https://github.com/ahujasid/mcp-for-blender)). The script installs uv, then runs `uvx mcp-for-blender setup`. It adds a `blender` entry to the AI app configs (saving .bak copies) and installs the addon. A safer route with no piped script: `winget install --id=astral-sh.uv -e`, then `uvx mcp-for-blender setup`. Run only ONE Blender MCP instance (not Cursor and Claude Desktop at the same time).
- Official alternative: [Blender Lab MCP Server](https://www.blender.org/lab/mcp-server/), which needs Blender 5.1+ plus a git clone of projects.blender.org/lab/blender_mcp.

## Applying to Starshard
- These steps run on the PC that has Studio and Blender (Owner's or Lead Dev's). Bots can't flip Studio toggles remotely. Codex/Claude Code on that PC then use Roblox_Studio tools directly.
- Keep the playbook rules: do a read-only connection test first, save a place version before big edits, and use original assets only.
- Blender to Roblox: model in Blender via MCP, export FBX, then import or upload via Open Cloud (see [[Roblox/Research/TikTok - cuhfilme Blender to Roblox auto-import via Open Cloud (ZTf5mFq1T)]]). Keep the tri count low and apply the QA card.
- Installs on a personal PC need Owner's (or, for Lead Dev's PC, Lead Dev's) own OK.

## Owner-PC setup (2026-10-24 ~9:10 AM local)
Same setup as Dev-PC, done remotely after Owner's "do all of that for me". User folder: `C:\Users\[user]`.
- Claude desktop: already installed (Store/MSIX build). Real config: `%LOCALAPPDATA%\Claude-Data\claude_pzs8sxrjxfjjc\claude_desktop_config.json`. Backed up as `claude_desktop_config.json.bak-20261024-084955`. It had no MCP servers before.
- Added servers: `Roblox_Studio` (`cmd.exe /c C:\Users\[user]\AppData\Local\Roblox\mcp.bat`), `blender` (absolute path to winget's uvx.exe, args `mcp-for-blender`), and `playwright` (node + global `@playwright/mcp` cli.js, `--browser msedge`). Preferences were kept unchanged, and the file is UTF-8 without a BOM.
- uv: installed with winget. Blender **5.2.3 LTS**: installed from the msstore source (id 9PP3C07GTVRH).
- Add-on: `blender_mcp.py` in `%APPDATA%\Blender Foundation\Blender\5.2\scripts\addons` (BLENDERMCP_ADDONS_DIR set as a user env var). It was enabled headless through blender-launcher.exe and saved in userpref.blend, and I confirmed it's enabled. Tip: `install-addon` crashes when it prints on a cp1252 console, so set `PYTHONIOENCODING=utf-8`. The file still installs either way.
- **Log location differs on the MSIX build:** `%LOCALAPPDATA%\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Local\Claude\logs\mcp-server-<name>.log`, not `%LOCALAPPDATA%\Claude\logs`.
- Result after restart: all 3 show "Server started and connected successfully". The blender server's first cold start timed out while uvx downloaded the package, and it was fine after the restart. Roblox_Studio reports "Timed out waiting for tools" until Studio's toggle is on.
- Owner still has to: in Studio, open Assistant > … > Manage MCP Servers and turn on **Enable Studio as MCP server**. Open Blender and press N, then on the MCP tab click **Start MCP Server**. Test in Claude: "list my open Roblox Studio windows".
- **Obsidian connection (updated Oct 24, 2026, ~9:25 AM local): staged, not live yet.** Obsidian on Owner-PC is signed in to a different Obsidian account from Lead Dev's ([removed]), which owns "Agents Vault". Whether that account can see the vault can only be checked in Obsidian's own Sync screen. The official headless CLI (`obsidian-headless`, `ob`) needs its own password login, so it wasn't used. Done: new empty vault folder `C:\Users\[user]\Agents Vault` (registered and opened in Obsidian). Local REST API 5.5.2 is installed from the official coddingtonbear GitHub release, with all 3 files' SHA-256 matching GitHub's digests. It's enabled in community-plugins.json, with HTTP on 127.0.0.1:27123 and its own locally generated key in data.json. Claude's config was backed up (`.bak-obsidian-*`), the `obsidian` entry (mcp-remote) was added, and the other 3 servers were kept (UTF-8, no BOM). obsidian.json was backed up before the vault was registered. Left for Owner: (1) click "Trust author and enable plugins" in Obsidian, (2) in Settings > Sync, connect the remote vault "Agents Vault" to this vault (if it isn't listed, Lead Dev shares it with Owner's Obsidian account first), (3) quit and reopen Claude. If Sync syncs community-plugin data, recheck that data.json's key still matches Claude's config. No firewall changes.
