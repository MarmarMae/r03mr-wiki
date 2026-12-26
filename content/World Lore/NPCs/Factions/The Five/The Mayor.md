---
aliases:
  - Mayor
tags:
  - npc
  - status/alive
  - party/unmet
  - warbright
---
# The Mayor

## Profile

| **Name**               | The Mayor |
| ---------------------- | --------- |
| **Age**                | ?         |
| **DOB**                | ?         |
| **Allegiance**         | ?         |
| **Currently found at** | ?         |
| **Appearance**         | ?         |


## Backstory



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
