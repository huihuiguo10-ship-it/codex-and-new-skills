param(
  [switch]$Quiet
)

$ErrorActionPreference = "Stop"

function Write-Step([string]$Message) {
  Write-Host "[deepseek-worker] $Message"
}

function Write-Utf8NoBom([string]$Path, [string]$Content) {
  $encoding = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($Path, $Content, $encoding)
}

function Mask-Key([string]$Value) {
  if ([string]::IsNullOrWhiteSpace($Value)) { return "NOT_SET" }
  $prefix = $Value.Substring(0, [Math]::Min(4, $Value.Length))
  $suffix = if ($Value.Length -ge 4) { $Value.Substring($Value.Length - 4) } else { $Value }
  return "$prefix****$suffix"
}

function Test-CommandAvailable([string]$Name) {
  return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

function Ensure-PluginConfigEnvVars([string]$ConfigPath, [string]$SnippetPath) {
  $section = '[plugins."deepseek-worker@personal-local-plugins".mcp_servers.deepseekWorker]'
  $desiredEnv = 'env_vars = ["DEEPSEEK_API_KEY"]'

  if (-not (Test-Path -LiteralPath $ConfigPath)) {
    Write-Step "config.toml does not exist; creating it with deepseek-worker env_vars only."
    Write-Utf8NoBom $ConfigPath ((Get-Content -LiteralPath $SnippetPath -Raw).Trim() + "`r`n")
    return
  }

  $content = Get-Content -LiteralPath $ConfigPath -Raw
  Copy-Item -LiteralPath $ConfigPath -Destination "$ConfigPath.backup-before-deepseek-worker" -Force

  if ($content -notmatch [regex]::Escape($section)) {
    Write-Step "Appending deepseek-worker env_vars config to config.toml."
    $append = (Get-Content -LiteralPath $SnippetPath -Raw).Trim()
    Write-Utf8NoBom $ConfigPath ($content.TrimEnd() + "`r`n`r`n" + $append + "`r`n")
    return
  }

  $lines = [System.Collections.Generic.List[string]]::new()
  $lines.AddRange([string[]]($content -split "`r?`n"))
  $start = -1
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i].Trim() -eq $section) { $start = $i; break }
  }
  if ($start -lt 0) { return }

  $end = $lines.Count
  for ($i = $start + 1; $i -lt $lines.Count; $i++) {
    if ($lines[$i].Trim().StartsWith("[") -and $lines[$i].Trim().EndsWith("]")) {
      $end = $i
      break
    }
  }

  $hasEnv = $false
  $hasEnabled = $false
  for ($i = $start + 1; $i -lt $end; $i++) {
    if ($lines[$i] -match '^\s*env_vars\s*=') {
      $lines[$i] = $desiredEnv
      $hasEnv = $true
    }
    if ($lines[$i] -match '^\s*enabled\s*=') {
      $lines[$i] = 'enabled = true'
      $hasEnabled = $true
    }
  }
  if (-not $hasEnabled) {
    $lines.Insert($start + 1, 'enabled = true')
    $end++
  }
  if (-not $hasEnv) {
    $lines.Insert($end, $desiredEnv)
  }

  $newContent = ($lines -join "`r`n").TrimEnd() + "`r`n"

  if ($newContent -match '(?ms)^\[shell_environment_policy\].*?^include_only\s*=') {
    $policyBlock = [regex]::Match($newContent, '(?ms)^\[shell_environment_policy\].*?(?=^\[|\z)').Value
    if ($policyBlock -notmatch 'DEEPSEEK_API_KEY') {
      $newContent = [regex]::Replace(
        $newContent,
        '(?ms)(^\[shell_environment_policy\].*?^include_only\s*=\s*\[)([^\]]*)(\])',
        {
          param($m)
          $inner = $m.Groups[2].Value.Trim()
          if ([string]::IsNullOrWhiteSpace($inner)) {
            return $m.Groups[1].Value + '"DEEPSEEK_API_KEY"' + $m.Groups[3].Value
          }
          return $m.Groups[1].Value + $inner.TrimEnd() + ', "DEEPSEEK_API_KEY"' + $m.Groups[3].Value
        },
        1
      )
    }
  }

  Write-Utf8NoBom $ConfigPath $newContent
}

$PackageRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).ProviderPath
$PluginSource = Join-Path $PackageRoot "plugin\deepseek-worker"
$CodexHome = Join-Path $env:USERPROFILE ".codex"
$CodexPlugins = Join-Path $CodexHome "plugins"
$AgentsRoot = Join-Path $env:USERPROFILE ".agents"
$AgentsPlugins = Join-Path $AgentsRoot "plugins"
$PluginDest = Join-Path $CodexPlugins "deepseek-worker"
$MarketplacePath = Join-Path $AgentsPlugins "marketplace.json"
$AgentsMdPath = Join-Path $CodexHome "AGENTS.md"
$ConfigPath = Join-Path $CodexHome "config.toml"
$MarketplaceTemplate = Join-Path $PackageRoot "templates\marketplace.json"
$AgentsAppendTemplate = Join-Path $PackageRoot "templates\AGENTS.append.md"
$ConfigTemplate = Join-Path $PackageRoot "templates\config.deepseek-worker.toml"
$Stamp = Get-Date -Format "yyyyMMdd_HHmmss"

Write-Step "Starting portable install."

if (-not (Test-Path -LiteralPath $PluginSource -PathType Container)) {
  throw "Plugin source folder not found: $PluginSource"
}

if (Test-CommandAvailable "node") {
  Write-Step ("Node.js found: " + (& node -v))
} else {
  Write-Warning "Node.js was not found. Please install Node.js LTS yourself, then run this installer again."
}

if (Test-CommandAvailable "npm") {
  Write-Step ("npm found: " + (& npm -v))
} else {
  Write-Warning "npm was not found. It usually comes with Node.js LTS."
}

New-Item -ItemType Directory -Path $CodexPlugins -Force | Out-Null
New-Item -ItemType Directory -Path $AgentsPlugins -Force | Out-Null
New-Item -ItemType Directory -Path $CodexHome -Force | Out-Null

if (Test-Path -LiteralPath $PluginDest) {
  $backupPlugin = "$PluginDest.backup-$Stamp"
  Write-Step "Existing plugin folder found. Backing it up to: $backupPlugin"
  Move-Item -LiteralPath $PluginDest -Destination $backupPlugin
}
Copy-Item -LiteralPath $PluginSource -Destination $CodexPlugins -Recurse -Force
Write-Step "Installed plugin to: $PluginDest"

$entry = [ordered]@{
  name = "deepseek-worker"
  source = [ordered]@{
    source = "local"
    path = "./.codex/plugins/deepseek-worker"
  }
  policy = [ordered]@{
    installation = "AVAILABLE"
    authentication = "ON_INSTALL"
  }
  category = "Engineering"
}

if (Test-Path -LiteralPath $MarketplacePath) {
  try {
    $market = Get-Content -LiteralPath $MarketplacePath -Raw | ConvertFrom-Json
  } catch {
    Copy-Item -LiteralPath $MarketplacePath -Destination "$MarketplacePath.invalid-backup-$Stamp" -Force
    $market = $null
  }
} else {
  $market = $null
}

if ($null -eq $market) {
  Write-Step "Creating marketplace.json."
  $marketObj = [ordered]@{
    name = "personal-local-plugins"
    interface = [ordered]@{ displayName = "Personal Local Plugins" }
    plugins = @($entry)
  }
} else {
  Write-Step "Repairing marketplace.json entry for deepseek-worker."
  if (-not $market.name) { $market | Add-Member -NotePropertyName name -NotePropertyValue "personal-local-plugins" -Force }
  if (-not $market.interface) { $market | Add-Member -NotePropertyName interface -NotePropertyValue ([ordered]@{ displayName = "Personal Local Plugins" }) -Force }
  if (-not $market.plugins) { $market | Add-Member -NotePropertyName plugins -NotePropertyValue @() -Force }
  $remaining = @($market.plugins | Where-Object { $_.name -ne "deepseek-worker" })
  $market.plugins = @($remaining + @($entry))
  $marketObj = $market
}

$marketJson = $marketObj | ConvertTo-Json -Depth 20
Write-Utf8NoBom $MarketplacePath ($marketJson + "`r`n")

if (Test-Path -LiteralPath $AgentsMdPath) {
  $agentsContent = Get-Content -LiteralPath $AgentsMdPath -Raw
  if ($agentsContent -notmatch 'deepseek-worker-portable:start') {
    Copy-Item -LiteralPath $AgentsMdPath -Destination "$AgentsMdPath.backup-before-deepseek-worker-$Stamp" -Force
    Add-Content -LiteralPath $AgentsMdPath -Value ("`r`n" + (Get-Content -LiteralPath $AgentsAppendTemplate -Raw)) -Encoding UTF8
    Write-Step "Appended DeepSeek worker rules to AGENTS.md after backup."
  } else {
    Write-Step "AGENTS.md already contains DeepSeek worker rules."
  }
} else {
  Copy-Item -LiteralPath $AgentsAppendTemplate -Destination $AgentsMdPath
  Write-Step "Created AGENTS.md with DeepSeek worker rules."
}

Ensure-PluginConfigEnvVars -ConfigPath $ConfigPath -SnippetPath $ConfigTemplate

$userKey = [Environment]::GetEnvironmentVariable("DEEPSEEK_API_KEY", "User")
if ([string]::IsNullOrWhiteSpace($userKey)) {
  Write-Warning "DEEPSEEK_API_KEY is not set as a Windows User environment variable."
  Write-Host 'Please run this yourself, replacing the Chinese text with your real key:'
  Write-Host 'setx DEEPSEEK_API_KEY "你的DeepSeek Key"'
} else {
  Write-Step ("DEEPSEEK_API_KEY exists as a User environment variable: " + (Mask-Key $userKey))
}

Write-Host ""
Write-Host "Install finished."
Write-Host "Next steps:"
Write-Host "1. Completely close Codex."
Write-Host "2. Reopen Codex."
Write-Host "3. Open the plugin page and search: DeepSeek Worker"
Write-Host "4. Start a new chat and run the test from TESTING_GUIDE.md."

