class_name Face
extends Node
## Moves the face that tools/add_faces.py gave the models: moods, blinking, glances and the mouth in speech.

## What each mood does to the blend shapes.
const MOODS := {
	"calm": {"smile": 0.08},
	"joy": {"smile": 0.85, "squint": 0.35, "brow_up": 0.35},
	"love": {"smile": 0.45, "squint": 0.2, "brow_sad": 0.3},
	"sorrow": {"brow_sad": 0.95, "frown": 0.75, "blink": 0.2, "look_up": -0.5},
	"weep": {"brow_sad": 1.0, "frown": 0.95, "blink": 0.36, "squint": 0.25, "tears": 1.0, "look_up": -0.4},
	"anger": {"brow_down": 1.0, "snarl": 0.5, "squint": 0.35, "frown": 0.45},
	"scorn": {"brow_down": 0.55, "blink": 0.18, "frown": 0.5, "snarl": 0.2},
	"fear": {"brow_sad": 0.9, "brow_up": 0.7, "wide": 1.0, "frown": 0.4, "open": 0.12},
	"surprise": {"brow_up": 1.0, "wide": 1.0, "open": 0.3},
	"resolve": {"brow_down": 0.45, "squint": 0.2, "frown": 0.18},
	"pain": {"brow_sad": 0.9, "squint": 0.8, "blink": 0.4, "snarl": 0.5, "frown": 0.4},
	"closed": {"blink": 1.0},
}
## Words in the acting directions of data/delivery, tried in this order.
const CUES := {
	"weep": ["weep", "sob", "crying", "cries", "through tears", "in tears"],
	"pain": ["pain", "weak", "feeble", "dying", "gasp", "groan", "faint", "wounded", "agony"],
	"anger": ["ang", "furious", "fury", "rage", "raging", "wrath", "fierce", "hiss", "indignant", "outrage", "burning", "shout", "savage", "bitter", "harsh", "stung"],
	"scorn": ["scorn", "mock", "taunt", "cold", "icy", "sneer", "contempt", "sly", "conspirator", "boast", "arrogant", "haughty", "cruel", "disdain", "sulk", "merciless", "gloat", "insinuat", "menac", "threat"],
	"fear": ["fear", "fright", "terrif", "terror", "alarm", "panic", "desperate", "anxious", "horrif", "afraid", "dread", "worried", "nervous", "trembl"],
	"sorrow": ["sorrow", "grie", "sad", "broken", "breaking", "mourn", "despair", "desolat", "anguish", "tearful", "near tears", "regret", "choked", "lament", "asham", "remorse", "pleading", "begging", "wistful", "heavy", "shaken", "shaking", "wretched", "hurt", "stricken", "troubled"],
	"surprise": ["awe", "aston", "wonder", "amaz", "disbelief", "shock", "startl", "puzzled", "marvel", "incredul"],
	"joy": ["joy", "happy", "happi", "delight", "laugh", "smil", "glad", "cheer", "exult", "triumph", "eager", "elated", "playful", "excited", "spirited", "relie", "proud"],
	"love": ["tender", "loving", "love", "gentl", "warm", "affection", "fond", "compassion", "sooth", "comfort", "kind", "shy", "grateful", "blessing", "moved", "soft", "devot"],
	"resolve": ["resol", "firm", "command", "solemn", "determin", "steady", "grave", "stern", "urgent", "earnest", "brave", "certain", "insist", "deliberate", "bold", "warning", "serious", "defiant", "vow", "intense"],
	"calm": ["calm", "quiet", "humbl", "respect", "seren", "peace", "wise", "measured", "matter"],
}
const EASE := 7.0

## Where the eyes turn: x to the character's left, y up; -1 to 1.
var glance := Vector2.ZERO
var mood := "calm"
var speaking := false

var _mesh: MeshInstance3D
var _slots := {}
var _now := {}
var _blink := 0.0
var _next_blink := 0.0
var _tears := 0.0
var _clock := 0.0
var _open := 0.0
var _bus := -1
var _hurt := 0.0


## Null for creatures, whose faces are not built this way.
static func of(skeleton: Skeleton3D) -> Face:
	var mesh := skeleton.get_node_or_null("Face") as MeshInstance3D
	if mesh == null:
		return null
	var face := Face.new()
	face.name = "Features"
	face._mesh = mesh
	# Simpler versions of the mesh lose the lids and the inside of the mouth, which are folded flat at rest.
	mesh.lod_bias = 128.0
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.get_blend_shape_count():
		var shape := String(mesh.mesh.get_blend_shape_name(i))
		face._slots[shape] = i
		face._now[shape] = 0.0
	face._next_blink = randf_range(0.5, 4.0)
	face._clock = randf() * 50.0
	return face


## The mood that an acting direction such as "weeping, pleading" asks for, or "" if it names none.
static func mood_for(tag: String) -> String:
	var words := tag.to_lower()
	for one: String in CUES:
		for cue: String in CUES[one]:
			var at := words.find(cue)
			if at >= 0 and (at == 0 or not words[at - 1] in "abcdefghijklmnopqrstuvwxyz"):
				return one
	return ""


func show_mood(to: String, at_once := false) -> void:
	mood = to if MOODS.has(to) else "calm"
	if at_once:
		_settle(1.0)


## A blow shows on the face for a moment.
func wince() -> void:
	_hurt = 0.5


func _process(delta: float) -> void:
	_hurt -= delta
	_clock += delta
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(1.8, 5.5)
		_blink = 1.0
	_blink = maxf(0.0, _blink - delta / 0.2)
	_settle(1.0 - exp(-EASE * delta))


func _settle(k: float) -> void:
	var wanted: Dictionary = MOODS["pain" if _hurt > 0.0 and mood != "closed" else mood]
	var talk := _voice() if speaking else 0.0
	_open = lerpf(_open, talk, minf(1.0, k * 3.5))
	for shape: String in _slots:
		var to: float = wanted.get(shape, 0.0)
		var rate := k
		match shape:
			"tears":
				# They well up slowly and dry slowly.
				rate = k * 0.35
			"look_side":
				to += glance.x + sin(_clock * 0.7) * sin(_clock * 0.31) * 0.12
			"look_up":
				to = clampf(to + glance.y, -1.0, 1.0)
			"open":
				to = maxf(to * (0.4 if speaking else 1.0), _open)
				rate = 1.0 if speaking else k
			"round":
				to += _open * maxf(0.0, sin(_clock * 6.1) * sin(_clock * 2.3)) * 0.8
			"smile", "snarl", "frown":
				if speaking:
					to *= 0.7
		_now[shape] = lerpf(_now[shape], to, rate)
		var value: float = _now[shape]
		if shape == "blink" and _blink > 0.0:
			value = maxf(value, 1.0 - absf(_blink * 2.0 - 1.0))
		_mesh.set_blend_shape_value(_slots[shape], value)


## How far the mouth opens now: from the loudness of the voice, or a murmur when a line has no recording.
func _voice() -> float:
	if _bus < 0:
		_bus = AudioServer.get_bus_index(Voice.BUS)
	if _bus >= 0 and Voice.sounding:
		var loud := db_to_linear(maxf(AudioServer.get_bus_peak_volume_left_db(_bus, 0), AudioServer.get_bus_peak_volume_right_db(_bus, 0)))
		return clampf(pow(loud * 2.4, 0.8), 0.0, 1.0)
	return clampf(0.35 + 0.4 * sin(_clock * 13.0) * sin(_clock * 5.3) + 0.15 * sin(_clock * 21.0), 0.0, 1.0)
