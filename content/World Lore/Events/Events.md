---
tags:
---

> [!quote] Events
> Everything everything.

![[Timeline.base]]

## Contents

```base
properties:
  file.name:
    displayName: Name
  file.folder:
    displayName: Folder
filters:
  and:
    - or:
        - file.inFolder(this.file.folder)
        - file.inFolder("StoryLine/R03MR/Scenes")
    - file.path != this.file.path
views:
  - type: cards
    name: Contents
    filters:
      or:
        - 'file.folder == this.file.folder + "/" + file.name'
        - file.folder == this.file.folder
        - file.inFolder("StoryLine/R03MR/Scenes")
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
