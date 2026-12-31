# claude-config

Settings for my AI tools. Never commit keys or logins here.

- `claude/`: goes to `~/.claude` (settings, CLAUDE.md, skills, and empty hooks, agents and commands folders)
- `agents/`: goes to `~/.agents`
- `opencode/`: goes to `~/.config/opencode` (its API key comes from an environment variable)
- `desktop/mcp-servers.json`: the MCP servers in the Claude desktop app
- `reinstall-core.ps1`: installs the core programs, restores the AI settings (runs `restore.ps1` and adds the MCP servers), then restores the Orca vault from the backup drive and installs Orca
- `restore.ps1`: copies the config into place

The MCP servers need `uv`, `D:\projects\garmin` and `D:\python\FinSim`.
