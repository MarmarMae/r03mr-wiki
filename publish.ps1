# Copies the public parts of the R03MR vault into content/, with every DM-only
# %% ... %% section removed. The vault itself is only read, never changed.
#
#   .\publish.ps1            refresh content/ from the vault
#   .\publish.ps1 -Push      refresh, then commit and push (the site rebuilds on GitHub)
#
# Normally this runs by itself: the vault repo's "Publish wiki" job calls it on
# GitHub (with -Vault pointing at its copy of the vault) whenever the vault syncs.

param(
  [switch]$Push,
  # The vault folder. By default, the R03MR folder next to this one.
  [string]$Vault = (Join-Path (Split-Path $PSScriptRoot) "R03MR")
)
$ErrorActionPreference = "Stop"

$site    = $PSScriptRoot
$vault   = (Resolve-Path $Vault).Path.TrimEnd('\', '/')
$content = Join-Path $site "content"

# Start from the latest published copy, so a manual publish never clashes
# with one the automatic job made in the meantime.
if ($Push) { git -C $site pull -q --ff-only }
$folders = @("World Lore", "Players", "General Mechanics")   # what gets published
$extra   = @("Timeline.base")              # vault-root files the published notes embed
$home_   = "Wiki Home.md"                  # vault note used as the site's front page
$enc     = New-Object Text.UTF8Encoding $false

# Lines that only make sense inside Obsidian.
$dropLines = @(
  '(?m)^\*Paste or drag a cover image onto this line\.\*\r?\n?',
  '(?m)^\*\*Portrait:\*\* paste or drag an image onto this line\.\r?\n?'
)

# Start clean so notes deleted or moved in the vault disappear from the site too.
if (Test-Path $content) { Remove-Item $content -Recurse -Force }
New-Item -ItemType Directory $content | Out-Null

# Copy one note, minus its DM-only sections and Obsidian-only placeholder lines.
function Publish-Note($source, $dest) {
  $rel  = $source.Substring($vault.Length + 1)
  New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
  $text = [IO.File]::ReadAllText($source)
  if (([regex]::Matches($text, '%%')).Count % 2) {
    throw "Unclosed %% DM section in '$rel'. Fix it in Obsidian, then publish again."
  }
  $text = [regex]::Replace($text, '%%[\s\S]*?%%', '')
  foreach ($pattern in $dropLines) { $text = [regex]::Replace($text, $pattern, '') }
  # The website shows each page's name as its title already: drop a "# Name" heading that repeats it.
  $name = [IO.Path]::GetFileNameWithoutExtension($source)
  $text = ([regex]('(?m)^# ' + [regex]::Escape($name) + '[ \t]*\r?\n')).Replace($text, '', 1)
  [IO.File]::WriteAllText($dest, $text.TrimEnd() + "`n", $enc)
}

# Notes with these tags never go on the website (the Event template's
# "players don't know yet" and "plot to come" tags).
$privateTags = @("secret", "timing/planned")
function Get-Tags($source) {
  $text = [IO.File]::ReadAllText($source)
  $fm = [regex]::Match($text, '\A---\r?\n([\s\S]*?)\r?\n---')
  if (-not $fm.Success) { return }
  $tags = [regex]::Match($fm.Groups[1].Value, '(?ms)^tags:[ \t]*(.*?)(?=^\S|\z)')
  [regex]::Matches($tags.Groups[1].Value, '[\w/-]+') | ForEach-Object { $_.Value }
}
function Test-Private($source) {
  return [bool](Get-Tags $source | Where-Object { $privateTags -contains $_ })
}

# Events live in StoryLine's Scenes folder and appear on the site under World Lore/Events.
# Only scenes tagged "event" are published, and only with these properties: StoryLine
# adds planning fields (notes, conflict, word counts...) that aren't for players.
$scenes     = Join-Path $vault "StoryLine/R03MR/Scenes"
$sceneProps = @("title", "aliases", "tags", "type", "storyDate", "sequence", "characters", "cssclasses")
function Remove-SceneProps($path) {
  $text = [IO.File]::ReadAllText($path)
  $fm = [regex]::Match($text, '\A---\r?\n([\s\S]*?)\r?\n---')
  if (-not $fm.Success) { return }
  $keep = $false
  $lines = foreach ($line in ($fm.Groups[1].Value -split "\r?\n")) {
    if ($line -match '^([^\s#:-][^:]*):') { $keep = $sceneProps -ccontains $Matches[1] }
    if ($keep) { $line }
  }
  [IO.File]::WriteAllText($path, "---`n" + ($lines -join "`n") + "`n---" + $text.Substring($fm.Length), $enc)
}

$count = 0; $skipped = 0
foreach ($folder in $folders) {
  Get-ChildItem (Join-Path $vault $folder) -Recurse -File -Filter *.md | ForEach-Object {
    if (Test-Private $_.FullName) { $skipped++; return }
    Publish-Note $_.FullName (Join-Path $content $_.FullName.Substring($vault.Length + 1))
    $count++
  }
}
if (Test-Path $scenes) {
  Get-ChildItem $scenes -Recurse -File -Filter *.md | ForEach-Object {
    if ((Get-Tags $_.FullName) -notcontains "event" -or (Test-Private $_.FullName)) { $skipped++; return }
    $dest = Join-Path $content "World Lore/Events/$($_.Name)"
    if (Test-Path $dest) { Write-Warning "Two events are named '$($_.BaseName)'; only the first is published."; return }
    Publish-Note $_.FullName $dest
    Remove-SceneProps $dest
    $count++
  }
}
foreach ($file in $extra) { Copy-Item (Join-Path $vault $file) (Join-Path $content $file) }

# The site's front page is the vault note "Wiki Home", edited in Obsidian.
Publish-Note (Join-Path $vault $home_) (Join-Path $content "index.md")

# Pictures: copy only the ones shown in published text (DM-only sections are already gone).
$pictures = @{}
Get-ChildItem $vault -Recurse -File | Where-Object { $_.Extension -match '^\.(png|jpe?g|webp|gif|svg|avif)$' } |
  ForEach-Object { $pictures[$_.FullName.Substring($vault.Length + 1).Replace('\', '/')] = $_.FullName }
$shown = Get-ChildItem $content -Recurse -File -Filter *.md | ForEach-Object {
  $t = [IO.File]::ReadAllText($_.FullName)
  [regex]::Matches($t, '!\[\[([^\]|#]+)') | ForEach-Object { $_.Groups[1].Value.Trim() }
  [regex]::Matches($t, '!\[[^\]]*\]\(<?([^)>]+)>?\)') | ForEach-Object { [uri]::UnescapeDataString($_.Groups[1].Value.Trim()) }
} | Select-Object -Unique
foreach ($link in $shown) {
  $rel = $pictures.Keys | Where-Object { $_ -eq $link -or $_.EndsWith("/$link", [StringComparison]::OrdinalIgnoreCase) } | Sort-Object Length | Select-Object -First 1
  if (-not $rel) { continue }
  $dest = Join-Path $content $rel
  New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
  Copy-Item -LiteralPath $pictures[$rel] $dest
}

# Last safety check: nothing DM-only may be left in what gets published.
$leak = Get-ChildItem $content -Recurse -File -Filter *.md | Select-String -Pattern '%%|DM only' -List
if ($leak) { throw "DM-only text left in: " + ($leak.Path -join ", ") }

"Published $count notes into content/ ($skipped kept private by their tags)."

if ($Push) {
  git -C $site add -A
  git -C $site diff --cached --quiet
  if ($LASTEXITCODE -eq 0) { "No changes to publish."; return }
  git -C $site commit -q -m ("Update wiki " + (Get-Date -Format "yyyy-MM-dd HH:mm"))
  git -C $site push -q
  "Pushed. GitHub rebuilds the site in a minute or two."
}
