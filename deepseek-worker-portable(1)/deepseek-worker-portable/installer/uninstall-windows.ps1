$ErrorActionPreference = "Stop"

$CodexHome = Join-Path $env:USERPROFILE ".codex"
$PluginDir = Join-Path $CodexHome "plugins\deepseek-worker"
$MarketplacePath = Join-Path (Join-Path $env:USERPROFILE ".agents\plugins") "marketplace.json"

Write-Host "This will uninstall the DeepSeek Worker plugin files only."
Write-Host "It will NOT delete DEEPSEEK_API_KEY."
Write-Host "It will NOT delete AGENTS.md."
Write-Host ""
$answer = Read-Host "Type YES to continue"
if ($answer -ne "YES") {
  Write-Host "Uninstall cancelled."
  exit 0
}

if (Test-Path -LiteralPath $PluginDir) {
  Remove-Item -LiteralPath $PluginDir -Recurse -Force
  Write-Host "Deleted plugin folder: $PluginDir"
} else {
  Write-Host "Plugin folder was already missing: $PluginDir"
}

if (Test-Path -LiteralPath $MarketplacePath) {
  try {
    $market = Get-Content -LiteralPath $MarketplacePath -Raw | ConvertFrom-Json
    $market.plugins = @($market.plugins | Where-Object { $_.name -ne "deepseek-worker" })
    $json = $market | ConvertTo-Json -Depth 20
    $encoding = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($MarketplacePath, $json + "`r`n", $encoding)
    Write-Host "Removed deepseek-worker from marketplace.json."
  } catch {
    Write-Warning "marketplace.json could not be parsed. Please remove deepseek-worker manually if needed."
  }
}

Write-Host ""
Write-Host "AGENTS.md was not modified. If you want to clean it, manually remove the block between:"
Write-Host "<!-- deepseek-worker-portable:start -->"
Write-Host "<!-- deepseek-worker-portable:end -->"
Write-Host ""
Write-Host "config.toml was not modified. You may manually remove the deepseek-worker env_vars section if desired."
Write-Host "Restart Codex after uninstalling."

