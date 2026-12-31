# Starts the reinstall after a Windows reset. Double-click START-HERE.cmd on the backup drive.
$ErrorActionPreference = 'Stop'
Set-ExecutionPolicy -Scope Process RemoteSigned -Force
$drive = $PSScriptRoot.Substring(0,1)
$repo  = 'D:\projects\claude-config'
$copy  = "${drive}:\PC-backup\D\projects\claude-config"

if (-not (Test-Path "$repo\reinstall-core.ps1")) {
  if (-not (Test-Path 'D:\')) {
    Write-Warning 'D: is missing or still locked. Unlock it with your BitLocker recovery key, or check its drive letter.'
    if ((Read-Host 'Go on without D:, using the copy on this drive? (y/N)') -ne 'y') { return }
    $repo = $copy
  } else {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
      winget install --id Git.Git --exact --source winget
      $env:Path += ";$env:ProgramFiles\Git\cmd"
    }
    $ErrorActionPreference = 'Continue'
    git clone https://github.com/ArneVanmarcke/claude-config.git $repo
    $ErrorActionPreference = 'Stop'
    if (-not (Test-Path "$repo\reinstall-core.ps1")) {
      Write-Warning 'Could not clone the repo. Using the copy on this drive.'
      $repo = $copy
    }
  }
}
if (-not (Test-Path "$repo\reinstall-core.ps1")) { throw "No reinstall script found in $repo" }
Write-Host "Using $repo"
$ErrorActionPreference = 'Continue'
Set-Location $repo
& .\reinstall-core.ps1 -Drive $drive
