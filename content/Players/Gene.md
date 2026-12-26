---
tags:
  - player
  - status/alive
---
# Gene

## Profile

| **Name** | Gene |
| --- | --- |
| **Age** |  |
| **DOB** |  |
| **Allegiance** | [[Government of the City of Khamsa]] |
| **Currently found at** |  |
| **Appearance** |  |


## Backstory

Systems that no one cares about, that don't require upkeep but just need to be upkept. 

Unimportant jobs go to unimportant people- I love being unimportant, that's my favorite thing.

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
