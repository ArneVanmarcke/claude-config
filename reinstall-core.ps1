# Core programs only, plus Orca with its vault. Install everything else when a project needs it.
#   .\reinstall-core.ps1              backup drive is E:
#   .\reinstall-core.ps1 -Drive F     backup drive has another letter
#   .\reinstall-core.ps1 -OrcaOnly    only the Orca part
param(
  [ValidatePattern('^[A-Za-z]$')][string]$Drive = 'E',
  [switch]$OrcaOnly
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

# Newest Orca installer: D: first, then the backup drive
function Find-OrcaSetup($Dirs) {
  foreach ($d in $Dirs) {
    $s = Get-ChildItem -LiteralPath $d -Filter 'Orca-Setup-*.exe' -File -ErrorAction SilentlyContinue |
      Where-Object { $_.BaseName -match '^Orca-Setup-\d+\.\d+\.\d+$' } |
      Sort-Object { [version]($_.BaseName -replace '^Orca-Setup-') } -Descending | Select-Object -First 1
    if ($s) { return $s.FullName }
  }
}

if (-not $OrcaOnly) {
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
