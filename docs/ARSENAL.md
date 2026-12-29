# Modular arsenal

The reference sheet shows the original designs. Arsenal_Render.png shows the actual imported meshes, scaled individually for comparison. Use the dimensions in manifest.json for placement. All measurements use metres in glTF local coordinates. The models use +Y up and +Z toward the viewer. Blender converts them to Z-up when importing.

## Equip a character

Parent a bow, Hanuman_Gada, Chandrahasa or Shakti_Spear to the desired hand socket. The model origin sits in the grip. Adjust the rotation for the character's pose. Tune finger placement and test for clipping. Quiver uses the centre of the case as its pivot. Its opening is at (0, 0.321, 0) in local space. Attach it to a back socket and add arrows with their tips down.

## Aim and draw

1. Rama_Kodanda and Lakshmana_Bow have a **Draw** morph target. Animate its weight from 0 at rest to 1 at full draw. The bow tips bend and the string follows. This is an art-directed deformation.
2. The string lies on the positive X side. Shoot toward local −X. A projectile points along its own +Y axis with the origin at the nock. Rotate it approximately +90° around local Z to point it along −X.
3. For draw weight *d*, place the nock on the string at **(x, 0, 0)**. For Rama use **x = 0.174 + 0.530d**. For Lakshmana use **x = 0.148596 + 0.452620d**. Aim the shaft just beside the grip and above the character's fingers, with clearance for the arrowhead. The oversized Astra designs may need a shorter draw or a separate launch effect.
4. On release, detach the projectile while retaining its world pose. Move it along its own +Y axis and reset Draw on the bow. Convert these axes to match the game engine's importer.

## Choose a projectile

Arrow is an ordinary broadhead. The five standalone Astra projectiles each have their own shaft and head. Agneyastra uses a flame, Varunastra a droplet, Vayavyastra wings, Nagastra twin serpents and Brahmastra a radiant disc. Their forms are original visual interpretations for a game.

To swap tips during play, use **components/Shaft.glb**. Parent one **components/*_Head.glb** to the shaft at local **(0, 0.657, 0)** with identity rotation and unit scale. The Nagastra ornament extends down around the shaft. This modular option uses a common wood shaft. Choose either a preassembled projectile or a shaft with a replaceable head.

## Engine integration

These are individual PBR meshes. The bows use morph targets and the other items move with their parent transforms. Metallic highlights need lighting or reflections. Several Astra details use emissive materials. Particles, trails, hit detection, collision shapes, game behaviour and finger animations are left to the game. Consider simple collision shapes and lower-detail versions for large battles.
