# Preview the wiki on this computer at http://localhost:8080 (Ctrl+C to stop).
# Run .\publish.ps1 first to refresh the notes from the vault.
$ErrorActionPreference = "Stop"
$site   = $PSScriptRoot
$quartz = Join-Path (Split-Path $site) "Quartz"   # Quartz sits next to this folder
$env:Path = "C:\Program Files\nodejs;" + $env:Path

# The GitHub build uses quartz/ from this folder; give the local Quartz the same files.
Copy-Item "$site\quartz\styles\custom.scss" "$quartz\quartz\styles\custom.scss" -Force
if (Test-Path "$site\quartz\static") { Copy-Item "$site\quartz\static\*" "$quartz\quartz\static\" -Recurse -Force }

Push-Location $quartz
try {
  npx quartz build --serve --config "$site\quartz.config.yaml" -d "$site\content" -o "$site\public"
} finally { Pop-Location }
