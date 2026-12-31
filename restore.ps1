# Restores my AI settings: Claude Code, agents, opencode, and the MCP servers in the Claude desktop app.
# Existing files that differ are saved first as <name>.before-restore
param([string]$Target = $HOME)

# The Claude desktop config that is in use: the newest one found
function Find-ClaudeConfig($Patterns) {
  Get-Item -Path $Patterns -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending |
    Select-Object -First 1 -ExpandProperty FullName
}

# Adds the saved MCP servers that are missing. Keeps everything else and saves a copy first.
function Add-McpServers($Config, $Saved) {
  $c = [IO.File]::ReadAllText($Config) | ConvertFrom-Json
  $s = [IO.File]::ReadAllText($Saved) | ConvertFrom-Json
  if (-not $c) { $c = [pscustomobject]@{} }
  if (-not $c.mcpServers) { $c | Add-Member -NotePropertyName mcpServers -NotePropertyValue ([pscustomobject]@{}) -Force }
  $added = @()
  foreach ($p in $s.mcpServers.PSObject.Properties) {
    if ($c.mcpServers.PSObject.Properties.Name -notcontains $p.Name) {
      $c.mcpServers | Add-Member -NotePropertyName $p.Name -NotePropertyValue $p.Value
      $added += $p.Name
    }
  }
  if ($added) {
    Copy-Item -LiteralPath $Config "$Config.before-restore" -Force
    [IO.File]::WriteAllText($Config, ($c | ConvertTo-Json -Depth 100), (New-Object Text.UTF8Encoding $false))
  }
  $added -join ', '
}

$map = [ordered]@{ 'claude' = '.claude'; 'agents' = '.agents'; 'opencode' = '.config\opencode' }
foreach ($k in $map.Keys) {
  $src = Join-Path $PSScriptRoot $k
  Get-ChildItem -LiteralPath $src -Recurse -File | Where-Object Name -ne '.gitkeep' | ForEach-Object {
    $dst = Join-Path (Join-Path $Target $map[$k]) $_.FullName.Substring($src.Length + 1)
    New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
    if ((Test-Path -LiteralPath $dst) -and (Get-FileHash -LiteralPath $dst).Hash -ne (Get-FileHash -LiteralPath $_.FullName).Hash) {
      Copy-Item -LiteralPath $dst "$dst.before-restore" -Force
    }
    Copy-Item -LiteralPath $_.FullName $dst -Force
  }
}
Write-Host '  Claude Code, agents and opencode settings restored.'

if ($Target -eq $HOME) {
  $config = Find-ClaudeConfig "$env:LOCALAPPDATA\Claude-Data\*\claude_desktop_config.json",
    "$env:LOCALAPPDATA\Packages\Claude_*\LocalCache\Roaming\Claude\claude_desktop_config.json", "$env:APPDATA\Claude\claude_desktop_config.json"
  if ($config) {
    try {
      $added = Add-McpServers $config "$PSScriptRoot\desktop\mcp-servers.json"
      if ($added) { Write-Host "  MCP servers added: $added. Quit Claude completely and open it again." } else { Write-Host '  MCP servers were already there.' }
    } catch { Write-Warning "Could not change the Claude desktop config: $_" }
  } else { Write-Warning "Claude desktop has no config yet. Open it once, sign in, quit it, then run: $PSCommandPath" }
}