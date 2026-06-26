$ErrorActionPreference = "Continue"

function Mask-Key([string]$Value) {
  if ([string]::IsNullOrWhiteSpace($Value)) { return "NOT_SET" }
  $prefix = $Value.Substring(0, [Math]::Min(4, $Value.Length))
  $suffix = if ($Value.Length -ge 4) { $Value.Substring($Value.Length - 4) } else { $Value }
  return "$prefix****$suffix"
}

function Test-CommandAvailable([string]$Name) {
  return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

$CodexHome = Join-Path $env:USERPROFILE ".codex"
$PluginDir = Join-Path $CodexHome "plugins\deepseek-worker"
$MarketplacePath = Join-Path (Join-Path $env:USERPROFILE ".agents\plugins") "marketplace.json"
$AgentsMdPath = Join-Path $CodexHome "AGENTS.md"
$ConfigPath = Join-Path $CodexHome "config.toml"
$UserKey = [Environment]::GetEnvironmentVariable("DEEPSEEK_API_KEY", "User")

$marketJsonValid = $false
$marketHasEntry = $false
if (Test-Path -LiteralPath $MarketplacePath) {
  try {
    $market = Get-Content -LiteralPath $MarketplacePath -Raw | ConvertFrom-Json
    $marketJsonValid = $true
    $marketHasEntry = [bool]($market.plugins | Where-Object { $_.name -eq "deepseek-worker" })
  } catch {}
}

$agentsHasRules = $false
if (Test-Path -LiteralPath $AgentsMdPath) {
  $agentsHasRules = (Get-Content -LiteralPath $AgentsMdPath -Raw) -match 'DeepSeek 工人模式|deepseek-worker-portable:start'
}

$configHasEnvVars = $false
if (Test-Path -LiteralPath $ConfigPath) {
  $config = Get-Content -LiteralPath $ConfigPath -Raw
  $configHasEnvVars = ($config -match 'deepseek-worker@personal-local-plugins' -and $config -match 'env_vars\s*=\s*\["DEEPSEEK_API_KEY"\]')
}

$nodeOk = Test-CommandAvailable "node"
$npmOk = Test-CommandAvailable "npm"

$results = @(
  [PSCustomObject]@{ Check = "Plugin folder exists"; Pass = (Test-Path -LiteralPath $PluginDir); Detail = $PluginDir }
  [PSCustomObject]@{ Check = "marketplace.json valid"; Pass = $marketJsonValid; Detail = $MarketplacePath }
  [PSCustomObject]@{ Check = "marketplace has deepseek-worker"; Pass = $marketHasEntry; Detail = "source.path should be ./.codex/plugins/deepseek-worker" }
  [PSCustomObject]@{ Check = "AGENTS.md has worker rules"; Pass = $agentsHasRules; Detail = $AgentsMdPath }
  [PSCustomObject]@{ Check = "config.toml has env_vars"; Pass = $configHasEnvVars; Detail = 'env_vars = ["DEEPSEEK_API_KEY"]' }
  [PSCustomObject]@{ Check = "DEEPSEEK_API_KEY exists"; Pass = -not [string]::IsNullOrWhiteSpace($UserKey); Detail = (Mask-Key $UserKey) }
  [PSCustomObject]@{ Check = "node available"; Pass = $nodeOk; Detail = if ($nodeOk) { (& node -v) } else { "Install Node.js LTS" } }
  [PSCustomObject]@{ Check = "npm available"; Pass = $npmOk; Detail = if ($npmOk) { (& npm -v) } else { "Install Node.js LTS" } }
)

$results | Format-Table -AutoSize

if ($results.Pass -contains $false) {
  Write-Host ""
  Write-Host "Verification has one or more warnings. Fix the failed rows, then restart Codex."
  exit 1
}

Write-Host ""
Write-Host "Verification passed. Completely restart Codex, then test DeepSeek Worker from a new chat."

