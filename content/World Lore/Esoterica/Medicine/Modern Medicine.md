---
aliases:
  - Modern Medicine
  - Medicine
tags:
  - esoterica
---

> [!quote] Medicine
> What's the neurological equivalent of a blood donation?
> 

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
