# SHASTRABHRIT: shared contract

A Godot 4 third-person action game that retells the Valmiki Ramayana, scene by scene.

## Rule 1: scripturally bounded
- Base text: Valmiki Ramayana, southern (vulgate) recension, numbered as on valmikiramayan.net.
- Every beat has a `ref`: `"kanda.sarga"` or `"kanda.sarga.verse"` or `"kanda.sarga.verse-verse"` (kandas 1-6).
- READ the sarga before scripting it. Never cite a verse number you have not seen; cite the sarga alone instead.
- No invented events, characters, victories, or motives. Order, weapon, killer and manner of death follow the text.
- Dialogue is a condensed rendering in OUR OWN words of what that speaker says in that sarga. Never copy a
  modern translation (they are copyrighted). Plain, dignified English. No modern slang.
- Later traditions are excluded: Lakshmana-rekha, Shabari's tasted berries, Ahalya as a stone, the squirrel,
  Shurpanakha and Ravana at a svayamvara, Ahiravana, nectar in Ravana's navel, Angada's planted foot, Maya/Chaya Sita.
- Where the text gives no detail (hp, distances, enemy counts on screen) gameplay may abstract. It may never contradict.
- Sacred figures are treated with reverence. The player never plays a wrong act as a reward; there are no
  choices that change the story.

## Scene data: `data/kandas/<n>_<kanda>.json`
Files: 1_bala, 2_ayodhya, 3_aranya, 4_kishkindha, 5_sundara, 6_yuddha.
```
{ "id":"bala", "number":1, "title":"Bala Kanda", "subtitle":"The Book of Youth",
  "scenes":[ {
    "id":"bala_tataka",              unique, prefixed by kanda id
    "title":"The Forest of Tataka",
    "source":{"from":24,"to":26},    sarga range; every ref in the scene must fall inside it
    "environment":"forest_dark", "time":"dusk", "weather":"dust",
    "player":"Rama",                 a cast id
    "cast":[ {"id":"Rama","model":"Rama","at":[0,8],"face":180,"weapon":"rama_bow"}, ... ],   // "y" raises someone who lies on a couch; they step down when they wake
    "beats":[ ... ] } ] }
```
Cast entry: `id`, `model` (a file in assets/characters without .glb), `at` [x,z] metres (play area is a disc of
radius 35 around the origin), `face` degrees (0 looks toward +Z, 180 toward -Z).
Optional: `name` (display), `weapon`, `scale`, `tint` "#rrggbb", `standin`: true, `carry`: up to two names from assets/props, held in both hands; `sandals@head` rests on the head.
A character without a model uses the closest model with `standin`:true plus `name`, and scale/tint.
Models: every GLB in assets/characters. docs/CASTING.md says who wears what, and why.
Weapons: rama_bow lakshmana_bow gada sword spear parashu fists. Optional `back`: one of these slung on the back.

Props, on a scene or a `set` beat: `"props":[{"model":"indra_chariot","at":[x,z],"face":0,"scale":1,"y":0}]` (the player bumps into anything 0.7 m high or more, unless it has `"solid":false`; `coat` gives a horse another colour; `flames` is moving fire), from
assets/props. They are scenery for that scene only.

### Beats (each has `type` and `ref`)
| type | fields |
|---|---|
| narration | `text` (max 320 chars), optional `look`: up to 4 cast ids the camera should show, most important first (default: those the text names) |
| say | `who` (cast id), `text` (max 280 chars), `to` (optional cast id: whom it is said to, "" for a prayer or a thought; without it, the one the text names, or the last speaker, or the player) |
| goto | `to` [x,z], `objective` : the player walks there |
| act | `objective`, `prompt`, optional `target` cast id, `anim` : player presses Interact |
| hold | `objective`, `prompt`, `seconds` 1-6 : player holds Interact (string a bow, gather for a leap). Give `anim`; without it a bowman draws and others stand |
| move | `who`, `to` : a cast member walks to [x,z], or up to the person whose id is given. Optional `wait`:false (the next beat starts while they walk), `speed` m/s (default 1.6 for a few steps up to 3 for a long way; a stately walk is 1.3) |
| turn | `who`, `to` : a cast id or [x,z] to face. Their next lines are spoken to that person, until they move or turn |
| enter | a cast entry in `actor` |
| exit | `who` |
| anim | `who`, `anim` |
| dress | `who`, and any of `model`, `scale` (they grow or shrink before our eyes), `carry` ([] empties the arms), `weapon` ("" empties the hand), `back`, `blaze` (true sets the end of a tail on fire) : the same person changes costume or form, or what they carry, where they stand |
| set | any of `environment`, `time`, `weather`, `props` (a new environment clears the old props); `place`: {id: {"at", "face"}} moves people while the screen is dark; `lead`: the cast id the player goes on as |
| fight | below |

Any beat may have `faces`: {"cast id": mood}. A mood stays on that face until it is changed.
Moods: calm joy love sorrow weep anger scorn fear surprise resolve pain closed (eyes shut: asleep, dead, in meditation).
A speaker's own mood while speaking comes from the tags in data/delivery (see tools/make_voice.py), so `say` needs no entry for `who`.

A prop may also be one of the world's own models in `assets/world` (`leaf_hut`), or `couch`, the palace bed. A `set` can put
actors elsewhere while the screen is dark: `"place":{"Dasharatha":{"at":[0,-16.2],"y":1.38,"face":0}}`. `y` lays someone on a bed.

After the start of a scene and after a `set`, the beats enter, exit, dress, turn and held poses (or idle) are done while
the screen is dark, up to the first beat of another type.

Anims: idle walk run bow_draw bow_shoot mace_swing punch throw hit fall sleep bow_down kneel sit pray speak leap grieve embrace roar
Environments: ashram palace_hall palace_chamber city forest forest_dark river lakeside mountain cave seashore
ocean_sky causeway sky_chariot sacrifice_ground cremation_ground nandigrama lanka_city lanka_hall ashoka_grove battlefield
Times: dawn day dusk night. Weather: clear dust rain storm mist.

### Fight
```
{ "type":"fight","ref":"1.26","objective":"...",
  "allies":["Lakshmana"],                cast ids who fight beside the player
  "weapons":["bow","agneya"],            what the player may use
  "enemies":[ {"id":"Tataka","name":"Tataka","model":"Shurpanakha","standin":true,"scale":2.0,"tint":"#..",
               "count":1,"hp":300,"speed":4,"damage":10,"attack":"charge","weapon":"fists"} ],
  "phases":[ {"enemy":"Tataka","hp_below":0.7,"attack":"stone_rain","invisible":false,
              "who":"Vishvamitra","text":"optional line","ref":"1.26"} ],
  "finisher":{"weapon":"bow","text":"what the text says happened","ref":"1.26"},
  "timer":{"seconds":180,"text":"Dusk is falling"},     optional
  "end":"defeat" }
```
Player weapons: bow gada fists sword agneya varuna vayavya naga brahma manava aindra
Attacks: melee charge ranged stone_rain dust fire_arrows serpent_arrows tree_throw grab
`end`: `defeat` (kill), `flee` (enemy escapes at low hp), `survive` (hold for `seconds`),
`fall` (the text has the player's side struck down; losing advances the story), `subdue` (beaten, not killed).
Boss hp 200-900. Troop hp 20-60, `count` max 12 on screen; add `"waves":n` for armies. Damage 4-20. Player hp is 100.

## Engine interfaces (GDScript, Godot 4, typed, no external addons)
Models face +Z. All gameplay code treats +Z as an actor's forward.
```
class_name EnvironmentBuilder extends Node3D        scripts/world/environment_builder.gd
  func build(environment: String, time: String, weather: String) -> void   clears the previous one
  Ground at y=0 inside radius 35 with collision on layer 1, invisible wall at radius 38.
class_name Actor extends CharacterBody3D            scripts/actors/actor.gd
  static func create(spec: Dictionary) -> Actor     spec is a cast entry
  var id: String; var display_name: String; var hp: float; var max_hp: float
  func play(anim: String) -> void                   one-shots return to idle; signal anim_done(anim)
  func walk_to(p: Vector3, speed := 3.0) -> void    signal arrived
  func face_point(p: Vector3) -> void
  func equip(weapon: String) -> void
  func take_damage(amount: float, from: Node) -> void   signals damaged(amount), died
class_name PlayerController extends Node            scripts/actors/player_controller.gd
  func attach(actor: Actor) -> void; var enabled: bool; owns the third-person Camera3D
class_name FightController extends Node             scripts/combat/fight_controller.gd
  func start(spec: Dictionary, player: Actor, cast: Dictionary, world: Node3D, controller: PlayerController) -> void
  signal finished(result: String)                   "won" or "lost"
  signal line(who: String, text: String, ref: String)
  signal status(data: Dictionary)                   {bosses:[{name,hp,max}], remaining, weapon, weapons, seconds_left}
```
Input actions: move_forward move_back move_left move_right sprint dodge attack aim interact next_weapon pause.
`Main` (scripts/core/) runs beats, HUD, save and menus.

## Ownership
Edit only the files you were given. Do not run git commands that change state; the lead commits.
