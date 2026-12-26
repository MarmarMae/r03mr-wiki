---
tags:
  - player
  - status/alive
---
# Maize

## Profile

| **Name** | Maize |
| --- | --- |
| **Age** |  |
| **DOB** |  |
| **Allegiance** |  |
| **Currently found at** |  |
| **Appearance** |  |


## Backstory

## Questions

What do people bet on? Are there sporting events? Dogfights? (Do you Mar know what a numbers racket is?) 
What kind of drugs exist? How are they enforced against? For that matter, what's the deal with human trafficking and prostitution? 
What's the biggest political news of the last ten years or so? Was it as big as 9/11? Covid? 
Has this megacity been around long enough that it has mutated its own subcultures or are there still places from older cultures, like a Chinatown or a little Italy? 
What is public and private transportation like?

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
