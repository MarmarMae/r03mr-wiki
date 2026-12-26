---
aliases:
  - Rath
  - Rath clan
  - Rath tribe
tags:
---

> [!quote] Clan Rath
> placeholder

## Contents

```base
filters:
  and:
    - file.inFolder(this.file.folder)
    - file.path != this.file.path
views:
  - type: cards
    name: Contents
    order:
      - file.name
      - file.folder
    sort:
      - property: file.folder
        direction: ASC
      - property: file.name
        direction: ASC
```
