---
aliases:
  - NeoTitania
  - Neo Titania
tags:
  - company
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

The beloved enterprise of [[Adhara Warbright]], NeoTitania Labs is the largest conglomerate in Khamsa, influencing every corner of the world connected with life sciences, from medicine to food production. NeoTitania subsidiaries include:
- [[The Garden]] Agriculture & Food Science
- [[Malliol]] Biosculpting
- [[Pharmacia]] Pharmaceuticals
- Conservation

Employment at NeoTitania is highly sought after due to its exclusive employee benefit packages, and the prestige that comes from working for such a vital company. Every food you can find on the shelf comes from [[The Garden]], NeoTitania's ultra-secure plantation, one of the few places in Khamsa where plants can freely grow. 

Positions at the Biosculpting firm *think of name* are just as sought after. Standing at the intersection of health and lifestyle, the *think of name* performs thousands of medical interventions across Khamsa every day. From [[Alleviation]] to [[Augmentation]] and [[Cleaving]], NeoTitania labs pioneers and performs the very procedures that keep the city healthy and safe.

[[Pharmacia]] 

[[Malliol]]

R03MR healers and healthcare have the revoke healing talent from the life sphere with an infinite duration
It's illegal to own most animals
Animal control takes things off the streets and uses their bodies for meat
Voluntary amputation: two eyes was a lot for my body to handle, but thankfully NeoTitania labs helped me take care of it- the body cannot sustain its natural organs anymore (the food does not have enough nutrients to do so)
