---
tags:
  - esoterica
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

A good long while ago, the world got blown up. Or something like that. The earth was salted, and humanity was dying out. [[Adhara Warbright]] grew plants in the ashes and engineered humanity's survival. The [[Walls of Khamsa]] exist as the primary barrier between the people and the Corruption. However, this line of defense is not perfect, creating the need for [[Pharmacia]] supplements and [[Pipoltr Warbright]]'s mercenary bands that keep [[The Contaminated]] where they belong.
