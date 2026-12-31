# Core programs only, plus AI settings and Orca with its vault. Install everything else when a project needs it.
#   .\reinstall-core.ps1              backup drive is E:
#   .\reinstall-core.ps1 -Drive F     backup drive has another letter
#   .\reinstall-core.ps1 -OrcaOnly    only the Orca part
#   .\reinstall-core.ps1 -AiOnly      only the AI settings (run again after opening Claude once)
param(
  [ValidatePattern('^[A-Za-z]$')][string]$Drive = 'E',
  [switch]$OrcaOnly,
  [switch]$AiOnly
)
$Backup = "${Drive}:\PC-backup"

# Puts the vault back. Never overwrites a vault that is already there.
function Restore-OrcaVault($From, $To) {
  if (Test-Path -LiteralPath "$To\vault.orca") { return 'exists' }
  if (-not (Test-Path -LiteralPath "$From\vault.orca")) { return 'no-backup' }
  robocopy $From $To /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
  if ($LASTEXITCODE -ge 8 -or -not (Test-Path -LiteralPath "$To\vault.orca")) { return 'failed' }
  if ((Get-FileHash -LiteralPath "$From\vault.orca").Hash -ne (Get-FileHash -LiteralPath "$To\vault.orca").Hash) { return 'failed' }
  'restored'
}

# Copies a folder from the backup only if it isn't there yet
function Restore-Folder($From, $To) {
  if (Test-Path -LiteralPath $To) { return 'exists' }
  if (-not (Test-Path -LiteralPath $From)) { return 'no-backup' }
  robocopy $From $To /E /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
  if ($LASTEXITCODE -ge 8) { return 'failed' }
  'restored'
}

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

# Newest Orca installer: D: first, then the backup drive
function Find-OrcaSetup($Dirs) {
  foreach ($d in $Dirs) {
    $s = Get-ChildItem -LiteralPath $d -Filter 'Orca-Setup-*.exe' -File -ErrorAction SilentlyContinue |
      Where-Object { $_.BaseName -match '^Orca-Setup-\d+\.\d+\.\d+$' } |
      Sort-Object { [version]($_.BaseName -replace '^Orca-Setup-') } -Descending | Select-Object -First 1
    if ($s) { return $s.FullName }
  }
}

if (-not $OrcaOnly -and -not $AiOnly) {
  $apps = 'Git.Git','Microsoft.VisualStudioCode','Google.Chrome','Anthropic.Claude','Anthropic.ClaudeCode',
          'astral-sh.uv','Notepad++.Notepad++','Bambulab.Bambustudio','Autodesk.Fusion','Valve.Steam','EpicGames.EpicGamesLauncher'
  foreach ($a in $apps) { winget install --id $a --exact --source winget }

  # Python: the install manager gives the "py" command, which then downloads the latest stable Python
  winget install --id Python.PythonInstallManager --exact --source winget
  $py = "$env:LOCALAPPDATA\Microsoft\WindowsApps\py.exe"
  if (Test-Path -LiteralPath $py) {
    & $py install default
    if ($LASTEXITCODE) { Write-Warning 'Python did not install. Open a new PowerShell window and run: py install default' }
  } else { Write-Warning 'Open a new PowerShell window and run: py install default' }
}

if (-not $OrcaOnly) {
  Write-Host "`nAI settings"
  # History first: restore.ps1 creates .claude, but not .claude\projects
  "  Claude Code history: $(Restore-Folder "$Backup\Secrets\.claude\projects" "$HOME\.claude\projects")"
  "  Garmin login and history: $(Restore-Folder "$Backup\Secrets\.garmin-hub" "$HOME\.garmin-hub")"
  & "$PSScriptRoot\restore.ps1"
  $config = Find-ClaudeConfig "$env:LOCALAPPDATA\Claude-Data\*\claude_desktop_config.json",
    "$env:LOCALAPPDATA\Packages\Claude_*\LocalCache\Roaming\Claude\claude_desktop_config.json", "$env:APPDATA\Claude\claude_desktop_config.json"
  if ($config) {
    try {
      $added = Add-McpServers $config "$PSScriptRoot\desktop\mcp-servers.json"
      if ($added) { "  MCP servers added: $added. Quit Claude completely and open it again." } else { '  MCP servers were already there.' }
    } catch { Write-Warning "Could not change the Claude desktop config: $_" }
  } else { Write-Warning 'Claude desktop has no config yet. Open it once, sign in, quit it, then run: .\reinstall-core.ps1 -AiOnly' }
}
if ($AiOnly) { return }

Write-Host "`nOrca"
$vault = Restore-OrcaVault "$Backup\AppData-Roaming\orca" "$env:APPDATA\Orca"
switch ($vault) {
  'restored'  { Write-Host '  Vault restored.' -ForegroundColor Green }
  'exists'    { Write-Host '  A vault is already here, so it was left alone.' }
  'no-backup' { Write-Warning "No vault found in $Backup. Plug in the backup drive, or pass its letter with -Drive." }
  'failed'    { Write-Warning 'The vault copy failed. The backup is unchanged; try again.' }
}
if ($vault -in 'restored','exists') {
  $setup = Find-OrcaSetup 'D:\projects\orca\release', "$Backup\D\projects\orca\release"
  if ($setup) {
    Write-Host "  Installing $(Split-Path $setup -Leaf)"
    Start-Process -FilePath $setup -Wait
    Write-Host '  Open Orca and enter your master password.'
  } else { Write-Warning 'No Orca installer found on D: or the backup drive.' }
} else { Write-Warning 'Orca was not installed, so you do not create an empty vault by mistake.' }
