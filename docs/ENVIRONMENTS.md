# Environments

`EnvironmentBuilder.build(environment, time, weather)` makes any place in the contract, in code. The contract lists 21 ids. The set functions are in `scripts/world/world_sets.gd`. They are built mostly from the models in `assets/world`; ground, sky, water, light, weather and a few props are still made in code.

## Rules every place keeps

- Floor at y = 0 on collision layer 1, and an invisible wall at radius 38.
- Nothing solid within 12 m of the origin, or on any mark or prop position the story data uses (`WorldStage.STORY_SPOTS`; the test reads `data/kandas` to check).
- Landmarks stand toward -Z.
- The same id always gives the same layout. Time and weather change only light, air and particles.
- Under 1,100,000 triangles all round, seen from the centre, before culling and shadows.
- Objects that belong to one scene (chariots, sandals, the bow) are not part of a place. The scene adds them through `props`.
- Sun and sky are close to white, so characters keep their own colours. Fog and sky carry the mood. The test limits the tint.

## Sources

"Read" means the passage was read in an English prose translation while building, on sanskritdocuments.org or valmikiramayan.net. "Memory" means the reference was not checked against the text: check it before quoting it. "Design" means no single passage is claimed. Sarga numbers follow those sites and differ in other editions.

| Id | What stands there | Source |
|---|---|---|
| ashram | Thatched huts, hearth, fire altar, bark cloth drying | Aranya 15, read (the Panchavati hut of bamboo and thatch) |
| palace_hall | Pillared hall, throne, white umbrella | Design |
| palace_chamber | Couch, lattice screens, curtains | Design |
| city | Ayodhya: paved highway, archway, shops, palace | Bala 5, read |
| forest | Flowering trees, bamboo | Aranya 15, read, for the flowering trees |
| forest_dark | Dense trees, dead wood, creepers | Design |
| river | Broad river, boats, bamboo | Boats: Ayodhya 52, memory |
| lakeside | Pampa: lotuses, flowering trees, hills | Aranya 75 and Kishkindha 1, memory |
| mountain | Waterfall, cliffs, cave mouth, coppery boulders | Kishkindha 27, read (Prasravana) |
| cave | Wide cave, pool, fires | Kishkindha 27, read (a wide, airy cave) |
| seashore | Sand, palms, shells, open sea | Design |
| ocean_sky | Golden Mainaka rising from the sea, Lanka beyond | Sundara 1, memory |
| causeway | Trunks and rocks laid across the sea, Lanka ahead | Yuddha 22, seen only in search excerpts |
| sky_chariot | Pushpaka: crystal floor, golden mansions, white flags | Yuddha 121, read |
| sacrifice_ground | 21 draped posts, bird-shaped brick altar, river | Bala 14, read |
| cremation_ground | Pyre on the Sarayu bank | Ayodhya 76, read |
| nandigrama | Village and the pavilion for the sandals, left empty | Ayodhya 115, read |
| lanka_city | Golden wall and gate, white mansions, Trikuta | Sundara 2, read |
| lanka_hall | Jewelled pillars, crystal floor, lamps | Sundara 9, read |
| ashoka_grove | Shimshapa on its platform, white pillared hall, pond | Sundara 14 and 15, read |
| battlefield | Plain before Lanka's wall with a breach, broken chariots, vanara shelters | Design |

Known departures from the text:

- The shimshapa has gold-edged coral platforms; Sundara 14 has gold ones.
- Kishkindha 27 puts a black stone at the cave door, a lotus lake close by and a river before it. The cave has only a pool.
- The pack's domed kiosks, cusped arches and domed gates look later than the epic. They are a style choice, not evidence.
- The pack's Lanka is black and red. It is recoloured gold and white here to follow Sundara 2.
- The pack's grove courtyard (a prison) is not used: in Valmiki, Sita sits under the tree.
- `ocean_sky` has its own Mainaka, so a scene there does not need the `mainaka_peak` prop.
- Building shapes are stylised timber, brick and thatch. They are not reconstructions.

## Models

`WorldModels` loads `assets/world/<name>.glb`. In the sets, `@name` is a model, `@name:look` a recoloured one (`gilt`, `yellow`, `cave`, listed in `LOOKS`) and `@name/Part` one piece of it.

- The files come from the user's model pack, in metres, with colour painted per vertex.
- `ashoka_tree`, `flowering_tree`, `fruit_tree` and `flower_hedge` are reduced copies with simpler blossoms and fruit. Files ending in `_far` are light stand-ins made from the same trees. They replace a tree beyond 32 m.
- Trees switch by distance one by one. Other repeated things share a MultiMesh for each eighth of the ground, and small plants are not drawn far away.
- Judge colour in Forward+, which the game ships on. The Compatibility renderer shows imported vertex colours too dark.

## Replacing a place with a model

Put `assets/environments/<id>.glb` or `<id>.tscn` in the project and it is used instead (`.glb` wins). Keep its floor at y = 0 and the centre clear. The floor collider, outer wall, sky, light and weather are still added. If the scene has its own `WorldEnvironment`, it must bring its own light and weather too. Props need their own colliders.

## Looking and testing

```
godot --path . scenes/dev/environment_test.tscn
godot --path . scenes/dev/environment_test.tscn -- --shots=/tmp/shots --env=city,cave --time=night --weather=rain
godot --headless --path . -s tests/test_world.gd
```

Without a GPU, add `--fixed-fps 60` before the scene when taking shots. `--who=Vishvamitra` changes the figure.

In the viewer, Left/Right change the place, T the time, Y the weather; drag to orbit and use the wheel to zoom. `--from=x,y,z --look=x,y,z` sets the camera for shots.
