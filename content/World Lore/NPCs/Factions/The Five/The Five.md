---
aliases:
  - Five
tags:
---

> [!quote] Warbrights
> You know them.

## Contents

```base
properties:
  file.name:
    displayName: Name
  file.folder:
    displayName: Folder
filters:
  and:
    - file.inFolder(this.file.folder)
    - file.path != this.file.path
views:
  - type: cards
    name: Contents
    filters:
      or:
        - 'file.folder == this.file.folder + "/" + file.name'
        - file.folder == this.file.folder
    order:
      - file.name
      - file.folder
    sort:
      - property: file.folder
        direction: ASC
      - property: file.name
        direction: ASC
  - type: table
    name: Sort
    order:
      - file.name
      - file.folder
    sort:
      - property: file.name
        direction: ASC
```
The five all do terrorism/crime against each other. Taiyi lost her eye to Pipoltr when he started kicking up a fit about... cybersecurity? Pseudo-constant corporate wars
