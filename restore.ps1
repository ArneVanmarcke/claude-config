# Copies the config in this repo to where Claude Code, the agents folder and opencode read it.
# Existing files with the same name are saved first as <name>.before-restore
param([string]$Target = $HOME)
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
'Done. Add desktop\mcp-servers.json by hand: Claude desktop > Settings > Developer > Edit Config.'
