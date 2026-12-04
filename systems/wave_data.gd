## One wave of monsters marching down the arena.
class_name WaveData
extends Resource

@export var display_name: String = "Wave"
@export var monster_count: int = 8
## Seconds between spawns.
@export var spawn_interval: float = 1.2
@export var monster_hp: int = 6
## Damage dealt to the player when a monster reaches the defence line.
@export var monster_attack: int = 3
## Pixels per second downward.
@export var monster_speed: float = 22.0
@export var monster_radius: float = 13.0
## Side-to-side flutter, in pixels.
@export var wobble: float = 10.0
## How the wave's monsters look (null = placeholder drawing).
@export var monster: MonsterData
## A boss wave spawns one big monster after the normal ones.
@export var boss: bool = false
@export var boss_hp: int = 120
@export var boss_attack: int = 15
@export var boss_speed: float = 9.0
@export var boss_radius: float = 30.0
## How the boss looks (null = placeholder drawing).
@export var boss_monster: MonsterData
## More monster kinds in the same wave (with their own stats); lead groups walk in first.
@export var mix: Array[WaveGroup] = []


## The wave's monster groups: the main monster (if monster_count > 0), then the mix.
func groups() -> Array[WaveGroup]:
	var out: Array[WaveGroup] = []
	if monster_count > 0:
		var g := WaveGroup.new()
		g.monster = monster
		g.count = monster_count
		g.hp = monster_hp
		g.attack = monster_attack
		g.speed = monster_speed
		g.radius = monster_radius
		g.wobble = wobble
		out.append(g)
	out.append_array(mix)
	return out


## Every monster in spawn order: lead groups in list order, then the rest shuffled.
func spawn_order(rng: RandomNumberGenerator) -> Array[WaveGroup]:
	var lead: Array[WaveGroup] = []
	var rest: Array[WaveGroup] = []
	var all := groups()
	for g in all:
		for i in g.count:
			(lead if g.lead else rest).append(g)
	# One kind needs no shuffle (keeps World 1's random draws as they were).
	for i in range(rest.size() - 1, 0, -1) if all.size() > 1 else []:
		var j := rng.randi_range(0, i)
		var t := rest[i]
		rest[i] = rest[j]
		rest[j] = t
	return lead + rest
