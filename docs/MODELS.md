# Ramayana  /  Character workshop

A stylized game prototype kit with 39 rigged character forms and 19 separate equipment meshes. Each GLB is self-contained. The companion Ramayana_Workshop.blend is a separate download for editing, animation and the bow demonstration.

## First import

1. Open characters/Rama.glb in a glTF 2.0 importer that supports skeletal animation and vertex colors. In Blender use File → Import → glTF 2.0. Switch to Material Preview. Play Idle or select Grip in the Action Editor. Disabling animation shows the relaxed A-pose.
2. Import equipment/Rama_Kodanda.glb separately. Mount it to Grip.L. Place equipment/Quiver.glb at BackSocket with an offset to clear the shoulder cloth. Align rotation and adjust fingers in your aiming pose. The socket axes follow the bones, so the rotation depends on the pose and importer.
3. Import equipment/Arrow.glb or choose an Astra. The ordinary arrow, Astra projectiles, arrow shaft and six tips are all independent. The quiver is empty. See equipment/README.md for the nock and draw positions and component placement.
4. Preserve skinning, unused socket joints, animation channels, double-sided material settings, morph targets and COLOR_0 on import. Characters use vertex colors in linear space with metallic and roughness factors. A material that ignores vertex color can turn the model grey. There are no UV texture atlases.
5. For gameplay use the individual GLBs, whose skeleton roots are at the origin. The Blender showcase offsets the rigs for display. Measurements use metres. GLB coordinates have +Y up and +Z facing forward. Blender imports with Z up.

## What is included

| Concept sheet in refs | Matching character files |
| --- | --- |
| Ayodhya | Rama, Lakshmana, Sita, Bharata, Shatrughna, Urmila |
| Lanka | Ravana, Kumbhakarna, Indrajit, Vibhishana, Mandodari, Shurpanakha, Maricha |
| Kishkindha | Hanuman, Sugriva, Vali, Angada, Jambavan, Nala, Nila |
| Court | Dasharatha, Kaushalya, Kaikeyi, Sumitra, Janaka, Vishvamitra, Vasistha, Shabari |
| Forest | Jatayu, Sampati, GoldenDeer (Maricha's second form) |
| Legends | Lava, Kusha, Valmiki, Parashurama, Tara, Ahalya, Manthara, Trijata |
| Arsenal | Two bows, arrow, quiver, gada, Chandrahasa, Shakti spear and five Astra designs, plus interchangeable parts |

The painted reference sheets guided proportion, color, silhouette and ornament choices for the modeled geometry. Fine details differ between paintings and meshes. The lineup in Ramayana_Preview.png is rendered from the GLBs with heights normalized for comparison. The real scale is preserved in the assets and in the Blender workshop. See characters/characters.json and characters/forest.json for triangle counts, joint counts, total heights including crowns in metres, and clip names. Example heights are Rama 1.984 m, Sita 1.679 m, Ravana 2.680 m and Kumbhakarna 4.123 m. The art direction and scales are creative interpretations.

## Animation

- The 36 humanoids share 56 core joints. The parent chain runs from Root through Hips, Spine, Chest and Neck to Head. Suffixes .L and .R refer to the character's left and right. Arms have clavicles, upper arms, forearms, hands and three joints per finger. Legs have thigh, shin, foot and toe joints. Grip.L, Grip.R, BackSocket and CrownSocket are attachment joints.
- Idle is a standing breathing loop. Grip curls both hands, then releases. It keys the fingers so you can layer it onto a pose in your animation editor. It is a starting point for hand posing. For new actions use the bind pose and key the animated bone rotations. The skeleton is a deformation rig with forward kinematics. Add control bones and inverse kinematics in your animation tool as needed.
- Seven tailed vanaras have nine additional joints, Tail0 through Tail8. Jambavan is modeled as a bear. Ravana has ten heads on a two-armed body. CrownHead1 through CrownHead9 rotate relative to Head. His additional heads make him the largest asset at 157,812 triangles. Other humanoids use 28,000 to 40,978 triangles.
- Jatayu and Sampati have Look and Wingbeat clips. GoldenDeer has Listen and Bow. These animal rigs have their own joint hierarchies. Maricha changes form by swapping models in the game.
- The companion Blender file contains 11 scenes. Select scenes from the top-right scene menu. Numpad 0 frames the camera. Use Home for the whole scene. Toggle viewport overlays to see bones. Scenes 01–07 group characters. Scenes 08–10 show props. Scene 11 animates the bow string and a separate arrow together. Press Space to play. Full draw occurs at frame 38.
- The imported GLB skeleton uses local joint translations. Some importers orient the bone display differently. A custom humanoid mapping may be needed for external motion libraries. For retargeting keep the optional head, finger, tail and attachment channels separate.

## Scope and testing

These are prototype meshes built from multiple overlapping surfaces, with rigid ornaments and hair and skinned drapery. Faces have fixed expressions. There is no cloth or hair simulation. Check shoulders, fingers, knees, garments and accessories during extreme motion. Refine weights for your final action poses. Production work includes engine-specific retargeting, combat and locomotion clips, collisions, particle effects, mobile budgets and lower-detail meshes. Performance and import behavior in a particular game engine have not been tested.

All 58 GLBs passed the included binary geometry checks. The Blender 4.3.2 workshop was reopened and all 39 character meshes were checked for deformation during playback. The bow example was checked at rest, full draw and return. Equipment uses dedicated mesh pivots. Game scripts control attaching, launching, hits and Astra effects.

## Rebuild and customize

Run these commands from the unzipped folder with Python 3, NumPy and SciPy. They regenerate the GLBs, so work in a copy if you have edited any outputs. Blender is only required for assembling and testing the workshop or rendering the preview.

```sh
python source/build.py
python source/forest.py
python source/arsenal.py
python source/verify.py
blender -b -P source/assemble.py -- Ramayana_Workshop.blend
blender -b Ramayana_Workshop.blend -P source/check_blend.py
blender -b -P source/studio.py -- Ramayana_Preview 2450 45 idle Hanuman Lakshmana Rama Sita Ravana Kumbhakarna
```

For a single humanoid run `python source/build.py Rama`. Edit source/cast.py for palettes and proportions, source/heads.py for portraits, source/wardrobe.py for costume geometry and source/build.py for joint placement and animation. The generator uses Z up and −Y forward internally. The GLB writer converts the coordinates on export. The reference PNGs are design guides and are not required at runtime.
