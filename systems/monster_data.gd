## A Gloom monster's look: stills and animated poses (idle loop, hit flinch), shared with
## creatures through CreatureArt. Stats stay in WaveData, so one look can appear in many waves.
class_name MonsterData
extends CreatureArt

@export var id: StringName
@export var display_name: String = "Gloomlet"
@export_multiline var description: String = ""
## One-line hint on the defeat screen when this monster ended the run (a play tip, never a shop tip).
@export var tip: String = ""
## Played where the monster stood when it is cleared (null = no effect).
@export var death_fx: FxData
## Greybox body colour while there is no sprite.
@export var placeholder_color: Color = Color(0.36, 0.27, 0.38)

## Valor a kill pays, as a share: RunConfig.kill_valor x wave_growth^(wave-1) x this, at
## least 1 (fire_chapter_prototype.md §4). Its HP share in the wave mix; a boss pays this by
## the share of its HP taken.
@export var valor_share: float = 1.0

@export_group("Behaviour")
## Splitter: bursts into these pieces when it dies (null = no split). count = pieces.
@export var split: WaveGroup
## Shield: creature hits from below its centre deal this share of damage (1 = no shield).
@export_range(0.0, 1.0) var shield_mult: float = 1.0
## Hopper: every hop_every seconds (0 = never) it jumps hop_distance pixels down in hop_time,
## after a hop_warning-second crouch with a marker where it lands. A stun or knockback during the
## crouch cancels the hop.
@export var hop_every: float = 0.0
@export var hop_distance: float = 48.0
@export var hop_warning: float = 0.8
@export var hop_time: float = 0.2
## Summoner: every summon_every seconds (0 = never) it plants summon.count of summon around
## itself, after a summon_warning-second glowing ring.
@export var summon: WaveGroup
@export var summon_every: float = 0.0
@export var summon_warning: float = 1.0
## Distance from its edge where summons land.
@export var summon_spread: float = 22.0
