class_name FightController
extends Node
## Runs one fight beat (see docs/CONTRACT.md): spawns and steers the enemies and allies, turns the
## player's input into blows and shots, and decides when the fight is over.

signal finished(result: String)
signal line(who: String, text: String, ref: String)
signal status(data: Dictionary)

const ON_SCREEN := 12
## So many troops standing make the bow loose three arrows at a time.
const HOST := 6
const ARENA := 33.0
const BOWS: Array[String] = ["bow", "agneya", "varuna", "vayavya", "naga", "brahma", "manava", "aindra"]
## Seconds before an astra can be called again.
const RECHARGE := {"agneya": 4.0, "varuna": 5.0, "vayavya": 5.0, "naga": 7.0, "manava": 7.0, "aindra": 4.0, "brahma": 14.0}
const BRAHMA_USES := 2
const MELEE := {
	"fists": {"damage": 11.0, "range": 1.5, "anims": ["punch", "punch_l", "punch"], "speed": 1.15, "shove": 3.0},
	"sword": {"damage": 17.0, "range": 1.9, "anims": ["slash"], "speed": 1.15, "shove": 3.0},
	"gada": {"damage": 27.0, "range": 2.2, "anims": ["mace_swing"], "speed": 1.05, "shove": 8.0},
}
const WIND_UP := {"melee": 0.7, "charge": 0.95, "ranged": 0.85, "stone_rain": 1.1, "dust": 0.9, "fire_arrows": 1.0,
	"serpent_arrows": 1.0, "tree_throw": 0.75, "grab": 0.85}
## Ground each attack likes to keep between the bodies.
const SPACING := {"melee": 0.8, "charge": 7.0, "ranged": 10.0, "stone_rain": 11.0, "dust": 7.0, "fire_arrows": 11.0,
	"serpent_arrows": 11.0, "tree_throw": 10.0, "grab": 1.5}
const COLORS := {"agneya": Color(1, 0.5, 0.15), "varuna": Color(0.4, 0.7, 1), "vayavya": Color(0.85, 0.95, 1),
	"naga": Color(0.45, 0.85, 0.35), "brahma": Color(1, 0.9, 0.55), "manava": Color(1, 0.95, 0.8), "aindra": Color(1, 0.7, 0.3)}
const DUST := Color(0.72, 0.62, 0.48)

class Group:
	var spec: Dictionary
	var boss := false
	var count := 1
	var left := 0
	var total_hp := 0.0
	var beaten_hp := 0.0
	var attack := "melee"
	var phases: Array[Dictionary] = []
	var members: Array[Fighter] = []

var hero: Fighter
var over := false
## Weapons the player may use, and the one in hand.
var weapons: Array[String] = []
var weapon := ""

var _spec := {}
var _end := "defeat"
var _finisher := ""
var _finisher_enemy := ""
var _held_bar := false
var _cast := {}
var _controller: PlayerController
var _parent: Node
var _stage: Node3D
var _fx: FightFx
var _missiles: Missiles
var _groups: Array[Group] = []
var _foes: Array[Fighter] = []
var _allies: Array[Fighter] = []
var _spare: Array[Fighter] = []
var _home_weapon := ""
var _running := false
var _time := 0.0
var _seconds := -1.0
var _ending := -1.0
var _result := ""
var _status := {}
var _status_wait := 0.0
var _spawned := 0
var _random := RandomNumberGenerator.new()

var _drawing := false
var _draw_time := 0.0
var _attack_held := false
var _busy := 0.0
var _impact := -1.0
var _combo := 0
var _combo_left := 0.0
var _ready_at := {}
var _brahma_left := BRAHMA_USES
var _held_by: Fighter
var _hold_left := 0.0
var _hold_tick := 0.0
var _struggle := 0.0
var _unhurt := 0.0

var _bot := false
var _bot_think := 0.0
var _bot_strafe := 1.0


func start(spec: Dictionary, player: Actor, cast: Dictionary, world: Node3D, controller: PlayerController) -> void:
	_spec = spec
	_cast = cast
	_controller = controller
	_end = str(spec.get("end", "defeat"))
	_random.randomize()
	# Named enemies belong beside the rest of the cast, so whoever clears the stage clears them too.
	_parent = player.get_parent() if player.get_parent() else world
	_stage = Node3D.new()
	_stage.name = "Fight"
	_parent.add_child(_stage)
	_fx = FightFx.new()
	_stage.add_child(_fx)
	_missiles = Missiles.new()
	_stage.add_child(_missiles)
	_missiles.hit.connect(_on_missile_hit)
	_missiles.landed.connect(_on_missile_landed)
	_missiles.shot_down.connect(_on_shot_down)

	hero = Fighter.new()
	hero.actor = player
	hero.id = player.id
	hero.team = 0
	player.max_hp = 100.0
	player.hp = 100.0
	player.invulnerable = 1.0
	player.stop()
	player.play("idle")
	_home_weapon = player.weapon
	_missiles.fighters.append(hero)

	_held_bar = spec.get("held", "") == "iron_bar"
	for one: String in spec.get("weapons", ["fists"]):
		weapons.append(one)
	if weapons.is_empty():
		weapons.append("fists")
	var finisher: Dictionary = spec.get("finisher", {})
	_finisher = str(finisher.get("weapon", ""))
	_finisher_enemy = str(finisher.get("enemy", ""))
	_choose(weapons[0])

	for ally_id: String in _ids(spec.get("allies")):
		if cast.has(ally_id) and is_instance_valid(cast[ally_id]) and cast[ally_id] != player:
			_allies.append(_make_ally(cast[ally_id]))

	for enemy: Dictionary in spec.get("enemies", []):
		_groups.append(_make_group(enemy))
	for group in _groups:
		for i in group.count:
			if _standing() < ON_SCREEN and group.left > 0:
				_spawn(group)
	var timer: Dictionary = spec["timer"] if spec.get("timer") is Dictionary else {}
	if timer.has("seconds"):
		_seconds = float(timer["seconds"])
	elif spec.get("seconds") != null:
		_seconds = float(spec["seconds"])
	elif _end == "survive":
		_seconds = 60.0

	controller.release()
	controller.bot = _bot
	controller.attack_pressed.connect(press_attack)
	controller.attack_released.connect(release_attack)
	controller.weapon_cycled.connect(next_weapon)
	controller.enabled = true
	if not _foes.is_empty():
		player.face_point(_foes[0].position())
		player.turn_now()
	_running = true
	if timer.has("text"):
		line.emit.call_deferred("", str(timer["text"]), str(spec.get("ref", "")))
	for group in _groups:
		_check_phases(group, null)
	_send_status()


func _ids(value: Variant) -> Array:
	return value if value is Array else []


func autoplay(on: bool) -> void:
	_bot = on
	if is_instance_valid(_controller):
		_controller.bot = on


# --- Setting up --------------------------------------------------------------

func _make_ally(actor: Actor) -> Fighter:
	var ally := Fighter.new()
	ally.actor = actor
	ally.id = actor.id
	ally.team = 0
	ally.speed = 4.0
	ally.damage = 7.0
	ally.attack = "ranged" if WeaponRack.is_bow(actor.weapon) else "melee"
	ally.cooldown = _random.randf_range(0.8, 2.0)
	ally.orbit = _random.randf() * TAU
	actor.max_hp = 100.0
	actor.hp = 100.0
	actor.stop()
	actor.play("idle")
	_missiles.fighters.append(ally)
	return ally


func _make_group(enemy: Dictionary) -> Group:
	var group := Group.new()
	group.spec = enemy
	group.count = clampi(int(enemy.get("count", 1)), 1, ON_SCREEN)
	var waves := maxi(1, int(enemy.get("waves", 1)))
	group.boss = group.count == 1 and waves == 1
	group.left = group.count * waves
	group.total_hp = float(enemy.get("hp", 40)) * group.left
	group.attack = str(enemy.get("attack", "melee"))
	for phase: Dictionary in _ids(_spec.get("phases")):
		if phase.get("enemy", "") == enemy["id"]:
			group.phases.append(phase)
	return group


func _spawn(group: Group) -> void:
	var enemy := group.spec
	var foe: Fighter = null
	var enemy_id := str(enemy["id"])
	if group.boss and _cast.has(enemy_id) and is_instance_valid(_cast[enemy_id]):
		foe = Fighter.new()
		foe.actor = _cast[enemy_id]
	else:
		for i in _spare.size():
			if _groups[_spare[i].group] == group:
				foe = _spare.pop_at(i)
				break
		if foe == null:
			foe = Fighter.new()
			var look := enemy.duplicate()
			look["at"] = [0, 0]
			look["mood"] = "anger"
			foe.actor = Actor.create(look)
			foe.actor.position = _spawn_place(enemy, foe.actor.radius)
			if group.boss:
				_parent.add_child(foe.actor)
				_cast[enemy_id] = foe.actor
			else:
				_stage.add_child(foe.actor)
		else:
			foe.actor.position = _spawn_place(enemy, foe.actor.radius)
	var actor := foe.actor
	actor.max_hp = float(enemy.get("hp", 40))
	actor.hp = actor.max_hp
	actor.invulnerable = 0.0
	actor.shove = Vector3.ZERO
	actor.visible = true
	actor.set_model_visible(true)
	actor.set_physics_process(true)
	actor.collision_layer = 2
	actor.stop()
	actor.play("idle")
	actor.equip(_weapon_for(group.attack, str(enemy.get("weapon", ""))))
	actor.face_point(hero.position())
	actor.turn_now()
	foe.id = enemy_id
	foe.team = 1
	foe.boss = group.boss
	foe.group = _groups.find(group) if _groups.has(group) else _groups.size()
	foe.speed = float(enemy.get("speed", 4))
	foe.damage = float(enemy.get("damage", 8))
	foe.attack = group.attack
	foe.state = Fighter.State.CLOSE_IN
	foe.cooldown = _random.randf_range(1.0, 2.0) if foe.boss else _random.randf_range(1.2, 4.5)
	foe.orbit = _random.randf() * TAU
	foe.out = false
	foe.staggered = false
	foe.fleeing = false
	foe.gone_time = 0.0
	foe.invisible = false
	foe.target = hero
	foe.clear_effects()
	foe.low = _low_mark(group)
	group.left -= 1
	group.members.append(foe)
	_foes.append(foe)
	_missiles.fighters.append(foe)
	if enemy.get("invisible", false):
		_set_invisible(foe, true)


## The fraction of hp where a boss kneels, flees or simply cannot be worn down further.
func _low_mark(group: Group) -> float:
	if not group.boss:
		return 0.0
	var low := 0.0
	if _end == "fall" or _end == "survive":
		low = 0.05
	elif _end == "flee":
		low = 0.15
	elif _finisher != "":
		low = 0.1
	for phase in group.phases:
		low = minf(low, float(phase.get("hp_below", 1.0)) * 0.6)
	return low


func _weapon_for(attack: String, wanted: String) -> String:
	if attack in ["fire_arrows", "serpent_arrows"] and not WeaponRack.is_bow(wanted):
		return "lakshmana_bow"
	# A foe who comes to close quarters puts the bow away.
	if attack in ["melee", "charge", "grab", "tree_throw"] and WeaponRack.is_bow(wanted):
		return "fists"
	return wanted


func _spawn_place(enemy: Dictionary, radius: float) -> Vector3:
	if enemy.get("at") is Array:
		return Vector3(float(enemy["at"][0]), 0, float(enemy["at"][1]))
	var from := hero.position()
	# Toward the open side of the arena, spread over an arc.
	var ahead := -Vector3(from.x, 0, from.z)
	if ahead.length() < 4.0:
		ahead = hero.actor.global_basis.z
	ahead = ahead.normalized()
	_spawned += 1
	var side := (1.0 if _spawned % 2 == 0 else -1.0) * ceilf(_spawned % 12 / 2.0) * 0.17
	var place := from + ahead.rotated(Vector3.UP, side) * (13.0 + radius + _random.randf_range(0.0, 5.0))
	place.y = 0.0
	return place.limit_length(ARENA - radius)


func _troops_standing() -> int:
	var count := 0
	for foe in _foes:
		if not foe.out and not foe.boss:
			count += 1
	return count


func _standing() -> int:
	var count := 0
	for foe in _foes:
		if not foe.out:
			count += 1
	return count


# --- The frame ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _running or not is_instance_valid(hero.actor):
		return
	_time += delta
	if _ending >= 0.0:
		_ending -= delta
		_retire_fallen(delta)
		if _ending < 0.0:
			_conclude()
		return
	if _seconds >= 0.0:
		_seconds = maxf(0.0, _seconds - delta)
		if _seconds == 0.0:
			_win_or_lose("won" if _end in ["survive", "fall"] else "lost")
			return
	if _bot:
		_drive_bot(delta)
	_update_hero(delta)
	for ally in _allies:
		if is_instance_valid(ally.actor):
			_update_ally(ally, delta)
	for i in range(_foes.size() - 1, -1, -1):
		if not _foes[i].out:
			_update_foe(_foes[i], delta)
	if _ending >= 0.0:
		return
	_keep_apart()
	_retire_fallen(delta)
	_reinforce()
	_check_end()
	_status_wait -= delta
	if _status_wait <= 0.0:
		_status_wait = 0.15
		_send_status()


func _reinforce() -> void:
	var standing := _standing()
	if standing >= ON_SCREEN:
		return
	for group in _groups:
		if group.left <= 0:
			continue
		var alive := 0
		for foe in group.members:
			if not foe.out:
				alive += 1
		# A new wave waits until the last one is thinned; stragglers of a crowd come as room allows.
		if alive < group.count and (alive <= group.count / 3 or group.left % group.count != 0):
			_spawn(group)
			return


func _retire_fallen(delta: float) -> void:
	for i in range(_foes.size() - 1, -1, -1):
		var foe := _foes[i]
		if not foe.out:
			continue
		foe.gone_time += delta
		if foe.boss and not foe.fleeing:
			continue
		if foe.fleeing:
			if foe.gone_time > 2.0 or foe.position().length() > 60.0:
				foe.actor.visible = false
				if not foe.boss:
					_shelve(foe)
			continue
		if foe.gone_time > 2.4:
			foe.actor.set_physics_process(false)
			foe.actor.global_position.y -= delta * 0.7
			if foe.gone_time > 3.4:
				_shelve(foe)


## A fallen soldier's model serves again for the next wave.
func _shelve(foe: Fighter) -> void:
	foe.actor.visible = false
	foe.actor.set_physics_process(false)
	foe.actor.collision_layer = 0
	_foes.erase(foe)
	_groups[foe.group].members.erase(foe)
	_missiles.fighters.erase(foe)
	_spare.append(foe)


func _keep_apart() -> void:
	for i in _foes.size():
		var a := _foes[i]
		if a.out or a.fleeing or (a == _held_by):
			continue
		_part(a, hero, 1.0 if a.state != Fighter.State.DASH else 0.0)
		for ally in _allies:
			_part(a, ally, 0.5)
		for j in range(i + 1, _foes.size()):
			if not _foes[j].out:
				_part(a, _foes[j], 0.5)
		var at := a.position()
		var limit := ARENA - minf(3.0, a.actor.radius)
		if Vector2(at.x, at.z).length() > limit:
			var inside := Vector3(at.x, 0, at.z).limit_length(limit)
			a.actor.global_position.x = inside.x
			a.actor.global_position.z = inside.z


func _part(a: Fighter, b: Fighter, share: float) -> void:
	if share <= 0.0:
		return
	var apart := a.flat_to(b.position())
	var overlap := a.actor.radius + b.actor.radius + 0.1 - apart.length()
	if overlap <= 0.0:
		return
	var push := (apart.normalized() if apart.length() > 0.01 else Vector3.RIGHT) * minf(overlap, 0.15)
	a.actor.global_position -= push * share
	if share < 1.0 and b != hero:
		b.actor.global_position += push * (1.0 - share)


# --- The player --------------------------------------------------------------

func press_attack() -> void:
	_attack_held = true
	if not _running or _ending >= 0.0 or hero.out:
		return
	if _held_by:
		_struggle += 1.0
		return
	_begin_attack()


func release_attack() -> void:
	_attack_held = false
	if _drawing:
		_loose()


func next_weapon() -> void:
	if weapons.size() > 1 and _held_by == null:
		choose_weapon(weapons[(weapons.find(weapon) + 1) % weapons.size()])


func choose_weapon(to: String) -> void:
	if to != weapon and weapons.has(to):
		_choose(to)
		_send_status()


func _choose(to: String) -> void:
	weapon = to
	_drawing = false
	_impact = -1.0
	_combo = 0
	var actor := hero.actor
	if to in BOWS:
		var bow := _home_weapon if WeaponRack.is_bow(_home_weapon) else ("lakshmana_bow" if hero.id == "Lakshmana" else "rama_bow")
		actor.equip(bow)
	elif to == "gada" and _held_bar:
		actor.equip("iron_bar")
	else:
		actor.equip(to)
	if actor.is_acting("bow_draw"):
		actor.play("idle")


func recharge_left(of: String) -> float:
	return maxf(0.0, float(_ready_at.get(of, 0.0)) - _time)


func _begin_attack() -> void:
	if _busy > 0.0 or hero.helpless() or _controller.dodging > 0.0:
		return
	if weapon in BOWS:
		if _drawing or recharge_left(weapon) > 0.0:
			return
		_drawing = true
		_draw_time = 0.0
		hero.actor.play("bow_draw")
		hero.actor.nock("arrow" if weapon == "bow" else weapon)
		return
	var style: Dictionary = MELEE.get(weapon, MELEE["fists"])
	if _combo_left <= 0.0:
		_combo = 0
	var anims: Array = style["anims"]
	var anim: String = anims[_combo % anims.size()]
	var direction := _strike_direction(float(style["range"]))
	_controller.face_override = direction
	hero.actor.facing = direction
	var speed: float = style["speed"]
	_impact = hero.actor.strike(anim, speed)
	_busy = (_impact + (0.16 if weapon == "fists" else 0.26)) if not _is_third() else _impact + 0.36
	_fx.sound("whoosh", hero.actor.chest(), -8.0, 1.2 if weapon == "fists" else 0.9)


func _is_third() -> bool:
	return _combo % 3 == 2


## Toward the nearest foe within a step or two, else where the player looks; closes small distances.
func _strike_direction(reach: float) -> Vector3:
	var best: Fighter = null
	var best_score := INF
	var wish := _controller.bot_move if _bot else _controller.look_direction()
	if hero.actor.drive.length_squared() > 0.1:
		wish = hero.actor.drive.normalized()
	for foe in _foes:
		if foe.out:
			continue
		var gap := hero.gap_to(foe)
		if gap > reach + 2.8:
			continue
		var score := gap - 1.5 * hero.flat_to(foe.position()).normalized().dot(wish)
		if score < best_score:
			best_score = score
			best = foe
	if best == null:
		return wish if wish.length_squared() > 0.01 else hero.actor.global_basis.z
	var to := hero.flat_to(best.position()).normalized()
	var short := hero.gap_to(best) - reach * 0.5
	if short > 0.0:
		hero.actor.shove += to * minf(14.0, 4.0 + short * 5.0)
	return to


func _camera_scope() -> float:
	var tallest := 0.0
	for foe in _foes:
		if not foe.out and hero.gap_to(foe) < 14.0:
			tallest = maxf(tallest, foe.actor.height)
	return clampf(tallest / 3.4, 1.0, 2.3)


func _update_hero(delta: float) -> void:
	var actor := hero.actor
	_controller.scope = _camera_scope()
	_busy = maxf(0.0, _busy - delta)
	_combo_left -= delta
	_unhurt += delta
	if _unhurt > 5.0 and _end != "fall" and actor.hp > 0.0:
		actor.hp = minf(actor.max_hp, actor.hp + 3.0 * delta)
	if _fx.inside(actor.global_position, true):
		hero.burn = 0.3
	_tick_burn(hero, delta)
	if hero.out:
		return
	if hero.bound > 0.0:
		hero.bound -= delta
		_controller.move_scale = 0.0
		if hero.bound <= 0.0:
			actor.play("idle")
		return
	if _held_by:
		_update_hold(delta)
		return
	_controller.move_scale = 0.6 if _fx.inside(actor.global_position, false) else 1.0
	if _controller.dodging > 0.0:
		_drawing = false
		_impact = -1.0
	if _impact >= 0.0:
		_impact -= delta
		_controller.move_scale = 0.25
		if _impact < 0.0:
			_land_blow()
	if _drawing:
		_draw_time += delta
		_controller.move_scale *= 0.5
		var aim := _controller.aim_point() - actor.muzzle()
		_controller.face_override = Vector3(aim.x, 0, aim.z).normalized()
		actor.set_aim_pitch(clampf(atan2(aim.y, Vector2(aim.x, aim.z).length()), -0.6, 0.8))
	elif _busy <= 0.0:
		_controller.face_override = Vector3.ZERO
		actor.set_aim_pitch(0.0)
		# Holding the button keeps the blows, or the next arrow, coming.
		if _attack_held:
			_begin_attack()


func _land_blow() -> void:
	var style: Dictionary = MELEE.get(weapon, MELEE["fists"])
	var reach := float(style["range"]) + (0.4 if weapon == "gada" and _held_bar else 0.0)
	var third := _is_third()
	var power := float(style["damage"]) * (1.6 if third else 1.0)
	var landed := false
	var forward := hero.actor.facing
	for i in range(_foes.size() - 1, -1, -1):
		var foe := _foes[i]
		if foe.out or hero.gap_to(foe) > reach:
			continue
		var to := hero.flat_to(foe.position())
		if to.length() > hero.actor.radius + foe.actor.radius + 0.2 and to.normalized().dot(forward) < (0.1 if weapon == "gada" else 0.35):
			continue
		landed = true
		_fx.puff(hero.position().lerp(foe.position(), 0.6) + Vector3(0, hero.actor.height * 0.65, 0), DUST, 0.35, 3.0)
		_shove(foe, to.normalized() * float(style["shove"]) * (2.0 if third else 1.0))
		harm(foe, power, hero, weapon)
	if landed:
		_fx.sound("thud", hero.actor.chest(), 0.0, _random.randf_range(0.9, 1.1))
	_combo += 1
	_combo_left = 0.9


func _loose() -> void:
	_drawing = false
	if _draw_time < 0.12 or not weapon in BOWS:
		hero.actor.play("idle")
		return
	var power := clampf(_draw_time / 0.7, 0.3, 1.0)
	# Against a host one well-drawn shot fells many.
	var full := weapon == "bow" and power >= 0.85
	var from := hero.actor.muzzle()
	var speed := 58.0 if weapon == "aindra" else lerpf(30.0, 50.0, power)
	var gravity := 0.0 if weapon == "aindra" else 4.0
	var mark := _assisted(from, _controller.aim_point(), speed)
	var to := mark - from
	var flight := to.length() / speed
	var velocity := to.normalized() * speed + Vector3.UP * gravity * flight * 0.5
	var missile := _missiles.launch("arrow" if weapon == "bow" else weapon, weapon, from, velocity)
	missile.gravity = gravity
	missile.owner = hero
	missile.from_player = true
	missile.pierce = weapon == "aindra" or full
	missile.damage = 28.0 * power
	if full and _troops_standing() >= HOST:
		for side: float in [-1.0, 1.0]:
			var other := _missiles.launch("arrow", weapon, from, velocity.rotated(Vector3.UP, deg_to_rad(7.0) * side))
			other.gravity = gravity
			other.owner = hero
			other.from_player = true
			other.pierce = true
			other.damage = missile.damage
	hero.actor.play("bow_shoot")
	hero.actor.facing = Vector3(to.x, 0, to.z).normalized()
	_busy = 0.28
	_fx.sound("twang", from, 0.0, 1.0 if weapon == "bow" else 0.75)
	if weapon != "bow":
		_fx.puff(from, COLORS[weapon], 0.5, 1.5)
		var wait: float = RECHARGE[weapon]
		if weapon == "brahma":
			_brahma_left -= 1
			if _brahma_left > 0:
				wait = 2.5
			else:
				_brahma_left = 1
		elif not weapons.has("bow") and not weapons.has("fists"):
			# With nothing else in hand the astra must serve as the ordinary shot.
			wait = 0.9
		_ready_at[weapon] = _time + wait


## A small pull toward a visible foe near the crosshair, leading its movement.
func _assisted(from: Vector3, at: Vector3, speed: float) -> Vector3:
	var wanted := (at - from).normalized()
	var limit := cos(deg_to_rad(2.5 if _controller.aiming else 9.0))
	var best := at
	for foe in _foes:
		if foe.out or foe.invisible:
			continue
		var chest := foe.actor.chest()
		var lead := chest + Vector3(foe.actor.velocity.x, 0, foe.actor.velocity.z) * (from.distance_to(chest) / speed)
		var closeness := (lead - from).normalized().dot(wanted)
		if closeness > limit:
			limit = closeness
			best = lead
	return best


# --- Damage ------------------------------------------------------------------

## Hurts a foe within the rules of the fight: phases are never skipped, allies never fell a named
## enemy, and a boss with a finisher kneels until the right weapon strikes.
func harm(foe: Fighter, amount: float, by: Fighter, with: String) -> void:
	if foe.out or _ending >= 0.0:
		return
	var actor := foe.actor
	var by_hero := by == hero
	if foe.staggered:
		if by_hero and with == _finisher:
			_defeat(foe, with)
		return
	var group := _groups[foe.group]
	var floor_hp := 0.0
	var next_phase := _next_phase(group)
	if foe.boss:
		if not next_phase.is_empty():
			# Stop just under the mark so that every phase is seen.
			floor_hp = maxf(0.0, float(next_phase["hp_below"]) * actor.max_hp - 1.0)
		elif by_hero and with == _finisher and amount >= actor.hp and _wants_finisher(foe):
			_defeat(foe, with)
			return
		floor_hp = maxf(floor_hp, foe.low * actor.max_hp)
		if not by_hero:
			floor_hp = maxf(floor_hp, foe.low * actor.max_hp + 1.0)
	var before := actor.hp
	var left := maxf(floor_hp, before - amount)
	if left <= 0.0:
		group.beaten_hp += before
		_defeat(foe, with)
	elif left < before:
		actor.take_damage(before - left, by.actor if by else null)
		group.beaten_hp += before - left
		if foe.state == Fighter.State.CLOSE_IN and not foe.boss and not foe.helpless():
			actor.play("hit")
			foe.cooldown = maxf(foe.cooldown, 0.5)
		elif foe.boss and foe.state == Fighter.State.CLOSE_IN and amount > 25.0 and not foe.helpless():
			actor.play("hit")
	if foe.invisible:
		foe.shimmer = 0.35
	_check_phases(group, foe)
	if not foe.out and foe.boss and foe.low > 0.0 and actor.hp <= foe.low * actor.max_hp + 0.01 and _next_phase(group).is_empty():
		if _end == "flee" and _finisher == "":
			_defeat(foe, with)
		elif _wants_finisher(foe):
			_stagger(foe)
		elif not _end in ["fall", "survive"]:
			_defeat(foe, with)


## With several bosses the text's closing blow belongs to the last one standing.
func _wants_finisher(foe: Fighter) -> bool:
	if _finisher == "" or not foe.boss or _end in ["fall", "survive"]:
		return false
	if _finisher_enemy != "":
		return foe.id == _finisher_enemy
	for other in _foes:
		if other != foe and other.boss and not other.out:
			return false
	return true


func _stagger(foe: Fighter) -> void:
	foe.staggered = true
	foe.clear_effects()
	_set_invisible(foe, false)
	_let_go(foe)
	foe.actor.stop()
	foe.actor.play("kneel")
	_fx.sound("thud", foe.position(), 2.0, 0.6)
	if not weapons.has(_finisher):
		weapons.append(_finisher)
	_ready_at[_finisher] = 0.0
	if weapon != _finisher:
		_choose(_finisher)
	_send_status()


func _defeat(foe: Fighter, with: String) -> void:
	foe.out = true
	foe.staggered = false
	foe.gone_time = 0.0
	foe.clear_effects()
	_let_go(foe)
	_set_invisible(foe, false)
	var actor := foe.actor
	actor.stop()
	actor.facing = Vector3.ZERO
	var hurled := with == "manava"
	if hurled or (_end == "flee" and foe.boss):
		foe.fleeing = true
		var away := hero.flat_to(foe.position()).normalized()
		if away == Vector3.ZERO:
			away = Vector3.FORWARD
		if hurled:
			# Carried off whirling, but alive.
			actor.play("hit")
			actor.velocity.y = 14.0
			actor.shove = away * 60.0
			_fx.puff(actor.chest(), COLORS["manava"], 1.2, 5.0)
		else:
			actor.play("run")
			actor.drive = away * maxf(9.0, foe.speed * 2.2)
			actor.facing = away
			_fx.add_dust(foe.position(), 2.5, 1.5)
		actor.collision_mask = 1 if not hurled else 0
	elif _end == "subdue":
		actor.play("kneel")
	else:
		if foe.boss:
			actor.take_damage(actor.hp, null)
		actor.play("fall")
	_fx.sound("thud", foe.position(), 0.0, 0.75)


func _shove(foe: Fighter, by: Vector3) -> void:
	if foe.staggered:
		return
	# Great bodies are hard to move.
	foe.actor.shove += by * clampf(0.7 / foe.actor.radius * (0.5 if foe.boss else 1.0), 0.05, 1.0) * 1.4


func _tick_burn(fighter: Fighter, delta: float) -> void:
	if fighter.burn <= 0.0:
		return
	fighter.burn -= delta
	fighter.burn_tick -= delta
	if fighter.burn_tick > 0.0:
		return
	fighter.burn_tick = 0.5
	_fx.puff(fighter.actor.chest(), COLORS["agneya"], 0.45, 1.5)
	if fighter == hero:
		_hurt(hero, 2.0, null, Vector3.ZERO)
	elif fighter.team == 1:
		harm(fighter, 3.0, hero, "agneya")


## Hurts the player or an ally.
func _hurt(target: Fighter, amount: float, by: Fighter, push: Vector3) -> bool:
	var actor := target.actor
	if target == hero and _fated() and _time > 70.0:
		actor.invulnerable = 0.0
	if target.out or actor.invulnerable > 0.0 or _ending >= 0.0:
		return false
	if _end == "fall" and target == hero:
		# The text has already settled this one; the enemy's hand grows heavier.
		amount *= 1.0 + _time / 40.0
	actor.take_damage(amount, by.actor if by else null)
	actor.shove += push
	if target == hero:
		_unhurt = 0.0
	if actor.hp <= 0.0:
		target.out = true
		target.gone_time = 0.0
		target.clear_effects()
		actor.stop()
		if target == hero:
			_drawing = false
			_let_go(_held_by)
			actor.play("fall")
			_win_or_lose("won" if _end == "fall" else "lost")
		else:
			actor.play("kneel")
	elif push != Vector3.ZERO:
		if target == hero:
			actor.invulnerable = 0.4
			if not _drawing and _impact < 0.0:
				actor.play("hit")
		elif target.state == Fighter.State.CLOSE_IN:
			actor.play("hit")
	return true


# --- Phases and endings ------------------------------------------------------

func _next_phase(group: Group) -> Dictionary:
	return group.phases[0] if not group.phases.is_empty() else {}


func _check_phases(group: Group, foe: Fighter) -> void:
	while not group.phases.is_empty():
		var phase := group.phases[0]
		var fraction := 1.0 - group.beaten_hp / maxf(1.0, group.total_hp)
		if group.boss and not group.members.is_empty():
			fraction = group.members[0].actor.hp / group.members[0].actor.max_hp
		var mark := float(phase.get("hp_below", 1.0))
		if fraction >= mark and not (mark >= 1.0):
			return
		group.phases.pop_front()
		_enter_phase(group, phase)
		if foe and foe.out:
			return


func _enter_phase(group: Group, phase: Dictionary) -> void:
	if phase.get("attack") != null:
		group.attack = str(phase["attack"])
	var unseen := bool(phase.get("invisible", false))
	for foe in group.members:
		if foe.out:
			continue
		foe.attack = group.attack
		_let_go(foe)
		if foe.state != Fighter.State.CLOSE_IN:
			foe.state = Fighter.State.CLOSE_IN
			foe.actor.play("idle")
		foe.actor.equip(_weapon_for(group.attack, str(phase.get("weapon", foe.actor.weapon if WeaponRack.is_bow(foe.actor.weapon) else group.spec.get("weapon", "")))))
		foe.cooldown = 1.0
		_set_invisible(foe, unseen)
		if foe.boss and _time > 0.0:
			foe.actor.play("roar")
			_fx.sound("warn", foe.position(), 2.0, 0.8)
	if str(phase.get("text", "")) != "":
		line.emit.call_deferred(str(phase.get("who", "")), str(phase["text"]), str(phase.get("ref", _spec.get("ref", ""))))


func _set_invisible(foe: Fighter, unseen: bool) -> void:
	if foe.invisible == unseen:
		return
	foe.invisible = unseen
	foe.ping = 0.2
	foe.actor.set_model_visible(not unseen)
	_fx.puff(foe.actor.chest(), DUST, 1.2, 3.0)


func _check_end() -> void:
	var standing := 0
	var bosses := 0
	var had_boss := false
	var total := 0
	for group in _groups:
		had_boss = had_boss or group.boss
		total += group.count
		standing += group.left
		for foe in group.members:
			if not foe.out:
				standing += 1
				if foe.boss:
					bosses += 1
	match _end:
		"fall", "survive":
			if standing == 0:
				# Neither may be won by killing everyone; more keep coming.
				for group in _groups:
					group.left = group.count
		"flee":
			if (had_boss and bosses == 0) or (not had_boss and standing <= total / 4) or standing == 0:
				for foe in _foes:
					if not foe.out:
						_defeat(foe, "")
						foe.fleeing = true
				for group in _groups:
					group.left = 0
				_win_or_lose("won")
		_:
			if standing == 0:
				_win_or_lose("won")


func _win_or_lose(result: String) -> void:
	if _ending >= 0.0:
		return
	_result = result
	_ending = 1.7
	_drawing = false
	_impact = -1.0
	_let_go(_held_by)
	_controller.release()
	_controller.bot = _bot
	_controller.move_scale = 0.0
	_missiles.clear()
	if result == "won" and not hero.out:
		hero.clear_effects()
		if hero.actor.is_acting("bound") or hero.actor.is_acting("bow_draw"):
			hero.actor.play("idle")
	for foe in _foes:
		if not foe.out:
			foe.clear_effects()
			foe.actor.stop()
			if not foe.actor.is_acting("roar"):
				foe.actor.play("idle")
			_set_invisible(foe, false)
	for ally in _allies:
		if not is_instance_valid(ally.actor):
			continue
		ally.actor.stop()
		if hero.out and _end == "fall":
			ally.actor.play("fall")
		elif ally.out and result == "won":
			ally.actor.play("idle")
		elif not ally.out:
			ally.actor.play("idle")
	_send_status()


func _conclude() -> void:
	over = true
	_running = false
	for foe in _foes:
		if foe.boss and foe.fleeing:
			_cast.erase(foe.id)
			foe.actor.queue_free()
	_send_status()
	_tidy()
	finished.emit(_result)


## Troops, projectiles and cues all live under the fight's own node and go with it.
func _tidy() -> void:
	_running = false
	if is_instance_valid(_controller):
		_controller.release()
	if hero and is_instance_valid(hero.actor):
		hero.actor.equip(_home_weapon)
		if hero.actor.hp <= 0.0 and _end == "fall":
			hero.actor.hp = 1.0
	if is_instance_valid(_stage):
		_stage.queue_free()
	_stage = null
	for list: Array[Fighter] in [_foes, _allies, _spare]:
		for fighter in list:
			fighter.target = null
		list.clear()
	_groups.clear()
	_held_by = null


func _exit_tree() -> void:
	if is_instance_valid(_stage):
		_stage.visible = false
		_tidy()


func _send_status() -> void:
	var bosses: Array = _status.get_or_add("bosses", [])
	var index := 0
	var remaining := 0
	for group in _groups:
		remaining += group.left
		for foe in group.members:
			if foe.out:
				continue
			remaining += 1
			if foe.boss:
				if index >= bosses.size():
					bosses.append({})
				bosses[index]["name"] = foe.actor.display_name
				bosses[index]["hp"] = foe.actor.hp
				bosses[index]["max"] = foe.actor.max_hp
				index += 1
	bosses.resize(index)
	_status["remaining"] = remaining
	_status["weapon"] = _label(weapon)
	var labels: Array = _status.get_or_add("weapons", [])
	labels.resize(weapons.size())
	for i in weapons.size():
		labels[i] = _label(weapons[i])
	_status["seconds_left"] = _seconds
	_status["recharge"] = recharge_left(weapon)
	_status["finisher"] = ""
	for foe in _foes:
		if foe.staggered:
			_status["finisher"] = _label(_finisher)
	status.emit(_status)


func _label(of: String) -> String:
	return "Iron bar" if of == "gada" and _held_bar else of


# --- Enemies -----------------------------------------------------------------

func _update_foe(foe: Fighter, delta: float) -> void:
	var actor := foe.actor
	_tick_burn(foe, delta)
	if foe.out:
		return
	foe.slow = maxf(0.0, foe.slow - delta)
	if foe.invisible:
		_sound_out(foe, delta)
	if foe.staggered:
		actor.drive = Vector3.ZERO
		foe.ping -= delta
		if foe.ping <= 0.0:
			foe.ping = 1.2
			_fx.ring(foe.position(), actor.radius * 2.0 + 0.8, 1.2, FightFx.HOLY, true)
		return
	if foe.bound > 0.0 or foe.stun > 0.0:
		foe.bound -= delta
		foe.stun -= delta
		actor.drive = Vector3.ZERO
		if foe.bound <= 0.0 and foe.stun <= 0.0:
			actor.play("idle")
			foe.state = Fighter.State.CLOSE_IN
		return
	var pace_scale := 0.5 if foe.slow > 0.0 else 1.0
	match foe.state:
		Fighter.State.CLOSE_IN:
			_close_in(foe, delta * pace_scale)
		Fighter.State.WIND_UP:
			_wind_up(foe, delta * pace_scale)
		Fighter.State.DASH:
			_dash(foe, delta)
		Fighter.State.RECOVER:
			actor.drive = Vector3.ZERO
			foe.timer -= delta * pace_scale
			if foe.timer <= 0.0:
				foe.state = Fighter.State.CLOSE_IN
				foe.cooldown = _random.randf_range(0.9, 1.8) if foe.boss else _random.randf_range(2.0, 4.5)


## An unseen enemy still makes a sound: a ringing tone and a widening ring where it stands.
func _sound_out(foe: Fighter, delta: float) -> void:
	foe.shimmer -= delta
	foe.actor.set_model_visible(foe.shimmer > 0.0)
	foe.ping -= delta
	if foe.ping <= 0.0:
		foe.ping = 0.9
		_fx.ring(foe.position(), foe.actor.radius * 2.0 + 1.6, 0.85, FightFx.SOUND)
		_fx.sound("ping", foe.actor.chest(), 6.0, 1.0)


func _pick_target(foe: Fighter) -> void:
	foe.target = hero
	if _allies.is_empty() or (foe.boss and _random.randf() < 0.75):
		return
	var nearest := hero.gap_to(foe) - 3.0
	for ally in _allies:
		if not ally.out and is_instance_valid(ally.actor) and ally.gap_to(foe) < nearest:
			nearest = ally.gap_to(foe)
			foe.target = ally


func _close_in(foe: Fighter, delta: float) -> void:
	var actor := foe.actor
	if foe.target == null or foe.target.out:
		_pick_target(foe)
	var target := foe.target
	var to := foe.flat_to(target.position())
	var gap := to.length() - actor.radius - target.actor.radius
	var toward := to.normalized()
	foe.cooldown -= delta
	var wanted: float = SPACING.get(foe.attack, 1.0)
	if foe.attack == "charge" and not foe.boss:
		wanted = 5.5
	var close_reach := 1.0 + actor.radius * 0.6
	# Whoever is crowded strikes with what is at hand.
	var crowded := wanted > 3.0 and gap < close_reach + 0.4
	var walk := Vector3.ZERO
	if crowded or absf(gap - wanted) < (0.25 if wanted < 3.0 else 1.0 + wanted * 0.12):
		foe.orbit += delta * 0.4
		var side := Vector3.UP.cross(toward) * (1.0 if sin(foe.orbit) > 0.0 else -1.0)
		walk = side * 0.35 if wanted > 3.0 and not crowded else Vector3.ZERO
	elif gap > wanted:
		var around := Vector3.UP.cross(toward) * sin(foe.orbit) * (0.45 if not foe.boss else 0.2)
		walk = (toward + around * clampf((gap - wanted) / 4.0, 0.0, 1.0)).normalized()
	else:
		# Backing off is slow, so that a fighter on foot can still catch an archer.
		walk = -toward * 0.35
	if walk != Vector3.ZERO and foe.cooldown > 0.0 and not foe.boss and gap < 4.0 and wanted < 3.0 and _attackers(target) >= 3:
		walk = Vector3.UP.cross(toward) * 0.3 * signf(sin(foe.orbit) + 0.01)
	if actor.is_acting("roar") or actor.is_acting("hit"):
		walk = Vector3.ZERO
	actor.drive = _steer(foe, walk) * foe.pace()
	actor.facing = toward
	if foe.cooldown > 0.0 or actor.is_acting("roar"):
		return
	if not foe.boss and _attackers(target) >= 3:
		foe.cooldown = 0.4
		return
	if crowded:
		_begin(foe, "melee")
	elif wanted <= 3.0:
		if gap < close_reach + (3.5 if foe.attack == "grab" else 0.2):
			_begin(foe, foe.attack)
	elif gap < 26.0:
		_begin(foe, foe.attack)


## `walk` turned aside as far as it takes to go round a hut or a pillar in the way.
func _steer(who: Fighter, walk: Vector3) -> Vector3:
	if walk == Vector3.ZERO or _clear(who, walk):
		return walk
	for side: float in [who.detour, -who.detour]:
		for turn: float in [0.5, 1.0, 1.5, 2.0]:
			var way := walk.rotated(Vector3.UP, turn * side)
			if _clear(who, way):
				who.detour = side
				return way
	return walk


func _clear(who: Fighter, way: Vector3) -> bool:
	var from := who.position() + Vector3.UP * 0.6
	return not _wall(from, from + way.normalized() * (who.actor.radius + 1.3))


func _wall(from: Vector3, to: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
	return not get_viewport().world_3d.direct_space_state.intersect_ray(ray).is_empty()


func _attackers(target: Fighter) -> int:
	var count := 0
	for foe in _foes:
		if not foe.out and foe.target == target and foe.state in [Fighter.State.WIND_UP, Fighter.State.DASH]:
			count += 1
	return count


func _begin(foe: Fighter, move: String) -> void:
	var actor := foe.actor
	foe.move = move
	foe.state = Fighter.State.WIND_UP
	foe.timer = WIND_UP.get(move, 0.8)
	foe.struck = false
	foe.volley = 0
	foe.direction = foe.flat_to(foe.target.position()).normalized()
	actor.drive = Vector3.ZERO
	actor.facing = foe.direction
	match move:
		"melee":
			foe.reach = 1.0 + actor.radius * 0.9
			foe.aim = foe.position() + foe.direction * (actor.radius + foe.reach * 0.75)
			_fx.circle(foe.aim, foe.reach, foe.timer)
			if foe.boss:
				_fx.sound("warn", foe.position(), -4.0, 1.2)
		"charge":
			var length := minf(foe.flat_to(foe.target.position()).length() + 4.0, 18.0)
			foe.reach = length
			_fx.strip(foe.position(), foe.direction, length, actor.radius + 0.55, foe.timer)
			actor.play("roar")
			_fx.sound("warn", foe.position(), 1.0)
		"grab":
			foe.reach = minf(6.0, foe.gap_to(foe.target) + 2.0)
			_fx.strip(foe.position(), foe.direction, foe.reach + actor.radius, actor.radius * 0.8 + 0.6, foe.timer)
			actor.play("roar")
			_fx.sound("warn", foe.position(), 1.0, 0.8)
		"ranged", "fire_arrows", "serpent_arrows":
			if WeaponRack.is_bow(actor.weapon):
				actor.strike("bow_draw", 0.45 / (foe.timer * 0.8))
				actor.nock({"fire_arrows": "agneya", "serpent_arrows": "naga"}.get(move, "arrow"))
			if move != "ranged":
				_fx.sound("warn", foe.position(), 0.0, 1.3)
		"stone_rain", "dust":
			actor.play("roar")
			_fx.sound("wind" if move == "dust" else "warn", foe.position(), 2.0)
			if foe.invisible:
				_fx.sound("ping", actor.chest(), 6.0, 0.8)
		"tree_throw":
			pass


func _wind_up(foe: Fighter, delta: float) -> void:
	var actor := foe.actor
	foe.timer -= delta
	actor.drive = Vector3.ZERO
	match foe.move:
		"melee":
			# The swing is timed so that it lands as the ground mark fills.
			if not foe.struck:
				var anim := "punch"
				if actor.weapon == "gada":
					anim = "mace_swing"
				elif actor.weapon in ["sword", "spear"]:
					anim = "slash"
				var lead: float = PoseLibrary.IMPACT[anim]
				if foe.timer <= lead:
					foe.struck = true
					actor.play(anim)
					_fx.sound("whoosh", actor.chest(), -4.0, 0.8)
			if foe.timer <= 0.0:
				_strike_area(foe, foe.aim, foe.reach, foe.damage, foe.direction * 6.0)
				_recover(foe, 0.55)
		"charge", "grab":
			if foe.timer <= 0.0:
				foe.state = Fighter.State.DASH
				foe.struck = false
				foe.timer = foe.reach / _dash_speed(foe)
				_fx.puff(foe.position() + Vector3.UP * 0.2, DUST, 0.7, 3.0)
				if foe.move == "charge":
					actor.play("run")
		"ranged", "fire_arrows", "serpent_arrows":
			var to := foe.flat_to(foe.target.position())
			if foe.timer > 0.2:
				actor.facing = to.normalized()
				actor.set_aim_pitch(atan2(foe.target.actor.chest().y - actor.chest().y, maxf(1.0, to.length())))
			elif not foe.struck:
				foe.struck = true
				foe.aim = _led(foe)
				if foe.move == "ranged":
					_fx.strip(foe.position(), to.normalized(), minf(to.length(), 22.0), 0.12, 0.2)
			if not WeaponRack.is_bow(actor.weapon) and foe.volley == 0 and foe.timer < PoseLibrary.IMPACT["throw"]:
				foe.volley = 1
				actor.play("throw")
			if foe.timer <= 0.0:
				_shoot(foe)
		"stone_rain":
			if foe.timer <= 0.0:
				_rain(foe)
				_recover(foe, 0.8)
		"dust":
			if foe.timer <= 0.0:
				_fx.add_dust(foe.target.position(), 6.0, 6.0)
				_fx.sound("wind", foe.target.position(), 4.0, 0.8)
				# She comes out of her own dust.
				foe.move = "charge"
				foe.timer = 0.95
				_begin(foe, "charge")
		"tree_throw":
			if foe.volley == 0:
				foe.volley = 1
				actor.strike("throw", PoseLibrary.IMPACT["throw"] / foe.timer)
			if foe.timer <= 0.0:
				_hurl_tree(foe)
				_recover(foe, 0.9)


func _recover(foe: Fighter, seconds: float) -> void:
	foe.state = Fighter.State.RECOVER
	foe.timer = seconds
	foe.actor.set_aim_pitch(0.0)
	_pick_target(foe)


func _strike_area(foe: Fighter, at: Vector3, radius: float, amount: float, push: Vector3) -> void:
	if _in_circle(hero, at, radius) and _hurt(hero, amount, foe, push):
		_fx.sound("thud", hero.position())
		_fx.puff(hero.actor.chest(), DUST, 0.35, 2.5)
	for ally in _allies:
		if is_instance_valid(ally.actor) and _in_circle(ally, at, radius):
			_hurt(ally, amount, foe, push * 0.6)


func _in_circle(fighter: Fighter, at: Vector3, radius: float) -> bool:
	return fighter.flat_to(at).length() < radius + fighter.actor.radius * 0.5


func _dash_speed(foe: Fighter) -> float:
	return maxf(11.0, foe.pace() * 3.0)


func _dash(foe: Fighter, delta: float) -> void:
	var actor := foe.actor
	foe.timer -= delta
	actor.drive = foe.direction * _dash_speed(foe)
	actor.facing = foe.direction
	if not foe.struck:
		if foe.gap_to(hero) < 0.45 and not hero.out and (hero.actor.invulnerable <= 0.0 or (_fated() and _time > 70.0)):
			foe.struck = true
			if foe.move == "grab":
				_take_hold(foe)
				return
			if _hurt(hero, foe.damage * 1.3, foe, foe.direction * 12.0):
				_fx.sound("thud", hero.position(), 3.0, 0.8)
				_fx.puff(hero.actor.chest(), DUST, 0.6, 3.5)
		else:
			for ally in _allies:
				if not ally.out and is_instance_valid(ally.actor) and foe.gap_to(ally) < 0.4:
					foe.struck = true
					_hurt(ally, foe.damage, foe, foe.direction * 8.0)
					break
	if foe.timer <= 0.0 or foe.position().length() > ARENA - actor.radius:
		actor.drive = Vector3.ZERO
		actor.play("idle")
		_recover(foe, 1.2)


# --- Being held ---

func _take_hold(foe: Fighter) -> void:
	foe.state = Fighter.State.HOLD
	foe.actor.stop()
	foe.actor.play("roar")
	_held_by = foe
	_hold_left = 1.8
	_hold_tick = 0.4
	_struggle = 0.0
	_drawing = false
	_impact = -1.0
	_controller.move_scale = 0.0
	hero.actor.stop()
	hero.actor.play("bound")


func _update_hold(delta: float) -> void:
	var foe := _held_by
	var actor := hero.actor
	_controller.move_scale = 0.0
	_hold_left -= delta
	_hold_tick -= delta
	if not _bot and Input.is_action_just_pressed("dodge"):
		_struggle += 1.0
	actor.facing = -foe.direction
	var place := foe.position() + foe.direction * (foe.actor.radius + actor.radius + 0.1)
	actor.global_position = actor.global_position.lerp(Vector3(place.x, actor.global_position.y, place.z), 1.0 - exp(-12.0 * delta))
	if _hold_tick <= 0.0:
		_hold_tick = 0.6
		_hurt(hero, foe.damage * 0.45, foe, Vector3.ZERO)
		if _held_by == null:
			return
	if _struggle >= 5.0 or _hold_left <= 0.0:
		var broke := _struggle >= 5.0
		var push := foe.direction * (4.0 if broke else 11.0)
		_let_go(foe)
		actor.shove += push
		actor.invulnerable = 0.6
		if broke:
			# Breaking free leaves the giant open.
			foe.actor.play("hit")
			_recover(foe, 1.8)
		else:
			_hurt(hero, foe.damage * 0.4, foe, Vector3.ZERO)


func _let_go(foe: Fighter) -> void:
	if foe == null or _held_by != foe:
		return
	_held_by = null
	if not hero.out:
		hero.actor.play("idle")
	if not foe.out:
		_recover(foe, 1.0)


# --- Missiles from the enemy ---

func _shoot(foe: Fighter) -> void:
	var actor := foe.actor
	var bow := WeaponRack.is_bow(actor.weapon)
	var from := actor.muzzle()
	match foe.move:
		"ranged":
			var model := "arrow" if bow else ("spear" if actor.weapon == "spear" else "rock")
			var speed := 24.0 if bow else 17.0
			var missile := _missiles.launch(model, model, from, (foe.aim - from).normalized() * speed)
			missile.damage = foe.damage
			_own(missile, foe)
			if model == "rock":
				missile.node.scale = Vector3.ONE * 0.5
				missile.spin = Vector3(5, 3, 0)
				missile.radius = 0.3
			if _fated():
				missile.homing = foe.target
				missile.turn = 1.2
		"serpent_arrows":
			for i in (3 if foe.boss else 1):
				var turn := (i - 1) * 0.5 if foe.boss else 0.0
				var out := (foe.aim - from).normalized().rotated(Vector3.UP, turn) + Vector3.UP * 0.12
				var missile := _missiles.launch("naga", "serpent", from, out.normalized() * 11.0)
				missile.damage = foe.damage * 0.6
				missile.homing = foe.target
				missile.turn = 4.0 if _fated() else 1.5
				missile.radius = 0.25
				missile.fragile = true
				_own(missile, foe)
		"fire_arrows":
			var count := 5 if foe.boss else 2
			for i in count:
				var at := foe.target.position()
				if i > 0:
					at += Vector3(_random.randf_range(-4.5, 4.5), 0, _random.randf_range(-4.5, 4.5))
				_lob(foe, "agneya", from, at.limit_length(ARENA), 1.0 + i * 0.12, 1.5, foe.damage * 0.8)
	if bow:
		actor.play("bow_shoot")
		_fx.sound("twang", from, -2.0, 0.85)
	else:
		_fx.sound("whoosh", from)
	foe.volley += 1
	# Bosses with a bow loose three in a row.
	if foe.move == "ranged" and foe.boss and bow and foe.volley < 3:
		foe.timer = 0.55
		foe.struck = false
		actor.strike("bow_draw", 1.2)
		actor.nock("arrow")
		return
	_recover(foe, 0.5)


## Where to shoot so as to meet a moving target. Troops often shoot behind; captains seldom do.
func _led(foe: Fighter) -> Vector3:
	var target := foe.target.actor
	var speed := 24.0 if WeaponRack.is_bow(foe.actor.weapon) else 17.0
	var flight := 0.2 + foe.flat_to(target.global_position).length() / speed
	var lead := 1.0 if _fated() else (_random.randf_range(0.45, 1.05) if foe.boss else _random.randf_range(0.0, 0.8))
	return target.chest() + Vector3(target.velocity.x, 0, target.velocity.z) * flight * lead


## In a fight the text loses, skill delays the end but cannot prevent it.
func _fated() -> bool:
	return _end == "fall" and _time > 35.0


func _own(missile: Missiles.Missile, foe: Fighter) -> void:
	missile.team = 1
	missile.owner = foe


## A high throw that comes down on a marked place.
func _lob(foe: Fighter, model: String, from: Vector3, at: Vector3, flight: float, radius: float, amount: float) -> Missiles.Missile:
	const FALL := 16.0
	var ground := Vector3(at.x, 0, at.z)
	var velocity := (ground - from) / flight
	velocity.y = (0.0 - from.y) / flight + 0.5 * FALL * flight
	var missile := _missiles.launch(model, model, from, velocity)
	missile.gravity = FALL
	missile.falling = true
	missile.damage = amount
	missile.radius = 0.4
	missile.fragile = true
	missile.turn = radius
	_own(missile, foe)
	_fx.circle(ground, radius, flight)
	return missile


func _rain(foe: Fighter) -> void:
	var count := 6 if foe.boss else 2
	for i in count:
		var at := foe.target.position()
		if i > 0:
			at += Vector3(_random.randf_range(-5.5, 5.5), 0, _random.randf_range(-5.5, 5.5))
		at = at.limit_length(ARENA)
		var flight := 1.5 + i * 0.16
		var missile := _missiles.launch("rock", "rock", at + Vector3(0, 13.0, 0), Vector3(0, -13.0 / flight, 0))
		missile.falling = true
		missile.fragile = true
		missile.radius = 0.6
		missile.turn = 1.7
		missile.spin = Vector3(2, 1, 3)
		missile.damage = foe.damage
		_own(missile, foe)
		_fx.circle(at, 1.7, flight)


func _hurl_tree(foe: Fighter) -> void:
	var from := foe.actor.chest() + Vector3.UP * foe.actor.height * 0.5
	var at := (foe.target.position() + foe.target.actor.velocity * 0.4).limit_length(ARENA)
	var missile := _lob(foe, "tree", from, at, 1.15, 2.5, foe.damage * 1.2)
	missile.spin = Vector3(5, 1, 0)
	missile.radius = 1.0
	_fx.sound("whoosh", from, 3.0, 0.6)


func _on_missile_hit(missile: Missiles.Missile, fighter: Fighter) -> void:
	var at := missile.node.global_position
	if missile.team == 1:
		var push := missile.velocity.normalized() * 4.0
		push.y = 0.0
		if missile.weapon == "serpent":
			if fighter.actor.invulnerable <= 0.0:
				_bind(fighter, 1.1)
				_hurt(fighter, missile.damage, missile.owner, Vector3.ZERO)
		else:
			_hurt(fighter, missile.damage, missile.owner, push)
		_fx.puff(at, DUST, 0.3, 2.0)
		_fx.sound("thud", at, -4.0, 1.3)
		return
	_fx.puff(at, COLORS.get(missile.weapon, DUST), 0.35, 2.5)
	_fx.sound("thud", at, -3.0, 1.2)
	if not missile.from_player:
		harm(fighter, missile.damage * (0.6 if fighter.boss else 1.0), missile.owner, "ally")
		return
	if missile.weapon in ["bow", "aindra"]:
		_shove(fighter, Vector3(missile.velocity.x, 0, missile.velocity.z).normalized() * 2.5)
		harm(fighter, missile.damage * (1.25 if missile.weapon == "aindra" else 1.0), hero, missile.weapon)
	else:
		_work_astra(missile, at, fighter)


func _on_missile_landed(missile: Missiles.Missile, at: Vector3) -> void:
	if missile.team == 1:
		if not missile.falling:
			return
		_strike_area(missile.owner, at, missile.turn, missile.damage, Vector3.UP * 0.01)
		_fx.puff(at + Vector3.UP * 0.2, DUST, 0.8, 4.0)
		if missile.model == "agneya":
			_fx.add_fire(at, 1.3, 3.5)
			_fx.sound("burst", at, -4.0, 1.4)
		else:
			_fx.sound("thud", at, 0.0, 0.7)
	elif missile.from_player and not missile.weapon in ["bow", "aindra"]:
		_work_astra(missile, at, null)


func _on_shot_down(missile: Missiles.Missile, _by: Missiles.Missile) -> void:
	var at := missile.node.global_position
	_fx.puff(at, DUST, 0.7, 4.0)
	_fx.sound("crack", at, 2.0)


func _bind(fighter: Fighter, seconds: float) -> void:
	if fighter.out or fighter.staggered:
		return
	if fighter == hero and _held_by:
		return
	fighter.bound = maxf(fighter.bound, seconds)
	fighter.actor.drive = Vector3.ZERO
	fighter.actor.play("bound")
	_fx.ring(fighter.position(), fighter.actor.radius + 0.7, seconds, COLORS["naga"], true)
	if fighter == hero:
		_drawing = false
		_impact = -1.0


# --- Astras ------------------------------------------------------------------

func _work_astra(missile: Missiles.Missile, at: Vector3, struck: Fighter) -> void:
	var kind := missile.weapon
	var power := missile.damage / 28.0
	_fx.puff(at, COLORS[kind], 1.0, 5.0)
	_fx.sound({"vayavya": "wind", "varuna": "whoosh", "naga": "whoosh"}.get(kind, "burst"), at, 2.0)
	match kind:
		"agneya":
			_fx.add_fire(at, 1.6, 3.0)
			for foe in _near(at, 3.0):
				foe.burn = 5.0
				harm(foe, (30.0 if foe == struck else 16.0) * power, hero, kind)
		"varuna":
			_fx.clear_zones(at, 8.0, true)
			_fx.ring(at, 5.0, 0.8, COLORS[kind])
			hero.burn = 0.0
			for foe in _near(at, 5.0):
				foe.slow = 6.0
				harm(foe, (24.0 if foe == struck else 10.0) * power, hero, kind)
		"vayavya":
			_fx.clear_zones(at, 12.0, false)
			_missiles.scatter(at, 9.0)
			_fx.ring(at, 7.0, 0.6, COLORS[kind])
			var along := Vector3(missile.velocity.x, 0, missile.velocity.z).normalized()
			for foe in _near(at, 7.0):
				_shove(foe, (along * 1.5 + (foe.position() - at).slide(Vector3.UP).normalized()).normalized() * 26.0)
				if not foe.boss:
					foe.stun = 1.0
					foe.actor.play("hit")
				harm(foe, 16.0 * power, hero, kind)
		"naga":
			var bound := 0
			if struck:
				bound = 1
				_bind(struck, 2.2 if struck.boss else 4.5)
				harm(struck, 14.0 * power, hero, kind)
			for foe in _near(at, 5.0):
				if foe != struck and bound < 3:
					bound += 1
					_bind(foe, 2.0 if foe.boss else 4.0)
		"brahma":
			_fx.ring(at, 5.0, 0.9, COLORS[kind])
			_fx.puff(at, Color(1, 0.97, 0.85), 2.2, 7.0)
			for foe in _near(at, 4.0):
				harm(foe, (maxf(120.0, foe.actor.max_hp * 0.25) if foe == struck else 60.0) * power, hero, kind)
		"manava":
			if struck:
				var push := Vector3(missile.velocity.x, 0, missile.velocity.z).normalized()
				harm(struck, 34.0 * power, hero, kind)
				if not struck.out and not struck.staggered:
					_let_go(struck)
					struck.state = Fighter.State.CLOSE_IN
					struck.stun = 1.6 if struck.boss else 3.0
					struck.actor.play("hit")
					struck.actor.shove = push * (24.0 if struck.boss else 45.0)


var _nearby: Array[Fighter] = []

func _near(at: Vector3, radius: float) -> Array[Fighter]:
	_nearby.clear()
	for foe in _foes:
		if not foe.out and foe.flat_to(at).length() < radius + foe.actor.radius:
			_nearby.append(foe)
	return _nearby


# --- Allies ------------------------------------------------------------------

func _update_ally(ally: Fighter, delta: float) -> void:
	var actor := ally.actor
	if ally.out:
		# Worn out, not lost: they rest on one knee and rise again.
		ally.gone_time += delta
		if ally.gone_time > 8.0:
			ally.out = false
			actor.hp = actor.max_hp * 0.6
			actor.play("idle")
		return
	if ally.bound > 0.0:
		ally.bound -= delta
		actor.drive = Vector3.ZERO
		if ally.bound <= 0.0:
			actor.play("idle")
		return
	if ally.target == null or ally.target.out or ally.target.staggered:
		ally.target = null
		var nearest := INF
		for foe in _foes:
			if not foe.out and not foe.staggered and ally.gap_to(foe) < nearest:
				nearest = ally.gap_to(foe)
				ally.target = foe
	ally.cooldown -= delta
	if ally.target == null:
		actor.drive = Vector3.ZERO
		return
	var target := ally.target
	var to := ally.flat_to(target.position())
	var gap := to.length() - actor.radius - target.actor.radius
	var toward := to.normalized()
	actor.facing = toward
	var shoots := ally.attack == "ranged"
	if ally.state == Fighter.State.WIND_UP:
		actor.drive = Vector3.ZERO
		ally.timer -= delta
		if ally.timer > 0.0:
			return
		ally.state = Fighter.State.CLOSE_IN
		ally.cooldown = _random.randf_range(1.4, 2.4)
		if shoots:
			var from := actor.muzzle()
			var missile := _missiles.launch("arrow", "bow", from, (target.actor.chest() - from).normalized() * 38.0)
			missile.owner = ally
			missile.team = 0
			missile.damage = ally.damage
			actor.play("bow_shoot")
			_fx.sound("twang", from, -8.0, 1.1)
		elif gap < 1.8:
			_shove(target, toward * 2.0)
			_fx.sound("thud", target.actor.chest(), -8.0)
			harm(target, ally.damage * (0.6 if target.boss else 1.0), ally, "ally")
		return
	var wanted := 9.0 if shoots else 0.6
	if gap > wanted + (3.0 if shoots else 0.3):
		actor.drive = _steer(ally, toward) * ally.speed
	elif shoots and gap < 4.0:
		actor.drive = -toward * ally.speed * 0.6
	else:
		actor.drive = Vector3.ZERO
		if ally.cooldown <= 0.0:
			ally.state = Fighter.State.WIND_UP
			if shoots:
				actor.play("bow_draw")
				actor.nock("arrow")
				ally.timer = 0.6
			else:
				ally.timer = actor.strike({"gada": "mace_swing", "sword": "slash"}.get(actor.weapon, "punch"), 1.0)


# --- Automatic player --------------------------------------------------------

func _drive_bot(delta: float) -> void:
	_controller.bot_move = Vector3.ZERO
	if hero.out:
		return
	if _held_by:
		_bot_think -= delta
		if _bot_think <= 0.0:
			_bot_think = 0.14
			press_attack()
		return
	var target: Fighter = null
	var best := INF
	for foe in _foes:
		if foe.out:
			continue
		var score := hero.gap_to(foe) - (100.0 if foe.staggered else 0.0)
		if score < best:
			best = score
			target = foe
	if target == null:
		if _drawing:
			release_attack()
		return
	_bot_think -= delta
	var gap := hero.gap_to(target)
	var toward := hero.flat_to(target.position()).normalized()
	var here := hero.position()
	var shoots := weapon in BOWS
	if shoots:
		_controller.bot_aim = target.actor.chest()
		var move := Vector3.ZERO
		if gap < 7.0 and not target.staggered:
			move = -toward
		elif gap > 13.0:
			move = toward
		move += Vector3.UP.cross(toward) * 0.6 * _bot_strafe
		if _wall(hero.actor.chest(), target.actor.chest()):
			move = _steer(hero, toward)
		if here.length() > 28.0:
			move = -here.normalized()
			_bot_strafe = -_bot_strafe if _bot_think <= 0.0 else _bot_strafe
		_controller.bot_move = move.limit_length(1.0)
	elif gap > 0.9:
		_controller.bot_move = _steer(hero, toward)
	# In a fight the text loses, the bot stops saving itself after a while.
	if _end != "fall" or _time < 20.0:
		var way := _fx.way_out(here, 0.45)
		for missile in _missiles.active:
			if way == Vector3.ZERO and missile.team == 1 and not missile.falling and missile.stuck <= 0.0:
				var to := missile.node.global_position - hero.actor.chest()
				if to.length() < 5.0 and to.normalized().dot(missile.velocity.normalized()) < -0.9:
					way = Vector3.UP.cross(missile.velocity).normalized() * _bot_strafe
		if way != Vector3.ZERO:
			_controller.bot_move = way
			if hero.bound <= 0.0 and _controller.dodge(way):
				_bot_strafe = -_bot_strafe
	if hero.bound > 0.0 or _controller.dodging > 0.0:
		return
	if _drawing:
		if _draw_time > 0.62:
			release_attack()
		return
	if _bot_think > 0.0 or _busy > 0.0:
		return
	_bot_think = 0.1
	if weapons.size() > 1 and not target.staggered and recharge_left(weapon) > 0.0:
		next_weapon()
		return
	if shoots:
		if recharge_left(weapon) <= 0.0 and gap < 30.0:
			press_attack()
			# A change of weapon now and then exercises them all.
			_attack_held = false
	elif gap < 2.6:
		press_attack()
		_attack_held = false
		if weapons.size() > 1 and not target.staggered and _random.randf() < 0.12:
			_queue_switch.call_deferred()


func _queue_switch() -> void:
	if _running and _impact < 0.0:
		next_weapon()
