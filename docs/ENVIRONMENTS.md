# Environments

`EnvironmentBuilder.build(environment, time, weather)` makes any place in the contract, in code. The contract lists 21 ids. The set functions are in `scripts/world/world_sets.gd`.

## Rules every place keeps

- Floor at y = 0 on collision layer 1, and an invisible wall at radius 38.
- Nothing solid within 12 m of the origin, or on any mark the story data uses (`WorldStage.STORY_SPOTS`; the test reads `data/kandas` to check).
- Landmarks stand toward -Z.
- The same id always gives the same layout. Time and weather change only light, air and particles.
- Under 300,000 triangles, not counting shadow passes.

## Sources

"Read" means the passage was read in an English prose translation while building, on sanskritdocuments.org or valmikiramayan.net. "Memory" means the reference was not checked against the text: check it before quoting it. "Design" means no single passage is claimed. Sarga numbers follow those sites and differ in other editions.

| Id | What stands there | Source |
|---|---|---|
| ashram | Thatched huts, fire altar, bark cloth drying | Aranya 15, read (the Panchavati hut of bamboo and thatch) |
| palace_hall | Pillared hall, throne, white umbrella | Design |
| palace_chamber | Couch, lattice screens, curtains | Design |
| city | Ayodhya: paved highway, archway, shops, palace | Bala 5, read |
| forest | Flowering trees, bamboo | Aranya 15, read, for the flowering trees |
| forest_dark | Dense trees, dead wood, creepers | Design |
| river | Broad river, boats, bamboo | Boats: Ayodhya 52, memory |
| lakeside | Pampa: lotuses, flowering trees, hills | Aranya 75 and Kishkindha 1, memory |
| mountain | Waterfall, pines, coppery boulders | Kishkindha 27, read (Prasravana) |
| cave | Wide cave, pool, fires | Kishkindha 27, read (a wide, airy cave) |
| seashore | Sand, palms, shells, open sea | Design |
| ocean_sky | Golden Mainaka rising from the sea, Lanka beyond | Sundara 1, memory |
| causeway | Trunks and rocks laid across the sea, Lanka ahead | Yuddha 22, seen only in search excerpts |
| sky_chariot | Pushpaka: crystal floor, golden mansions, white flags | Yuddha 121, read |
| sacrifice_ground | 21 draped posts, bird-shaped brick altar, river | Bala 14, read |
| cremation_ground | Pyre on the Sarayu bank | Ayodhya 76, read |
| nandigrama | Sandals enthroned beneath an umbrella | Ayodhya 115, read |
| lanka_city | Golden wall and gate, white mansions, Trikuta | Sundara 2, read |
| lanka_hall | Jewelled pillars, crystal floor, lamps | Sundara 9, read |
| ashoka_grove | Shimshapa on its platform, white pillared hall, pond | Sundara 14 and 15, read |
| battlefield | Plain before Lanka's wall, broken chariots | Design |

Known departures from the text:

- The shimshapa has gold-edged coral platforms; Sundara 14 has gold ones.
- Kishkindha 27 puts a black stone at the cave door, a lotus lake close by and a river before it. The cave has only a pool.
- Building shapes are stylised timber, brick and thatch. They are not reconstructions.

## Replacing a place with a model

Put `assets/environments/<id>.glb` or `<id>.tscn` in the project and it is used instead (`.glb` wins). Keep its floor at y = 0 and the centre clear. The floor collider, outer wall, sky, light and weather are still added. If the scene has its own `WorldEnvironment`, it must bring its own light and weather too. Props need their own colliders.

## Looking and testing

```
godot --path . scenes/dev/environment_test.tscn
godot --path . scenes/dev/environment_test.tscn -- --shots=/tmp/shots --env=city,cave --time=night --weather=rain
godot --headless --path . -s tests/test_world.gd
```

In the viewer, Left/Right change the place, T the time, Y the weather; drag to orbit and use the wheel to zoom. `--from=x,y,z --look=x,y,z` sets the camera for shots.
