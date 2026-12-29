# Adds player submissions (from the Google Form, approved by the DM) to the
# site's content/ folder just before Quartz builds it. Nothing here is committed:
# the GitHub build runs it on a fresh copy every time.
#
#   - Player notes  -> a "Player notes" section at the bottom of the page they're about
#   - Events        -> pages in World Lore/Events/Player Events (Timeline; in the vault, StoryLine scenes)
#   - NPCs          -> pages in World Lore/NPCs/Player NPCs, in the NPC layout
#   - Discrepancies -> a "Discrepancies" section on the page they're about
#   - Every page    -> an "Add a player note" link; the Events page an "Add an event" link
#   - Names of published pages (and their aliases) in player text become links
#
# Settings live in player-content.json. Test with a local file:
#   .\player-content.ps1 -Csv .\sample.csv

param(
  [string]$Csv,                                   # overrides csvUrl (a file path or URL)
  [string]$Content = (Join-Path $PSScriptRoot "content"),
  # Vault mode: write the submissions as notes into this vault folder (which the
  # script rewrites each run, except folder home pages) instead of changing the website's pages.
  [string]$VaultOut,
  [string]$VaultRoot                              # the vault, to avoid name clashes
)
$ErrorActionPreference = "Stop"
$enc = New-Object Text.UTF8Encoding $false
$cfg = Get-Content (Join-Path $PSScriptRoot "player-content.json") -Raw | ConvertFrom-Json
if (-not $Csv) { $Csv = $cfg.csvUrl }

# Form question titles = column headers in the sheet. Keep them in sync with the form.
$Q = @{
  Kind = "What are you adding?"; Name = "Your name"; Page = "Page"; Note = "Note"
  Event = "Event name"; When = "When did it happen?"; Who = "Who was involved?"
  Where = "Where?"; What = "What happened?"
  NpcName = "NPC name"; Age = "Age"; DOB = "DOB"; Alleg = "Allegiance"
  Found = "Currently found at"; Look = "Appearance"; Back = "Backstory"
  About = "What is it about?"; Diff = "What seems different?"
}
$eventsDir = Join-Path $Content "World Lore/Events/Player Events"
$taken = @{}      # note names already used in the vault (vault mode)
if ($VaultOut) {
  $eventsDir = Join-Path $VaultOut "Events"
  if ($VaultRoot) {
    $out = [IO.Path]::GetFullPath($VaultOut)
    Get-ChildItem $VaultRoot -Recurse -File -Filter *.md | Where-Object { -not $_.FullName.StartsWith($out) } |
      ForEach-Object { $taken[$_.BaseName] = $true }
  }
}

# ---------- Index of published pages and their aliases ----------
$pages = @{}      # page name -> file path
$terms = @{}      # name or alias -> page name
$kinds = @{}      # page name -> "npc" or "player" (from its tags)
Get-ChildItem $Content -Recurse -File -Filter *.md | Where-Object Name -ne "index.md" | ForEach-Object {
  $name = $_.BaseName
  $pages[$name] = $_.FullName
  if (-not $terms.ContainsKey($name)) { $terms[$name] = $name }
  $text = [IO.File]::ReadAllText($_.FullName)
  $fm = [regex]::Match($text, '\A---\r?\n([\s\S]*?)\r?\n---')
  if ($fm.Success) {
    $tg = [regex]::Matches(([regex]::Match($fm.Groups[1].Value, '(?ms)^tags:[ \t]*(.*?)(?=^\S|\z)').Groups[1].Value), '(?m)^\s*-\s*([\w/-]+)') | ForEach-Object { $_.Groups[1].Value }
    if ($tg -contains "npc") { $kinds[$name] = "npc" } elseif ($tg -contains "player") { $kinds[$name] = "player" }
    $al = [regex]::Match($fm.Groups[1].Value, '(?ms)^aliases:[ \t]*\r?\n((?:[ \t]+-[^\n]*\n?)*)')
    if ($al.Success) {
      foreach ($m in [regex]::Matches($al.Groups[1].Value, '(?m)^[ \t]+-[ \t]*["'']?(.+?)["'']?[ \t]*$')) {
        $a = $m.Groups[1].Value.Trim()
        if ($a -and -not $terms.ContainsKey($a)) { $terms[$a] = $name }
      }
    }
  }
}

# ---------- Helpers ----------
function ConvertTo-SafeText([string]$s) {
  # Player text is shown as plain text: no HTML, no wiki links, no DM-comment markers.
  $s = $s -replace '&', '&amp;' -replace '<', '&lt;' -replace '>', '&gt;'
  $s = $s -replace '\[', '\[' -replace '\]', '\]' -replace '%%', '%&#37;' -replace '\|', '\|'
  return $s.Trim()
}

# One pass over the text: first mention of each page becomes a link. Capitals must
# match, whole words only, longest names first ("Pipoltr Warbright" before "Pipoltr").
function Update-TermRegex {
  $sorted = $terms.Keys | Sort-Object { $_.Length } -Descending
  $script:termRegex = if ($sorted) {
    [regex]('(?<![\w])(' + (($sorted | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')(?![\w])')
  }
}
Update-TermRegex
function Add-Links([string]$safe, [ref]$linked) {
  if (-not $termRegex) { return $safe }
  $seen = @{}
  return $termRegex.Replace($safe, {
    param($m)
    $target = $terms[$m.Value]
    if ($seen[$target]) { return $m.Value }
    $seen[$target] = $true
    if ($linked) { $linked.Value += $target }
    if ($m.Value -eq $target) { return "[[$target]]" }
    return "[[$target|$($m.Value)]]"
  })
}

function Get-FormLink([string]$template, [string]$page) {
  if (-not $template) { return $null }
  return $template.Replace("{page}", [uri]::EscapeDataString($page))
}

function Add-ToPage([string]$path, [string]$block) {
  $text = [IO.File]::ReadAllText($path).TrimEnd()
  [IO.File]::WriteAllText($path, $text + "`n`n" + $block.TrimEnd() + "`n", $enc)
}

function ConvertTo-YamlString([string]$s) { return "'" + ($s -replace "'", "''") + "'" }

# ---------- Read approved submissions ----------
$rows = @()
if ($Csv) {
  $raw = if ($Csv -match '^https?://') { (Invoke-WebRequest $Csv -UseBasicParsing).Content } else { Get-Content $Csv -Raw }
  if ($raw -is [byte[]]) { $raw = [Text.Encoding]::UTF8.GetString($raw) }
  # Only rows whose Approved box is ticked, even if the wrong tab gets published.
  $rows = @($raw | ConvertFrom-Csv | Where-Object { $_.($Q.Kind) -and "$($_.Approved)".Trim() -eq "TRUE" })
}
"Approved submissions: $($rows.Count)"

# ---------- Player events ----------
$events = @($rows | Where-Object { $_.($Q.Kind) -like "Event*" -and $_.($Q.Event) })
if ($VaultOut) {
  # Clear old submissions, but keep folder home pages (a note named after its own
  # folder, like Events/Events.md): those belong to the DM.
  New-Item -ItemType Directory -Force $VaultOut | Out-Null
  Get-ChildItem $VaultOut -Recurse -File -Filter *.md |
    Where-Object { $_.BaseName -ne $_.Directory.Name } | Remove-Item -Force
  # A submission can never take a home page's name.
  foreach ($n in "Player Submissions", "Events", "Notes", "NPCs") { $taken[$n] = $true }
  $homePage = Join-Path $VaultOut "Player Submissions.md"
  if (-not (Test-Path $homePage)) { [IO.File]::WriteAllText($homePage, @"
---
tags:
  - player-added
---
> [!quote] Player Submissions
> Approved player notes, events and NPCs from the Google Form.

Copied here automatically from the sheet's Approved tab. **Don't edit these notes**: the next copy overwrites them. Fix things in the sheet; to keep an event as canon, copy it into Events.

## Contents

``````base
filters:
  and:
    - file.inFolder(this.file.folder)
    - file.path != this.file.path
views:
  - type: table
    name: Contents
    order:
      - file.name
      - file.folder
      - note.storyDate
    sort:
      - property: file.folder
        direction: ASC
      - property: file.name
        direction: ASC
``````
"@, $enc) }
}

# ---------- Player NPCs ----------
function Get-Cell([string]$s) { return $s.Replace('|', '\|').Replace('\\|', '\|') }
$npcs = @($rows | Where-Object { $_.($Q.Kind) -like "*NPC*" -and $_.($Q.NpcName) })
$npcDir = if ($VaultOut) { Join-Path $VaultOut "NPCs" } else { Join-Path $Content "World Lore/NPCs/Player NPCs" }
$npcFiles = @()
# First pass: group submissions by name (later ones with the same name update the
# NPC) and pick each NPC's page name, so they can link to each other.
$byName = [ordered]@{}
foreach ($n in $npcs) {
  $title = ($n.($Q.NpcName) -replace '[\\/:*?"<>|#^\[\]%]', '').Trim()
  if (-not $title) { continue }
  $key = $title.ToLowerInvariant()
  if (-not $byName.Contains($key)) {
    $file = $title; $i = 2
    while ($pages.ContainsKey($file) -or $taken.ContainsKey($file)) { $file = "$title ($i)"; $i++ }
    $byName[$key] = [pscustomobject]@{ Title = $title; File = $file; Rows = New-Object System.Collections.ArrayList }
    $pages[$file] = Join-Path $npcDir "$file.md"
    $kinds[$file] = "npc"
    if (-not $terms.ContainsKey($title)) { $terms[$title] = $file }
  }
  [void]$byName[$key].Rows.Add($n)
}
$npcFiles = @($byName.Values)
if ($npcFiles) {
  Update-TermRegex
  New-Item -ItemType Directory -Force $npcDir | Out-Null
  if (-not $VaultOut) {
    [IO.File]::WriteAllText((Join-Path $npcDir "Player NPCs.md"), @"
---
tags:
  - player-added
---
> [!quote] Player NPCs
> Characters made by the players, approved by the DM.

## Contents

``````base
filters:
  and:
    - file.inFolder(this.file.folder)
    - file.path != this.file.path
views:
  - type: cards
    name: Contents
    order:
      - file.name
    sort:
      - property: file.name
        direction: ASC
``````
"@, $enc)
  }
  foreach ($x in $npcFiles) {
    # Profile fields: the newest filled-in answer wins; blanks keep the old value.
    $fields = @{}
    foreach ($r in $x.Rows) {
      foreach ($k in "Age", "DOB", "Alleg", "Found", "Look") { if ("$($r.($Q.$k))".Trim()) { $fields[$k] = $r.($Q.$k) } }
    }
    $cell = { param($k) Get-Cell (Add-Links (ConvertTo-SafeText $fields[$k]) $null) }
    # Backstory: later submissions are added underneath, credited to their writer.
    $parts = @()
    foreach ($r in $x.Rows) {
      $txt = Add-Links (ConvertTo-SafeText $r.($Q.Back)) $null
      if (-not $txt) { continue }
      $who = ConvertTo-SafeText $r.($Q.Name); if (-not $who) { $who = "A player" }
      $parts += if (-not $parts) { $txt } else { "*Added by ${who}:* $txt" }
    }
    $back = $parts -join "`n`n"
    $names = @($x.Rows | ForEach-Object { ConvertTo-SafeText $_.($Q.Name) } | Where-Object { $_ } | Select-Object -Unique)
    $by = if ($names) { $names -join ", " } else { "A player" }
    $body = @"
---
title: $(ConvertTo-YamlString $x.Title)
tags:
  - npc
  - status/alive
  - party/met
  - player-added
---
## Profile

| **Name** | $(ConvertTo-SafeText $x.Title) |
| --- | --- |
| **Age** | $(& $cell "Age") |
| **DOB** | $(& $cell "DOB") |
| **Allegiance** | $(& $cell "Alleg") |
| **Currently found at** | $(& $cell "Found") |
| **Appearance** | $(& $cell "Look") |
| **Created by** | $by |

## Backstory

$back

## Timeline

``````base
filters:
  and:
    - file.hasTag("event")
    - file.hasLink(this.file)
views:
  - type: table
    name: Events
    order:
      - note.sequence
      - file.name
      - note.storyDate
    sort:
      - property: note.sequence
        direction: ASC
``````
"@
    [IO.File]::WriteAllText($pages[$x.File], $body, $enc)
  }
}
"Player NPCs written: $($npcFiles.Count)"
if ($events) {
  New-Item -ItemType Directory -Force $eventsDir | Out-Null
  $home_ = Join-Path $eventsDir "Player Events.md"
  if (-not $VaultOut) { [IO.File]::WriteAllText($home_, @"
---
tags:
  - player-added
---
> [!quote] Player Events
> Events added by the players, approved by the DM.

## Contents

``````base
filters:
  and:
    - file.inFolder(this.file.folder)
    - file.path != this.file.path
views:
  - type: cards
    name: Contents
    order:
      - file.name
      - note.storyDate
    sort:
      - property: file.name
        direction: ASC
``````
"@, $enc) }

  # Group by name: a later event with the same name updates it.
  $byEvent = [ordered]@{}
  foreach ($e in $events) {
    $title = ($e.($Q.Event) -replace '[\\/:*?"<>|#^\[\]%]', '').Trim()
    if (-not $title) { continue }
    $key = $title.ToLowerInvariant()
    if (-not $byEvent.Contains($key)) {
      $file = $title; $n = 2
      while ($pages.ContainsKey($file) -or $taken.ContainsKey($file)) { $file = "$title ($n)"; $n++ }
      $byEvent[$key] = [pscustomobject]@{ Title = $title; File = $file; Rows = New-Object System.Collections.ArrayList }
      $pages[$file] = Join-Path $eventsDir "$file.md"
      if (-not $terms.ContainsKey($title)) { $terms[$title] = $file }
    }
    [void]$byEvent[$key].Rows.Add($e)
  }
  Update-TermRegex
  foreach ($x in $byEvent.Values) {
    # Fields: the newest filled-in answer wins. "What happened": additions go underneath.
    $f = @{}
    foreach ($r in $x.Rows) { foreach ($k in "When", "Who", "Where") { if ("$($r.($Q.$k))".Trim()) { $f[$k] = $r.($Q.$k) } } }
    $people = @()
    $who   = Add-Links (ConvertTo-SafeText $f["Who"]) ([ref]$people)
    $where = Add-Links (ConvertTo-SafeText $f["Where"]) $null
    $parts = @()
    foreach ($r in $x.Rows) {
      $txt = Add-Links (ConvertTo-SafeText $r.($Q.What)) $null
      if (-not $txt) { continue }
      $wn = ConvertTo-SafeText $r.($Q.Name); if (-not $wn) { $wn = "A player" }
      $parts += if (-not $parts) { $txt } else { "*Added by ${wn}:* $txt" }
    }
    $what = $parts -join "`n`n"
    $names = @($x.Rows | ForEach-Object { ConvertTo-SafeText $_.($Q.Name) } | Where-Object { $_ } | Select-Object -Unique)
    $by = if ($names) { $names -join ", " } else { "A player" }
    $chars = if ($people) { "`n" + (($people | Select-Object -Unique | ForEach-Object { "  - " + (ConvertTo-YamlString "[[$_]]") }) -join "`n") } else { " []" }

    $body = @"
---
title: $(ConvertTo-YamlString $x.Title)
tags:
  - event
  - timing/history
  - known
  - player-added
type: scene
storyDate: $(ConvertTo-YamlString $f["When"])
characters:$chars
---
| **When** | $(Get-Cell (ConvertTo-SafeText $f["When"])) |
| --- | --- |
| **Who** | $(Get-Cell $who) |
| **Where** | $(Get-Cell $where) |
| **Added by** | $by |

## What happened

$what
"@
    [IO.File]::WriteAllText($pages[$x.File], $body, $enc)
  }
  "Player events written: $($byEvent.Count)"
}

# ---------- Player notes and discrepancies ----------
# Both are tied to a page by name (or alias). Discrepancies: "a player thinks this
# is different"; unapproved ones stay private in the sheet.
function Resolve-Page([string]$want) {
  $want = $want.Trim()
  $hit = $terms.Keys | Where-Object { $_ -ieq $want } | Select-Object -First 1
  if ($hit) { return $terms[$hit] }
  return $null
}
$byPage = @{}
foreach ($r in $rows) {
  $kind = "$($r.($Q.Kind))"
  if ($kind -like "*note*" -and $r.($Q.Note)) { $type = "note"; $want = $r.($Q.Page); $text = $r.($Q.Note) }
  elseif ($kind -like "*iscrepanc*" -and $r.($Q.Diff)) { $type = "discrepancy"; $want = $r.($Q.About); $text = $r.($Q.Diff) }
  else { continue }
  $page = Resolve-Page "$want"
  if (-not $page) { Write-Warning "$type for unknown page '$want' skipped"; continue }
  if (-not $byPage[$page]) { $byPage[$page] = @{ note = @(); discrepancy = @() } }
  $byPage[$page][$type] += [pscustomobject]@{ By = $r.($Q.Name); Text = $text }
}
function Format-Items($items, [string]$callout) {
  $s = ""
  foreach ($i in $items) {
    $by = ConvertTo-SafeText $i.By; if (-not $by) { $by = "A player" }
    $text = Add-Links (ConvertTo-SafeText $i.Text) $null
    # Signed with an NPC's or a player character's name: link it, and NPC notes
    # become in-character NPC comments (the DM can post as NPCs this way).
    $type = $callout; $title = $by
    $who = Resolve-Page "$($i.By)"
    if ($who -and $kinds[$who]) {
      $title = if ($who -eq "$($i.By)".Trim()) { "[[$who]]" } else { "[[$who|$by]]" }
      if ($kinds[$who] -eq "npc" -and $callout -eq "player-note") { $type = "npc-comment" }
    }
    $s += "`n> [!$type] $title`n" + (($text -split "\r?\n" | ForEach-Object { "> $_" }) -join "`n") + "`n"
  }
  return $s
}
foreach ($page in $byPage.Keys) {
  $block = ""
  if ($byPage[$page].note) { $block += "## Player notes`n" + (Format-Items $byPage[$page].note "player-note") + "`n" }
  if ($byPage[$page].discrepancy) { $block += "## Discrepancies`n" + (Format-Items $byPage[$page].discrepancy "discrepancy") }
  if ($VaultOut) {
    $dir = Join-Path $VaultOut "Notes"
    New-Item -ItemType Directory -Force $dir | Out-Null
    $block = "---`ntags:`n  - player-notes`n---`nPlayer notes and discrepancies about [[$page]].`n`n" + $block
    [IO.File]::WriteAllText((Join-Path $dir "$page (player notes).md"), $block, $enc)
  } else {
    Add-ToPage $pages[$page] $block
  }
}"Pages with player notes: $($byPage.Count)"
if ($VaultOut) { return }

# ---------- Story timeline page (the website's take on StoryLine) ----------
# Every published event, yours and the players', as cards: year, title, picture,
# opening lines, people, and plotlines (any extra tags) as coloured labels.
$hidden = @("event", "timing/history", "known", "player-added")
$bigGap = 100      # years between two events before the page points it out

# The opening lines of an event, cut to length without breaking a link.
function Get-Excerpt([string]$body, [int]$max) {
  $t = ([regex]::Match($body, '(?m)^\|\s*\*\*Description\*\*\s*\|\s*(.*?)\s*\|\s*$').Groups[1].Value).Trim()
  if (-not $t) {
    $t = [regex]::Replace($body, '<!--[\s\S]*?-->|(?ms)^```.*?^```[ \t]*$', '')
    $what = [regex]::Match($t, '(?ms)^## What happened[ \t]*\n(.*?)(?=^#|\z)').Groups[1].Value
    if ($what.Trim()) { $t = $what }
    # Headings, tables, quotes and pictures aren't opening lines.
    $t = [regex]::Replace($t, '!\[\[[^\]]*\]\]|!\[[^\]]*\]\([^)]*\)', '')
    $t = [regex]::Replace($t, '(?m)^[ \t]*(#{1,6}[ \t]|\||>|---).*$', '')
    $t = ([regex]::Split($t.Trim(), '\n[ \t]*\n'))[0]
  }
  $t = [regex]::Replace($t.Replace('\|', '|'), '\s+', ' ').Trim()
  $out = ""; $len = 0
  foreach ($m in [regex]::Matches($t, '\[\[[^\]]*\]\]|\[[^\]]*\]\([^)]*\)|[^\s\[]+|\s+|\[')) {
    $shown = $m.Value -replace '^\[\[(?:[^\]|]*\|)?([^\]]*)\]\]$', '$1' -replace '^\[([^\]]*)\]\(.*\)$', '$1'
    if ($len + $shown.Length -gt $max) { return ($out.TrimEnd(" ,;:-") -replace '\*', '') + [char]0x2026 }
    $out += $m.Value; $len += $shown.Length
  }
  return $out
}

$story = @(foreach ($f in Get-ChildItem (Join-Path $Content "World Lore/Events") -Recurse -File -Filter *.md -ErrorAction SilentlyContinue) {
  $text = [IO.File]::ReadAllText($f.FullName).Replace("`r`n", "`n")
  $fm = [regex]::Match($text, '\A---\n([\s\S]*?)\n---')
  if (-not $fm.Success) { continue }
  $y = $fm.Groups[1].Value
  $tags = [regex]::Matches(([regex]::Match($y, '(?ms)^tags:[ \t]*(.*?)(?=^\S|\z)').Groups[1].Value), '(?m)^\s*-\s*["'']?([\w/-]+)') | ForEach-Object { $_.Groups[1].Value }
  if ($tags -notcontains "event") { continue }
  $field = { param($k) ([regex]::Match($y, "(?m)^${k}:[ \t]*['""]?(.*?)['""]?[ \t]*$").Groups[1].Value).Trim() }
  $seq = & $field "sequence"; $when = & $field "storyDate"
  $people = [regex]::Matches(([regex]::Match($y, '(?ms)^characters:[ \t]*(.*?)(?=^\S|\z)').Groups[1].Value), '\[\[([^\]|]+)') | ForEach-Object { $_.Groups[1].Value }
  # The event itself, without the comments players added below it.
  $body = ([regex]::Split($text.Substring($fm.Length), '(?m)^## (?:Player notes|Discrepancies)[ \t]*$'))[0]
  $years = [regex]::Matches($when, '(?<!\d)\d{3,5}(?!\d)')
  [pscustomobject]@{
    Name = $f.BaseName; When = $when; Year = $(if ($years.Count) { [int]$years[0].Value } else { $null })
    Seq = $(if ($seq -match '^\d+(\.\d+)?$') { [double]$seq } else { $null })
    People = @($people | Select-Object -Unique); Desc = Get-Excerpt $body 260
    Image = [regex]::Match($body, '(?i)!\[\[([^\]|#]+\.(?:png|jpe?g|webp|gif|svg|avif))').Groups[1].Value
    Player = $tags -contains "player-added"
    Lines = @($tags | Where-Object { $hidden -notcontains $_ } | Select-Object -Unique)
  }
})
# Numbered events go in sequence order. The rest are slotted in by year, or go last without one.
$ordered = New-Object Collections.ArrayList
foreach ($e in ($story | Where-Object { $null -ne $_.Seq } | Sort-Object Seq, Name)) { [void]$ordered.Add($e) }
foreach ($e in ($story | Where-Object { $null -eq $_.Seq } | Sort-Object @{ e = { if ($null -ne $_.Year) { $_.Year } else { [int]::MaxValue } } }, When, Name)) {
  $at = $ordered.Count
  if ($null -ne $e.Year) {
    while ($at -gt 0 -and ($null -eq $ordered[$at - 1].Year -or $ordered[$at - 1].Year -gt $e.Year)) { $at-- }
  }
  $ordered.Insert($at, $e)
}
# Each plotline keeps one colour across the page.
$plot = @{}; $plotOrder = @()
foreach ($e in $ordered) { foreach ($l in $e.Lines) { if (-not $plot.ContainsKey($l)) { $plot[$l] = $plot.Count % 8 + 1; $plotOrder += $l } } }
function Format-Plotlines($lines) { ($lines | ForEach-Object { "<span class=`"plotline plotline-$($plot[$_])`">#$_</span>" }) -join ' ' }

$storyPage = "Every event in the order it happened.`n"
if ($plotOrder) { $storyPage += "`n**Plotlines:** $(Format-Plotlines $plotOrder)`n" }
if (-not $ordered.Count) { $storyPage += "`n*No events yet.*`n" }
$last = $null
foreach ($e in $ordered) {
  if ($null -ne $last -and $null -ne $e.Year -and $e.Year - $last -ge $bigGap) {
    $storyPage += "`n> [!story-gap] $($e.Year - $last) years later`n"
  }
  if ($null -ne $e.Year) { $last = $e.Year }
  $title = if ($null -ne $e.Year) { "$($e.Year)" } elseif ($e.When) { ConvertTo-SafeText $e.When } else { "Undated" }
  if ($null -ne $e.Year -and $e.When -ne $title) { $title += " *$(ConvertTo-SafeText $e.When)*" }
  if ($e.Player) { $title += " **added by a player**" }
  $storyPage += "`n> [!story] $title`n> ### [[$($e.Name)]]`n"
  if ($e.Image) { $storyPage += ">`n> ![[$($e.Image)|$($e.Name)]]`n" }
  if ($e.Desc) { $storyPage += ">`n> $($e.Desc)`n" }
  if ($e.People) { $storyPage += ">`n> **People:** $(($e.People | ForEach-Object { "[[$_]]" }) -join ', ')`n" }
  if ($e.Lines) { $storyPage += ">`n> $(Format-Plotlines $e.Lines)`n" }
}
New-Item -ItemType Directory -Force (Join-Path $Content "World Lore/Events") | Out-Null
# The Events page opens with the timeline, in place of the Timeline table it shows in
# Obsidian. The old Story Timeline address redirects there.
# Adds a value to a list property, keeping what's already there.
function Add-Prop([string]$yaml, [string]$key, [string]$value) {
  $m = [regex]::Match($yaml, "(?m)^$($key):[ \t]*(.*)\n([ \t]*)(- )?")
  if (-not $m.Success) { return $yaml + "$($key):`n  - $value`n" }
  $old = $m.Groups[1].Value.Trim().Trim('[', ']')
  $indent = if ($m.Groups[3].Success) { $m.Groups[2].Value } else { "  " }
  $items = "$($key):`n$indent- $value`n"
  foreach ($o in ($old -split ',')) { if ($o.Trim()) { $items += "$indent- $($o.Trim())`n" } }
  $end = $yaml.IndexOf("`n", $m.Index) + 1
  return $yaml.Substring(0, $m.Index) + $items + $yaml.Substring($end)
}
$alias = "World Lore/Events/Story Timeline"
if ($pages["Events"]) {
  $text = [IO.File]::ReadAllText($pages["Events"]).Replace("`r`n", "`n")
  $fm = [regex]::Match($text, '\A---\n([\s\S]*?)\n?---\n')
  $own = Add-Prop (Add-Prop ($fm.Groups[1].Value.TrimEnd() + "`n") "cssclasses" "story-timeline") "aliases" $alias
  $body = $text.Substring($fm.Length)
  $table = [regex]::Match($body, '(?m)^!\[\[Timeline\.base[^\]]*\]\][ \t]*$')
  $body = if ($table.Success) { $body.Substring(0, $table.Index) + $storyPage + $body.Substring($table.Index + $table.Length) }
          else { $storyPage + "`n" + $body }
  [IO.File]::WriteAllText($pages["Events"], "---`n" + $own.TrimStart() + "---`n" + $body, $enc)
} else {
  [IO.File]::WriteAllText((Join-Path $Content "World Lore/Events/Events.md"), "---`n$(Add-Prop (Add-Prop '' 'cssclasses' 'story-timeline') 'aliases' $alias)---`n$storyPage", $enc)
}
# The sidebar's "Timeline" link opens the same timeline, in place of the plain
# table from the vault's Timeline.base. The table's old address redirects there.
$timelineBase = Join-Path $Content "Timeline.base"
if (Test-Path $timelineBase) { Remove-Item $timelineBase }
[IO.File]::WriteAllText((Join-Path $Content "Timeline.md"), "---`ntitle: Timeline`ncssclasses:`n  - story-timeline`naliases:`n  - timeline.base`n---`n$storyPage", $enc)
"Story timeline events: $($ordered.Count)"

# ---------- "Add a player note" / "Add an event" links ----------
foreach ($page in $pages.Keys) {
  $link = Get-FormLink $cfg.noteFormUrl $page
  $links = @()
  if ($link) { $links += "[+ Add a player note]($link)" }
  $dlink = Get-FormLink $cfg.discrepancyFormUrl $page
  if ($dlink) { $links += "[! Report a discrepancy]($dlink)" }
  if ($links) { Add-ToPage $pages[$page] ($links -join " ") }
}
$eventLink = Get-FormLink $cfg.eventFormUrl ""
if ($eventLink) {
  foreach ($p in @("Events", "Player Events")) {
    $path = if ($pages[$p]) { $pages[$p] } elseif ($p -eq "Player Events" -and (Test-Path (Join-Path $eventsDir "Player Events.md"))) { Join-Path $eventsDir "Player Events.md" }
    if ($path) { Add-ToPage $path "[+ Add an event]($eventLink)" }
  }
}
