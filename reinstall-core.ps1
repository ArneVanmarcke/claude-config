# Core programs only. Install everything else when a project actually needs it.
$apps = 'Git.Git','Microsoft.VisualStudioCode','Google.Chrome','Anthropic.Claude','Anthropic.ClaudeCode',
        'astral-sh.uv','Notepad++.Notepad++','Bambulab.Bambustudio','Autodesk.Fusion','Valve.Steam','EpicGames.EpicGamesLauncher'
foreach ($a in $apps) { winget install --id $a --exact --source winget }
