class_name Fighter
extends RefCounted
## One side's combatant during a fight: the actor plus what the fight needs to know about it.

enum State { CLOSE_IN, WIND_UP, DASH, HOLD, RECOVER }

var actor: Actor
var id := ""
## 0 fights for the player, 1 against.
var team := 1
## Named single enemies: shown with a bar, kept after the fight, never felled by an ally.
var boss := false
var group := -1
var speed := 4.0
var damage := 8.0
var attack := "melee"

var state := State.CLOSE_IN
var timer := 0.0
var cooldown := 1.0
## What the current wind-up will do; may differ from `attack` when a foe is too close to shoot.
var move := ""
var struck := false
var volley := 0
var aim := Vector3.ZERO
var direction := Vector3.ZERO
var reach := 0.0
var orbit := 0.0
var target: Fighter
## Which way round an obstacle this one goes, 1 or -1.
var detour := 1.0

var invisible := false
var ping := 0.0
var shimmer := 0.0
var burn := 0.0
var burn_tick := 0.0
var slow := 0.0
var bound := 0.0
var stun := 0.0

## Beaten in whatever way the fight calls for.
var out := false
## On one knee, waiting for the blow that the text names.
var staggered := false
var gone_time := 0.0
var fleeing := false
## Fraction of hp at which a boss stops being hurt by ordinary means.
var low := 0.0


func position() -> Vector3:
	return actor.global_position


func flat_to(other: Vector3) -> Vector3:
	var to := other - actor.global_position
	to.y = 0.0
	return to


## Ground distance between two bodies' surfaces.
func gap_to(other: Fighter) -> float:
	return flat_to(other.actor.global_position).length() - actor.radius - other.actor.radius


func helpless() -> bool:
	return bound > 0.0 or stun > 0.0 or staggered


func pace() -> float:
	return speed * (0.4 if slow > 0.0 else 1.0)


func clear_effects() -> void:
	burn = 0.0
	slow = 0.0
	bound = 0.0
	stun = 0.0
	shimmer = 0.0
