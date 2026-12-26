# Copies the public parts of the R03MR vault into content/, with every DM-only
# %% ... %% section removed. The vault itself is only read, never changed.
#
#   .\publish.ps1            refresh content/ from the vault
#   .\publish.ps1 -Push      refresh, then commit and push (the site rebuilds on GitHub)

param([switch]$Push)
$ErrorActionPreference = "Stop"

$site    = $PSScriptRoot
$vault   = Join-Path (Split-Path $site) "R03MR"   # the vault sits next to this folder
$content = Join-Path $site "content"
$folders = @("World Lore", "Players")      # what gets published
$extra   = @("Timeline.base")              # vault-root files the published notes embed
$enc     = New-Object Text.UTF8Encoding $false

# Lines that only make sense inside Obsidian.
$dropLines = @(
  '(?m)^\*Paste or drag a cover image onto this line\.\*\r?\n?',
  '(?m)^\*\*Portrait:\*\* paste or drag an image onto this line\.\r?\n?'
)

# Start clean so notes deleted or moved in the vault disappear from the site too.
if (Test-Path $content) { Remove-Item $content -Recurse -Force }
New-Item -ItemType Directory $content | Out-Null

$count = 0
foreach ($folder in $folders) {
  Get-ChildItem (Join-Path $vault $folder) -Recurse -File -Filter *.md | ForEach-Object {
    $rel  = $_.FullName.Substring($vault.Length + 1)
    $dest = Join-Path $content $rel
    New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null

    $text = [IO.File]::ReadAllText($_.FullName)
    if (([regex]::Matches($text, '%%')).Count % 2) {
      throw "Unclosed %% DM section in '$rel'. Fix it in Obsidian, then publish again."
    }
    $text = [regex]::Replace($text, '%%[\s\S]*?%%', '')
    foreach ($pattern in $dropLines) { $text = [regex]::Replace($text, $pattern, '') }
    [IO.File]::WriteAllText($dest, $text.TrimEnd() + "`n", $enc)
    $count++
  }
}
foreach ($file in $extra) { Copy-Item (Join-Path $vault $file) (Join-Path $content $file) }

# Home page of the site.
[IO.File]::WriteAllText((Join-Path $content "index.md"), @"
---
title: R03MR wiki
cssclasses:
  - home
---
``````base
filters:
  and:
    - 'file.folder == "World Lore/" + file.name'
views:
  - type: cards
    name: World Lore
    order:
      - file.name
    sort:
      - property: file.name
        direction: ASC
``````

Welcome to the world of R03MR.

- [[World Lore]]: the city of Khamsa, its companies, factions and people
- [[Players]]: the player characters
"@, $enc)

# Last safety check: nothing DM-only may be left in what gets published.
$leak = Get-ChildItem $content -Recurse -File -Filter *.md | Select-String -Pattern '%%|DM only' -List
if ($leak) { throw "DM-only text left in: " + ($leak.Path -join ", ") }

"Published $count notes into content/."

if ($Push) {
  git -C $site add -A
  git -C $site diff --cached --quiet
  if ($LASTEXITCODE -eq 0) { "No changes to publish."; return }
  git -C $site commit -q -m ("Update wiki " + (Get-Date -Format "yyyy-MM-dd HH:mm"))
  git -C $site push -q
  "Pushed. GitHub rebuilds the site in a minute or two."
}
