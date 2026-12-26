---
aliases:
  - Adhara
tags:
  - npc
  - status/alive
  - party/unmet
  - warbright
---
# Adhara Warbright

## Profile

| **Name**               | Adhara Warbright |
| ---------------------- | ---------------- |
| **Age**                | 35               |
| **DOB**                |                  |
| **Allegiance**         | NeoTitania Labs  |
| **Currently found at** | NeoTitania Labs  |
| **Appearance**         |                  |


## Backstory

Adhara Warbright is the CEO of [[NeoTitania Labs]] and the uncrowned queen of [[The City of Khamsa]]. Her company and its innovations affect the daily lives of each citizen of the City of Five, from the richest to the most destitute, because Adhara Warbright traffics in life.
<% tp.file.cursor(1) %>

## Timeline

```base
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
```

## Interactions with the party

| Session | Date | Interaction |
| ------- | ---- | ----------- |
|         |      |             |
