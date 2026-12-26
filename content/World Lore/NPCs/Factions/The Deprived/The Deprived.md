---
aliases:
  - Deprived
tags:
---

> [!quote] Untitled
> placeholder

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
        - file.folder == this.file.folder
        - 'file.folder == this.file.folder + "/" + file.name'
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
A bunch of lunatics who voluntarily choose to undergo [[Alleviation]] and while refusing [[Augmentation]] to become closer to... something
